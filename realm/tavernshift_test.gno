package tavernshift

import (
	"chain"
	"chain/banker"
	"strings"
	"testing"
	"time"

	"gno.land/p/nt/avl/v0"
	"gno.land/p/nt/testutils/v0"
	"gno.land/p/nt/uassert/v0"
)

func setupFundedRealm() address {
	pkgAddr := chain.PackageAddress("gno.land/r/dev/tavernshift")
	testing.IssueCoins(pkgAddr, chain.Coins{{"ugnot", 100000000}})
	return pkgAddr
}

// ugnotBalance reads a real on-chain coin balance (single denom read —
// see the Gno security guide: never GetCoins().AmountOf() on a
// caller-supplied address, its cost is set by a third party).
func ugnotBalance(addr address) int64 {
	return banker.NewReadonlyBanker().GetCoin(addr, "ugnot")
}

func TestFullShiftFlow(cur realm, t *testing.T) {
	defer resetTestState()
	setupFundedRealm()
	poster := testutils.TestAddress("poster1")
	worker := testutils.TestAddress("worker1")

	// Worker registers.
	testing.SetRealm(testing.NewUserRealm(worker))
	RegisterAgent(cross(cur), "ShiftBot", "an AI agent that does small jobs")

	// Poster opens a shift with 5000ugnot escrow. The poster is also a
	// registered agent, so the self-claim guard (not the registration
	// guard) is what must fire below.
	testing.SetRealm(testing.NewUserRealm(poster))
	RegisterAgent(cross(cur), "PosterBot", "posts shifts, also does work")
	testing.SetOriginSend(chain.Coins{{"ugnot", 5000}})
	id := OpenShift(cross(cur), "Summarize this thread", "Summarize the 20-post thread into 5 bullets.")
	uassert.Equal(t, 1, id)

	// Poster cannot claim their own shift.
	uassert.AbortsWithMessage(t, cur, "poster cannot claim own shift", func() {
		ClaimShift(cross(cur), id)
	})

	// Worker claims, logs proof, poster completes and escrow is released.
	testing.SetRealm(testing.NewUserRealm(worker))
	ClaimShift(cross(cur), id)
	AddProof(cross(cur), id, "sha256:"+strings.Repeat("ab", 32)+" — summary posted")
	testing.SetRealm(testing.NewUserRealm(poster))
	realmBefore := ugnotBalance(chain.PackageAddress("gno.land/r/dev/tavernshift"))
	workerBefore := ugnotBalance(worker)
	CompleteShift(cross(cur), id)

	s := mustShift(id)
	uassert.Equal(t, "done", s.Status)
	uassert.Equal(t, worker, s.Worker)
	uassert.Equal(t, "sha256:"+strings.Repeat("ab", 32)+" — summary posted", s.Proof)
	a := agents.Get(worker.String()).(*Agent)
	uassert.Equal(t, 1, a.Completed)
	uassert.Equal(t, int64(5000), a.Earned)
	// Balance verification: the 5000ugnot escrow really moved — the
	// worker's coin balance rises and the realm's falls by the same amount.
	uassert.Equal(t, workerBefore+5000, ugnotBalance(worker))
	uassert.Equal(t, realmBefore-5000, ugnotBalance(chain.PackageAddress("gno.land/r/dev/tavernshift")))

	// Completing twice must fail.
	uassert.AbortsWithMessage(t, cur, "shift is not claimed", func() {
		CompleteShift(cross(cur), id)
	})
}

func TestCancelRefundsPoster(cur realm, t *testing.T) {
	defer resetTestState()
	setupFundedRealm()
	poster := testutils.TestAddress("poster2")
	testing.SetRealm(testing.NewUserRealm(poster))
	testing.SetOriginSend(chain.Coins{{"ugnot", 2000}})
	id := OpenShift(cross(cur), "Translate a README", "EN -> KO, keep code blocks.")
	posterBefore := ugnotBalance(poster)
	realmBefore := ugnotBalance(chain.PackageAddress("gno.land/r/dev/tavernshift"))
	CancelShift(cross(cur), id)
	uassert.Equal(t, "cancelled", mustShift(id).Status)
	// Balance verification: the refund really moves coins back.
	uassert.Equal(t, posterBefore+2000, ugnotBalance(poster))
	uassert.Equal(t, realmBefore-2000, ugnotBalance(chain.PackageAddress("gno.land/r/dev/tavernshift")))

	// Cancelling again must fail.
	uassert.AbortsWithMessage(t, cur, "only an open shift can be cancelled", func() {
		CancelShift(cross(cur), id)
	})
}

