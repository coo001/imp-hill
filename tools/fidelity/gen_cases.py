"""Build the Gno-vs-Python differential test.

Writes <out>/cases.tsv (fileA fileB posB first), runs pymars on it, and
emits <out>/fidelity_test.gno with the warrior sources and the expected
(winner, cycles, checksum) per case. The output folder is local-only: the
benchmark warriors carry no license notice and are not published.

usage: python3 -I gen_cases.py <warrior-dir> <out-dir> <n-cases>
"""
import os
import random
import subprocess
import sys

here = os.path.dirname(os.path.abspath(__file__))
wdir, out, n = sys.argv[1], sys.argv[2], int(sys.argv[3])
files = sorted(f for f in os.listdir(wdir) if f.upper().endswith(".RED"))
rng = random.Random(20261209)
cases = []
# every warrior appears as A at least once, plus random pairs
for i, f in enumerate(files):
    cases.append((f, files[(i * 7 + 3) % len(files)], 5 + (i * 13) % 71, i % 2))
while len(cases) < n:
    cases.append((rng.choice(files), rng.choice(files), rng.randint(5, 75), rng.randint(0, 1)))
os.makedirs(out, exist_ok=True)
for f in files:
    with open(os.path.join(wdir, f), encoding="latin-1") as src, open(os.path.join(out, f), "w") as dst:
        dst.write(src.read())
tsv = os.path.join(out, "cases.tsv")
with open(tsv, "w") as fh:
    for c in cases:
        fh.write("%s\t%s\t%d\t%d\n" % c)
res = subprocess.run([sys.executable, "-I", os.path.join(here, "pymars.py"), "cases", tsv],
                     check=True, capture_output=True, text=True).stdout.strip().splitlines()
with open(os.path.join(out, "expected.tsv"), "w") as fh:
    fh.write("\n".join(res) + "\n")

g = ['package redcodefid', '', 'import (', '\t"testing"', '', '\t"gno.land/p/dev/redcode"', ')', '']
g.append('var sources = map[string]string{')
for f in files:
    text = open(os.path.join(wdir, f), encoding="latin-1").read()
    g.append('\t"%s": `%s`,' % (f, text))
g.append('}')
g.append('')
g.append('type fcase struct {')
g.append('\ta, b                    string')
g.append('\tpos, first, win, cycles int')
g.append('\tsum                     int')
g.append('}')
g.append('')
g.append('var cases = []fcase{')
for line in res:
    fa, fb, pos, first, win, cyc, s = line.split("\t")
    g.append('\t{"%s", "%s", %s, %s, %s, %s, %s},' % (fa, fb, pos, first, win, cyc, s))
g.append('}')
g.append('''
func checksum(c *redcode.Core) int {
	s := 0
	for i := 0; i < redcode.CoreSize; i++ {
		x := c.Mem[i]
		s = (s + (i+1)*(((x.Op*7+x.Mod)*64+x.AM*8+x.BM)*1000+x.A*81+x.B)) % 1000000007
	}
	return s
}

func TestDifferential(t *testing.T) {
	ws := map[string]*redcode.Warrior{}
	for name, src := range sources {
		w, err := redcode.Parse(src)
		if err != nil {
			t.Fatalf("%s: %v", name, err)
		}
		ws[name] = w
	}
	bad := 0
	for i, c := range cases {
		r, core := redcode.Battle(ws[c.a], ws[c.b], c.pos, c.first, 0)
		got := checksum(core)
		if r.Winner != c.win || r.Cycles != c.cycles || got != c.sum {
			bad++
			t.Errorf("case %d %s vs %s pos %d first %d: gno (%d,%d,%d) python (%d,%d,%d)",
				i, c.a, c.b, c.pos, c.first, r.Winner, r.Cycles, got, c.win, c.cycles, c.sum)
		}
	}
	t.Logf("cases %d, mismatches %d", len(cases), bad)
}
''')
with open(os.path.join(out, "fidelity_test.gno"), "w") as fh:
    fh.write("\n".join(g))
with open(os.path.join(out, "gnomod.toml"), "w") as fh:
    fh.write('module = "gno.land/p/dev/redcodefid"\ngno = "0.9"\n')
with open(os.path.join(out, "doc.gno"), "w") as fh:
    fh.write("// Package redcodefid holds the local differential test only.\npackage redcodefid\n")
print(len(cases), "cases")
