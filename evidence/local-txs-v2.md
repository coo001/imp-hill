# Local gnodev run, v2, 2026-12-09 (KST 15:10-15:12)

Chain: gnodev local, chain-id `dev`, gno v1.8.1. Signer: gnomcp v0.13.1 `local` profile, identity agent = built-in test1 `g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5` (also the deployer). Realm `gno.land/r/dev/imphill`, HillSize 4, Rounds 1. Gas wanted is what gnomcp asked for (dry run x 1.5). The fee is the gas fee gnomcp paid at the local gas price. Storage bytes and deposit are the `StorageDeposit` event of each transaction (`bytes_delta`, `fee_delta`) in `runs/gnodev-v2/gnodev.log`; gnodev charges 100 ugnot per byte, the same `vm:p:storage_price` onyx-1 reports (`params/vm:p:storage_price` = `"100ugnot"`, queried 2026-12-09 15:0x KST).

Purpose: the most expensive Submit we could build. Every warrior is the write-saturating `Saturator` (`p/redcode/mars_test.gno`), so every round is an 800-cycle tie that comes within 8 writes of the 4,800-write ceiling.

| # | Call | Height | Tx hash | Rounds | Gas used | Gas wanted | Gas fee (local price) | Storage bytes | Storage deposit |
|---|---|---|---|---|---|---|---|---|---|
| 1 | Submit Saturator A (empty hill) | 3 | 9e9058b7b74ac4967b7810392b8799303a5a096ce18156279a14d7b2823fd00a | 0 | 14,276,867 | 21,415,315 | 42,832 ugnot | 9,457 | 945,700 ugnot |
| 2 | Submit Saturator B | 4 | 69c03577e34e27c0372153b035f5ff0b2d18859ca6d37ba2c23a43b1cafcc01a | 1 | 143,915,342 | 215,872,998 | 431,746 ugnot | 14,336 | 1,433,600 ugnot |
| 3 | Submit Saturator C | 5 | b5c15709114788d2745ef3227433aef43f76429ae16e84337a30b3acb3e1164a | 2 | 274,577,805 | 411,866,692 | 823,734 ugnot | 22,200 | 2,220,000 ugnot |
| 4 | Submit Saturator D (hill full) | 7 | c6be65db23f982896e707eb256c33a2f610eeb026ee4a475b4a5370e3f55c072 | 3 | 409,115,000 | 613,672,470 | 1,227,346 ugnot | 28,082 | 2,808,200 ugnot |
| 5 | Submit Saturator E | 9 | 7a61530cb1acee8eff7a7d074394b8a74098204c00c8d5dc466d4b31d929f38d | 4 | 542,522,014 | 813,782,991 | 1,627,566 ugnot | 33,909 | 3,390,900 ugnot |
| 6 | Submit Saturator F | 11 | bb3c240577fd34aca3a7441883929d071c964fe76edacd0fdd1ca482abc69cb7 | 4 | 546,194,546 | 819,291,789 | 1,638,584 ugnot | 33,891 | 3,389,100 ugnot |
| 7 | Submit My Stone (the example in the forms) | 13 | a85214dfeeb6405b669abbbe22ccbdfd415be402f1d0c139b3d66c4796471a4e | 4 | 162,025,484 | 243,038,190 | 486,078 ugnot | 32,750 | 3,275,000 ugnot |
| - | gno_eval `Preview(Dwarf)` | - | query | 4 | - | - | - | - | - |

Reading the table:
- One full 800-cycle saturated round costs about 133M gas on the chain (rows 2 to 5 grow by 130-135M per extra round).
- Rows 5 and 6 are the worst Submit we measured: 546M gas. The assembler can add at most about 34M on top (`TestExprBudgetWorst` 44.0M against `TestParseOnly` 10.4M in `gno test`), so our estimate for the worst Submit is about 580M gas. gnomcp would ask for about 870M, under its 1B cap.
- Once the hill is full, every Submit stores about 33-34 KB, which costs about 3.3-3.4 GNOT of storage deposit at 100 ugnot per byte, whatever the warrior does. This is larger than the gas fee.

Browser checks on the gnoweb of this chain (127.0.0.1:8888), Playwright, `runs/shots-v2/shot.js`, screenshots in `screens-v2/`:
- The read-only preview form on `:submit` redirects to `:preview?src=...` and shows the four rounds and "Score 10" for the example warrior, with no wallet (`preview.png`).
- `:starter/t/800` shows "cycle 57 of 57" (the round ended at 57) and no forward links; `:b/12/t/800` shows "cycle 800 of 800"; `:starter/t/50` shows "cycle 50 of 57" with no `+10` link (`starter-end.png`, `round12-end.png`, `starter-50.png`).
- After the two `/reload` calls (to load the final Render text), gnodev replays the seven transactions at genesis, so warrior pages show "at block 0" in `screens-v2/`; the heights in the table above are the original ones from the transaction results.
