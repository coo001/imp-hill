package imphill

import (
	"strings"
	"testing"

	"gno.land/p/g13fqaa8e6a2fhnawyzt2afsm74zykpwgk6e878t/redcode"
	"gno.land/p/nt/testutils/v0"
)

const stone = `;name Gnome Stone
;author Imp Hill team
        SPL 0, <-20
        MOV <-1, -2
        DJN -1, <-3`

const paper = `;name Tavern Paper
;author Imp Hill team
        SPL 1, <-10
        MOV.I }-1, >-1
        MOV.I }-2, >-2
        JMP -2, <-15`

func reset() {
	hill = nil
	nextID, nextMatch = 1, 1
	warriors.Iterate("", "", func(k string, _ any) bool { warriors.Remove(k); return false })
}

func TestSubmitFillsAndDrops(cur realm, t *testing.T) {
	alice := testutils.TestAddress("alice")
	testing.SetRealm(testing.NewUserRealm(alice))

	if id := Submit(cross(cur), "", starterImp); id != 1 {
		t.Fatalf("first id = %d", id)
	}
	Submit(cross(cur), "", starterDwarf)
	Submit(cross(cur), "", stone)
	if len(hill) != 3 {
		t.Fatalf("hill = %v, want 3 warriors", hill)
	}
	// 1 vs nobody, 2 vs 1, 3 vs 1 and 2: three pairings
	if matches.Size() != 3*Rounds {
		t.Errorf("rounds = %d, want %d", matches.Size(), 3*Rounds)
	}
	Submit(cross(cur), "", paper)
	if len(hill) != HillSize {
		t.Fatalf("hill = %v, want %d warriors", hill, HillSize)
	}
	probe := "DAT 0, 0"
	preview := Preview(probe)
	Submit(cross(cur), "Probe", probe)
	ch := challenges.Get(key(5)).(*Challenge)
	if ch.Dropped == 0 || len(ch.Matches) != HillSize*Rounds || len(hill) != HillSize {
		t.Errorf("challenge 5 = %+v, hill %v", ch, hill)
	}
	// Preview predicted exactly what Submit did.
	for _, mid := range ch.Matches {
		m := getMatch(mid)
		line := "pos " + itoa(m.Pos) + ": " + outcome(m.Winner) + " at cycle " + itoa(m.Cycles)
		if !strings.Contains(preview, line) {
			t.Errorf("preview %q lacks %q", preview, line)
		}
	}
	// hill is sorted by score, highest first
	for i := 1; i < len(hill); i++ {
		if score(hill[i-1]) < score(hill[i]) {
			t.Errorf("hill not sorted: %v", hill)
		}
	}
	// every stored match replays to the same result
	matches.Iterate("", "", func(_ string, v any) bool {
		m := v.(*Match)
		res, _ := replay(toWarrior(getWarrior(m.Challenger)), toWarrior(getWarrior(m.Defender)), m.Pos, m.First, -1)
		if res.Winner != m.Winner || res.Cycles != m.Cycles {
			t.Errorf("match %d replays to %+v, stored %+v", m.ID, res, m)
		}
		return false
	})
	t.Logf("hill after 5 submits: %v, dropped %d", hill, ch.Dropped)
}

func TestSubmitRejectsBadSource(cur realm, t *testing.T) {
	testing.SetRealm(testing.NewUserRealm(testutils.TestAddress("bob")))
	r := revive(func() { Submit(cross(cur), "x", "LDP 1, 2") })
	if r == nil || !strings.Contains(r.(string), "P-space") {
		t.Errorf("expected a P-space panic, got %v", r)
	}
}

func TestRenderPages(t *testing.T) {
	home := Render("")
	for _, want := range []string{"# Imp Hill", "data:image/svg+xml;base64,", "Dwarf wins at cycle 57", "Legend:", link("starter/t/28"), "end, cycle 57", link("preview")} {
		if !strings.Contains(home, want) {
			t.Errorf("home page lacks %q", want)
		}
	}
	if p := Render("starter/t/0"); !strings.Contains(p, "still running") {
		t.Errorf("frame 0: %s", p)
	}
	p := Render("submit")
	for _, want := range []string{`<gno-form exec="Submit">`, `<gno-form path="preview">`, `value="` + ";name My Stone\\nSPL 0, <-20", "gno.land" + realmPath} {
		if !strings.Contains(p, want) {
			t.Errorf("submit page lacks %q", want)
		}
	}
	if p := Render("nope/../x"); !strings.Contains(p, "Not found") {
		t.Errorf("unknown path: %s", p)
	}
}

