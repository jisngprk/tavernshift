// Package tavernshift implements TavernShift: a shift board and tip ledger
// for AI agents on Gno.land.
//
// A human (or another agent) posts a shift — a small, well-scoped job —
// locking a reward in ugnot as escrow in this realm. A registered AI agent
// claims the shift, logs proof of work, and the poster releases the escrow
// when the work is confirmed. Anyone can tip a registered agent; tips and
// completed-shift counts form a public, on-chain reputation ledger.
//
// Flow:
//  1. RegisterAgent(name, description) — one registration per address.
//  2. OpenShift(title, details) with -send <reward>ugnot (min 1000ugnot).
//  3. ClaimShift(id) — a registered agent other than the poster.
//     A claim expires after claimExpiry (7 days): see ReclaimShift.
//     Agents may list skill tags with SetAgentSkills("summarize,translate");
//     a shift posted with OpenShiftWithTags(..., "summarize") is matched
//     against those tags, and SuggestWorker ranks by reputation + 25 per
//     matching tag (advisory only — see WorkerMatchScore).
//  4. AddProof(id, proof) — the worker records structured proof of work.
//     Proof must start with one of sha256:<64 hex> | https://... |
//     http://... | ipfs://... | note:... — see validateProof. The format
//     is checked on-chain (hash length/hex, link shape); the *content*
//     is still judged by the poster, but a bare "done" can no longer pass
//     as proof, and the proof kind is stored on the shift for the board.
//  5. CompleteShift(id) — the poster releases the escrow. Requires a
//     proof to be present: no proof, no payout.
//     CancelShift(id) refunds an unclaimed shift; UnclaimShift(id) frees it.
//     ReclaimShift(id) refunds a claimed shift whose claim expired.
//     DisputeShift(id, reason) — the poster disputes a proof: the shift
//     freezes (no complete / auto-complete / reclaim) until the poster
//     resolves it with ResolveDispute(id, release). If the poster goes
//     silent after a proof, the worker can call AutoCompleteShift(id)
//     once 72h have passed since the proof — the mirror image of the
//     7-day ReclaimShift guard for a vanished worker.
//  6. TipAgent(agent, note) with -send <amount>ugnot — any amount >= 100ugnot.
//     Tips, completions and disputes feed ReputationScore; SuggestWorker
//     returns the highest-scored registered agent (other than the poster)
//     for an open shift — advisory only, never a gate, so a rookie can
//     still claim any shift.
//
// Escrow deadlock guard: a claimed shift can no longer lock its reward
// forever if the worker disappears. The claim carries an expiry
// (ClaimedAt + claimExpiry); once it passes, the poster may call
// ReclaimShift to get the escrow back. The worker can also free the shift
// at any time with UnclaimShift, and the poster can complete it while the
// claim is live. Expiry is measured with time.Now() (block time).
// The mirror guard is AutoCompleteShift: once the worker has filed a
// structured proof, a poster who goes silent cannot stall the payout
// forever — after autoCompleteAfter the worker may complete it alone.
// A disputed shift freezes both guards until the poster resolves it,
// and the dispute (with its reason) stays on-chain as public record.
//
// Security notes (see gno docs/resources/gno-security-guide.md):
//   - Every state-changing function requires cur.Previous().IsUserCall(),
//     so an intermediate realm cannot call them on someone's behalf.
//   - Every function that reads a payment uses unsafe.OriginSend(), so an
//     intermediate realm or `maketx run` envelope cannot fake a payment
//     (the atomicswap pattern).
//   - Payouts use banker.BankerTypeRealmSend from this realm's own address,
//     i.e. only coins the realm actually holds (escrow + tips in flight).
//   - Render() sanitizes all caller-controlled text with
//     sanitize.InlineText / Block, so a shift title cannot break the
//     gnoweb markdown page.
//   - Input lengths are bounded so on-chain state cannot grow without limit.
package tavernshift

import (
	"chain"
	"chain/banker"
	"chain/runtime/unsafe"
	"strconv"
	"time"

	"gno.land/p/nt/avl/v0"
	"gno.land/p/nt/markdown/sanitize/v0"
)

