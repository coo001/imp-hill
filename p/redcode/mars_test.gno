package redcode

import (
	"strings"
	"testing"
)

// Expected values below were worked out by hand from the ICWS'94 draft
// (pMARS doc/redcode.ref) and the evaluation order of pMARS src/sim.c.

func I(op, mod, am, a, bm, b int) Insn {
	return Insn{Op: op, Mod: mod, AM: am, A: fold(a), BM: bm, B: fold(b)}
}

// single builds a core with the given cells from address 0 and one process
// of warrior 0 at address 0.
func single(cells ...Insn) *Core {
	c := &Core{}
	for i := 0; i < CoreSize; i++ {
		c.Owner[i] = Unwritten
		c.Mem[i] = emptyCell()
	}
	for i, in := range cells {
		c.Mem[i] = in
	}
	c.q[0].push(0)
	return c
}

func eqInsn(t *testing.T, what string, got, want Insn) {
	t.Helper()
	if got != want {
		t.Errorf("%s: got %s (%d,%d), want %s (%d,%d)", what, got.String(), got.A, got.B, want.String(), want.A, want.B)
	}
}

func eqQueue(t *testing.T, c *Core, want ...int) {
	t.Helper()
	got := c.Processes(0)
	if len(got) != len(want) {
		t.Errorf("queue: got %v, want %v", got, want)
		return
	}
	for i := range got {
		if got[i] != want[i] {
			t.Errorf("queue: got %v, want %v", got, want)
			return
		}
	}
}

