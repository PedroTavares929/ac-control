# Main PCB: MCU / analog-logic area (component side) + solder side

Photos used: component side #21, #22, #30–#37; solder side #38–#50. Crops: `analysis/crops/main_mcu_bottom/` (file name prefix = photo number).
How the crops were made: PIL `exif_transpose`, then native-resolution crops that were rotated, upscaled and contrast-enhanced where needed. The originals were not modified.
Web search: one search for the SOT-23 top-mark "JS". It found nothing conclusive (see "Could not read").

## Parts table (component side; each part counted once)

| Location | Marking verbatim | Package/pins | Identification | Qty | Confidence | Photo# | Crop |
|---|---|---|---|---|---|---|---|
| Centre of board, large QFP | Freescale logo / `MC9S12DG256` / `CPV` / `0L01Y` / `????C0734` (first chars hidden under white paint). Handwritten white paint: `12K7` (over line 4) and `?6K7` (over the logo; first char smeared) | LQFP, **112 pins** (28 per side, hand-counted on the bottom edge) | **Freescale (Motorola) MC9S12DG256, suffix CPV** (C = −40…+85 °C, PV = 112-LQFP). HCS12, 256 KB flash, 2× CAN (MSCAN). Mask set **0L01Y**. Date code 0734 = 2007 week 34 | 1 | High (part no., mask set, package); line 4 prefix unreadable | 36, 30, 35 | p36_mcu_marking.jpg, p36_mcu_lines2-4_x2_ac.jpg, p36_mcu_line4_RminusB.jpg, p36_mcu_line4_saturation.jpg, p30_mcu_marking.jpg, p35_mcu_marking.jpg, p36_mcu_handwritten_top_rot180.jpg, p36_mcu_bottom_pinrow.jpg |
| Right of MCU, 3 stacked wide SOICs | Infineon logo / `TLE 4208 G` / `NP738074.04` / `0724` (identical on all 3; the bottom one is worn but readable) | P-DSO-28 (14 per side) | **Infineon TLE4208G**, quad half-bridge driver (flap motors). Date 0724. *Also in the power/motor agent's area: count once.* | 3 | High | 30, 37 | p30_tle_top.jpg, p30_tle_mid.jpg, p37_tle_bot.jpg |
| Above-left of MCU, row of 3 SOICs | `HC4851A` / ON logo `PAC734` (the 1st reads `HC4851.` / `PAC?34`, 3rd is worn: `HC4851A` / `PAC734`) | SOIC-16 | **ON Semiconductor MC74HC4851A**, 8-channel analog mux/demux with injection-current protection (sensor/pot inputs to the ADC). Date code 734 | 3 | High | 31 (also 30, 35) | p31_hc4851_1.jpg, p31_hc4851_2.jpg, p31_hc4851_3.jpg |
| Lower-left, near board edge / mounting hole | NXP logo / `TJA1054T` / `N7H7K906` / `Hn607381` | SO-14 | **NXP TJA1054T**, fault-tolerant **low-speed CAN transceiver** (ISO 11898-3, 125 kbit/s, VW "comfort" CAN) | 1 | High | 32 (also 33, 21, 22) | p32_tja1054.jpg |
| Lower-left, right of TJA1054T | ON logo `PAB734` / `LM2901D` | SO-14 | **ON Semiconductor LM2901D**, quad comparator. *The blurry SOIC at bottom-left of #30 is this same chip.* | 1 | High | 33 (also 21, 22, 31, 30) | p33_lm2901.jpg, p30_lm2901_bl.jpg |
| Lower-left corner, next to TJA1054T | `L9637D` / ST logo `9738` | SO-8 | **STMicroelectronics L9637D**, **ISO 9141 K-line transceiver**. `9738` read verbatim: could be ST plant digit + 7 + week 38 (2007), or 1997 wk 38. Not resolved | 1 | High (part no.) | 33 (also 21, 22, 32) | p33_l9637.jpg, p33_l9637_ac.jpg |
| Above TJA1054T / LM2901D, row of 3 | `JS` + one small third char (looks like `^`, `t` or `s`); same on all 3 | SOT-23 (3-pin) | Small-signal transistor or diode, **not identified** | 3 | Low | 32, 21 | p32_sot23_x3.jpg, p32_sot23_JS_a.jpg, p32_sot23_JS_text.jpg, p21_sot23_JS.jpg |
| Upper-left of TJA1054T, above the MELF pair | `?25?`: probably `N25`/`W25` plus a 4th char, very faint | SOT-23 | Not identified | 1 | Low (marking itself uncertain) | 32 (21, 22 blurry) | p32_sot23_W25.jpg, p32_sot23_W25_tight180.jpg, p32_sot23_W25_r0.jpg, p21_sot23_W25.jpg, p22_sot23_W25.jpg |
| Left edge, above the previous SOT-23 | Illegible (worn / out of focus) | SOT-23 | Not identified | 1 | – | 31, 22 | p31_sot23_left.jpg, p31_sot23_upper.jpg, p22_sot23_upper.jpg |
| Above MCU, left of the "222" resistor | Metal lid, faint scratch-like marking (`?.0?`-ish, unreadable) | 3-terminal SMD (3 pads per side, ceramic base with metal lid) | Probably the **MCU clock resonator/crystal** (3-terminal = resonator with built-in caps). Frequency **not read** | 1 | Low (type); marking illegible | 30, 35 | p30_resonator.jpg, p30_resonator_ac.jpg, p35_resonator.jpg |
| Bottom edge, left of the red ribbon connector | Logo (triangle/arrow) / `103 K` / `7?86` (probably `7386`/`7366`) | Yellow molded chip, about 3528 size, **no polarity band** | Type left open: 103 = 10 nF if pF code, K = ±10 %. Not called a tantalum (no polarity band, unlike the yellow parts on the right) | 1 | Low | 37, 30 | p37_tant_bottom.jpg |
| Resistor arrays and chip resistors (whole analog/logic area) | Arrays (4×0603 style): `104`, `103`, `472`, `222`, `102`, `223`. Chip resistors: `362`, `822`, `472`, `102`, `104`, `103`, `222` | 0603-array / 0805 / 1206 | Thick-film resistors (100k, 10k, 4.7k, 2.2k, 1k, 22k, 3.6k, 8.2k). There are also unmarked tan capacitor arrays and colour-banded MELF resistors (not decoded) | many (not individually counted) | High (codes) | 30, 31, 33, 35 | (codes visible in the overviews; no dedicated crops) |