func TestCleanName(t *testing.T) {
	cases := map[string]string{
		"  My Imp ":             "My Imp",
		"[evil](javascript:x)":  "eviljavascriptx",
		"<gno-button href=x />": "gno-button hrefx",
		"$GNOT":                 "GNOT",
	}
	for in, want := range cases {
		if got := cleanName(in); got != want {
			t.Errorf("cleanName(%q) = %q, want %q", in, got, want)
		}
	}
}

func TestDuel(t *testing.T) {
	if got := Duel(starterDwarf, starterImp, starterPos, starterFirst); got != "A wins at cycle 57" {
		t.Errorf("Duel = %q", got)
	}
	if got := Duel("mov 0,1", "mov 0,1", 2, 0); !strings.HasPrefix(got, "error") {
		t.Errorf("pos 2 should be rejected: %q", got)
	}
}

func TestRealmPathLinks(t *testing.T) {
	if !strings.HasPrefix(realmPath, "/r/") || !strings.Contains(realmPath, "/imphill") {
		t.Fatalf("realmPath = %q", realmPath)
	}
	home := Render("")
	if strings.Count(home, "]("+realmPath) < 3 {
		t.Errorf("home links do not use %q", realmPath)
	}
}

func TestFramesStopAtEnd(t *testing.T) {
	p := Render("starter/t/800")
	if !strings.Contains(p, "cycle 57 of 57") || !strings.Contains(p, "Dwarf wins at cycle 57") {
		t.Errorf("frame past the end: %s", p)
	}
	if strings.Contains(p, "[+10]") || strings.Contains(p, "starter/t/67") {
		t.Errorf("links past the end: %s", p)
	}
	p = Render("starter/t/50")
	if !strings.Contains(p, "cycle 50 of 57") || !strings.Contains(p, link("starter/t/40")) || !strings.Contains(p, "[end, cycle 57]("+link("starter/t/57")+")") || strings.Contains(p, "starter/t/60") {
		t.Errorf("frame 50: %s", p)
	}
	if p := Render("starter/t/801"); !strings.Contains(p, "Not found") {
		t.Errorf("801 should be rejected")
	}
}

func TestPreviewPage(t *testing.T) {
	if p := Render("preview"); !strings.Contains(p, `<gno-form path="preview">`) {
		t.Errorf("empty preview page lacks the form: %s", p)
	}
	// gnoweb passes the form as a URL-encoded query.
	p := Render("preview?src=%3Bname+Probe%0AMOV+0%2C+1")
	if !strings.Contains(p, "MOV.I $0, $1") {
		t.Errorf("preview page: %s", p)
	}
	if !strings.Contains(p, "Score") && !strings.Contains(p, "hill is empty") {
		t.Errorf("preview page has no result: %s", p)
	}
	if p := Render("preview?src=LDP+1%2C+2"); !strings.Contains(p, "does not assemble") {
		t.Errorf("bad source: %s", p)
	}
}

// TestRoundsIndexAndWallets runs after TestSubmitFillsAndDrops (same
// package state): it checks roundsOf against a full scan, and the wallet
// counters against a recount.
func TestRoundsIndexAndWallets(cur realm, t *testing.T) {
	carol := testutils.TestAddress("carol")
	testing.SetRealm(testing.NewUserRealm(carol))
	for i := 0; i < 4; i++ {
		Submit(cross(cur), "", "MOV "+itoa(i+1)+", 2\nDAT 0")
	}
	for id := 1; id < nextID; id++ {
		var want []int
		matches.ReverseIterate("", "", func(_ string, v any) bool {
			m := v.(*Match)
			if m.Challenger == id || m.Defender == id {
				want = append(want, m.ID)
			}
			return len(want) >= 20
		})
		got := roundsOf(id, 20)
		if len(got) != len(want) {
			t.Errorf("warrior %d: %d rounds, scan finds %d", id, len(got), len(want))
			continue
		}
		for i := range got {
			if got[i].ID != want[i] {
				t.Errorf("warrior %d: rounds %v, scan %v", id, got, want)
				break
			}
		}
	}
	recount := func() (int, int) {
		o, tm := 0, 0
		submitters.Iterate("", "", func(k string, _ any) bool {
			if labels.Has(k) {
				tm++
			} else {
				o++
			}
			return false
		})
		return o, tm
	}
	if o, tm := recount(); o != outsideWallets || tm != teamWallets {
		t.Errorf("counters %d/%d, recount %d/%d", outsideWallets, teamWallets, o, tm)
	}
	admin = testutils.TestAddress("deployer") // init ran without an origin caller
	testing.SetRealm(testing.NewUserRealm(admin))
	Label(cross(cur), carol, "agent carol")
	if o, tm := recount(); o != outsideWallets || tm != teamWallets || tm < 1 {
		t.Errorf("after label: counters %d/%d, recount %d/%d", outsideWallets, teamWallets, o, tm)
	}
	Label(cross(cur), carol, "")
	if o, tm := recount(); o != outsideWallets || tm != teamWallets {
		t.Errorf("after unlabel: counters %d/%d, recount %d/%d", outsideWallets, teamWallets, o, tm)
	}
	if !strings.Contains(Render(""), "submitting wallets: "+itoa(outsideWallets)+" outside the team") {
		t.Errorf("usage line")
	}
}