func TestStepTable(t *testing.T) {
	dat := func(a, b int) Insn { return I(DAT, ModF, Imm, a, Imm, b) }
	cases := []struct {
		name  string
		cells []Insn
		check map[int]Insn // address -> expected cell after one step
		queue []int        // expected queue of warrior 0
		alive bool
	}{
		{"imp MOV.I $0,$1", []Insn{I(MOV, ModI, Dir, 0, Dir, 1)},
			map[int]Insn{1: I(MOV, ModI, Dir, 0, Dir, 1)}, []int{1}, true},
		{"MOV.AB #5,$1", []Insn{I(MOV, ModAB, Imm, 5, Dir, 1), dat(0, 0)},
			map[int]Insn{1: dat(0, 5)}, []int{1}, true},
		{"MOV.X $1,$2 swaps fields", []Insn{I(MOV, ModX, Dir, 1, Dir, 2), dat(3, 4), dat(0, 0)},
			map[int]Insn{2: dat(4, 3)}, []int{1}, true},
		{"MOV.I $0,<2 predecrement then copy", []Insn{I(MOV, ModI, Dir, 0, BPre, 2), dat(0, 0), dat(0, 0)},
			map[int]Insn{1: I(MOV, ModI, Dir, 0, BPre, 2), 2: dat(0, -1)}, []int{1}, true},
		{"MOV.AB #7,}1 post-increments the A field", []Insn{I(MOV, ModAB, Imm, 7, APost, 1), I(DAT, ModF, Dir, 3, Dir, 0)},
			map[int]Insn{1: I(DAT, ModF, Dir, 4, Dir, 0), 4: I(DAT, ModF, Dir, 0, Dir, 7)}, []int{1}, true},
		{"MOV.I *1,$2 A-indirect", []Insn{I(MOV, ModI, AInd, 1, Dir, 2), I(DAT, ModF, Imm, 2, Imm, 9), dat(0, 0), I(NOP, ModF, Dir, 6, Dir, 7)},
			map[int]Insn{2: I(NOP, ModF, Dir, 6, Dir, 7)}, []int{1}, true},
		{"ADD.BA }0,#5 immediate B reads after A side effect", []Insn{I(ADD, ModBA, APost, 0, Imm, 5)},
			map[int]Insn{0: I(ADD, ModBA, APost, 6, Imm, 5)}, []int{1}, true},
		{"ADD.F $1,$2", []Insn{I(ADD, ModF, Dir, 1, Dir, 2), dat(3, 4), dat(78, 10)},
			map[int]Insn{2: dat(1, 14)}, []int{1}, true},
		{"SUB.X $1,$2", []Insn{I(SUB, ModX, Dir, 1, Dir, 2), dat(3, 4), dat(10, 20)},
			map[int]Insn{2: dat(6, 17)}, []int{1}, true},
		{"MUL.AB #9,$1", []Insn{I(MUL, ModAB, Imm, 9, Dir, 1), dat(0, 10)},
			map[int]Insn{1: dat(0, 10)}, []int{1}, true}, // 90 mod 80 = 10
		{"MUL.F $1,$2", []Insn{I(MUL, ModF, Dir, 1, Dir, 2), dat(3, 9), dat(7, 5)},
			map[int]Insn{2: dat(21, 45)}, []int{1}, true},
		{"MOD.X $1,$2", []Insn{I(MOD, ModX, Dir, 1, Dir, 2), dat(3, 4), dat(10, 11)},
			map[int]Insn{2: dat(2, 2)}, []int{1}, true},
		{"DIV.AB #0,$1 kills the process", []Insn{I(DIV, ModAB, Imm, 0, Dir, 1), dat(0, 9)},
			map[int]Insn{1: dat(0, 9)}, []int{}, false},
		{"DIV.F writes the B field, then dies on the A divisor", []Insn{I(DIV, ModF, Dir, 1, Dir, 2), dat(0, 2), dat(9, 9)},
			map[int]Insn{2: dat(9, 4)}, []int{}, false},
		{"JMP $3", []Insn{I(JMP, ModB, Dir, 3, Dir, 0)}, nil, []int{3}, true},
		{"JMZ.F jumps when both fields are zero", []Insn{I(JMZ, ModF, Dir, 3, Dir, 1), dat(0, 0)}, nil, []int{3}, true},
		{"JMZ.F falls through on a non-zero field", []Insn{I(JMZ, ModF, Dir, 3, Dir, 1), dat(0, 1)}, nil, []int{1}, true},
		{"JMN.A tests the A field only", []Insn{I(JMN, ModA, Dir, 3, Dir, 1), dat(0, 5)}, nil, []int{1}, true},
		{"JMN.F jumps on either field", []Insn{I(JMN, ModF, Dir, 3, Dir, 1), dat(0, 5)}, nil, []int{3}, true},
		{"DJN.B stops at zero", []Insn{I(DJN, ModB, Dir, 0, Dir, 1), dat(0, 1)},
			map[int]Insn{1: dat(0, 0)}, []int{1}, true},
		{"DJN.F jumps unless both reach zero", []Insn{I(DJN, ModF, Dir, 3, Dir, 1), dat(1, 2)},
			map[int]Insn{1: dat(0, 1)}, []int{3}, true},
		{"DJN.B on 0 wraps to 79 and jumps", []Insn{I(DJN, ModB, Dir, 3, Dir, 1), dat(0, 0)},
			map[int]Insn{1: dat(0, 79)}, []int{3}, true},
		{"SEQ.I equal cells skip", []Insn{I(SEQ, ModI, Dir, 1, Dir, 2), dat(1, 2), dat(1, 2)}, nil, []int{2}, true},
		{"SEQ.I differs by modifier", []Insn{I(SEQ, ModI, Dir, 1, Dir, 2), dat(1, 2), I(DAT, ModA, Imm, 1, Imm, 2)}, nil, []int{1}, true},
		{"SNE.AB #2 vs B field 2", []Insn{I(SNE, ModAB, Imm, 2, Dir, 1), dat(0, 2)}, nil, []int{1}, true},
		{"SLT.AB #3,$1 with B=5 skips", []Insn{I(SLT, ModAB, Imm, 3, Dir, 1), dat(0, 5)}, nil, []int{2}, true},
		{"SLT.AB #5,$1 with B=5 does not skip", []Insn{I(SLT, ModAB, Imm, 5, Dir, 1), dat(0, 5)}, nil, []int{1}, true},
		{"SPL $2 queues next then target", []Insn{I(SPL, ModB, Dir, 2, Dir, 0)}, nil, []int{1, 2}, true},
		{"NOP", []Insn{I(NOP, ModF, Dir, 0, Dir, 0)}, nil, []int{1}, true},
		{"DAT kills the only process", []Insn{dat(0, 0)}, nil, []int{}, false},
		{"JMP <1 jumps through the decremented pointer", []Insn{I(JMP, ModB, BPre, 1, Dir, 0), dat(0, 5)},
			map[int]Insn{1: dat(0, 4)}, []int{5}, true},
		{"MOV.I {1,$2 A-predecrement", []Insn{I(MOV, ModI, APre, 1, Dir, 2), dat(3, 0), dat(0, 0), I(NOP, ModF, Dir, 1, Dir, 1)},
			map[int]Insn{1: dat(2, 0), 2: I(NOP, ModF, Dir, 1, Dir, 1)}, []int{1}, true},
	}
	for _, tc := range cases {
		c := single(tc.cells...)
		alive := c.Step(0)
		if alive != tc.alive {
			t.Errorf("%s: alive=%v, want %v", tc.name, alive, tc.alive)
		}
		for addr, want := range tc.check {
			eqInsn(t, tc.name+" @"+itoa(addr), c.Mem[addr], want)
		}
		got := c.Processes(0)
		ok := len(got) == len(tc.queue)
		for i := 0; ok && i < len(got); i++ {
			ok = got[i] == tc.queue[i]
		}
		if !ok {
			t.Errorf("%s: queue %v, want %v", tc.name, got, tc.queue)
		}
	}
}