**Transceivers:** CAN = **NXP TJA1054T** (low-speed fault-tolerant CAN). K-line = **ST L9637D**. No LIN transceiver was seen in #30–#37. No other bus transceiver was found in this area.

**Unpopulated footprints (component side):**
- 1× SOIC-16, left of the 3× HC4851A (#31, `p31_unpop_soic16.jpg`).
- A 2×4 small-pad array between the TJA1054T and the "362" resistor (#21, #32, #33).
- Several large 2-pad footprints near the top-left board corner (#34).

## Board identifiers (solder side)

- **`A2C53062913 D`**: green solder-mask/silk text, bottom-right edge (#43, `p43_silk_A2C.jpg`). This is a Continental/Siemens VDO style "A2C…" PCB number; the trailing **D** is most likely the revision.
- **`BOTTOM`** and **`KALEX3`**, inside a framed box with a small dot-matrix/date-code field next to KALEX3 (Kalex = PCB maker; 3 = probably plant/layer code). Right edge near the top-right mounting hole (#42, `p42_silk_bottom_kalex_r-90.jpg`).
- **`2.1`**: dark printed text in the open mask area in the upper right (#41, #42; one mark, `p42_silk_21.jpg`).
- **Handwritten, blue/white paint marker:** `B2` next to "BOTTOM". It is written inverted relative to "BOTTOM", so it could also be read as `28`/`82` (#42).
- **Handwritten, white paint marker:** a scribble/word in the centre-right of the board, near two unplated mounting holes (#39, #40, #44, #45, #47, #50). **Illegible** at all rotations (`p45_handwritten_white.jpg`, `p45_handwritten_white_r-60.jpg`).
- MCU top: white paint `12K7` and `?6K7` (see table).

## Solder-side notes

- **No components are mounted on the bottom side.** It has only through-hole joints, vias, round tinned test pads and many **unpopulated, tinned SMD footprints**: 8 DPAK-style tab+2-lead footprints (top-left, #38), two rows of 7 rectangular pads (SOIC-14-like) and 4-pad arrays (lower-left, #48/#49), plus many 0805/1206 pad pairs (`p38_unpop_pads_topleft.jpg`, `p49_unpop_pads_soic.jpg`).
- Large **tinned copper heat-spreader areas** on the right half, with via arrays (under the TLE4208G/power area). Light handling scratches; no discoloration.
- **2×9 = 18-pin ribbon-cable header** at the top edge (#39/#40). The joints are clean. A **red dot** (paint/glue dab) sits beside the right end of the header, probably a pin-1 or inspection mark (`p39_red_dot_header.jpg`, `p40_red_dot_header.jpg`).
- **No burnt or discoloured spots and no lifted pads** were seen on the solder side. **No solder bridges** were seen on the factory joints.
- A **small amber/yellow translucent bead** sits on the left tinned heat-spreader area, beside a 2-hole green island. It is probably a flux or glue droplet, not solder (#40, #41, #44; `p41_yellow_blob.jpg`).
- **Amber flux residue** shows on a few connector joints next to the user's wires, e.g. the upper-row pin above the black wire at group 2 col 7 (`p48_wire_black_g2_c7.jpg`, `p46_flux_connector.jpg`). There is also general lint/fibres on the board.
- Group 4, lower row, column 1 has a visibly **larger/bulkier solder joint** than its neighbours (possible rework, or a different pin). It is not bridged (#45, #47; `p45_wires_g4.jpg`).

### Wires the user soldered on (7 in total, counted in #50)

Position convention: solder-side view, vehicle-connector edge **down**. Connector pin groups are numbered left to right; "lower row" = row nearest the board edge; columns are counted from the left of each group. This view is **mirrored left-right relative to the component side**. No pin numbers or functions are assigned (there is no pin silkscreen on this side).

| # | Wire | Group (pins) | Row / column | Joint check |
|---|---|---|---|---|
| 1 | Red (black visible alongside) | G1 (2×8) | lower row, col 4 | Not bridged. A tiny bright speck (possible solder ball) sits on the mask between this joint and its right neighbour; it does not touch either (`p48_wire_red_g1.jpg`, `p49_wire_red_g1.jpg`) |
| 2 | Black | G2 (2×10) | lower row, col 1 | Not bridged (`p48_wire_black_g2_c1.jpg`) |
| 3 | Black | G2 (2×10) | lower row, col 7 | Not bridged (`p48_wire_black_g2_c7.jpg`) |
| – | – | G3 (2×6) | no wires | – |
| 4 | Black | G4 (2×8, larger pins) | lower row, col 4 | Not bridged, but see the fibres note under #5 |
| 5 | Black with red stripe/edge | G4 | lower row, col 5 (adjacent to #4) | **Can't fully tell.** Thin whitish fibres drape over and between joints #4 and #5. They look like non-metallic lint/insulation fibres, not copper strands. There is a visible gap between the solder fillets (`p45_wires_g4.jpg`, `p47_wires_g4_pair.jpg`, `p44_wires_g1_left.jpg`). Recommend brushing off and checking for continuity |
| 6 | Black (thick) | Power pins at far right: second 2×2 block of large pins (right of an unwired 2×2 block) | upper row (away from edge), left pin | Not bridged. The solder spreads slightly over its pad; the adjacent small via is separate (`p44_wires_power.jpg`, `p43_wires_power_pads.jpg`) |
| 7 | Red (thick) | same block | upper row, right pin | Not bridged |

## Residue / corrosion (component side)

- **Whitish/blue-green smeared deposit** near the top-left board corner, next to the connector housing. It covers one pad of a large unpopulated 2-pad footprint, a via and the surrounding mask, and shows fingerprint-like ridges (one spot, seen in #31 and #34; `p31_residue_topleft.jpg`, `p34_residue_white.jpg`). It could be smeared grease/compound or a corrosion/electrolyte residue; the blue-green tint suggests copper corrosion is possible. It cannot be determined from photos. **Recommend cleaning with IPA and inspecting.**
- **LM2901D:** a small brown/dark dot on the package top near pin 3–4 and one yellowed pin on the upper row (`p33_lm2901.jpg`). Probably a flux/residue spot, not a burn.
- No other burn marks or bulging parts were seen in this area.

## Could not read

- MCU line 4 prefix (`????C0734`): hidden under the white `12K7` paint even with R−B and saturation channels.
- Handwritten `?6K7` on the MCU: first character smeared.
- SOT-23 ×3 `JS?`: third character unclear, and the part is not identified. The web search found no `JS` entry (only J1S/J4S/J5J etc. in the KyteLabs SMD-code list: https://www.qsl.net/dl7avf/charts/smdcode/cj.html).
- SOT-23 `?25?`: uncertain marking, not identified. A third SOT-23 is fully illegible.
- Resonator/crystal marking and frequency.
- `103 K` yellow part: second line `7?86`; type undetermined.
- Two yellow tantalum-style caps (with orange polarity band) at the right edge of #30 / top-right of #37: markings partially seen as `476?`-like / `?20?` but **not reliably readable** (`p30_tant_right.jpg`, `p37_tant_topright.jpg`). They are in the power agent's area.
- White handwriting on the solder side: illegible.
- Colour-banded MELF resistors: not decoded.
