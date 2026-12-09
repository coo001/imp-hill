# onyx-1 transactions, 2026-12-09 (KST 17:07-17:19)

Chain: Gno.land testnet `onyx-1` (RPC `https://rpc.onyx.testnets.gno.land:443`, node v1.8.1-rc.1). Every transaction was signed by the gnomcp v0.13.1 agent key `g13fqaa8e6a2fhnawyzt2afsm74zykpwgk6e878t`, funded once from the onyx faucet (50 GNOT). No browser wallet was used.

Gas used, gas wanted and storage bytes come from the chain (`/tx?hash=0x…`, `GasUsed`, `GasWanted` and the `StorageDepositEvent`). The gas fee is the one gnomcp attached: gas wanted × onyx's minimum price (1 ugnot per 1,000 gas) × gnomcp's fee margin of 2. The addpkg transactions emit no storage event, so their deposit is not listed.

## Packages

| Package | Path | Deploy tx | Height |
|---|---|---|---|
| Redcode simulator | `gno.land/p/g13fqaa8e6a2fhnawyzt2afsm74zykpwgk6e878t/redcode` | `c5a9b041d079a60304386b30ba4f4940f3da966cddf3887e645fe6fb618f452a` | 1,730,541 |
| Imp Hill realm (current) | `gno.land/r/g13fqaa8e6a2fhnawyzt2afsm74zykpwgk6e878t/imphill/v2` | `5d270d0c9b11f60fea82f662e4830941b2dc17df5959b3a397a60d792c27714e` | 1,730,640 |
| Imp Hill realm (first deploy, superseded) | `gno.land/r/g13fqaa8e6a2fhnawyzt2afsm74zykpwgk6e878t/imphill` | `7d5e8592cac80f0ffaf7fe2cde81312ecc91b30ab7f3f26416bf9bf1bf4e675e` | 1,730,551 |

The first realm deploy showed a "characters were removed" notice on every browser preview, because browsers send line breaks as CR LF. That was fixed and the realm was deployed again under `/v2`. The superseded realm still answers but is not linked from anywhere.

The deployed `.gno` files were read back with `vm/qfile` and are byte-identical to `p/redcode/{mars,parse}.gno` and `r/imphill/{imphill,render}.gno` in this repository. `gnomod.toml` differs only because the chain adds deployment metadata. Test files were not deployed.

## Realm `imphill/v2`

| # | Call | Height | Tx hash | Rounds | Gas used | Gas wanted | Gas fee | Storage bytes | Storage deposit |
|---|---|---|---|---|---|---|---|---|---|
| 1 | addpkg `r/…/imphill/v2` | 1,730,640 | `5d270d0c9b11f60fea82f662e4830941b2dc17df5959b3a397a60d792c27714e` | - | 53,367,283 | 80,050,924 | 160,102 ugnot | - | - |
| 2 | `Label(agent, "agent gnomcp")` | 1,730,653 | `36a4d9a715866e670ffcfe6ab04f09f644e1718226f8b59cef46f44782759f99` | - | 5,895,022 | 10,000,000 | 20,000 ugnot | 1,078 | 0.11 GNOT |
| 3 | `Submit` Imp (empty hill) | 1,730,654 | `b0a246af9d3af58bd85fafb979e02681abb7b336cee6ac186e9a18282a69f8cc` | 0 | 11,335,462 | 17,003,208 | 34,008 ugnot | 7,437 | 0.74 GNOT |
| 4 | `Submit` Dwarf | 1,730,655 | `eb57f3895279ea2240fc08d62f87864194f11d2210f30bcacd280764c72561df` | 1 | 76,428,258 | 114,642,387 | 229,286 ugnot | 14,314 | 1.43 GNOT |
| 5 | `Submit` Gnome Stone | 1,730,656 | `cabaff4b18bb30991d530789acc52674e6107ae9ef188606c6238348709fdb49` | 2 | 153,181,513 | 229,772,254 | 459,546 ugnot | 21,686 | 2.17 GNOT |
| 6 | `Submit` Tavern Paper (hill full) | 1,730,657 | `914594d6753c802e90e0203db77c346141ebae0a1238a957ce14f566e2a8dd8a` | 3 | 200,719,378 | 301,079,052 | 602,160 ugnot | 28,339 | 2.83 GNOT |
| 7 | `SetCost` rows 0-3 (deposits of rows 3-6) | 1,730,667-1,730,670 | `70cac694…`, `572fdbfe…`, `c7ee5662…`, `d8fe0c11…` | - | 3.9-4.2M each | - | - | - | - |
| 8 | `SubmitChecked` Lantern Clear, challenge 5 | 1,730,703 | `5b3383444f3542199d1037f296e8716615815f13e12a01c1f18bfe293811af7b` | 4 | 139,687,032 | 209,530,533 | 419,062 ugnot | 33,709 | 3.37 GNOT |
| 9 | `SetCost` row 4 (deposit of row 8) | 1,730,706 | `55e003ec30498fbc7714acfdb489a0c6df5f730fa2b9bd4d476b26b6f73ff7c9` | - | - | - | - | - | - |

Full hashes of row 7: `70cac6940425cc966b4c208a17b02da8a7c0e1cfde0761e9e357c380cc51eec5`, `572fdbfec330f11004980f6aa7c6103d3abea4a1c1bdc12256e11ce3aa72e488`, `c7ee56625c84a99f4057f098a4869627efbb9b642636aca8dec6dd43811058dc`, `d8fe0c116c5bd90c130e3b57ad8b0983b87625090085e836b3318b4057818439`.

## Preview against Submit (row 8)

Before row 8, `gno_eval Preview(";name Lantern Clear\nSPL 0, }1\nMOV.I @2, >-1\nDJN.F -1, }-2")` returned:

```
vs #4 Tavern Paper pos 17: wins at cycle 36
vs #1 Imp pos 11: wins at cycle 71
vs #3 Gnome Stone pos 33: ties at cycle 800
vs #2 Dwarf pos 6: wins at cycle 22
score 10 (a Submit gets the same result unless another warrior is submitted first)
challenge 5 (pass it to SubmitChecked to fail instead of fighting a changed hill)
a Submit now would place it at rank 1 of 4
falls off: #2 Dwarf
```

The browser preview page showed the same rounds, the projected hill (Lantern Clear 7, Gnome Stone 3, Imp 2, Tavern Paper 2, Dwarf falls off) and a `SubmitChecked` form holding the same name, source and challenge 5. After row 8 the chain emitted `Challenge warrior=5 onHill=true dropped=2`, and the hill page showed Lantern Clear 7, Gnome Stone 3, Imp 2, Tavern Paper 2.

Calling `SubmitChecked` again with challenge 5 (simulated, not broadcast) failed with: `the hill changed since your preview (you previewed challenge 5, the next is 6): preview again`.

## Same transactions on the local chain

Gas used on onyx-1 is within 0.4% of the local gnodev v1.8.1 rehearsal for the Submits with rounds (Lantern Clear: 139,687,032 against 139,343,526) and 3.8% higher for the empty-hill Submit. Storage is about 3% larger (Lantern Clear: 33,709 bytes against 32,761), because the namespace in every stored path is longer than the local `dev`.