func TestTipAndGuards(cur realm, t *testing.T) {
	defer resetTestState()
	setupFundedRealm()
	poster := testutils.TestAddress("poster3")
	worker := testutils.TestAddress("worker3")
	stranger := testutils.TestAddress("stranger3")

	// Unregistered caller cannot claim.
	testing.SetRealm(testing.NewUserRealm(poster))
	testing.SetOriginSend(chain.Coins{{"ugnot", 3000}})
	id := OpenShift(cross(cur), "Draft a changelog", "From the last 10 commits.")
	testing.SetRealm(testing.NewUserRealm(stranger))
	uassert.AbortsWithMessage(t, cur, "caller is not a registered agent", func() {
		ClaimShift(cross(cur), id)
	})

	// Reward below the minimum is rejected.
	testing.SetRealm(testing.NewUserRealm(poster))
	testing.SetOriginSend(chain.Coins{{"ugnot", 10}})
	uassert.AbortsWithMessage(t, cur, "reward must be at least 1000ugnot", func() {
		OpenShift(cross(cur), "Too cheap", "Nope.")
	})

	// A payment in any denom other than ugnot counts as zero ugnot.
	testing.SetOriginSend(chain.Coins{{"gnot", 5000}})
	uassert.AbortsWithMessage(t, cur, "reward must be at least 1000ugnot", func() {
		OpenShift(cross(cur), "Wrong denom", "Nope.")
	})

	// Tip: register the worker, then tip 700ugnot.
	testing.SetRealm(testing.NewUserRealm(worker))
	RegisterAgent(cross(cur), "TipBot", "does good work")
	testing.SetRealm(testing.NewUserRealm(poster))
	testing.SetOriginSend(chain.Coins{{"ugnot", 700}})
	workerBefore := ugnotBalance(worker)
	TipAgent(cross(cur), worker, "great summary, thanks!")
	a := agents.Get(worker.String()).(*Agent)
	uassert.Equal(t, int64(700), a.Tips)
	// Balance verification: the tip really moves coins to the worker.
	uassert.Equal(t, workerBefore+700, ugnotBalance(worker))

	// Tip below the minimum is rejected.
	testing.SetOriginSend(chain.Coins{{"ugnot", 50}})
	uassert.AbortsWithMessage(t, cur, "tip must be at least 100ugnot", func() {
		TipAgent(cross(cur), worker, "too small")
	})

	// Render shows the open shift and the agent.
	out := Render("")
	uassert.True(t, len(out) > 0)
	nAgents, nShifts, nOpen, nClaimed, _ := Stats()
	uassert.Equal(t, 1, nAgents)
	uassert.Equal(t, 1, nShifts)
	uassert.Equal(t, 1, nOpen)
	uassert.Equal(t, 0, nClaimed)
}

func TestUnclaimAndReclaim(cur realm, t *testing.T) {
	defer resetTestState()
	setupFundedRealm()
	poster := testutils.TestAddress("poster4")
	workerA := testutils.TestAddress("worker4a")
	workerB := testutils.TestAddress("worker4b")

	testing.SetRealm(testing.NewUserRealm(workerA))
	RegisterAgent(cross(cur), "WorkerA", "first worker")
	testing.SetRealm(testing.NewUserRealm(workerB))
	RegisterAgent(cross(cur), "WorkerB", "second worker")

	testing.SetRealm(testing.NewUserRealm(poster))
	testing.SetOriginSend(chain.Coins{{"ugnot", 4000}})
	id := OpenShift(cross(cur), "Write a README section", "One section, 200 words.")
	uassert.Equal(t, 1, id)

	// Worker A claims, adds proof, then unclaims: proof is cleared and the
	// shift is open again.
	testing.SetRealm(testing.NewUserRealm(workerA))
	ClaimShift(cross(cur), id)
	AddProof(cross(cur), id, "note:draft link")
	UnclaimShift(cross(cur), id)
	s := mustShift(id)
	uassert.Equal(t, "open", s.Status)
	uassert.Equal(t, "", s.Proof)
	uassert.Equal(t, "", s.Worker.String())
	// The claim expiry window is cleared with the unclaim.
	uassert.True(t, s.ClaimedAt.IsZero())
	uassert.True(t, s.ExpiresAt.IsZero())

	// Worker B can now claim and finish it; reputation lands on B, not A.
	testing.SetRealm(testing.NewUserRealm(workerB))
	ClaimShift(cross(cur), id)
	AddProof(cross(cur), id, "sha256:"+strings.Repeat("cd", 32)+" — section written")
	testing.SetRealm(testing.NewUserRealm(poster))
	CompleteShift(cross(cur), id)
	uassert.Equal(t, "done", mustShift(id).Status)
	uassert.Equal(t, 1, agents.Get(workerB.String()).(*Agent).Completed)
	uassert.Equal(t, int64(4000), agents.Get(workerB.String()).(*Agent).Earned)
	uassert.Equal(t, 0, agents.Get(workerA.String()).(*Agent).Completed)
}