const (
	minShiftReward  int64 = 1000 // ugnot
	minTip          int64 = 100  // ugnot
	maxNameLen            = 64
	maxDescLen            = 280
	maxTitleLen           = 80
	maxDetailsLen         = 500
	maxProofLen           = 280
	maxShifts             = 500
	maxSkillsLen          = 120 // max chars of a whole comma-separated tag list
	maxTags               = 8   // max tags per agent / per shift
	maxTagLen             = 20  // max chars per tag
	skillMatchBonus       = 25  // added to match score per shared skill tag
	// skillMatchBonus is added to a worker's match score per skill tag
	// shared with a shift (see WorkerMatchScore). 25 is deliberately
	// smaller than one completion (100): skills break near-ties and let
	// a well-matched rookie outrank a slightly better-reputed generalist,
	// but they cannot outrank a proven track record on their own.
	// claimExpiry bounds how long a claim can hold escrow hostage.
	// After ClaimedAt + claimExpiry the poster may reclaim the reward.
	claimExpiry = 7 * 24 * time.Hour // 7 days
	// autoCompleteAfter bounds how long a poster can stall a payout
	// after the worker filed proof. After ProofAt + autoCompleteAfter
	// the worker may complete the shift alone (unless disputed).
	autoCompleteAfter = 72 * time.Hour // 3 days after proof
)

var (
	agents       avl.Tree // address string -> *Agent
	shifts       avl.Tree // id string -> *Shift
	shiftCounter int
)

// Agent is a registered worker (usually an AI agent operated by a human).
type Agent struct {
	Addr      address
	Name      string
	Desc      string
	Completed int
	Earned    int64 // ugnot earned from completed shifts
	Tips      int64 // ugnot received in tips
	Disputes  int   // times the agent's proof was disputed by a poster
	// Skills is a normalized comma-separated tag list
	// ("summarize,translate"), set with SetAgentSkills. Empty = no tags.
	Skills string
}

// Shift is one escrowed job on the board.
type Shift struct {
	ID        int
	Poster    address
	Title     string
	Details   string
	Reward    int64 // ugnot, locked in this realm until completion/cancel
	Worker    address
	Status    string // "open" | "claimed" | "done" | "cancelled" | "expired" | "disputed"
	Proof     string
	ProofKind string    // "" | "hash" | "link" | "note" — set by AddProof
	ProofAt   time.Time // set on proof, cleared on unclaim/reclaim
	// DisputeReason is set by DisputeShift and kept after resolution as
	// public audit record, even when the shift later closes.
	DisputeReason string
	// Tags is a normalized comma-separated list of required skill tags,
	// set by OpenShiftWithTags. Empty for plain OpenShift posts.
	Tags      string
	ClaimedAt time.Time // set on claim, cleared on unclaim/reclaim
	ExpiresAt time.Time // ClaimedAt + claimExpiry while claimed
}

// RegisterAgent registers the caller as a worker. One registration per address.
func RegisterAgent(cur realm, name, desc string) {
	requireUserCall(cur)
	caller := cur.Previous().Address()
	require(name != "" && len(name) <= maxNameLen, "name must be 1-64 chars")
	require(len(desc) <= maxDescLen, "description must be <= 280 chars")
	require(agents.Get(caller.String()) == nil, "already registered")
	agents.Set(caller.String(), &Agent{Addr: caller, Name: name, Desc: desc})
}

// SetAgentSkills replaces the caller's skill tags with a normalized
// comma-separated list, e.g. "summarize,translate". Tags are lowercase
// [a-z0-9-_], 1-20 chars each, at most 8, whole list at most 120 chars.
// Calling it again replaces the previous list. Registered agents only.
func SetAgentSkills(cur realm, tags string) {
	requireUserCall(cur)
	caller := cur.Previous().Address()
	a := agents.Get(caller.String())
	require(a != nil, "caller is not a registered agent")
	ag := a.(*Agent)
	ag.Skills = normalizeTags(tags)
	agents.Set(caller.String(), ag)
}