func TestProcessLimit(t *testing.T) {
	c := single(I(SPL, ModB, Dir, 0, Dir, 0), I(JMP, ModB, Dir, -1, Dir, 0))
	for i := 0; i < 500; i++ {
		c.Step(0)
	}
	if n := len(c.Processes(0)); n != MaxProcesses {
		t.Errorf("processes = %d, want %d", n, MaxProcesses)
	}
}

const impSrc = `;name Imp
;author A. K. Dewdney
        MOV 0, 1
`

const dwarfSrc = `;name Dwarf
;author A. K. Dewdney
bomb    DAT #0, #0
start   ADD #4, bomb
        MOV bomb, @bomb
        JMP start
        END start
`

func TestParseClassics(t *testing.T) {
	imp, err := Parse(impSrc)
	if err != nil {
		t.Fatal(err)
	}
	if imp.Name != "Imp" || imp.Author != "A. K. Dewdney" || len(imp.Code) != 1 {
		t.Fatalf("imp = %+v", imp)
	}
	eqInsn(t, "imp", imp.Code[0], I(MOV, ModI, Dir, 0, Dir, 1))

	d, err := Parse(dwarfSrc)
	if err != nil {
		t.Fatal(err)
	}
	if d.Start != 1 || len(d.Code) != 4 {
		t.Fatalf("dwarf start=%d len=%d", d.Start, len(d.Code))
	}
	eqInsn(t, "dwarf 0", d.Code[0], I(DAT, ModF, Imm, 0, Imm, 0))
	eqInsn(t, "dwarf 1", d.Code[1], I(ADD, ModAB, Imm, 4, Dir, -1))
	eqInsn(t, "dwarf 2", d.Code[2], I(MOV, ModI, Dir, -2, BInd, -2))
	eqInsn(t, "dwarf 3", d.Code[3], I(JMP, ModB, Dir, -2, Dir, 0))
}