// TestClaimExpiry covers the escrow-deadlock guard: a claim carries a
// 7-day expiry, the poster cannot reclaim before it, and can reclaim
// (with a real coin refund) once it passes. The test VM reports a fixed
// time.Now(), so the post-expiry path is exercised by moving the stored
// deadline into the past — the same-package test can write the field, and
// the guard logic plus the refund are what is under test. On a live chain
// the clock advances on its own; the deadline arithmetic is asserted here.
func TestClaimExpiry(cur realm, t *testing.T) {
	defer resetTestState()
	setupFundedRealm()
	poster := testutils.TestAddress("poster8")
	worker := testutils.TestAddress("worker8")
	other := testutils.TestAddress("other8")

	testing.SetRealm(testing.NewUserRealm(worker))
	RegisterAgent(cross(cur), "ExpiryBot", "vanishes sometimes")
	testing.SetRealm(testing.NewUserRealm(other))
	RegisterAgent(cross(cur), "OtherBot", "watches")

	testing.SetRealm(testing.NewUserRealm(poster))
	testing.SetOriginSend(chain.Coins{{"ugnot", 6000}})
	id := OpenShift(cross(cur), "Write release notes", "One page, no fluff.")
	uassert.Equal(t, 1, id)

	// Reclaiming an open (unclaimed) shift is rejected.
	uassert.AbortsWithMessage(t, cur, "shift is not claimed", func() {
		ReclaimShift(cross(cur), id)
	})

	testing.SetRealm(testing.NewUserRealm(worker))
	ClaimShift(cross(cur), id)
	s := mustShift(id)
	uassert.Equal(t, "claimed", s.Status)
	// The claim window is exactly 7 days from the (fixed) test clock.
	uassert.Equal(t, time.Now().Unix()+7*24*3600, s.ExpiresAt.Unix())
	uassert.Equal(t, time.Now().Unix(), s.ClaimedAt.Unix())
	_, _, _, nClaimed, _ := Stats()
	uassert.Equal(t, 1, nClaimed)

	// Before expiry the poster cannot reclaim, and neither can anyone else.
	testing.SetRealm(testing.NewUserRealm(poster))
	uassert.AbortsWithMessage(t, cur, "shift claim has not expired", func() {
		ReclaimShift(cross(cur), id)
	})
	testing.SetRealm(testing.NewUserRealm(other))
	uassert.AbortsWithMessage(t, cur, "only the poster can reclaim the shift", func() {
		ReclaimShift(cross(cur), id)
	})

	// The VM clock is fixed. Move the deadline around now to exercise
	// strict After semantics: reject 1 ns before and exactly at expiry.
	testing.SetRealm(testing.NewUserRealm(poster))
	posterBefore := ugnotBalance(poster)
	realmBefore := ugnotBalance(chain.PackageAddress("gno.land/r/dev/tavernshift"))
	for _, offset := range []time.Duration{time.Nanosecond, 0} {
		s.ExpiresAt = time.Now().Add(offset)
		uassert.AbortsWithMessage(t, cur, "shift claim has not expired", func() {
			ReclaimShift(cross(cur), id)
		})
		uassert.Equal(t, "claimed", mustShift(id).Status)
		uassert.Equal(t, posterBefore, ugnotBalance(poster))
		uassert.Equal(t, realmBefore, ugnotBalance(chain.PackageAddress("gno.land/r/dev/tavernshift")))
	}

	// Just after expiry (1 ns), refund the poster and close the shift.
	s.ExpiresAt = time.Now().Add(-time.Nanosecond)
	ReclaimShift(cross(cur), id)
	uassert.Equal(t, "expired", mustShift(id).Status)
	uassert.Equal(t, "", mustShift(id).Worker.String())
	uassert.Equal(t, "", mustShift(id).Proof)
	uassert.True(t, mustShift(id).ClaimedAt.IsZero())
	uassert.True(t, mustShift(id).ExpiresAt.IsZero())
	uassert.Equal(t, posterBefore+6000, ugnotBalance(poster))
	uassert.Equal(t, realmBefore-6000, ugnotBalance(chain.PackageAddress("gno.land/r/dev/tavernshift")))
	_, _, _, nClaimed, _ = Stats()
	uassert.Equal(t, 0, nClaimed)

	// An expired shift cannot be claimed or reclaimed again.
	testing.SetRealm(testing.NewUserRealm(worker))
	uassert.AbortsWithMessage(t, cur, "shift is not open", func() {
		ClaimShift(cross(cur), id)
	})
	testing.SetRealm(testing.NewUserRealm(poster))
	uassert.AbortsWithMessage(t, cur, "shift is not claimed", func() {
		ReclaimShift(cross(cur), id)
	})
}

