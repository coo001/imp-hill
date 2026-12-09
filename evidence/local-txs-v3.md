# Local gnodev run, v3, 2026-12-09 (KST 15:38-15:40)

Chain: gnodev local, chain-id `dev`, gno v1.8.1. Signer: gnomcp v0.13.1 `local` profile, identity agent = built-in test1 `g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5`. Realm `gno.land/r/dev/imphill` (v3: placement from warrior ids only, Preview shows the projected hill and the cost). Gas fee is what gnomcp paid: the local minimum gas price of 1 ugnot per 1,000 gas times gnomcp's fee margin of 2 (`gasFeeMarginNum` in gnomcp's gasfee.go), so 2 ugnot per 1,000 gas wanted. Storage bytes and deposit are the `StorageDeposit` events in `runs/gnodev-v3/gnodev.log` (100 ugnot per byte, the same storage price onyx-1 reports).

This is a rehearsal of the demo on a local chain, not the testnet. The onyx-1 transactions will be listed in the README after deployment.

| # | Call | Height | Tx hash | Rounds | Gas used | Gas wanted | Gas fee (local price) | Storage bytes | Storage deposit |
|---|---|---|---|---|---|---|---|---|---|
| 1 | Submit Imp (empty hill) | 3 | 576ac93e944437b88f579432697f15991188b355d23ffc4de8868452161b0a32 | 0 | 10,923,692 | 16,385,553 | 32,772 ugnot | 7,178 | 717,800 ugnot |
| 2 | Submit Dwarf | 4 | e1094758d915137e11b006970e32c3648c1739fd6cd0a87c7e5b1e4bc4431e83 | 1 | 76,124,038 | 114,186,057 | 228,374 ugnot | 13,814 | 1,381,400 ugnot |
| 3 | Submit Gnome Stone | 6 | 0eb0153f6aaf5c42abd4f7bd8d15f41d0d59e2a2c2db5b818aba0f36862d3320 | 2 | 152,869,256 | 229,303,869 | 458,608 ugnot | 21,059 | 2,105,900 ugnot |
| 4 | Submit Tavern Paper (hill full) | 8 | 85cbc6c8fa160b37be2121e3de38af65caca7cd771f5d77e5887619ab17e7c8a | 3 | 200,391,640 | 300,587,445 | 601,176 ugnot | 27,514 | 2,751,400 ugnot |
| 5 | Submit Lantern Clear (the warrior previewed in the browser) | 10 | b493d17df412d7aa92045bcc0bb854f4dd66086d1c5871fe84d6266805196f11 | 4 | 139,343,526 | 209,015,274 | 418,032 ugnot | 32,761 | 3,276,100 ugnot |

Preview against Submit (row 5):
- Browser, before the Submit (`screens-v3/3-preview.png`): score 10; "If you submit now: your warrior joins the hill at rank 1. Dwarf would fall off."; projected hill Lantern Clear 7, Gnome Stone 3, Imp 2, Tavern Paper 2; expected cost "about 3.40 GNOT locked as storage deposit (4 rounds stored) + a gas fee of at most about 0.87 GNOT". The Submit form on that page held the same name and source (Playwright read the field values).
- Chain, after the Submit (`screens-v3/4-home-after.png`): hill Lantern Clear 7, Gnome Stone 3, Imp 2, Tavern Paper 2; "Lantern Clear ... on the hill (pushed off Dwarf)". Same as the projection.
- Real cost of row 5: 3.28 GNOT deposit; gnomcp pays twice onyx-1's minimum gas price (1 ugnot per 1,000 gas), so the fee for 209M gas wanted would be 0.42 GNOT. Both are under the bound the v3 preview showed (it showed 0.87 GNOT, the bound at the minimum price; v3 after the review shows the doubled bound, 1.74 GNOT).
- Replay `:b/8` (Lantern Clear against Imp) stops at "Core at cycle 71 of 71" when asked for cycle 800 (`screens-v3/6-round-end.png`).

Videos (Playwright `recordVideo`, headless Chrome, 1280x800, no sound, no wallet): `screens-v3/rehearsal-local-1-preview.webm` (home, starter frames, submit page, typing a warrior into the preview form, the preview page) and `screens-v3/rehearsal-local-2-after-submit.webm` (home after the Submit, round 8 replay frames). The Submit between the two clips was signed by gnomcp, not by a browser wallet. Script: `tools/demo-record.js` (takes the realm URL, so the same script can record the testnet run).