func TestParseDefaultsAndErrors(t *testing.T) {
	ok := []struct {
		src  string
		want Insn
	}{
		{"DAT 5", I(DAT, ModF, Imm, 0, Dir, 5)},
		{"dat #1", I(DAT, ModF, Imm, 0, Imm, 1)},
		{"mov #1, 2", I(MOV, ModAB, Imm, 1, Dir, 2)},
		{"mov 1, #2", I(MOV, ModB, Dir, 1, Imm, 2)},
		{"cmp 1, 2", I(SEQ, ModI, Dir, 1, Dir, 2)},
		{"add 1, 2", I(ADD, ModF, Dir, 1, Dir, 2)},
		{"slt 1, #2", I(SLT, ModB, Dir, 1, Imm, 2)},
		{"slt #1, 2", I(SLT, ModAB, Imm, 1, Dir, 2)},
		{"jmz 1, 2", I(JMZ, ModB, Dir, 1, Dir, 2)},
		{"spl.a #-36, <23", I(SPL, ModA, Imm, -36, BPre, 23)},
		{"jmp 3", I(JMP, ModB, Dir, 3, Dir, 0)},
		{"nop", Insn{}}, // marker: must fail, checked below
		{"step equ 3*2+CORESIZE\nx mov.i }step, >-1", I(MOV, ModI, APost, 6, BPost, -1)},
		{"a: djn.x a, {(2-5)%7", I(DJN, ModX, Dir, 0, APre, -3)},
	}
	for _, tc := range ok {
		w, err := Parse(tc.src)
		if tc.src == "nop" {
			if err == nil {
				t.Errorf("nop without operand should fail")
			}
			continue
		}
		if err != nil {
			t.Errorf("%q: %v", tc.src, err)
			continue
		}
		eqInsn(t, tc.src, w.Code[0], tc.want)
	}
	bad := []string{
		"",
		"ldp 1, 2",
		"stp 1, 2",
		"mov 1",
		"for 3\nrof",
		"mov 0,1\nmov 0,1\nmov 0,1\nmov 0,1\nmov 0,1\nmov 0,1",
		"jmp nowhere",
		"mov.q 0, 1",
		"x dat 0\nx dat 0",
		"jmp 0\nend 7",
	}
	for _, src := range bad {
		if _, err := Parse(src); err == nil {
			t.Errorf("%q: expected an error", src)
		}
	}
}

func TestBattles(t *testing.T) {
	imp, _ := Parse(impSrc)
	dwarf, _ := Parse(dwarfSrc)
	dead, _ := Parse("dat 0, 0")

	r, _ := Battle(imp, dead, 40, 0, 0)
	if r.Winner != 0 || r.Cycles != 1 {
		t.Errorf("imp vs dat: %+v", r)
	}
	r, _ = Battle(dead, imp, 40, 0, 0)
	if r.Winner != 1 || r.Cycles != 1 {
		t.Errorf("dat vs imp: %+v", r)
	}
	r, _ = Battle(imp, imp, 40, 0, 0)
	if r.Winner != -1 || r.Cycles != MaxCycles {
		t.Errorf("imp vs imp: %+v", r)
	}
	// Battles are deterministic: the same inputs give the same result.
	r1, _ := Battle(dwarf, imp, 23, 1, 0)
	r2, _ := Battle(dwarf, imp, 23, 1, 0)
	if r1 != r2 {
		t.Errorf("non-deterministic: %+v vs %+v", r1, r2)
	}
	// stopAt returns a mid-round core.
	_, c := Battle(dwarf, imp, 23, 0, 10)
	if !c.Alive(0) || !c.Alive(1) {
		t.Errorf("both should be alive at cycle 10")
	}
}

// TestParseStart checks the ORG/END rules of pMARS asm.c 1507-1540.
func TestParseStart(t *testing.T) {
	cases := []struct {
		src  string
		want int
	}{
		{"mov 0, 1\ndat 0\nend", 0},
		{"mov 0, 1\ns dat 0\nend s", 1},
		{"org s\nmov 0, 1\ns dat 0\nend", 1},
		{"org s\nmov 0, 1\ns dat 0\nend s", 1},
		{"org 1\nmov 0, 1\ndat 0\nmov 0, 1\nend 2", 1}, // END ignored after a non-zero ORG
		{"org 0\nmov 0, 1\ndat 0\nend 1", 1},          // ORG 0 leaves END in charge
		{"mov 0, 1\ndat 0\nend 0", 0},                 // END 0 is ignored
		{"org 1\nmov 0, 1\ndat 0\nend 0", 1},
	}
	for _, tc := range cases {
		w, err := Parse(tc.src)
		if err != nil {
			t.Errorf("%q: %v", tc.src, err)
			continue
		}
		if w.Start != tc.want {
			t.Errorf("%q: start %d, want %d", tc.src, w.Start, tc.want)
		}
	}
	if _, err := Parse("org 3\nmov 0, 1\nend"); err == nil {
		t.Errorf("a start outside the warrior should be rejected")
	}
}