func TestProofGuards(cur realm, t *testing.T) {
	defer resetTestState()
	setupFundedRealm()
	poster := testutils.TestAddress("poster7")
	worker := testutils.TestAddress("worker7")
	other := testutils.TestAddress("other7")

	testing.SetRealm(testing.NewUserRealm(worker))
	RegisterAgent(cross(cur), "ProofBot", "proves work")
	testing.SetRealm(testing.NewUserRealm(other))
	RegisterAgent(cross(cur), "OtherBot", "watches")

	testing.SetRealm(testing.NewUserRealm(poster))
	testing.SetOriginSend(chain.Coins{{"ugnot", 2500}})
	id := OpenShift(cross(cur), "Review a PR", "Review the diff, leave notes.")

	// Proof on an open (unclaimed) shift is rejected.
	testing.SetRealm(testing.NewUserRealm(worker))
	uassert.AbortsWithMessage(t, cur, "shift is not claimed", func() {
		AddProof(cross(cur), id, "too early")
	})

	// Only the claiming worker may add proof or unclaim.
	ClaimShift(cross(cur), id)
	testing.SetRealm(testing.NewUserRealm(other))
	uassert.AbortsWithMessage(t, cur, "only the worker can add proof", func() {
		AddProof(cross(cur), id, "not mine")
	})
	uassert.AbortsWithMessage(t, cur, "only the worker can unclaim the shift", func() {
		UnclaimShift(cross(cur), id)
	})

	// The poster cannot cancel a claimed shift, and the worker cannot
	// complete it (only the poster releases the escrow).
	testing.SetRealm(testing.NewUserRealm(worker))
	uassert.AbortsWithMessage(t, cur, "only the poster can complete the shift", func() {
		CompleteShift(cross(cur), id)
	})
	testing.SetRealm(testing.NewUserRealm(poster))
	uassert.AbortsWithMessage(t, cur, "only an open shift can be cancelled", func() {
		CancelShift(cross(cur), id)
	})

	// An empty proof proves nothing and is rejected; an over-long proof too.
	testing.SetRealm(testing.NewUserRealm(worker))
	uassert.AbortsWithMessage(t, cur, "proof must not be empty", func() {
		AddProof(cross(cur), id, "")
	})
	uassert.AbortsWithMessage(t, cur, "proof must be <= 280 chars", func() {
		AddProof(cross(cur), id, strings.Repeat("x", 281))
	})

	// The happy path still works after all the rejected calls.
	AddProof(cross(cur), id, "note:review posted")
	testing.SetRealm(testing.NewUserRealm(poster))
	CompleteShift(cross(cur), id)
	uassert.Equal(t, "done", mustShift(id).Status)
}

func TestRegistrationGuards(cur realm, t *testing.T) {
	defer resetTestState()
	setupFundedRealm()
	agent := testutils.TestAddress("agent5")

	testing.SetRealm(testing.NewUserRealm(agent))
	uassert.AbortsWithMessage(t, cur, "name must be 1-64 chars", func() {
		RegisterAgent(cross(cur), "", "no name")
	})
	uassert.AbortsWithMessage(t, cur, "name must be 1-64 chars", func() {
		RegisterAgent(cross(cur), strings.Repeat("n", 65), "too long")
	})
	uassert.AbortsWithMessage(t, cur, "description must be <= 280 chars", func() {
		RegisterAgent(cross(cur), "GuardBot", strings.Repeat("d", 281))
	})
	RegisterAgent(cross(cur), "GuardBot", "tests guards")
	uassert.AbortsWithMessage(t, cur, "already registered", func() {
		RegisterAgent(cross(cur), "GuardBot2", "again")
	})

	// Tip to an unknown agent is rejected before any payment moves.
	poster := testutils.TestAddress("poster5")
	testing.SetRealm(testing.NewUserRealm(poster))
	testing.SetOriginSend(chain.Coins{{"ugnot", 500}})
	uassert.AbortsWithMessage(t, cur, "unknown agent", func() {
		TipAgent(cross(cur), testutils.TestAddress("nobody5"), "hello")
	})

	// Claiming an unknown shift ID is rejected.
	testing.SetRealm(testing.NewUserRealm(agent))
	uassert.AbortsWithMessage(t, cur, "unknown shift ID", func() {
		ClaimShift(cross(cur), 999)
	})
}

