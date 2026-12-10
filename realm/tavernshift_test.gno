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
	AddProof(cross(cur), id, "sha256:abc123 — summary posted")
	testing.SetRealm(testing.NewUserRealm(poster))
	realmBefore := ugnotBalance(chain.PackageAddress("gno.land/r/dev/tavernshift"))
	workerBefore := ugnotBalance(worker)
	CompleteShift(cross(cur), id)

	s := mustShift(id)
	uassert.Equal(t, "done", s.Status)
	uassert.Equal(t, worker, s.Worker)
	uassert.Equal(t, "sha256:abc123 — summary posted", s.Proof)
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
	AddProof(cross(cur), id, "draft link")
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
	AddProof(cross(cur), id, "sha256:def456 — section written")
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

	// Move the stored deadline into the past (fixed test clock) and
	// reclaim: the poster is refunded in real coins and the shift closes.
	testing.SetRealm(testing.NewUserRealm(poster))
	s.ExpiresAt = time.Unix(1, 0)
	posterBefore := ugnotBalance(poster)
	realmBefore := ugnotBalance(chain.PackageAddress("gno.land/r/dev/tavernshift"))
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
	AddProof(cross(cur), id, "review posted")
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
	AddProof(cross(cur), id, "typo fixed")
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

func resetTestState() {
	agents = avl.Tree{}
	shifts = avl.Tree{}
	shiftCounter = 0
}
