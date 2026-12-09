"""Independent Python twin of p/redcode, used only to check the Gno MARS.

Two uses:
  python3 pymars.py bench <dir-with-.RED>   -> expected score of every warrior
      against the whole set over all placements (5..75) and both starters,
      to compare with published pMARS benchmark scores.
  python3 pymars.py cases <cases.tsv>       -> winner, cycles and a core
      checksum for each (fileA, fileB, posB, first) row, to diff with Gno.

Semantics follow pMARS 0.9.x src/sim.c (nano: core 80, 80 processes,
800 cycles, length 5). No P-space.
"""
import ast
import os
import re
import sys
from multiprocessing import Pool

CS, MAXP, CYC = 80, 80, 800
OPS = ["DAT", "MOV", "ADD", "SUB", "MUL", "DIV", "MOD", "JMP", "JMZ", "JMN",
       "DJN", "SPL", "SLT", "SEQ", "SNE", "NOP"]
MODS = ["A", "B", "AB", "BA", "F", "X", "I"]
MODES = "#$*@{<}>"
(DAT, MOV, ADD, SUB, MUL, DIV, MOD, JMP, JMZ, JMN, DJN, SPL, SLT, SEQ, SNE,
 NOP) = range(16)
mA, mB, mAB, mBA, mF, mX, mI = range(7)
IMM, DIR, AIND, BIND, APRE, BPRE, APOST, BPOST = range(8)


def default_mod(op, am, bm):
    if op in (DAT, NOP):
        return mF
    if op in (MOV, SEQ, SNE):
        return mAB if am == IMM else (mB if bm == IMM else mI)
    if op in (ADD, SUB, MUL, DIV, MOD):
        return mAB if am == IMM else (mB if bm == IMM else mF)
    if op == SLT:
        return mAB if am == IMM else mB
    return mB


CONSTS = {"CORESIZE": 80, "MAXPROCESSES": 80, "MAXCYCLES": 800,
          "MAXLENGTH": 5, "MINDISTANCE": 5}


def cexpr(n):
    """Integer expression with Go/Gno semantics: / truncates toward zero
    and % takes the sign of the dividend (Python's // and % floor)."""
    if isinstance(n, ast.Constant) and type(n.value) is int:
        return n.value
    if isinstance(n, ast.UnaryOp) and isinstance(n.op, (ast.USub, ast.UAdd)):
        v = cexpr(n.operand)
        return -v if isinstance(n.op, ast.USub) else v
    if isinstance(n, ast.BinOp):
        a, b = cexpr(n.left), cexpr(n.right)
        if isinstance(n.op, ast.Add):
            return a + b
        if isinstance(n.op, ast.Sub):
            return a - b
        if isinstance(n.op, ast.Mult):
            return a * b
        if isinstance(n.op, (ast.Div, ast.Mod)):
            if b == 0:
                raise ValueError("division by zero")
            q = abs(a) // abs(b) * (1 if (a < 0) == (b < 0) else -1)
            return q if isinstance(n.op, ast.Div) else a - q * b
    raise ValueError("bad expression")


def parse(text):
    """Small assembler for the subset the benchmark uses."""
    lines, labels, equs, org, end = [], {}, {}, None, None
    for raw in text.splitlines():
        code = raw.split(";", 1)[0].replace(":", ": ").strip()
        if not code:
            continue
        toks = code.split()
        lab = []
        while toks and toks[0].split(".")[0].upper() not in OPS + ["CMP", "END", "ORG"] \
                and not (len(toks) > 1 and toks[1].upper() == "EQU"):
            lab.append(toks.pop(0).rstrip(":"))
        if not toks:
            for l in lab:
                labels[l] = len(lines)
            continue
        if len(toks) > 1 and toks[1].upper() == "EQU":
            equs[toks[0]] = " ".join(toks[2:])
            continue
        head = toks[0].upper()
        if head == "ORG":
            org = toks[1]
            continue
        if head == "END":
            if len(toks) > 1:
                end = toks[1]
            break
        for l in lab:
            labels[l] = len(lines)
        name, _, mod = toks[0].partition(".")
        name = name.upper()
        op = SEQ if name == "CMP" else OPS.index(name)
        rest = " ".join(toks[1:])
        ops = [o.strip() for o in rest.split(",")] if rest else []

        def split(o):
            if o and o[0] in MODES:
                return MODES.index(o[0]), o[1:].strip()
            return DIR, o
        if len(ops) == 2:
            (am, ae), (bm, be) = split(ops[0]), split(ops[1])
        elif op == DAT:
            am, ae = IMM, "0"
            bm, be = split(ops[0])
        else:
            (am, ae), (bm, be) = split(ops[0]), (DIR, "0")
        m = MODS.index(mod.upper()) if mod else default_mod(op, am, bm)
        lines.append([op, m, am, ae, bm, be])

    def ev(expr, line):
        def sub(mt):
            w = mt.group(0)
            if w in CONSTS:
                return str(CONSTS[w])
            if w in labels:
                return "(%d)" % (labels[w] - line)
            if w in equs:
                return "(%d)" % ev(equs[w], line)
            raise ValueError("unknown " + w)
        py = re.sub(r"[A-Za-z_][A-Za-z_0-9]*", sub, expr)
        if not re.fullmatch(r"[0-9+\-*/%() \t]*", py):
            raise ValueError("bad expression " + expr)
        return cexpr(ast.parse(py, mode="eval").body)

    code = []
    for i, (op, m, am, ae, bm, be) in enumerate(lines):
        code.append([op, m, am, ev(ae, i) % CS, bm, ev(be, i) % CS])
    # pMARS asm.c 1507-1540: ORG sets the start; a non-zero END only when
    # the start is still 0; END 0 is ignored.
    start = ev(org, 0) % CS if org else 0
    if end and ev(end, 0) % CS and start == 0:
        start = ev(end, 0) % CS
    return code, start