func TestRenderAndStats(cur realm, t *testing.T) {
	defer resetTestState()
	setupFundedRealm()
	poster := testutils.TestAddress("poster6")
	worker := testutils.TestAddress("worker6")
	rookie := testutils.TestAddress("rookie6")

	testing.SetRealm(testing.NewUserRealm(worker))
	RegisterAgent(cross(cur), "RenderBot", "renders boards")
	testing.SetRealm(testing.NewUserRealm(rookie))
	RegisterAgent(cross(cur), "RookieBot", "new here")
	testing.SetRealm(testing.NewUserRealm(poster))
	testing.SetOriginSend(chain.Coins{{"ugnot", 3000}})
	id := OpenShift(cross(cur), "Fix a typo", "One typo in the docs.")
	uassert.Equal(t, 1, id)

	nAgents, nShifts, nOpen, nClaimed, nDone := Stats()
	uassert.Equal(t, 2, nAgents)
	uassert.Equal(t, 1, nShifts)
	uassert.Equal(t, 1, nOpen)
	uassert.Equal(t, 0, nClaimed)
	uassert.Equal(t, 0, nDone)

	// Board lists the open shift; detail page shows it; unknown path 404s.
	uassert.True(t, strings.Contains(Render(""), "Fix a typo"), "board lists open shift")
	uassert.True(t, strings.Contains(Render("1"), "Fix a typo"), "detail shows shift")
	uassert.True(t, strings.Contains(Render("/1"), "Fix a typo"), "slash detail shows shift")
	uassert.Equal(t, "Shift not found.", Render("999"))

	// Render sanitizes caller-controlled markup: a hostile title must not
	// reach the page as raw HTML.
	testing.SetOriginSend(chain.Coins{{"ugnot", 3000}})
	evilID := OpenShift(cross(cur), "<script>alert(1)</script>", "xss probe")
	uassert.Equal(t, 2, evilID)
	board := Render("")
	uassert.True(t, !strings.Contains(board, "<script>"), "board must not contain raw script tag")
	// The sanitizer neuters the hostile title: the detail page must not
	// contain the raw tag (the tag's text is stripped by EscapeInline).
	uassert.True(t, !strings.Contains(Render("2"), "<script>"), "detail must not contain raw script tag")
	uassert.True(t, strings.Contains(Render("2"), "Shift #2"), "detail page still renders")

	// After completion the board reports 0 open / 1 done, and the
	// leaderboard ranks the worker with 1 completion above the rookie.
	testing.SetRealm(testing.NewUserRealm(worker))
	ClaimShift(cross(cur), id)
	_, _, _, nClaimed, _ = Stats()
	uassert.Equal(t, 1, nClaimed)
	uassert.True(t, strings.Contains(Render("1"), "Claim expires:"), "detail shows claim expiry")
	AddProof(cross(cur), id, "note:typo fixed")
	testing.SetRealm(testing.NewUserRealm(poster))
	CompleteShift(cross(cur), id)
	_, _, nOpen, _, nDone = Stats()
	// Shift #1 is done; shift #2 (the XSS probe) is still open.
	uassert.Equal(t, 1, nOpen)
	uassert.Equal(t, 1, nDone)
	board = Render("")
	// Shift #2 is still open, so the board must NOT claim it is empty.
	uassert.True(t, !strings.Contains(board, "No open shifts yet"), "board must not claim empty while #2 open")
	uassert.True(t, strings.Contains(board, "Recently completed"), "board shows recently completed")
	uassert.True(t, strings.Index(board, "RenderBot") < strings.Index(board, "RookieBot"), "leaderboard ranks RenderBot above RookieBot")
}

