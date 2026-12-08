# Front PCB, component side: marked parts

Photos: #01, #02, #03, #17, #18, #19, #20 (`fotos/01_placas/`) plus E1 and E2 (`fotos/02_placa_frontal/`). All crops are in `analysis/crops/front_chipside/`. Each crop was taken at native resolution after `exif_transpose`.

**Orientation used below ("E1 view").** Hold the board as in E1:
- the red connector is at top centre;
- the SOIC-20 is at top right;
- the QFP is right of centre;
- the empty fan cutout is at bottom centre;
- the QR sticker is at bottom right;
- the PCB number is at bottom left.

Photos #17, #18 and #19 have the same orientation around the connector and SOIC: the MELF, `103` and `W25` parts are left of the connector, and the SOIC is to its right.

**Same board?** E1 is probably the same board as #01 with the fan removed, but this is not proven. The E1 sticker reads `532 161820`. In #01 the sticker is upside-down and blurred, but the `16 1820` group seems to match (low resolution). The flaked white legend next to the connector also looks alike in #18 and E1. The rest of the layout would match any unit of this model, so it proves nothing.

**#02/#03 orientation:** these two are rotated about 180° from E1. The PCB number reads upright at the top in #02/#03 but upside-down at bottom left in E1. #01 is E1 rotated about 90° counter-clockwise.

## Parts table