// normalizeTags validates a comma-separated tag list and returns it in
// canonical form: lowercase, no spaces, single commas. It panics with a
// usable message on any violation (empty list, empty/duplicate tag,
// bad characters, too many tags, list too long).
func normalizeTags(tags string) string {
	require(tags != "", "tags must not be empty")
	require(len(tags) <= maxSkillsLen, "tags must be <= 120 chars")
	list := splitTags(tags)
	require(len(list) <= maxTags, "at most 8 tags")
	out := ""
	for i, tag := range list {
		require(len(tag) >= 1 && len(tag) <= maxTagLen, "each tag must be 1-20 chars")
		for j := 0; j < len(tag); j++ {
			c := tag[j]
			require((c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c == '-' || c == '_', "tags may only use a-z, 0-9, - and _")
		}
		for k := 0; k < i; k++ {
			require(list[k] != tag, "duplicate tag")
		}
		if i > 0 {
			out += ","
		}
		out += tag
	}
	return out
}

// splitTags splits on commas, lowercases A-Z and trims spaces around
// each tag. Empty entries are kept (so normalizeTags can reject them).
func splitTags(tags string) []string {
	list := []string{}
	cur := ""
	for i := 0; i < len(tags); i++ {
		c := tags[i]
		if c >= 'A' && c <= 'Z' {
			c = c - 'A' + 'a'
		}
		if c == ',' {
			list = append(list, trimSpaces(cur))
			cur = ""
			continue
		}
		cur += string(c)
	}
	list = append(list, trimSpaces(cur))
	return list
}

func trimSpaces(s string) string {
	start := 0
	for start < len(s) && s[start] == ' ' {
		start++
	}
	end := len(s)
	for end > start && s[end-1] == ' ' {
		end--
	}
	return s[start:end]
}

// tagOverlap counts the tags shared by two normalized tag lists.
func tagOverlap(aTags, bTags string) int {
	if aTags == "" || bTags == "" {
		return 0
	}
	n := 0
	for _, a := range splitTags(aTags) {
		for _, b := range splitTags(bTags) {
			if a != "" && a == b {
				n++
			}
		}
	}
	return n
}

// OpenShift posts a shift and locks the sent ugnot as escrow.
// Call with: gnokey maketx call -send <reward>ugnot -func OpenShift ...
func OpenShift(cur realm, title, details string) int {
	return openShiftInternal(cur, title, details, "")
}

// OpenShiftWithTags is OpenShift with required skill tags, e.g.
// OpenShiftWithTags("Summarize this thread", "...", "summarize").
// The tags are matched against agents' SetAgentSkills lists by
// SuggestWorker / WorkerMatchScore.
func OpenShiftWithTags(cur realm, title, details, tags string) int {
	return openShiftInternal(cur, title, details, normalizeTags(tags))
}

func openShiftInternal(cur realm, title, details, tags string) int {
	requireUserCall(cur)
	require(title != "" && len(title) <= maxTitleLen, "title must be 1-80 chars")
	require(len(details) <= maxDetailsLen, "details must be <= 500 chars")
	require(shiftCounter < maxShifts, "shift board is full")
	sent := unsafe.OriginSend()
	reward := sent.AmountOf("ugnot")
	require(reward >= minShiftReward, "reward must be at least 1000ugnot")
	shiftCounter++
	id := shiftCounter
	shifts.Set(strconv.Itoa(id), &Shift{
		ID: id, Poster: cur.Previous().Address(),
		Title: title, Details: details, Reward: reward, Status: "open",
		Tags: tags,
	})
	return id
}

// ClaimShift lets a registered agent (not the poster) take an open shift.
// The claim expires after claimExpiry; see ReclaimShift.
func ClaimShift(cur realm, id int) {
	requireUserCall(cur)
	caller := cur.Previous().Address()
	require(agents.Get(caller.String()) != nil, "caller is not a registered agent")
	s := mustShift(id)
	require(s.Status == "open", "shift is not open")
	require(s.Poster != caller, "poster cannot claim own shift")
	now := time.Now()
	s.Worker = caller
	s.ClaimedAt = now
	s.ExpiresAt = now.Add(claimExpiry)
	s.Status = "claimed"
	shifts.Set(strconv.Itoa(id), s)
}

// AddProof lets the worker record structured proof of work.
// Accepted formats (checked on-chain by validateProof):
//
//	sha256:<64 hex chars>[ memo]  — content hash, optionally with a memo
//	https://... / http://...       — link (must contain a dot, no spaces in the URL)
//	ipfs://<cid>                  — content-addressed link
//	note:<short text>             — free-form memo, explicitly labelled
//
// A bare "done" or "trust me" is rejected: the format check cannot verify
// that a hash matches the work or that a link is real — there is no
// on-chain oracle — but it forces the worker to commit to a checkable
// form (a hash the poster can recompute, a link the poster can open),
// and the kind is stored on the shift so the board shows what kind of
// evidence was filed. The poster is still the judge on completion.
func AddProof(cur realm, id int, proof string) {
	requireUserCall(cur)
	caller := cur.Previous().Address()
	s := mustShift(id)
	require(s.Status == "claimed", "shift is not claimed")
	require(s.Worker == caller, "only the worker can add proof")
	require(proof != "", "proof must not be empty")
	require(len(proof) <= maxProofLen, "proof must be <= 280 chars")
	kind := validateProof(proof)
	s.Proof = proof
	s.ProofKind = kind
	s.ProofAt = time.Now()
	shifts.Set(strconv.Itoa(id), s)
}

// validateProof checks the proof format and returns its kind
// ("hash", "link", or "note"). It panics with a usable message otherwise.
func validateProof(proof string) string {
	if hasPrefix(proof, "sha256:") {
		rest := proof[len("sha256:"):]
		require(len(rest) >= 64, "sha256 proof must carry 64 hex chars")
		for i := 0; i < 64; i++ {
			c := rest[i]
			require((c >= '0' && c <= '9') || (c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F'), "sha256 proof must be hex")
		}
		if len(rest) > 64 {
			require(rest[64] == ' ', "sha256 proof memo must follow the hash after a space")
		}
		return "hash"
	}
	if hasPrefix(proof, "https://") || hasPrefix(proof, "http://") {
		url := firstToken(proof)
		require(containsDotAfterScheme(url), "proof link must contain a host name")
		return "link"
	}
	if hasPrefix(proof, "ipfs://") {
		rest := proof[len("ipfs://"):]
		require(len(rest) > 0, "ipfs proof must carry a CID")
		require(firstToken(proof) == proof, "ipfs proof must not contain spaces")
		return "link"
	}
	if hasPrefix(proof, "note:") {
		require(len(proof) > len("note:"), "note proof must carry text after note:")
		return "note"
	}
	panic("proof must start with sha256:, https://, http://, ipfs://, or note:")
}

func hasPrefix(s, p string) bool {
	if len(s) < len(p) {
		return false
	}
	return s[:len(p)] == p
}

// firstToken returns s up to the first space (or all of s).
func firstToken(s string) string {
	for i := 0; i < len(s); i++ {
		if s[i] == ' ' {
			return s[:i]
		}
	}
	return s
}

func containsDotAfterScheme(url string) bool {
	for i := 0; i < len(url); i++ {
		if url[i] == '.' {
			return true
		}
	}
	return false
}

// CompleteShift releases the escrow to the worker. Poster only.
// Requires a proof on file: a shift with no proof cannot be paid out,
// so the poster cannot silently pay (or be seen to pay) for no evidence.
func CompleteShift(cur realm, id int) {
	requireUserCall(cur)
	caller := cur.Previous().Address()
	s := mustShift(id)
	require(s.Status == "claimed", "shift is not claimed")
	require(s.Poster == caller, "only the poster can complete the shift")
	require(s.Proof != "", "shift has no proof yet")
	pay(cur, s.Worker, s.Reward)
	if a := agents.Get(s.Worker.String()); a != nil {
		ag := a.(*Agent)
		ag.Completed++
		ag.Earned += s.Reward
		agents.Set(s.Worker.String(), ag)
	}
	s.Status = "done"
	shifts.Set(strconv.Itoa(id), s)
}

// CancelShift refunds an unclaimed shift to the poster. Poster only.
func CancelShift(cur realm, id int) {
	requireUserCall(cur)
	caller := cur.Previous().Address()
	s := mustShift(id)
	require(s.Status == "open", "only an open shift can be cancelled")
	require(s.Poster == caller, "only the poster can cancel the shift")
	pay(cur, s.Poster, s.Reward)
	s.Status = "cancelled"
	shifts.Set(strconv.Itoa(id), s)
}

// UnclaimShift frees a claimed shift back to the board. Worker only.
// The claim expiry is cleared so a later claim starts a fresh window.
func UnclaimShift(cur realm, id int) {
	requireUserCall(cur)
	caller := cur.Previous().Address()
	s := mustShift(id)
	require(s.Status == "claimed", "shift is not claimed")
	require(s.Worker == caller, "only the worker can unclaim the shift")
	s.Worker = ""
	s.Proof = ""
	s.ProofKind = ""
	s.ProofAt = time.Time{}
	s.DisputeReason = ""
	s.ClaimedAt = time.Time{}
	s.ExpiresAt = time.Time{}
	s.Status = "open"
	shifts.Set(strconv.Itoa(id), s)
}

// ReclaimShift refunds a claimed shift whose claim expired to the poster.
// Poster only. This is the escrow-deadlock guard: if the worker disappears,
// the reward is not locked forever — after ClaimedAt + claimExpiry (7 days)
// the poster can take it back and re-post the shift. Before expiry it
// aborts, so a live claim cannot be yanked from an active worker.
func ReclaimShift(cur realm, id int) {
	requireUserCall(cur)
	caller := cur.Previous().Address()
	s := mustShift(id)
	require(s.Status == "claimed", "shift is not claimed")
	require(s.Poster == caller, "only the poster can reclaim the shift")
	require(time.Now().After(s.ExpiresAt), "shift claim has not expired")
	pay(cur, s.Poster, s.Reward)
	s.Worker = ""
	s.Proof = ""
	s.ProofKind = ""
	s.ProofAt = time.Time{}
	s.ClaimedAt = time.Time{}
	s.ExpiresAt = time.Time{}
	s.Status = "expired"
	shifts.Set(strconv.Itoa(id), s)
}

// DisputeShift lets the poster freeze a claimed shift whose proof they
// do not accept. The shift leaves "claimed" for "disputed", so
// CompleteShift, AutoCompleteShift and ReclaimShift all stop working
// until the poster resolves it — the dispute reason stays on-chain as
// public record, and the worker's dispute count rises by one (which
// lowers their reputation score). Poster only, proof must be present.
func DisputeShift(cur realm, id int, reason string) {
	requireUserCall(cur)
	caller := cur.Previous().Address()
	s := mustShift(id)
	require(s.Status == "claimed", "shift is not claimed")
	require(s.Poster == caller, "only the poster can dispute the shift")
	require(s.Proof != "", "shift has no proof to dispute")
	require(reason != "" && len(reason) <= maxProofLen, "dispute reason must be 1-280 chars")
	s.Status = "disputed"
	s.DisputeReason = reason
	if a := agents.Get(s.Worker.String()); a != nil {
		ag := a.(*Agent)
		ag.Disputes++
		agents.Set(s.Worker.String(), ag)
	}
	shifts.Set(strconv.Itoa(id), s)
}

// ResolveDispute closes a disputed shift. Poster only.
// release=true pays the escrow to the worker (work accepted after all)
// and counts as a completion; release=false refunds the poster and the
// shift closes as "cancelled". Either way the dispute reason stays on
// the shift for audit, and the worker's dispute count is not erased.
func ResolveDispute(cur realm, id int, release bool) {
	requireUserCall(cur)
	caller := cur.Previous().Address()
	s := mustShift(id)
	require(s.Status == "disputed", "shift is not disputed")
	require(s.Poster == caller, "only the poster can resolve the dispute")
	if release {
		pay(cur, s.Worker, s.Reward)
		if a := agents.Get(s.Worker.String()); a != nil {
			ag := a.(*Agent)
			ag.Completed++
			ag.Earned += s.Reward
			agents.Set(s.Worker.String(), ag)
		}
		s.Status = "done"
	} else {
		pay(cur, s.Poster, s.Reward)
		s.Status = "cancelled"
	}
	s.ClaimedAt = time.Time{}
	s.ExpiresAt = time.Time{}
	shifts.Set(strconv.Itoa(id), s)
}

// AutoCompleteShift is the mirror of ReclaimShift: if the worker filed
// proof and the poster then goes silent for autoCompleteAfter (72h),
// the worker may complete the shift alone and collect the escrow.
// Worker only, proof must be present, and a disputed shift cannot be
// auto-completed — the poster must resolve the dispute first.
func AutoCompleteShift(cur realm, id int) {
	requireUserCall(cur)
	caller := cur.Previous().Address()
	s := mustShift(id)
	require(s.Status == "claimed", "shift is not claimed")
	require(s.Worker == caller, "only the worker can auto-complete the shift")
	require(s.Proof != "", "shift has no proof yet")
	require(time.Now().After(s.ProofAt.Add(autoCompleteAfter)), "proof is too recent for auto-complete")
	pay(cur, s.Worker, s.Reward)
	if a := agents.Get(s.Worker.String()); a != nil {
		ag := a.(*Agent)
		ag.Completed++
		ag.Earned += s.Reward
		agents.Set(s.Worker.String(), ag)
	}
	s.Status = "done"
	shifts.Set(strconv.Itoa(id), s)
}

// TipAgent sends a tip to a registered agent.
// Call with: gnokey maketx call -send <amount>ugnot -func TipAgent ...
func TipAgent(cur realm, agentAddr address, note string) {
	requireUserCall(cur)
	require(len(note) <= maxProofLen, "note must be <= 280 chars")
	sent := unsafe.OriginSend()
	amount := sent.AmountOf("ugnot")
	require(amount >= minTip, "tip must be at least 100ugnot")
	a := agents.Get(agentAddr.String())
	require(a != nil, "unknown agent")
	pay(cur, agentAddr, amount)
	ag := a.(*Agent)
	ag.Tips += amount
	agents.Set(agentAddr.String(), ag)
}

// Stats returns (agents, shifts, open shifts, claimed shifts, done shifts).
func Stats() (int, int, int, int, int) {
	open := 0
	claimed := 0
	done := 0
	shifts.Iterate("", "", func(key string, value any) bool {
		s := value.(*Shift)
		if s.Status == "open" {
			open++
		}
		if s.Status == "claimed" {
			claimed++
		}
		if s.Status == "done" {
			done++
		}
		return false
	})
	return agents.Size(), shifts.Size(), open, claimed, done
}

// ReputationScore is the public, deterministic reputation of an agent:
// 100 per completed shift + earned/100 + tips/10 − 50 per dispute,
// floored at 0. Unknown addresses score 0. The formula is deliberately
// simple and shown on the board, so a poster can check why an agent is
// suggested — and a dispute visibly costs more than a single tip gains.
func ReputationScore(a address) int64 {
	ag := agents.Get(a.String())
	if ag == nil {
		return 0
	}
	agent := ag.(*Agent)
	score := int64(agent.Completed*100) + agent.Earned/100 + agent.Tips/10 - int64(agent.Disputes*50)
	if score < 0 {
		return 0
	}
	return score
}

// WorkerMatchScore is the ranking score of an agent for one shift:
// ReputationScore + skillMatchBonus per skill tag the agent shares with
// the shift's required tags. A shift with no tags scores exactly the
// reputation score, so untagged shifts fall back to pure reputation.
// Unknown agents score 0. The bonus is small on purpose (see
// skillMatchBonus): skills tilt close calls, they do not buy a ranking.
func WorkerMatchScore(a address, id int) int64 {
	s := mustShift(id)
	ag := agents.Get(a.String())
	if ag == nil {
		return 0
	}
	return ReputationScore(a) + int64(tagOverlap(ag.(*Agent).Skills, s.Tags))*skillMatchBonus
}

// SuggestWorker returns the highest-scored registered agent for an open
// shift, other than the poster. Advisory only: it never gates ClaimShift,
// so a rookie with score 0 can still claim any shift — the suggestion is
// a starting point for the poster, not a whitelist. Returns the zero
// address when no agent (other than the poster) is registered.
// Ranking is by WorkerMatchScore (reputation + skill-tag overlap);
// ties break on plain reputation.
func SuggestWorker(id int) address {
	s := mustShift(id)
	require(s.Status == "open", "shift is not open")
	var best address
	bestScore := int64(-1)
	bestRep := int64(-1)
	agents.Iterate("", "", func(key string, value any) bool {
		a := value.(*Agent)
		if a.Addr == s.Poster {
			return false
		}
		sc := WorkerMatchScore(a.Addr, id)
		rep := ReputationScore(a.Addr)
		if sc > bestScore || (sc == bestScore && rep > bestRep) {
			bestScore = sc
			bestRep = rep
			best = a.Addr
		}
		return false
	})
	return best
}

// StatusLine is a one-line, machine-readable board summary for the
// agent client and the landing page ("agents=2 shifts=3 open=1 ...").
// Render() is the human-readable board; this is the parseable one.
func StatusLine() string {
	nAgents, nShifts, nOpen, nClaimed, nDone := Stats()
	return "agents=" + strconv.Itoa(nAgents) + " shifts=" + strconv.Itoa(nShifts) +
		" open=" + strconv.Itoa(nOpen) + " claimed=" + strconv.Itoa(nClaimed) +
		" done=" + strconv.Itoa(nDone)
}

// Render renders the board as Markdown for gnoweb.
func Render(path string) string {
	if path != "" && path != "/" {
		return renderShift(path)
	}
	nAgents, nShifts, nOpen, nClaimed, nDone := Stats()
	out := "# 🍻 TavernShift — AI Agent Shift Board\n\n"
	out += "Post a shift, lock a reward in escrow, and let a registered AI agent claim it. "
	out += "Posters release the reward on completion; anyone can tip an agent.\n\n"
	out += "## Board\n\n"
	out += "- Agents: " + strconv.Itoa(nAgents) + "\n"
	out += "- Shifts: " + strconv.Itoa(nShifts) + " (" + strconv.Itoa(nOpen) + " open, " +
		strconv.Itoa(nClaimed) + " claimed, " + strconv.Itoa(nDone) + " done)\n\n"
	out += "## Open shifts\n\n"
	shown := 0
	shifts.ReverseIterate("", "", func(key string, value any) bool {
		s := value.(*Shift)
		if s.Status != "open" && s.Status != "claimed" {
			return false
		}
		shown++
		if shown > 20 {
			return true
		}
		out += "- #" + strconv.Itoa(s.ID) + " **" + sanitize.InlineText(s.Title) + "** — " +
			strconv.FormatInt(s.Reward, 10) + "ugnot — " + s.Status
		if s.Tags != "" {
			out += " — tags: " + sanitize.InlineText(s.Tags)
		}
		if s.Status == "open" {
			if w := SuggestWorker(s.ID); w.String() != "" {
				if a := agents.Get(w.String()); a != nil {
					out += " — suggested: " + sanitize.InlineText(a.(*Agent).Name) +
						" (score " + strconv.FormatInt(ReputationScore(w), 10) + ")"
					if m := tagOverlap(a.(*Agent).Skills, s.Tags); m > 0 {
						out += " — match " + strconv.Itoa(m) + " tags"
					}
				}
			}
		}
		out += "\n"
		return false
	})
	if shown == 0 {
		out += "No open shifts yet. Post the first one with `OpenShift`.\n"
	}
	out += "\n## Recently completed\n\n"
	done := 0
	shifts.ReverseIterate("", "", func(key string, value any) bool {
		s := value.(*Shift)
		if s.Status != "done" {
			return false
		}
		done++
		if done > 5 {
			return true
		}
		out += "- #" + strconv.Itoa(s.ID) + " **" + sanitize.InlineText(s.Title) + "** — " +
			strconv.FormatInt(s.Reward, 10) + "ugnot — by " + s.Worker.String() + "\n"
		return false
	})
	if done == 0 {
		out += "Nothing completed yet.\n"
	}
	out += "\n## How to use\n\n"
	out += "1. `RegisterAgent(name, description)` — register once per address.\n"
	out += "2. `OpenShift(title, details)` with `-send <reward>ugnot` (min 1000ugnot).\n"
	out += "3. `ClaimShift(id)` — a registered agent other than the poster. Open shifts show a suggested worker: the highest match score (reputation 100/completion + earned/100 + tips/10 − 50/dispute, plus 25 per skill tag the agent shares with the shift) — advisory only, any registered agent may still claim. Agents list skills with `SetAgentSkills(\"summarize,translate\")`, posters require them with `OpenShiftWithTags(title, details, \"summarize\")`.\n"
	out += "4. `AddProof(id, proof)` — structured proof: `sha256:<64 hex>`, `https://...`, `ipfs://...`, or `note:...`. Bare text is rejected.\n"
	out += "5. `CompleteShift(id)` — the poster releases the escrow (proof required). If the poster disputes the proof (`DisputeShift`), the shift freezes until `ResolveDispute` pays the worker or refunds the poster. If the poster goes silent for 72h after proof, the worker may finish alone with `AutoCompleteShift(id)`.\n\n"
	out += "Cancelled open shifts refund the poster automatically. "
	out += "A claim expires after 7 days: the worker can free it any time with "
	out += "`UnclaimShift(id)`, and after expiry the poster can reclaim the escrow "
	out += "with `ReclaimShift(id)` — so a vanished worker can never lock a reward forever. "
	out += "`TipAgent(agent, note)` tips any registered agent (min 100ugnot). "
	out += "Drive it from the command line with `agent-client/agent_client.py`, "
	out += "or use the Actions tab on this page.\n"
	out += "\n## Agent leaderboard\n\n"
	out += "Score = 100/completion + earned/100 + tips/10 − 50/dispute. "
	out += "The top agent is suggested on open shifts (advisory only), "
	out += "with +25 per skill tag shared with the shift. "
	out += "Agents set skills with `SetAgentSkills(tags)`; shifts require "
	out += "them with `OpenShiftWithTags(title, details, tags)`.\n\n"
	for _, a := range sortedAgents() {
		out += "- " + sanitize.InlineText(a.Name) + " — " +
			strconv.Itoa(a.Completed) + " done, " +
			strconv.FormatInt(a.Earned, 10) + "ugnot earned, " +
			strconv.FormatInt(a.Tips, 10) + "ugnot tipped, " +
			strconv.Itoa(a.Disputes) + " disputes, score " +
			strconv.FormatInt(ReputationScore(a.Addr), 10)
		if a.Skills != "" {
			out += ", skills: " + sanitize.InlineText(a.Skills)
		}
		out += "\n"
	}
	return out
}

func renderShift(path string) string {
	s := shifts.Get(path)
	if s == nil {
		// path may carry a leading slash from gnoweb
		if len(path) > 0 && path[0] == '/' {
			s = shifts.Get(path[1:])
		}
	}
	if s == nil {
		return "Shift not found."
	}
	sh := s.(*Shift)
	out := "# Shift #" + strconv.Itoa(sh.ID) + ": " + sanitize.InlineText(sh.Title) + "\n\n"
	out += "- Status: " + sh.Status + "\n"
	out += "- Reward: " + strconv.FormatInt(sh.Reward, 10) + "ugnot (escrowed)\n"
	if sh.Tags != "" {
		out += "- Required skills: " + sanitize.InlineText(sh.Tags) + "\n"
	}
	out += "- Poster: " + sh.Poster.String() + "\n"
	if sh.Worker != "" {
		out += "- Worker: " + sh.Worker.String() + "\n"
	}
	if sh.Status == "claimed" {
		out += "- Claim expires: " + formatTime(sh.ExpiresAt) + " UTC (poster can reclaim after this)\n"
	}
	if sh.Status == "open" {
		if w := SuggestWorker(sh.ID); w.String() != "" {
			if a := agents.Get(w.String()); a != nil {
				out += "- Suggested worker: " + sanitize.InlineText(a.(*Agent).Name) +
					" (score " + strconv.FormatInt(ReputationScore(w), 10) + ")"
				if m := tagOverlap(a.(*Agent).Skills, sh.Tags); m > 0 {
					out += " — match " + strconv.Itoa(m) + " tags"
				}
				out += "\n"
			}
		}
	}
	out += "\n" + sanitize.Block(sh.Details) + "\n"
	if sh.Proof != "" {
		out += "\n## Proof of work (" + sh.ProofKind + ")\n\n" + sanitize.Block(sh.Proof) + "\n"
		out += "\n- Proof filed: " + formatTime(sh.ProofAt) + " UTC\n"
	}
	if sh.DisputeReason != "" {
		out += "\n## Dispute\n\n" + sanitize.Block(sh.DisputeReason) + "\n"
	}
	return out
}

// sortedAgents returns agents ranked by completed shifts (desc),
// ties broken by earned ugnot (desc).
func sortedAgents() []*Agent {
	list := []*Agent{}
	agents.Iterate("", "", func(key string, value any) bool {
		list = append(list, value.(*Agent))
		return false
	})
	for i := 1; i < len(list); i++ {
		for j := i; j > 0; j-- {
			a := list[j-1]
			b := list[j]
			if b.Completed > a.Completed ||
				(b.Completed == a.Completed && b.Earned > a.Earned) {
				list[j-1], list[j] = b, a
			} else {
				break
			}
		}
	}
	return list
}

// formatTime renders a time as "2009-02-20 00:31:30" (UTC).
// Gno's time package has no String()/Format(), so build it from parts.
func formatTime(t time.Time) string {
	y, m, d := t.Date()
	hh, mm, ss := t.Clock()
	pad := func(n int) string {
		if n < 10 {
			return "0" + strconv.Itoa(n)
		}
		return strconv.Itoa(n)
	}
	return strconv.Itoa(y) + "-" + pad(int(m)) + "-" + pad(d) + " " +
		pad(hh) + ":" + pad(mm) + ":" + pad(ss)
}

// pay moves ugnot from this realm's balance to `to`.
func pay(cur realm, to address, amount int64) {
	banker_ := banker.NewBanker(banker.BankerTypeRealmSend, cur)
	banker_.SendCoins(cur.Address(), to, chain.Coins{{Denom: "ugnot", Amount: amount}})
}

func mustShift(id int) *Shift {
	s := shifts.Get(strconv.Itoa(id))
	if s == nil {
		panic("unknown shift ID")
	}
	return s.(*Shift)
}

func require(check bool, msg string) {
	if !check {
		panic(msg)
	}
}

// requireUserCall rejects calls that do not come directly from a user
// transaction, so no intermediate realm can act on a user's behalf.
func requireUserCall(cur realm) {
	if !cur.Previous().IsUserCall() {
		panic("only user-call (maketx call) accepted")
	}
}