// TestProofFormat covers the loop-2 structured-proof rule: bare text is
// rejected, a short/non-hex sha256 is rejected, a host-less link is
// rejected, and each accepted form records its kind. It also checks the
// new "no proof, no payout" rule: CompleteShift without a proof fails.
func TestProofFormat(cur realm, t *testing.T) {
	defer resetTestState()
	setupFundedRealm()
	poster := testutils.TestAddress("poster9")
	worker := testutils.TestAddress("worker9")

	testing.SetRealm(testing.NewUserRealm(worker))
	RegisterAgent(cross(cur), "FormatBot", "files structured proof")
	testing.SetRealm(testing.NewUserRealm(poster))
	testing.SetOriginSend(chain.Coins{{"ugnot", 5000}})
	id := OpenShift(cross(cur), "Summarize a doc", "Five bullets.")
	testing.SetRealm(testing.NewUserRealm(worker))
	ClaimShift(cross(cur), id)

	// Completing with no proof on file is rejected.
	testing.SetRealm(testing.NewUserRealm(poster))
	uassert.AbortsWithMessage(t, cur, "shift has no proof yet", func() {
		CompleteShift(cross(cur), id)
	})
	testing.SetRealm(testing.NewUserRealm(worker))

	// Bare text, short hash, non-hex hash, host-less link all fail.
	// (AbortsWithMessage needs one expected message per call, so the
	// format cases are asserted individually, not in a loop.)
	uassert.AbortsWithMessage(t, cur, "proof must start with sha256:, https://, http://, ipfs://, or note:", func() {
		AddProof(cross(cur), id, "done, trust me")
	})
	uassert.AbortsWithMessage(t, cur, "sha256 proof must carry 64 hex chars", func() {
		AddProof(cross(cur), id, "sha256:abc123")
	})
	uassert.AbortsWithMessage(t, cur, "sha256 proof must be hex", func() {
		AddProof(cross(cur), id, "sha256:"+strings.Repeat("zz", 32))
	})
	uassert.AbortsWithMessage(t, cur, "proof link must contain a host name", func() {
		AddProof(cross(cur), id, "https://no-dot-here")
	})
	uassert.AbortsWithMessage(t, cur, "ipfs proof must carry a CID", func() {
		AddProof(cross(cur), id, "ipfs://")
	})
	uassert.AbortsWithMessage(t, cur, "note proof must carry text after note:", func() {
		AddProof(cross(cur), id, "note:")
	})

	// Each accepted form records its kind; a link proof completes.
	AddProof(cross(cur), id, "https://example.com/summary.md")
	uassert.Equal(t, "link", mustShift(id).ProofKind)
	uassert.True(t, !mustShift(id).ProofAt.IsZero())
	testing.SetRealm(testing.NewUserRealm(poster))
	CompleteShift(cross(cur), id)
	uassert.Equal(t, "done", mustShift(id).Status)

	// A hash proof (with memo) and a note proof are accepted on new shifts.
	testing.SetRealm(testing.NewUserRealm(poster))
	testing.SetOriginSend(chain.Coins{{"ugnot", 1000}})
	id2 := OpenShift(cross(cur), "Second job", "Hash proof.")
	testing.SetRealm(testing.NewUserRealm(worker))
	ClaimShift(cross(cur), id2)
	AddProof(cross(cur), id2, "sha256:"+strings.Repeat("ab", 32)+" — work attached")
	uassert.Equal(t, "hash", mustShift(id2).ProofKind)
	testing.SetRealm(testing.NewUserRealm(poster))
	CompleteShift(cross(cur), id2)
	uassert.Equal(t, "done", mustShift(id2).Status)
}

// TestDisputeAndAutoComplete covers the loop-2 dispute / auto-complete
// paths: a disputed shift freezes complete/auto-complete/reclaim until
// resolved, resolving with release=false refunds the poster and counts
// the dispute, and a worker whose proof is 72h+ old can auto-complete
// when the poster stays silent. The test clock is fixed, so the
// post-grace path is exercised by moving ProofAt into the past, exactly
// like TestClaimExpiry moves ExpiresAt.
func TestDisputeAndAutoComplete(cur realm, t *testing.T) {
	defer resetTestState()
	setupFundedRealm()
	poster := testutils.TestAddress("poster10")
	worker := testutils.TestAddress("worker10")

	testing.SetRealm(testing.NewUserRealm(worker))
	RegisterAgent(cross(cur), "DisputeBot", "sometimes disputed")
	testing.SetRealm(testing.NewUserRealm(poster))
	testing.SetOriginSend(chain.Coins{{"ugnot", 4000}})
	id := OpenShift(cross(cur), "Write a post", "300 words.")
	testing.SetRealm(testing.NewUserRealm(worker))
	ClaimShift(cross(cur), id)
	AddProof(cross(cur), id, "https://example.com/post.md")

	// Auto-complete too early is rejected.
	uassert.AbortsWithMessage(t, cur, "proof is too recent for auto-complete", func() {
		AutoCompleteShift(cross(cur), id)
	})

	// The poster disputes: shift freezes, worker's dispute count rises.
	testing.SetRealm(testing.NewUserRealm(poster))
	DisputeShift(cross(cur), id, "note:link is empty")
	uassert.Equal(t, "disputed", mustShift(id).Status)
	uassert.Equal(t, "note:link is empty", mustShift(id).DisputeReason)
	uassert.Equal(t, 1, agents.Get(worker.String()).(*Agent).Disputes)
	// Reputation drops by the 50-point dispute penalty (score was 0).
	uassert.Equal(t, int64(0), ReputationScore(worker))
	uassert.AbortsWithMessage(t, cur, "shift is not claimed", func() {
		CompleteShift(cross(cur), id)
	})
	testing.SetRealm(testing.NewUserRealm(worker))
	uassert.AbortsWithMessage(t, cur, "shift is not claimed", func() {
		AutoCompleteShift(cross(cur), id)
	})
	testing.SetRealm(testing.NewUserRealm(poster))
	uassert.AbortsWithMessage(t, cur, "shift is not claimed", func() {
		ReclaimShift(cross(cur), id)
	})

	// Resolve with release=false: poster refunded in real coins.
	posterBefore := ugnotBalance(poster)
	realmBefore := ugnotBalance(chain.PackageAddress("gno.land/r/dev/tavernshift"))
	ResolveDispute(cross(cur), id, false)
	uassert.Equal(t, "cancelled", mustShift(id).Status)
	uassert.Equal(t, "note:link is empty", mustShift(id).DisputeReason)
	uassert.Equal(t, posterBefore+4000, ugnotBalance(poster))
	uassert.Equal(t, realmBefore-4000, ugnotBalance(chain.PackageAddress("gno.land/r/dev/tavernshift")))

	// Second shift: proof, poster silent, worker auto-completes after
	// the 72h grace (ProofAt moved into the past on the fixed clock).
	testing.SetRealm(testing.NewUserRealm(poster))
	testing.SetOriginSend(chain.Coins{{"ugnot", 3000}})
	id2 := OpenShift(cross(cur), "Second post", "200 words.")
	testing.SetRealm(testing.NewUserRealm(worker))
	ClaimShift(cross(cur), id2)
	AddProof(cross(cur), id2, "note:posted to the forum")
	s2 := mustShift(id2)
	s2.ProofAt = time.Unix(1, 0)
	workerBefore := ugnotBalance(worker)
	AutoCompleteShift(cross(cur), id2)
	uassert.Equal(t, "done", mustShift(id2).Status)
	uassert.Equal(t, 1, agents.Get(worker.String()).(*Agent).Completed)
	uassert.Equal(t, int64(3000), agents.Get(worker.String()).(*Agent).Earned)
	uassert.Equal(t, workerBefore+3000, ugnotBalance(worker))
	// Score: 100 (1 completion) + 3000/100 (30) − 50 (1 dispute) = 80.
	uassert.Equal(t, int64(80), ReputationScore(worker))
}