// Sources for the expression budget tests, built once at package init so
// the tests measure Parse only.
var (
	// 7 EQU levels, each using the previous name 4 times: 4^7 = 16,384
	// evaluations without the cache, 7*4 with it.
	equFanOut = "e0 equ 1\ne1 equ e0+e0+e0+e0\ne2 equ e1+e1+e1+e1\ne3 equ e2+e2+e2+e2\ne4 equ e3+e3+e3+e3\ne5 equ e4+e4+e4+e4\ne6 equ e5+e5+e5+e5\ne7 equ e6+e6+e6+e6\nmov e7, 1"
	// one operand of 300 terms: over MaxExprSteps (256).
	tooLong = "mov 1" + strings.Repeat("+1", 299) + ", 1"
	// five A operands of 50 terms and five B operands of 1: 255 steps, just
	// under MaxExprSteps.
	worstExpr = strings.Repeat("dat 1"+strings.Repeat("+1", 49)+", 0\n", 5)
)

func TestExprBudget(t *testing.T) {
	w, err := Parse(equFanOut)
	if err != nil || w.Code[0].A != fold(16384) {
		t.Errorf("7-level EQU: %v %+v", err, w)
	}
	_, err = Parse(tooLong)
	if err == nil || err.Error() != "expressions too complex (more than "+itoa(MaxExprSteps)+" evaluation steps)" {
		t.Errorf("long expression: err = %v", err)
	}
}

// TestExprBudgetWorst parses the most expensive source we found that still
// assembles (gas in README "Gas").
func TestExprBudgetWorst(t *testing.T) {
	if len(worstExpr) > MaxSourceBytes {
		t.Fatalf("source %d bytes", len(worstExpr))
	}
	if _, err := Parse(worstExpr); err != nil {
		t.Errorf("worst assembling source: %v", err)
	}
}

// Write-saturating warriors used to measure the most expensive battle.
// Every instruction has an incrementing or decrementing operand on both
// sides, so each executed instruction writes up to three cells (A side
// effect, B side effect, target). With two warriors that is at most
// 6 writes per cycle, 4,800 per 800-cycle battle.
const (
	Saturator = "SPL 0, }0\nMOV.I }0, }0\nMOV.I }0, }0\nMOV.I {0, {0\nJMP -3, <0"
	Saturator2 = "SPL 0, }0\nMOV.I }0, }0\nMOV.I {0, {0\nJMP -2, <0"
)

// TestWorstBattle runs the costliest battle we found (gas measured with
// gno test -v: see README "Gas"). It must be a full-length tie that
// comes within 1% of the 4,800-write ceiling.
func TestWorstBattle(t *testing.T) {
	a, err := Parse(Saturator)
	if err != nil {
		t.Fatal(err)
	}
	r, c := Battle(a, a, 40, 0, 0)
	if r.Winner != -1 || r.Cycles != MaxCycles || c.Writes < 4750 || c.Writes > 2*3*MaxCycles {
		t.Errorf("saturator vs saturator: %+v, writes %d", r, c.Writes)
	}
	t.Logf("writes %d of at most %d", c.Writes, 2*3*MaxCycles)
}

func TestWorstBattle2(t *testing.T) {
	a, _ := Parse(Saturator)
	b, _ := Parse(Saturator2)
	r, c := Battle(a, b, 70, 1, 0)
	if r.Winner != -1 || c.Writes < 4750 {
		t.Errorf("saturator vs saturator2: %+v, writes %d", r, c.Writes)
	}
}

func TestParseOnly(t *testing.T) {
	Parse(Saturator)
	Parse(Saturator2)
}