| Ref/location | Marking (verbatim) | Package/pins | Identification | Confidence | Photo# | Crop file |
|---|---|---|---|---|---|---|
| LCD driver QFP, right of centre (E1); left of fan in #02/#03 | **Line 1, glyph by glyph:** `L` `C` `7` `5`, then glyph 5 = `8`/`6`/`0`, glyph 6 = `8`/`B`/`3`, glyph 7 = `4`/`A`. A faint mark after glyph 7 may be an 8th glyph (e.g. an E/W suffix) or noise. **Line 2:** `1K?6`/`1X?3`, faint, illegible. Not readable in #01/#02/#03 because of glare. | LQFP-64: 16 leads on each side, counted on 3 sides with a profile and on the 4th visually. 0.5 mm pitch is a guess. | Sanyo/ON Semi LC75xxx-family LCD driver. The glyph options plus 64 pins are consistent with **LC75884 (E/W)**, but that is a candidate, not a reading. | Family medium; LC75884 low | E1, E2, #02 | e1_QFP_marking_225.jpg, e1_QFP_marking_tight.jpg, e1_QFP_marking_hp.jpg, e2_QFP_marking.jpg, p02_QFP_side_A_rot.jpg (also _B, _C, _D) |
| LED driver SOIC, top right (E1) | `HEF4894BT` / NXP logo + `L7D2E6` + `05` / `UnG07322` | SO-20 (10+10 pins) | NXP HEF4894BT, 12-stage shift-and-store register LED driver | High | #19, E1 | p19_HEF_marking.jpg, p19_HEF_overview.jpg |
| 4-way array at top left of the SOIC | `102` (reads `201` when upside-down) | 4-element 0603 array, 8 pads | 4 × 1 kΩ | High | #18, #19 | p18_array_rotCW.jpg, p19_array_topleft_rotB.jpg |
| Column of 4 resistors between connector and SOIC (top to bottom) | `122`, `122`, `122`, `112` | 1206 chip | 1.2 k, 1.2 k, 1.2 k, 1.1 k | High | #18, #19, E1 | p19_res_left4.jpg, p18_right_parts.jpg |
| Column of 6 resistors right of the SOIC (top to bottom) | `122`, `112`, `122`, `122`, `122`, `122` | 1206 chip | 1.2 k ×5 and 1.1 k ×1 (second from top) | High | #19, E1 | p19_res_right6.jpg, e1_HEF_right_traces.jpg |
| 2 unmarked chips just above the SOIC | none | 0805/1206 | Ceramic capacitors (inferred from beige body only) | Low | #19 | p19_HEF_overview.jpg |
| MELF left of connector (the one next to `103`) | Bands from the top in #17/#18: brown, yellow (faint, on cream body), black, red, brown | MiniMELF 0204, 2 pads | 5-band resistor. Read from the top: 1-4-0 ×100 ±1% = **14.0 kΩ**. Read reversed: 1-2-0 ×10k = 1.2 MΩ. Direction is unknown, so measure it. Opaque painted body with metal caps: **not** a glass NTC. | Low–medium | #17, #18 | p18_MELF.jpg, p17_MELF.jpg |
| Unmarked beige chip next to the MELF | none | 0805 | Ceramic capacitor (inferred) | Low | #18 | p18_left_parts.jpg |
| 2 × chip resistors near the MELF (one right of the capacitor, one bottom left) | `103`, `103` | 0805 | 10 kΩ | High | #17, #18 | p18_left_parts.jpg |
| SOT-23 left of connector (bottom of #18) | `W25` + 1 illegible character (date code?) | SOT-23-3 | Unknown. A third-party code table maps `W25` to NXP PDTC123JT (NPN with built-in resistors, 2.2k/47k). Not confirmed. Source: https://www.qsl.net/dl7avf/charts/smdcode/cw.html | Low | #18, E1 | p18_SOT23_W25.jpg |
| SOT-23 left of connector, next to a `103` (E1) | `6B` + 1 unclear character (`w`?), very faint | SOT-23-3 | `6B` is commonly used for BC817-25 NPN. Not confirmed. | Low | E1 | e1_SOT23_leftconn_B.jpg |
| SOT-23 at far left of the connector row (E1) | illegible | SOT-23-3 | – | – | E1 | e1_SOT23_leftconn_A.jpg |
| 8-pad array at far left (E1) | no visible marking | 4-element array | – | – | E1 | e1_array_leftconn.jpg |
| Below the fan cutout, left group (left to right) | SOT-23 illegible (`6A?`?), `333`, `103`, MELF, unmarked chip, SOT-23 `6B?` | SOT-23, 0805, 0805, MiniMELF, 0805, SOT-23 | Chips: 33 kΩ and 10 kΩ. MELF bands can't be resolved (about 3 px per band; roughly brown/?/dark/?/brown). The right SOT-23 is possibly BC817-25. | Resistors high; others low | E1 | e1_below_cutout_left.jpg, e1_res_333_103_belowcut_rot.jpg, e1_MELF2_belowcut.jpg, e1_SOT23_belowcut_*.jpg |
| 6-pin part above that group (the one hidden by the fan in #01) | no marking visible | SOT-23-6 / SC-74 (3+3 pins) | Unidentified | – | E1 | e1_6pin_belowcut.jpg |
| Arrays left of the QFP (×4) | `123` on each | 4-element arrays | 4 × 12 kΩ each | High | E1 | e1_left_of_QFP.jpg |
| Right of fan cutout / below QFP | Arrays `123` and `101`. Chips `103`, `101`, `101`, `6?3`(`623`?). One beige 4-element array, unmarked. | arrays + 0603 | 12 k array, 100 Ω array, 10 k, 100 Ω, 100 Ω, 62 k?. The beige array is probably a capacitor array (inferred). | Medium (`6?3` low) | E1 | e1_right_of_cutout.jpg, e1_right_cutout_chips_rot.jpg, e1_right_cutout_bottomchips_rot.jpg, e1_array_101.jpg |
| PCB number (solder-mask legend) | `A2C53100693` followed by `0?`; the final `?` is `1` or `l` | – | Continental / Siemens VDO A2C-series PCB | High for the number | #02, #03, E1 | p02_pcb_partnumber.jpg, e1_pcb_partnumber.jpg |
| Data-matrix sticker | `532 161820` | – | Serial/trace label | High | E1 (#01) | e1_sticker.jpg, p01_sticker.jpg |
| White silkscreen above the connector's right end | `?M41` / `?W41`; degraded and flaking, first character dotted | – | Probably a reference designator. Illegible. | Low | #18, #19, #01, E1 | p18_white_marks_rotCCW.jpg, e1_white_marks.jpg |
| Legend at bottom right (E1) | `BOTTOM` | – | Layer legend | High | E1 | e1_BOTTOM_legend.jpg |

### Pin 1 of the QFP (LC75xx)

- The body has a **small, sharp black dot** at one corner and a **large ring-shaped ejector dimple** at the opposite corner.
- With the text upright, the black dot is at the **lower left**. That is the usual Sanyo/ON pin-1 position. Numbering is counter-clockwise viewed from the top, so pin 1 is the leftmost lead of the side under the text baseline.
- On the board (E1 view) the chip sits at 45°:
  - the black dot is at the **right-hand corner**, pointing toward the right board edge and the QR sticker;
  - the ring dimple is at the **left-hand corner**, pointing toward the fan cutout.
- **Pin 1 is the lead at the right-corner end of the upper-right side.** That side faces the SOIC-20. Pins 2–16 run from there toward the top corner.
- **In #02/#03** (rotated 180° from E1) the pin-1 dot is the **left** corner of the diamond. It points away from the fan, toward the via ring at left. The mark with a sharp rim on the **right** corner, next to the fan, is the ejector dimple, **not** pin 1.
- **In #01** the dark dot at the top-right corner of the chip is the pin-1 dot. That corner faces the sticker and SOIC end. The faint dimple at bottom left, by the fan screw post, is the ejector.
- Confidence is medium. Check it against the datasheet package drawing once the part number is known.

### Pin 1 of the SOIC (HEF4894BT)

- The notch is at the end nearest the board's top edge (E1 view), which is the top end in #19.
- Pin 1 is the **top pin of the left column**: the side facing the red connector, next to the `102` array.
- Pins 1–10 run down the left side and pins 11–20 run up the right side.
- Confidence: high.

### Resistor ↔ connector tracing (done on the #19 macro, native resolution; crops p19_trace_*.jpg)

HEF pins are counted from the notch as described above.

**Visually traced (partial):**
- **`102` (4 × 1 kΩ) array:** its SOIC-side pads route to the top of the HEF's left column. One line goes to pin 1. The lowest line goes through a test pad to pin 3. The two middle lines go toward pins 2/3 through the test pad beside pin 2; their exact order is not resolved.
- The array's other side joins the bus of traces heading left toward the red connector. I did **not** follow it to individual connector contacts: the traces converge and leave the photo. Still, this array is the likeliest set of connector → HEF series resistors (1 k on the serial lines).
- **Top-left `122`:** its right-end test pad runs diagonally to **pin 4**.
- **Right column:**
  - pin 17 → test pad → `112` (second from top);
  - pin 16 → `122` (third from top);
  - pin 13 → `122` (fourth from top).
- Pin 18 seems to go to the top `122`. This one is partial.

**Not traced:**
- The other three left `122`/`112` parts and the bottom two right `122`s.
- The left resistors' outer ends go to vias, and the right resistors' outer ends go to test pads and then traces leaving to the right.

**Guess:** the ten `122`/`112` resistors are LED current-limit resistors on the HEF4894 outputs, **not** connector series resistors.

**E1 and #17:** too coarse or too oblique to add anything.

## Red board connector

- **Type:** TE/AMP **Micro-MaTch**-style female-on-board receptacle, 2 rows on a 1.27 mm offset (staggered) pitch.
- **Contact count: 2 rows × 9 = 18.**
  - Counted twice in #17: top row at native x 1245…2998 (9) and bottom row 1360…3105 (9).
  - Counted again in #18: 9 + 9.
  - Matches 9 + 9 solder tails/test pads and 18 small inspection holes.
- **Stagger:** the leftmost contact is in the top row (the end next to the MELF, `103` and `W25`). The rightmost contact is in the bottom row (the end next to the `122/112` resistors and the SOIC).
- **Solder tails:** each row has 9 tails, exiting on opposite sides of the housing. Each tail has a round gold test pad beside it: 9 above and 9 below.
- **Pin-1 indicators:** none found. I looked for a triangle or "1" on the housing, a square pad, a silkscreen arrow or a "1"/"18" legend. All the test pads and solder pads look the same.
- **End walls differ:**
  - left end: narrow vertical slot;
  - right end: wider rectangular window with a step at the top corner.
  - This is a polarisation/latch feature, but I can't tell from the photos which end is pin 1.
- The only text near the connector is the degraded white legend `?M41` above its right end.
- **Likely numbering, not confirmed:** Micro-MaTch numbers odd pins in one row and even pins in the other. So pin 1 is either the top-row contact at the left end or the bottom-row contact at the right end. This needs a continuity check or the mating plug's triangle.
- **Ribbon (#20): 18 conductors.**
  - 17 regular grooves at about 24 px spacing between the two edges, measured at 5 heights.
  - The width works out to about 17.5 pitches.
  - The **right-hand edge conductor in #20 has a red tint**: R−G ≈ 50 against ≈ 29 for every other conductor, and the left edge shows none. That is probably a red pin-1 stripe (low–medium confidence).
  - The ribbon twists, and its front-PCB end is not in the photo. So I can't tell which end of the red connector that stripe lands on.
  - Crops: p20_ribbon_top.jpg, p20_ribbon_mid.jpg, p20_ribbon_rightedge.jpg, p20_ribbon_lower.jpg.
- Connector crops: p17_connector_left.jpg, p17_connector_right.jpg, p18_connector_full.jpg, p18_connector_leftend.jpg, p18_connector_rightend.jpg, p01_connector.jpg, e1_connector_region.jpg.

## Extra photos (E1/E2)

- E1 is probably the same board with the fan removed. The sticker digits partly match and the white legend by the connector looks alike. This is not proven.
- E1 made the QFP marking partly legible (`LC75` + 3–4 uncertain glyphs) and showed its pin-1 dot. It also exposed the parts that the fan hid in earlier photos: the 6-pin SOT-23-6, the SOT-23s, the `333`/`103` chips and the second MELF.
- The SOIC and resistor readings match #19.
- No pin-1 silkscreen was found around the connector.
- Tracing nets was not possible (see above).

## Things I could not read

- **QFP line 1:** characters 5–6 (and whether there is a suffix after `A`, e.g. E/W).
- **QFP line 2:** lot/date code.
- **6-pin SOT-23-6 below the fan cutout:** no marking visible.
- **SOT-23 transistors:** markings of 2 SOT-23s (far left of the connector row, and bottom left of the fan cutout). The last character of `W25?` and `6B?`.
- **MELF values:** band direction of the MELF near the connector; all bands of the MELF below the cutout.
- **Arrays:** the 8-pad array at far left, and the beige array right of the cutout.
- **Silkscreen:**
  - the first character of `?M41`;
  - the last character of the PCB number `A2C53100693 0?`;
  - a white mark at the far left of the board (e1_silk_left.jpg; a curled glyph, illegible).
- **Connector:** any pin-1 marking on the connector or PCB. None visible.