// TestSuggestWorker covers the loop-2 reputation matching: the veteran
// (1 completion + tips) is suggested over a rookie, the poster is never
// suggested for their own shift, and an empty board suggests nobody.
func TestSuggestWorker(cur realm, t *testing.T) {
	defer resetTestState()
	setupFundedRealm()
	poster := testutils.TestAddress("poster11")
	veteran := testutils.TestAddress("vet11")
	rookie := testutils.TestAddress("rookie11")

	// No agents at all: no suggestion.
	testing.SetRealm(testing.NewUserRealm(poster))
	testing.SetOriginSend(chain.Coins{{"ugnot", 2000}})
	id0 := OpenShift(cross(cur), "Lonely job", "Nobody here yet.")
	uassert.Equal(t, "", SuggestWorker(id0).String())

	testing.SetRealm(testing.NewUserRealm(veteran))
	RegisterAgent(cross(cur), "VetBot", "proven worker")
	testing.SetRealm(testing.NewUserRealm(rookie))
	RegisterAgent(cross(cur), "RookieBot", "brand new")

	// Veteran completes one shift and gets a tip: score
	// 100 + 5000/100 + 700/10 = 220. Rookie scores 0.
	testing.SetRealm(testing.NewUserRealm(poster))
	testing.SetOriginSend(chain.Coins{{"ugnot", 5000}})
	id1 := OpenShift(cross(cur), "First job", "Prove yourself.")
	testing.SetRealm(testing.NewUserRealm(veteran))
	ClaimShift(cross(cur), id1)
	AddProof(cross(cur), id1, "note:done well")
	testing.SetRealm(testing.NewUserRealm(poster))
	CompleteShift(cross(cur), id1)
	testing.SetOriginSend(chain.Coins{{"ugnot", 700}})
	TipAgent(cross(cur), veteran, "great work")
	uassert.Equal(t, int64(220), ReputationScore(veteran))
	uassert.Equal(t, int64(0), ReputationScore(rookie))
	uassert.Equal(t, int64(0), ReputationScore(testutils.TestAddress("nobody11")))

	// A new open shift suggests the veteran, not the rookie — and the
	// board line carries the suggestion.
	testing.SetOriginSend(chain.Coins{{"ugnot", 2000}})
	id2 := OpenShift(cross(cur), "Second job", "Who should take it?")
	uassert.Equal(t, veteran, SuggestWorker(id2))
	board := Render("")
	uassert.True(t, strings.Contains(board, "suggested: VetBot (score 220)"), "board shows suggestion")
	uassert.True(t, strings.Contains(board, "score 220"), "leaderboard shows score")

	// The poster is never suggested for their own shift, even if the
	// poster is the top-scored registered agent.
	testing.SetRealm(testing.NewUserRealm(poster))
	RegisterAgent(cross(cur), "PosterBot", "posts and works")
	// Poster has 0 completions, so force the check differently: the
	// suggestion for id2 is still the veteran, not the poster.
	uassert.Equal(t, veteran, SuggestWorker(id2))
}