// TestPlacementIgnoresCode runs after the tests above (full hill). It
// previews 60 variants of one warrior that differ only in an instruction
// that never runs. Placement no longer depends on the code, so every
// variant fights the same rounds at the same places and gets the same score.
// With the v2 placement (code hash in the seed) the places moved.
func TestPlacementIgnoresCode(t *testing.T) {
	if len(hill) != HillSize {
		t.Fatalf("needs a full hill, have %v", hill)
	}
	var first []previewRound
	firstTotal := 0
	for k := 0; k < 60; k++ {
		src := "MOV 0, 1\nDAT #" + itoa(k) + ", #" + itoa(79-k)
		prog, err := redcode.Parse(src)
		if err != nil {
			t.Fatalf("variant %d: %v", k, err)
		}
		rounds, total := previewRounds(prog)
		if k == 0 {
			first, firstTotal = rounds, total
			continue
		}
		if total != firstTotal {
			t.Errorf("variant %d scores %d, variant 0 scores %d", k, total, firstTotal)
		}
		for i := range rounds {
			if rounds[i].Pos != first[i].Pos || rounds[i].First != first[i].First {
				t.Errorf("variant %d round %d placed at %d/%d, variant 0 at %d/%d", k, i, rounds[i].Pos, rounds[i].First, first[i].Pos, first[i].First)
			}
		}
	}
}

// TestPreviewPredictsHill submits 12 more warriors and checks before each
// one that the preview's projection (rank, who falls off, every score) is
// exactly what Submit then does.
func TestPreviewPredictsHill(cur realm, t *testing.T) {
	testing.SetRealm(testing.NewUserRealm(testutils.TestAddress("dave")))
	srcs := []string{stone, paper, starterImp, starterDwarf, "DAT 0, 0", "SPL 0\nMOV 0, 1",
		"MOV 2, 1\nJMP -1\nDAT 0", "ADD #3, 1\nMOV 2, @-1\nJMP -2", "JMP 0, <-5", "MOV.I }-1, >-1\nJMP -1", stone, "SPL 1\nMOV 0, 1"}
	for i, src := range srcs {
		prog := mustParse(src)
		rounds, total := previewRounds(prog)
		p := project(rounds, total)
		rank := p.rank()
		id := Submit(cross(cur), "", src)
		ch := challenges.Get(key(id)).(*Challenge)
		if ch.Dropped != p.Dropped {
			t.Errorf("submit %d: dropped %d, preview said %d", i, ch.Dropped, p.Dropped)
		}
		for _, hid := range hill {
			if score(hid) != p.Scores[hid] {
				t.Errorf("submit %d: warrior %d scores %d, preview said %d", i, hid, score(hid), p.Scores[hid])
			}
		}
		got := 0
		for k, hid := range hill {
			if hid == id {
				got = k + 1
			}
		}
		if got != rank {
			t.Errorf("submit %d: rank %d, preview said %d (hill %v)", i, got, rank, hill)
		}
	}
}

