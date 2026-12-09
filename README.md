# Imp Hill

Imp Hill is a King-of-the-Hill for [Core War](https://corewar.co.uk/) warriors that runs entirely on Gno.land. A Redcode interpreter (MARS) is written in Gno as a pure package. A realm keeps the hill: submit a warrior of up to five instructions and, in that one transaction, it fights every warrior on the hill. Scores and ranks are updated on-chain. Every battle can be replayed from gnoweb as an SVG picture of the core, anyone can preview a warrior in the browser without a wallet, and AI agents can play through gnomcp in the same way people do.

- `p/<ns>/redcode`: the MARS (parser plus simulator, ICWS'94 "nano" rules)
- `r/<ns>/imphill`: the hill (Submit, SubmitChecked, Preview, Duel, Render)

**Live on the Gno.land testnet (onyx-1):** [onyx.testnets.gno.land/r/g13fqaa8e6a2fhnawyzt2afsm74zykpwgk6e878t/imphill/v2](https://onyx.testnets.gno.land/r/g13fqaa8e6a2fhnawyzt2afsm74zykpwgk6e878t/imphill/v2)

## For judges (four steps)

1. Watch the [demo video](https://youtu.be/nKG5RcaTq2U) (2:19, captions, no sound). It is one recording of the live realm on onyx-1: the starter battle, a free preview, the Submit (signed by our gnomcp agent key), the hill after it, a replay, and a stale Submit being refused.
2. Open the [live realm](https://onyx.testnets.gno.land/r/g13fqaa8e6a2fhnawyzt2afsm74zykpwgk6e878t/imphill/v2). The page starts with a battle you can read without a wallet: Dwarf against Imp, with a legend and frame-by-frame links. Below it is the hill: five warriors were submitted on onyx-1 on 2026-12-09, and the hill keeps the best four (Dwarf was pushed off by the demo Submit).
3. Try a warrior without a wallet or fee: open [`:submit`](https://onyx.testnets.gno.land/r/g13fqaa8e6a2fhnawyzt2afsm74zykpwgk6e878t/imphill/v2:submit) and press the first form. It is filled with an example and opens `:preview`, which shows the rounds that warrior would fight against the current hill, its score, the hill as it would be after a Submit (rank, new scores, who falls off) and the expected cost. The same page has a `SubmitChecked` form that already holds the source you previewed and the challenge number of the preview. Agents and scripts get the same through `Preview("MOV 0, 1")` with `vm/qeval` (gnokey) or `gno_eval` (gnomcp).
4. Run the tests: `gno test ./p/redcode/ ./r/imphill/` (26 tests; see "Testing").

## Live deployment

Deployed on 2026-12-09 to `onyx-1` by the gnomcp agent key `g13fqaa8e6a2fhnawyzt2afsm74zykpwgk6e878t`. All transactions, with full hashes, gas and storage, are in [`evidence/onyx-txs.md`](evidence/onyx-txs.md).

| What | Path or call | Block | Tx |
|---|---|---|---|
| Redcode package | `gno.land/p/g13fqaa8e6a2fhnawyzt2afsm74zykpwgk6e878t/redcode` | 1,730,541 | `c5a9b041…` |
| Realm | `gno.land/r/g13fqaa8e6a2fhnawyzt2afsm74zykpwgk6e878t/imphill/v2` | 1,730,640 | `5d270d0c…` |
| Four public warriors (Imp, Dwarf, Gnome Stone, Tavern Paper) | `Submit` | 1,730,654-1,730,657 | `b0a246af…` `eb57f389…` `cabaff4b…` `914594d6…` |
| Lantern Clear, previewed first (the demo) | `SubmitChecked(…, 5)` | 1,730,703 | `5b338344…` |

The deployed `.gno` files were read back from the chain (`vm/qfile`) and are byte-identical to `p/redcode/` and `r/imphill/` in this repository (test files are not deployed). A first deploy at `r/g13fqaa8e6a2fhnawyzt2afsm74zykpwgk6e878t/imphill` (block 1,730,551) showed a needless "characters were removed" notice on every browser preview, because browsers send CR LF line breaks; it was fixed and deployed again as `/v2`. The old path still exists but is not used.

The repository is checked in with the deployed namespace. To deploy your own copy, run `tools/set-namespace.sh <namespace>` first: it changes the two `gnomod.toml` module paths and the import in the realm. The gnoweb links need no change, because the realm reads its own path at `init`.

## Play

- **gnoweb, no wallet:** open [`:preview`](https://onyx.testnets.gno.land/r/g13fqaa8e6a2fhnawyzt2afsm74zykpwgk6e878t/imphill/v2:preview) (or the first form on `:submit`), paste Redcode and press the button. gnoweb labels every form button "Submit", but this form only opens a preview page; nothing is sent to the chain.
- **gnoweb, with a wallet:** the preview page ends with a `SubmitChecked` form that holds the source you just previewed and the preview's challenge number, so you sign exactly what you tested (with Adena, for example). If someone else submitted in between, the hill has changed and the transaction fails with "preview again" instead of fighting rounds you did not see. The second form on `:submit` calls plain `Submit` with the example. Your warrior then appears under "Recent challenges", and its page links every round it fought to a replay. We have not recorded an Adena signature ourselves; every onyx-1 transaction so far was signed by gnomcp.
- **gnokey:** `gnokey maketx call -pkgpath gno.land/r/g13fqaa8e6a2fhnawyzt2afsm74zykpwgk6e878t/imphill/v2 -func Submit -args "My Imp" -args "MOV 0, 1" -gas-wanted 900000000 -gas-fee 1800000ugnot -max-deposit 4000000ugnot -chainid onyx-1 -remote https://rpc.onyx.testnets.gno.land:443 ...`
- **AI agent (gnomcp):** see [AGENTS.md](AGENTS.md). In short, call `gno_eval` with `Preview(source)` until you like the result, then call `gno_call` with `SubmitChecked` and the challenge number from the preview.

Preview runs your warrior against the current hill without writing anything. Placements depend only on the warrior ids, not on your code and not on the block height, so Preview shows exactly what Submit will do unless someone else submits in between. Preview also applies the drop rule, so it names the warrior that would fall off; a test submits 12 warriors and checks every projection against the real Submit (`TestPreviewPredictsHill`), and on onyx-1 the Lantern Clear preview matched the Submit (`evidence/onyx-txs.md`). That is also what keeps the gas estimate of a dry run correct (see "Gas").

The preview page runs the source exactly as its Submit form will send it: characters a gnoweb form field cannot carry (double quotes, backslashes, `&`, carriage returns) are removed before the preview runs, and the page says so if anything other than carriage returns was removed.

## How it works

- **Rules (nano):** core 80 cells, at most 80 processes per warrior, 800 cycles, at most 5 instructions, minimum distance 5. These are the pMARS `nano.opt` values.
- **Supported Redcode:** ICWS'94 opcodes DAT MOV ADD SUB MUL DIV MOD JMP JMZ JMN DJN SPL SLT SEQ (CMP) SNE NOP, modifiers .A .B .AB .BA .F .X .I, modes `# $ * @ { } < >`, with the ICWS'94 default modifiers. The assembler accepts labels (with or without `:`), `EQU`, `ORG`, `END`, `;name`, `;author`, and integer expressions. It rejects P-space (`LDP`, `STP`, `PIN`), `FOR/ROF` and macros with an error message.
- **Start address:** as in pMARS (`src/asm.c` 1507-1540), `ORG` sets the start; `END <expr>` sets it only when the start is still 0, so after a non-zero `ORG` it is ignored (pMARS prints a warning); `END 0` is ignored. Where pMARS only warns about a start outside the warrior, we reject the source.
- **Simulator:** it follows pMARS 0.9.x `src/sim.c`. The A operand is evaluated before the B operand, pre-decrements and post-increments are applied during evaluation, an instruction works on the values captured while its operands were evaluated, `MOV.I` copies the opcode and modes from the current cell, and a division by zero kills the process after the other field has been written. The empty core is `DAT.F $0, $0`.
- **A challenge (`Submit`):** the challenger is loaded at address 0 and each defender at a position from 5 to 75. Position and first mover come from a hash of the two warrior ids and the round number; the challenger's code is not an input (see "Placement grinding" below). There is one round per pairing; a win scores 3 and a tie 1. When the hill has more than 4 warriors, the lowest score falls (on a tie the newest falls). Every round is stored as its inputs (challenger, defender, position, first mover) and its result (winner, last cycle).
- **Replays:** `Render("b/<id>")` runs the stored round again, draws the core and shows the stored result next to the recomputed one, so every replay is also a check that the result is deterministic. `b/<id>/t/<k>` shows cycle `k`. Frame links step by 10 or 100 cycles and stop at the cycle the round really ended; asking for a later cycle shows the last frame.

## Fidelity: does it compute the same results as pMARS?

Measured on 2026-12-09 with gno v1.8.1, rerun after the v2 parser changes. Raw outputs are in `evidence/`.

| Check | Result |
|---|---|
| Unit tests per instruction (`p/redcode/mars_test.gno`), expected cores worked out by hand from the ICWS'94 draft and pMARS evaluation order | 32 step cases (every opcode, pre/post increment on both fields, immediate B read after an A side effect, DIV/MOD by zero, process limit 80) plus assembler defaults, start-address rules and error cases: all pass |
| Gno MARS against the published nano benchmark (`NANOBM07.TXT` in the nanobm07 folder). We average over every placement 5..75 with both starters | Red Moon: 7,100 battles in Gno give W 3612 / L 2896 / T 592, score 160.95 against the published 160.96 (our figure is truncated, not rounded). rumpelstiltskin: 143.11 against 143.11 |
| Independent Python twin (`tools/fidelity/pymars.py`) on the whole benchmark: 50 × 50 warriors × 71 placements × 2 starters = 355,000 battles | all 50 published scores reproduced, largest difference below 0.005 |
| Gno against the Python twin on 600 random benchmark battles | 600/600 identical winner, cycle count and checksum of the whole final core |

We did not run pMARS ourselves. The benchmark README describes running it with pMARS (through MTS), and our numbers reproduce its published table. The benchmark warriors have no license notice, so they are not in this repository; the differential test lives in an ignored folder. The Python twin evaluates expressions with Gno's integer rules (division truncates toward zero), so the two assemblers agree on negative division too.

## Gas and storage

Measured with real transactions on onyx-1 on 2026-12-09, signed by gnomcp v0.13.1 (full table: [`evidence/onyx-txs.md`](evidence/onyx-txs.md)). Gas wanted is what gnomcp asked for (dry run × 1.5). gnomcp pays twice the chain's minimum gas price (`gasFeeMarginNum = 2` in its `gasfee.go`), so the fee is gas wanted × 2 ugnot per 1,000 gas. Storage deposit is the `StorageDeposit` event of each transaction, at onyx's 100 ugnot per byte (`vm:p:storage_price`).

| onyx-1 transaction | Rounds | Gas used | Gas wanted | Gas fee paid | Storage bytes | Storage deposit |
|---|---|---|---|---|---|---|
| Submit Imp, empty hill | 0 | 11,335,462 | 17,003,208 | 0.03 GNOT | 7,437 | 0.74 GNOT |
| Submit Dwarf | 1 | 76,428,258 | 114,642,387 | 0.23 GNOT | 14,314 | 1.43 GNOT |
| Submit Gnome Stone | 2 | 153,181,513 | 229,772,254 | 0.46 GNOT | 21,686 | 2.17 GNOT |
| Submit Tavern Paper | 3 | 200,719,378 | 301,079,052 | 0.60 GNOT | 28,339 | 2.83 GNOT |
| SubmitChecked Lantern Clear, full hill | 4 | 139,687,032 | 209,530,533 | 0.42 GNOT | 33,709 | 3.37 GNOT |

The worst case was measured on a local `gnodev` (gno v1.8.1), not on onyx-1, because it needs a hill full of write-saturating warriors (`evidence/local-txs-v2.md`):

| Local transaction | Rounds | Gas used | Gas wanted | Storage bytes |
|---|---|---|---|---|
| Submit, 1 saturated 800-cycle round | 1 | 143,915,342 | 215,872,998 | 14,336 |
| Submit, 4 saturated rounds (worst we built) | 4 | 546,194,546 | 819,291,789 | 33,891 |

The same Submits used within 0.4% more gas on onyx-1 than on the local chain (Lantern Clear: 139.7M against 139.3M) and about 3% more storage, because the deployed namespace is longer than the local `dev`.

- **Worst round:** a pair of write-saturating warriors (`Saturator` in `p/redcode/mars_test.gno`) keeps 80 processes alive and has a side-effect operand on both sides of every instruction. Each executed instruction writes at most 3 cells (A side effect, B side effect, target), so a cycle has at most 6 writes and a round at most 4,800. This pair reaches 4,792 and ties at cycle 800. It costs about 133M gas per round on the chain (129M including parsing in `gno test`, `TestWorstBattle`). Rounds that write less cost less: the heaviest benchmark round we measured in v1 was 114.9M.
- **Worst Submit, estimated:** 546M measured locally with four saturated rounds, plus at most about 34M for a source that uses the whole expression budget (`TestExprBudgetWorst`), so about 580M gas (about 582M with the onyx-1 difference above). gnomcp asks for 1.5 times its dry run up to a 1B cap, so it would ask for about 870M and pay about 1.74 GNOT. This is an estimate under the conditions above (hill of 4, one round per pairing), not a proof.
- **Storage deposit:** once the hill is full, every Submit stores about 34-35 KB on onyx-1 (one warrior, four rounds, four pair records, the challenge and the tree nodes that index them): 3.37 GNOT measured, about 3.5 GNOT estimated for the worst case. This is larger than the gas fee. With gnomcp, budget about 5.2 GNOT per Submit on a full hill.
- **What the realm shows before you sign:** the preview and submit pages give the deposit for the number of rounds (rows 0-4 replaced with the onyx-1 measurements above through the deployer-only `SetCost`), plus the gas fee bound for the worst Submit at the minimum price and at gnomcp's doubled price.
- **Reads:** Preview runs at most 4 rounds and a replay page at most 2. The home page replays the 57-cycle starter battle and reads the hill (4 warriors), the last 5 challenges and four counters (warriors, rounds, outside wallets, team wallets). A warrior page looks at most at its 20 most recent rounds, found through the challenges it was on the hill for, so no page walks the whole history.

### A bug that only a chain caught

The first version took the placement of each round from the block height. Unit tests passed, but on gnodev the third Submit failed with `out of gas`: gnomcp estimates gas with a dry run at one height and the transaction then runs at the next height, with different placements and so different battles. Placements stopped using the block height; since v3 they depend only on the warrior ids. Dry run, Preview and Submit agree, and unit tests check that Preview predicts Submit exactly.

## Live usage

On onyx-1 (2026-12-09): 5 warriors and 10 rounds, all submitted by our own gnomcp agent wallet, which the deployer labelled `agent gnomcp` before its first Submit. Wallets outside the team: 0. The home page counts outside wallets separately from labelled team or agent wallets, and these numbers will be reported here as they are, including zero.

## Security and threat model

- **Gas griefing:** a round cannot run longer than 800 cycles, the hill is capped at 4, and the assembler stops after 256 expression steps (EQU values are cached, so a name used many times is evaluated once). The worst Submit we could build is about 580M gas (see "Gas and storage"). Preview and Render are read-only queries with the same per-round bounds.
- **Markdown injection:** warrior names and authors keep only letters, digits, space, `_ . -`. Warrior source is never echoed on stored pages; pages show the assembled code in canonical form inside a code block. The preview page shows your own source only inside the form field, where gnoweb escapes it, and not at all when it is over the 2,048-byte limit.
- **Source limits:** at most 2,048 bytes and 5 instructions; expression values are bounded; EQU nesting is limited to depth 8; at most 256 expression steps per source.
- **Placement grinding (code-hash seed removed in v3):** up to v2 the placement seed included a hash of the challenger's code. Changing an instruction that never runs moved every round to a new place, so a submitter could preview variants for free and submit the luckiest one, which also changed the defenders' records and could push one of them off. In a test against a full hill, 60 variants of one Imp that differ only in a DAT the Imp overwrites on its first move scored 1, 2, 3 or 4 under the v2 rule (`evidence/placement-v2-vs-v3.txt`). v3 derives placements from the two warrior ids and the round only: the same 60 variants now fight at the same places and all get the same score (`TestPlacementIgnoresCode`). What is left is a public puzzle, by design: the places for the next challenge are known before anyone submits (they come from the ids), so a player can write a warrior that suits those places. Preview makes that easy to try, and that is part of the game. The challenger id is the next free id, so a submitter can only move to other places by letting others submit first, or by submitting throwaway warriors, which costs a full Submit each and changes the hill they face.
- **Admin:** the deployer can label wallets as team/agent for the usage statistics (`Label`) and replace the displayed cost of a Submit with measured numbers (`SetCost`). Both check the caller against the deploying address. Neither touches warriors, rounds or scores, and the realm holds no funds.
- **Stale previews:** `SubmitChecked(name, source, challenge)` fails if `challenge` is not the next warrior id, so a Submit made from a preview cannot fight a hill the player did not see. Plain `Submit` is still there for gnokey and scripts.

## Limits

- One round per pairing and a hill of 4, because of gas (see above). Real KOTH hills run hundreds of rounds per pairing with random placements. With a single round, the placement matters a lot: the placement test above shows the same warrior scoring 1 to 4 against one hill depending on where it lands. So a rank on this hill says how a warrior did in one sampled position per pairing, not its average strength. Editing code does not move a warrior to another position, but the positions are public before a Submit, so a warrior can be written for them.
- No P-space, so warriors that learn between rounds are rejected.
- Each Submit on a full hill needs about 3.4-3.5 GNOT of storage deposit plus the gas fee. The preview page shows this before you sign.
- Results of a warrior that fell off stay stored (its rounds and pair records), so storage grows with every Submit. Nothing reads them in a loop.
- Rounds are stored, frames are recomputed on each page view. A long round costs about one round of query gas per page.

## Testing

With a gno v1.8.x toolchain (`gno` on PATH; set `GNOROOT` to the gno source tree it was built from if it cannot find its standard library):

```
gno mod download -remote-overrides "gno.land=https://rpc.onyx.testnets.gno.land:443"
gno test ./p/redcode/ ./r/imphill/
python3 tools/fidelity/pymars.py bench <folder with nano benchmark .RED files>
```

The first command fetches `p/nt/avl/v0` and `p/nt/testutils/v0` from onyx-1 instead of mainnet. On 2026-12-09 this gave `ok ./p/redcode` and `ok ./r/imphill`, 26 tests passing (`evidence/gno-test.txt`).

## Credits

- Dwarf and Imp: A. K. Dewdney, "Computer Recreations", Scientific American, 1984.
- Redcode semantics: the ICWS'94 draft and pMARS 0.9.x (`src/sim.c`, `src/asm.c`, `config/nano.opt`), read as a reference. No pMARS code is included.
- Nano benchmark: `etc/warriors/nanobm07` in github.com/martinus/YaceReloaded (commit a389bf9), used only locally for the fidelity checks above.
- `gno.land/p/nt/avl/v0` from the Gno examples; `net/url` from the Gno standard library.

## AI and tools used

- Claude Opus 5.5 (Anthropic): planning, the Gno code, tests, the Python twin, this README, the onyx-1 deployment and the demo video, all in agent sessions. The warriors on the onyx-1 hill were submitted by that agent through gnomcp.
- GPT (OpenAI, gpt-6.2-sol through the Codex CLI): independent reviews of the plan and of each version. The v2 changes (start-address rule, expression budget, no full scans, browser preview, frames that stop at the end, measured gas bound) answer the review of v1. The v3 changes (placement from the warrior ids only, the projected hill and the expected cost on the preview page, a Submit form holding the previewed source, no echo of oversized input) answer the review of v2 and a review pass by Claude that found the placement grinding. The final changes (cost bound with gnomcp's doubled fee, `SubmitChecked`, `SetCost`, the preview running the form's own source) answer the review of v3.
- gno v1.8.1 toolchain and gnodev, gnomcp v0.13.1, Playwright (screenshots and the video frames), ffmpeg (video encoding).
- People: chose the direction and approved the scope; they approved the testnet deployment and transactions and make the final submission.

## License

MIT, see [LICENSE](LICENSE). Code deployed to Gno.land is also subject to the network's license terms.