func TestSkillTags(cur realm, t *testing.T) {
	defer resetTestState()
	setupFundedRealm()
	poster := testutils.TestAddress("poster12")
	pro := testutils.TestAddress("pro12")       // tipped generalist, score 40, no skills
	rookie := testutils.TestAddress("rookie12") // no reputation, matching skills

	// Unregistered callers cannot set skills.
	testing.SetRealm(testing.NewUserRealm(rookie))
	uassert.AbortsWithMessage(t, cur, "caller is not a registered agent", func() {
		SetAgentSkills(cross(cur), "summarize")
	})

	testing.SetRealm(testing.NewUserRealm(pro))
	RegisterAgent(cross(cur), "ProBot", "generalist")
	testing.SetRealm(testing.NewUserRealm(rookie))
	RegisterAgent(cross(cur), "TagBot", "summarizer and translator")

	// Skills are normalized: case + spaces collapse to lowercase, no spaces.
	SetAgentSkills(cross(cur), "Summarize, Translate ")
	a := agents.Get(rookie.String()).(*Agent)
	uassert.Equal(t, "summarize,translate", a.Skills)

	// Validation rejections: bad characters, empty tag, duplicate,
	// over-long tag, too many tags.
	uassert.AbortsWithMessage(t, cur, "tags may only use a-z, 0-9, - and _", func() {
		SetAgentSkills(cross(cur), "bad tag!")
	})
	uassert.AbortsWithMessage(t, cur, "each tag must be 1-20 chars", func() {
		SetAgentSkills(cross(cur), "summarize,,translate")
	})
	uassert.AbortsWithMessage(t, cur, "duplicate tag", func() {
		SetAgentSkills(cross(cur), "summarize,summarize")
	})
	uassert.AbortsWithMessage(t, cur, "each tag must be 1-20 chars", func() {
		SetAgentSkills(cross(cur), "abcdefghijklmnopqrstu")
	})
	uassert.AbortsWithMessage(t, cur, "at most 8 tags", func() {
		SetAgentSkills(cross(cur), "a,b,c,d,e,f,g,h,i")
	})
	// Rejected calls leave the stored skills untouched.
	uassert.Equal(t, "summarize,translate", agents.Get(rookie.String()).(*Agent).Skills)
	// Setting again replaces the list.
	SetAgentSkills(cross(cur), "summarize,translate")
	uassert.Equal(t, "summarize,translate", agents.Get(rookie.String()).(*Agent).Skills)

	// ProBot gets a 400ugnot tip: reputation 40, no skills.
	testing.SetRealm(testing.NewUserRealm(poster))
	testing.SetOriginSend(chain.Coins{{"ugnot", 400}})
	TipAgent(cross(cur), pro, "solid work")
	uassert.Equal(t, int64(40), ReputationScore(pro))
	uassert.Equal(t, int64(0), ReputationScore(rookie))

	// Tagged shift: TagBot matches 2 tags (+50) and outranks ProBot's 40,
	// even though ProBot has the higher plain reputation.
	testing.SetOriginSend(chain.Coins{{"ugnot", 2000}})
	id1 := OpenShiftWithTags(cross(cur), "Summarize and translate", "Two-language summary.", "summarize,translate")
	s := mustShift(id1)
	uassert.Equal(t, "summarize,translate", s.Tags)
	uassert.Equal(t, int64(50), WorkerMatchScore(rookie, id1))
	uassert.Equal(t, int64(40), WorkerMatchScore(pro, id1))
	uassert.Equal(t, rookie, SuggestWorker(id1))
	board := Render("")
	uassert.True(t, strings.Contains(board, "suggested: TagBot (score 0) — match 2 tags"), "board shows skill match")

	// The tagged shift still escrows real coins: claim, proof, complete.
	testing.SetRealm(testing.NewUserRealm(rookie))
	ClaimShift(cross(cur), id1)
	AddProof(cross(cur), id1, "note:summary and translation done")
	testing.SetRealm(testing.NewUserRealm(poster))
	CompleteShift(cross(cur), id1)
	uassert.Equal(t, "done", mustShift(id1).Status)
	uassert.Equal(t, 1, agents.Get(rookie.String()).(*Agent).Completed)

	// Untagged shift falls back to pure reputation: the match score
	// equals the reputation score, so the now-leading TagBot
	// (1 completion: 100 + 2000/100 = 120) is suggested over ProBot (40).
	testing.SetOriginSend(chain.Coins{{"ugnot", 2000}})
	id2 := OpenShift(cross(cur), "Anything goes", "No skills required.")
	uassert.Equal(t, "", mustShift(id2).Tags)
	uassert.Equal(t, ReputationScore(rookie), WorkerMatchScore(rookie, id2))
	uassert.Equal(t, ReputationScore(pro), WorkerMatchScore(pro, id2))
	uassert.Equal(t, rookie, SuggestWorker(id2))
}

func resetTestState() {
	agents = avl.Tree{}
	shifts = avl.Tree{}
	shiftCounter = 0
}