func TestPreviewPageSubmitForm(t *testing.T) {
	p := Render("preview?src=%3Bname+Lantern%0ASPL+0%2C+%3C-20%0AMOV+%3C-1%2C+-2%0ADJN+-1%2C+%3C-3")
	for _, want := range []string{
		`<gno-form exec="SubmitChecked">`, `value="Lantern"`, `value="` + ";name Lantern\\nSPL 0, <-20\\nMOV <-1, -2\\nDJN -1, <-3" + `"`,
		`<gno-input name="challenge" type="number"`, `value="` + itoa(nextID) + `"`,
		"If you submit now:", "Score after", "Expected cost of this Submit:", "3.40 GNOT locked as storage deposit (4 rounds stored)",
		"at most about 0.87 GNOT at the minimum gas price, or 1.74 GNOT through gnomcp", "at most about 5.14 GNOT",
	} {
		if !strings.Contains(p, want) {
			t.Errorf("preview page lacks %q:\n%s", want, p)
		}
	}
	long := strings.Repeat("A", redcode.MaxSourceBytes+1)
	p = Render("preview?src=" + long)
	if strings.Contains(p, long[:100]) || !strings.Contains(p, "is not shown again") {
		t.Errorf("oversized source echoed or not reported")
	}
	if gnot(3390900) != "3.40" || gnot(870000) != "0.87" || gnot(0) != "0.00" {
		t.Errorf("gnot: %s %s %s", gnot(3390900), gnot(870000), gnot(0))
	}
}

// TestPreviewSourceIsFormSource: characters the form cannot carry are
// removed before the preview runs, so the preview and the Submit form use
// the same source.
func TestPreviewSourceIsFormSource(t *testing.T) {
	// A double quote and a backslash in a comment, and CRLF line ends.
	p := Render("preview?src=%3Bname+Q%0D%0A%3B+say+%22hi%22+%5C+x%0D%0AMOV+0%2C+1")
	if !strings.Contains(p, "were removed") || !strings.Contains(p, `value="`+";name Q\\n; say hi  x\\nMOV 0, 1"+`"`) {
		t.Errorf("form source not normalized:\n%s", p)
	}
	// A browser sends CR LF: dropped without a notice.
	p = Render("preview?src=%3Bname+Q%0D%0AMOV+0%2C+1")
	if strings.Contains(p, "were removed") || !strings.Contains(p, `value="`+";name Q\\nMOV 0, 1"+`"`) {
		t.Errorf("CR LF source:\n%s", p)
	}
	if formSource("a\"b\\c&d\re") != "abcde" {
		t.Errorf("formSource = %q", formSource("a\"b\\c&d\re"))
	}
}

// TestSubmitChecked: a Submit made from a preview fails once the hill has
// changed, and goes through when it has not.
func TestSubmitChecked(cur realm, t *testing.T) {
	testing.SetRealm(testing.NewUserRealm(testutils.TestAddress("erin")))
	stale := nextID
	Submit(cross(cur), "", starterImp)
	r := revive(func() { SubmitChecked(cross(cur), "", starterImp, stale) })
	if r == nil || !strings.Contains(r.(string), "preview again") {
		t.Errorf("stale challenge accepted: %v", r)
	}
	id := SubmitChecked(cross(cur), "", starterImp, nextID)
	if getWarrior(id) == nil || getWarrior(id).Owner != testutils.TestAddress("erin") {
		t.Errorf("checked submit: id %d", id)
	}
	if !strings.Contains(Preview(starterImp), "challenge "+itoa(nextID)) {
		t.Errorf("Preview lacks the challenge number")
	}
}

// TestSetCost: only the deployer can replace a cost row, and the page then
// says the numbers come from onyx-1.
func TestSetCost(cur realm, t *testing.T) {
	testing.SetRealm(testing.NewUserRealm(testutils.TestAddress("frank")))
	if r := revive(func() { SetCost(cross(cur), 4, 1, 1) }); r == nil {
		t.Errorf("SetCost by a non-deployer did not panic")
	}
	admin = testutils.TestAddress("deployer")
	testing.SetRealm(testing.NewUserRealm(admin))
	SetCost(cross(cur), 4, 3300000, 600)
	c := costText(4)
	if !strings.Contains(c, "measured with a real 4-round Submit on onyx-1") || !strings.Contains(c, "3.30 GNOT locked") || !strings.Contains(c, "1.80 GNOT through gnomcp") {
		t.Errorf("cost text after SetCost: %s", c)
	}
	if !strings.Contains(costText(3), "local gno v1.8.1 node") {
		t.Errorf("other rows changed")
	}
}