def battle(a, b, posb, first):
    """Returns (winner, cycles, checksum). Cells are [op, mod, am, a, bm, b]."""
    mem = [[DAT, mF, DIR, 0, DIR, 0] for _ in range(CS)]
    for i, c in enumerate(a[0]):
        mem[i] = list(c)
    for i, c in enumerate(b[0]):
        mem[(posb + i) % CS] = list(c)
    queues = [[a[1] % CS], [(posb + b[1]) % CS]]
    order = (first, 1 - first)

    def operand(pc, mode, val):
        addr = (pc + val) % CS
        if mode == DIR:
            return addr, mem[addr][3], mem[addr][5]
        f = 3 if mode in (AIND, APRE, APOST) else 5
        ptr = mem[addr]
        off = ptr[f]
        if mode in (APRE, BPRE):
            off = (off - 1) % CS
            ptr[f] = off
        fin = (addr + off) % CS
        va, vb = mem[fin][3], mem[fin][5]
        if mode in (APOST, BPOST):
            ptr[f] = (off + 1) % CS
        return fin, va, vb

    for cyc in range(1, CYC + 1):
        for w in order:
            q = queues[w]
            pc = q.pop(0)
            op, md, am, av, bm, bv = mem[pc]
            if am == IMM:
                ra, aa, ab = pc, av, bv
            else:
                ra, aa, ab = operand(pc, am, av)
            if bm == IMM:
                rb, ba, bb = pc, mem[pc][3], mem[pc][5]
            else:
                rb, ba, bb = operand(pc, bm, bv)
            t = mem[rb]
            nxt, skp = (pc + 1) % CS, (pc + 2) % CS
            push = nxt
            if op == DAT:
                push = None
            elif op == MOV:
                if md == mA: t[3] = aa
                elif md == mB: t[5] = ab
                elif md == mAB: t[5] = aa
                elif md == mBA: t[3] = ab
                elif md == mF: t[3], t[5] = aa, ab
                elif md == mX: t[3], t[5] = ab, aa
                else:
                    s = mem[ra]
                    t[0], t[1], t[2], t[4] = s[0], s[1], s[2], s[4]
                    t[3], t[5] = aa, ab
            elif op in (ADD, SUB, MUL):
                f = {ADD: lambda x, y: (x + y) % CS, SUB: lambda x, y: (x - y) % CS,
                     MUL: lambda x, y: (x * y) % CS}[op]
                if md == mA: t[3] = f(ba, aa)
                elif md == mB: t[5] = f(bb, ab)
                elif md == mAB: t[5] = f(bb, aa)
                elif md == mBA: t[3] = f(ba, ab)
                elif md in (mF, mI): t[3], t[5] = f(ba, aa), f(bb, ab)
                else: t[3], t[5] = f(ba, ab), f(bb, aa)
            elif op in (DIV, MOD):
                f = (lambda x, y: x // y) if op == DIV else (lambda x, y: x % y)
                pairs = {mA: [(3, ba, aa)], mB: [(5, bb, ab)], mAB: [(5, bb, aa)],
                         mBA: [(3, ba, ab)], mF: [(3, ba, aa), (5, bb, ab)],
                         mI: [(3, ba, aa), (5, bb, ab)], mX: [(3, ba, ab), (5, bb, aa)]}[md]
                die = False
                for fld, x, y in pairs:
                    if y == 0:
                        die = True
                    else:
                        t[fld] = f(x, y)
                if die:
                    push = None
            elif op == JMP:
                push = ra
            elif op in (JMZ, JMN):
                if md in (mA, mBA): z = ba == 0
                elif md in (mB, mAB): z = bb == 0
                else: z = ba == 0 and bb == 0
                push = ra if (op == JMZ) == z else nxt
            elif op == DJN:
                if md in (mA, mBA):
                    t[3] = (t[3] - 1) % CS; stop = ba == 1
                elif md in (mB, mAB):
                    t[5] = (t[5] - 1) % CS; stop = bb == 1
                else:
                    t[5] = (t[5] - 1) % CS; t[3] = (t[3] - 1) % CS
                    stop = ba == 1 and bb == 1
                push = nxt if stop else ra
            elif op in (SEQ, SNE):
                if md == mA: e = ba == aa
                elif md == mB: e = bb == ab
                elif md == mAB: e = bb == aa
                elif md == mBA: e = ba == ab
                elif md == mF: e = ba == aa and bb == ab
                elif md == mX: e = bb == aa and ba == ab
                else:
                    x, y = mem[rb], mem[ra]
                    e = x[0] == y[0] and x[1] == y[1] and x[2] == y[2] and x[4] == y[4] \
                        and ba == aa and bb == ab
                push = skp if (op == SEQ) == e else nxt
            elif op == SLT:
                if md == mA: lt = aa < ba
                elif md == mB: lt = ab < bb
                elif md == mAB: lt = aa < bb
                elif md == mBA: lt = ab < ba
                elif md in (mF, mI): lt = aa < ba and ab < bb
                else: lt = aa < bb and ab < ba
                push = skp if lt else nxt
            elif op == SPL:
                q.append(nxt)
                if len(q) < MAXP:
                    q.append(ra)
                push = None
            if push is not None:
                q.append(push)
            if not q:
                return 1 - w, cyc, checksum(mem)
    return -1, CYC, checksum(mem)


def checksum(mem):
    """Same formula as the Gno test helper: sum over cells of
    (i+1) * (op*7 + mod) * 64 + am*8 + bm + a*3 + b*5, mod 1_000_000_007."""
    s = 0
    for i, c in enumerate(mem):
        s = (s + (i + 1) * (((c[0] * 7 + c[1]) * 64 + c[2] * 8 + c[4]) * 1000 + c[3] * 81 + c[5])) % 1000000007
    return s


def _bench_row(args):
    i, warriors = args
    a = warriors[i]
    w = l = t = 0
    for b in warriors:
        for pos in range(5, 76):
            for first in (0, 1):
                r = battle(a, b, pos, first)[0]
                if r == 0: w += 1
                elif r == 1: l += 1
                else: t += 1
    return i, w, l, t


def main():
    if sys.argv[1] == "bench":
        d = sys.argv[2]
        files = sorted(f for f in os.listdir(d) if f.upper().endswith(".RED"))
        warriors, names = [], []
        for f in files:
            text = open(os.path.join(d, f), encoding="latin-1").read()
            warriors.append(parse(text))
            m = re.search(r";\s*name\s+(.*)", text, re.I)
            names.append(m.group(1).strip() if m else f)
        with Pool() as p:
            rows = p.map(_bench_row, [(i, warriors) for i in range(len(warriors))])
        for i, w, l, t in sorted(rows):
            n = w + l + t
            print("%s\t%s\t%.2f\t%.2f\t%.2f\t%.2f" % (files[i], names[i], 100.0 * w / n,
                  100.0 * l / n, 100.0 * t / n, (300.0 * w + 100.0 * t) / n))
    elif sys.argv[1] == "cases":
        base = os.path.dirname(sys.argv[2])
        cache = {}
        for row in open(sys.argv[2]):
            fa, fb, pos, first = row.split()
            for f in (fa, fb):
                if f not in cache:
                    cache[f] = parse(open(os.path.join(base, f), encoding="latin-1").read())
            r = battle(cache[fa], cache[fb], int(pos), int(first))
            print("%s\t%s\t%s\t%s\t%d\t%d\t%d" % (fa, fb, pos, first, r[0], r[1], r[2]))


if __name__ == "__main__":
    main()
