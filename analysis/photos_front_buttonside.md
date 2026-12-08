# Front PCB, button/LED side: component identification from photos

Sources: pan photos #04 to #16 (`fotos/01_placas/PXL_20261205_1226*.jpg`) and the extra overview **E3** (`fotos/02_placa_frontal/PXL_20261205_125023842.MACRO_FOCUS.MP.jpg`).
Crops are in `analysis/crops/front_buttonside/`.

## Orientation and coverage (read this first)

- **The pan photos are rotated 180° relative to E3.** In E3, the "TOP" silkscreen is at the top left and "22K7" is at the bottom centre. In the pan, "22K7" is at the top.
- **The pan (#04 to #16) covers only about 2/3 of the board:** the lower two LCD-strip rows and the 22K7/resistor area, as E3 shows them. The top row of E3 (4 switches, the upper LCD strips, the 4-cavity black part, the semicircular cutout, the DataMatrix label) appears **only in E3**. All totals below are counted from E3 and checked against the pan.
- Positions are given as E3 native pixel coordinates (x, y), with E3 at 4080×3064 after exif_transpose. The board spans roughly x 340 to 3580 and y 800 to 2280.
- I made a translation mosaic of the pan to de-duplicate parts (scratchpad only). It matched E3.

## Parts table

| Location (E3 x,y) | Marking | Package | Identification | Confidence | Photo# | Crop |
|---|---|---|---|---|---|---|
| Group A, vertical chips in a row, y≈1880, x≈2207 | `102` | chip resistor, larger of the two sizes on the board (1206 assumed, not measured) | 1 kΩ | high (marking) | #06, #05, #13, #14, E3 | p06_resgroupA_rot90cw.jpg |
| Group A, x≈2304 | `681` (mounted 180°, so it reads "189" if taken upright) | chip, ~1206 | 680 Ω | high | #06, #14 | p06_561_681_zoom_cw.jpg, p06_resgroupA_rot90ccw.jpg |
| Group A, x≈2354 | `561` | chip, ~1206 | 560 Ω | high | #06 | p06_561_681_zoom_cw.jpg |
| Group A, x≈2403 | `112` | chip, ~1206 | 1.1 kΩ | high | #06 | p06_resgroupA_rot90ccw.jpg |
| Group A, x≈2450 | `112` | chip, ~1206 | 1.1 kΩ | high | #06 | p06_resgroupA_rot90cw.jpg |
| Group B (3 horizontal chips with round gold test pads on both sides), x≈1961, y≈1919/1959/1999 | `122`, `102`, `152` (pan top→bottom; E3 order reversed) | chip, smaller size (0805 assumed, not measured) | 1.2 kΩ, 1 kΩ, 1.5 kΩ | high | #06, #07, #13 | p06_groupB_122_102_152_zoom.jpg, p06_groupB_row3_rot180.jpg |
| Single chip next to group B, (1787,1959) | `152` | chip, ~0805 | 1.5 kΩ | high | #06, #13 | p06_152_single.jpg |
| Vertical chip, (1714,1887) | `621` | chip, ~1206 | 620 Ω | high | #06, #07, #13 | p06_621_upright.jpg |
| Vertical chip next to centre MELF, (1469,1880) | `681` | chip, ~1206 | 680 Ω | high | #07, #08, #12, #13 | p08_M2_MELF_and_681.jpg |
| MELF "M1" with 2 empty square pads beside it, (2800,1884) | bands: red, brown, black, red, blue, brown | cylindrical MELF, opaque pale-green lacquer body, metal end caps (size not measured; my scale estimates disagreed) | **162 Ω ±1 %, TC 50 ppm/K** (read from the brown end: brown-blue-red = 162, black = ×1, wider gap, brown = ±1 %, red = 50 ppm/K) | medium | #04, #05, #14, #15, #16 | p04_M1_MELF_raw4x.jpg, p15_M1_MELF_raw4x.jpg |
| MELF "M2" next to the 681 chip, (1571,1889) | same bands | MELF, same type | 162 Ω ±1 %, 50 ppm/K | medium | #07, #08, #09, #12, #13 | p08_M2_MELF_raw4x.jpg, p08_M2_MELF_and_681.jpg |
| MELF "M3" with 4 empty square pads around it, (1169,1891) | same bands, read in mirror order | MELF, same type | 162 Ω ±1 %, 50 ppm/K | medium | #08, #09, #10, #11, #12 | p08_M3_MELF_raw5x.jpg, p08_M3_MELF.jpg |
| 16× tactile switch | embossed on the metal cover: `5`, `1`, `G`, `0/6` (or "06"/"90") | SMD tactile switch (size not measured), metal cover, beige round plunger, 4 gull-wing tabs plus side tabs | tactile pushbutton; maker/part not identifiable from these marks | high (type) / low (part) | all | p04_tact_switch_markings.jpg, p04_leftend_S1_S2_LEDs_white.jpg |
| 26× small LED, 2-lead | none | PLCC-2 / TOPLED-style, cream body, round lens, small chip visible | indicator/symbol LED, colour unknown while unlit | medium | all | p04_amber_TOPLED_zoom.jpg |
| 2× small LED, 2-lead, **white** (576,1716) and (2886,1694) | none | PLCC-2, flat yellow phosphor fill | **white LED** | high | #04, #10, #11, #15, #16, E3 | p04_white_LED_zoom.jpg |
| 9× LED, 4-lead | none | PLCC-4, white body, single chip | LCD backlight LEDs (they sit between the LCD strips, under where the glass goes) | medium (function) | #04 to #10, E3 | p04_PLCC4_bottomLED_zoom.jpg |
| Chip on the PCB "tongue" inside the semicircular cutout, (1961,1073) | illegible/unmarked | small 2-terminal chip (0603/0402 class) on an isolated PCB finger | the placement is typical of an **air-temperature sensor (SMD NTC)** in an aspirated opening. NOT confirmed (no marking) | low | E3 only | e3_connector_cutout_tongue.jpg, e3_tongue_part_zoom.jpg |
| Black 4-cavity part next to the cutout, (≈1780,890) | none visible | black plastic body with 4 square openings, mounted on a diagonal (~30°) **diagonal footprint**: E2 (other side) shows a matching diagonal row of 4 plated holes, so the angle is by design | probably a small 4-way socket/connector (through-hole). Exact identity unknown | low | E3 (+E2) | e3_4pin_black_part_zoom.jpg, e3_connector_cutout_tongue.jpg, e2_otherside_cutout_diagonal_pads.jpg |
| 3 pairs of large tinned pads (≈(1066,2080), (1673,2075), (2857,2060)), plus the empty square pads at M1/M3, plus 4 round gold pads near "TOP" | n/a | unpopulated footprints / contact pads | unpopulated (assembly option, or spring/bulb contacts) | medium | #04, #06, #08, #11, #12, #15, E3 | e3_tile_r2c2.jpg, e3_tile_r2c3.jpg |
| Pairs of small rectangular pads flanking a hole, ≈(1680,1080) and (2240,1080) | n/a | pad pair around a hole | unknown (mechanical/light-pipe or contact feature) | low | E3 | e3_connector_cutout_tongue.jpg |

I found no other chip resistors, ICs, diodes or transistors on this side. The 11 chip resistors and 3 MELFs above are all the marked passives I found. Basis: the lower ~2/3 of the board was checked in pan tiles at ~0.7× native scale. The top third was seen only in E3, which has lower resolution.

## Resistor code list (de-duplicated, 11 chips)

| Code | Decoding | Value | Qty | Where |
|---|---|---|---|---|
| 112 | 3-digit: 11×10² | 1.1 kΩ | 2 | group A |
| 561 | 56×10¹ | 560 Ω | 1 | group A |
| 681 | 68×10¹ | 680 Ω | 2 | group A (mounted 180°); next to MELF M2 |
| 102 | 10×10² | 1 kΩ | 2 | group A end; group B middle |
| 122 | 12×10² | 1.2 kΩ | 1 | group B |
| 152 | 15×10² | 1.5 kΩ | 2 | group B; single chip beside group B |
| 621 | 62×10¹ | 620 Ω | 1 | next to group B |

- No 4-digit codes, no EIA-96 codes and no R-notation codes on this side.
- Rotation ambiguities I resolved:
  - The group-A "189"/"681" chip: glyph orientation, plus 189 is not a valid code, so 681.
  - "102" vs "201": the flat base of the "2" is at the bottom, so 102.
  - "152" vs "251": read rotated 180°, so 152.

## MELF / glass check

- All 3 cylinders have an **opaque pale-green lacquer body with metal caps and 6 colour bands**. They are painted thin-film MELF resistors, Vishay/Beyschlag style.
- **None looks glass-bodied.** No transparent body and no visible inner element, so I found no candidate glass NTC among the MELFs.
- Bands were measured from pixel colour profiles:
  - The 2nd band from the red end is brown (R>G>B, about h 24°), not black. Black is neutral and darker. This is clear on M1 in #04, and only ambiguous (olive) on M3.
  - The widest gap is between the black band and that brown band. That is the IEC 60062 multiplier→tolerance gap, so the code is read from the brown end.
- Result: **162 Ω, ±1 %, 50 ppm/K** for all three (medium confidence). An ohmmeter settles this immediately: 162 Ω vs 21 kΩ.
- The alternative reading from the red end, 21.0 kΩ ±0.25 % with a 100 ppm/K band, is less likely: it is a non-standard spacing and an odd tolerance/TC pair.

## Counts (from E3, cross-checked with the pan mosaic)

- **Tactile switches: 16.**
  - Top row (E3 y≈1030 to 1080): 4.
  - Middle: 2, the columns at x≈1380 and 2533.
  - Lower row (y≈1670 to 1710): 8, as pairs at the left end, the centre and the right end, plus the 2 columns.
  - Bottom (y≈2075): 2.
  - The pan sees 12 of them. The 4 top-row switches appear only in E3.
- **2-lead small LEDs: 28** (26 coloured/unknown plus 2 white). The pan sees 18 of them. Nearly every switch has 1 or 2 LEDs next to it (indicator plus symbol backlight).
- **White LEDs: 2.** One is beside each outer switch pair in the lower row (E3 (576,1716) and (2886,1694); pan #04 right of S2, #10). They are clearly different: flat yellow phosphor fill, not a lens with a small chip.
- **PLCC-4 LEDs: 9.** They form 3 groups of 3 (left, centre and right LCD columns), each sitting between an upper and a lower LCD strip.
- Method: I enumerated every part on ruled 0.7× views of E3 (both halves), then checked the overlap against a SIFT-aligned mosaic of #04 to #16.
- Audit image: **e3_count_annotated.jpg**. It is E3 with numbered markers: S1 to S16 (magenta) for the switches, L1 to L28 (cyan) for the 2-lead LEDs (L10 and L24 are the white ones), and B1 to B9 (yellow) for the PLCC-4 LEDs. Every marker lands on a part, and no switch or LED is left unmarked.

## LCD contact pad strips

- **6 strips in 2 rows × 3 columns:**
  - Left column: upper 15 pads, lower 15 pads.
  - Centre column: upper **4** pads, lower **4** pads. The soldermask-free band is long, but only 4 pads sit in its middle.
  - Right column: upper 15 pads, lower 15 pads.
  - Total: **68 pads.**
- Pads are rectangular, gold (ENIG) and clean. Each one goes to a via just below it.
- Each strip sits on a soldermask-free laminate band, where an elastomeric (zebra) connector presses. The band is uniformly brownish-tinted (normal, not a burn).
- Each strip has 2 long slots plus a small rectangular hole for the LCD frame clips.
- Interpretation (medium-low): the 3 PLCC-4 backlight LEDs between each upper/lower strip pair suggest **one LCD glass per column, contacted on both long edges**. That gives about 30 contacts each for the left and right displays (for example 4 COM × ~26 SEG ≈ 100 segments, or 3 COM × 27 SEG), and 8 contacts for the small centre display.
- The other reading is 6 separate small LCDs (15/4/15 per row). I can't settle this without the LCD glass.

## Silkscreen, labels, numbers

- `TOP`: E3 top left (e3_tile_r1c1_topleft.jpg).
- `ЯU KCE ?V-0` / `94V-0 F2`: the UL Recognized mark, KCE (PCB fabricator) and the 94V-0 flammability rating. E3 (1340-1600, 870-960); crop e3_silk_UL_KCE.jpg. Medium confidence on the exact characters.
- `22K7`: bottom centre near resistor group B (E3 ≈(1876,2150); pan #06, #12, #13). In RKM notation this is 22.7 kΩ, but no part sits next to it with that value, so its meaning is unknown.
- Copper/silk box at the top right: `3557?4?` (mostly illegible); e3_silk_topright_box.jpg.
- White label with DataMatrix: `532 16 1820`; e3_label_datamatrix.jpg. Very likely the same label/number as on the other side in E1/E2.

## Damage / suspicious areas

Inspection basis:
- Lower ~2/3 of the board: native-resolution 2×2 sweep tiles of #04, #07, #10 and #13 (sweep_p*.jpg, ~0.69× native), plus the targeted crops listed in this report.
- Top third: **E3 only**, which is lower resolution, so small defects there could be missed.

Findings:
- **Soldermask scuff/abrasion** next to the LED beside the centre-pair switch (E3 L28, right of switch S16), extending toward the group-A `102` chip. This is roughly E3 (2220-2300, 1720-1800), and it is not resolvable in E3 itself.
  - Seen in pan #05, #06, #07, #13 and #14. Crops: p06_soldermask_scratch_left_of_S6.jpg, p14_soldermask_scratch_left_of_S6.jpg, p07_soldermask_scuff_zoom.jpg, p05_soldermask_scuff_zoom.jpg, sweep_p13_r1c0.jpg, e3_scuff_area_near_L28_102.jpg.
  - Whitish flakes of abraded mask sit over a few traces near a via. In #07 the traces look continuous under the flakes, with no cut and no exposed copper visible, and there is no discolouration.
  - It looks cosmetic. Still worth a continuity check on those traces.
- **Small soldermask nick with exposed copper** (~0.5 mm, copper/brown coloured) on a copper fill between LEDs L7 and L9, at about E3 (1540,1495). Seen in #07 (p07_dark_speck_near_trace.jpg, sweep_p07_r1c1.jpg) and faintly in E3 (e3_speck_area_between_L7_L9.jpg). It looks mechanical (a nick), not a burn. Low risk.
- Fine white specks/scratches around the left-end switches (#04, sweep_p04_r1c1.jpg, p04_leftend_S1_S2_LEDs_white.jpg). Debris or cosmetic. There is also a faint scratched mark ("C?L") left of a switch in the same tile.
- Rough/frayed board edge at the outer left end in #04 (sweep_p04_r1c0.jpg). This looks like a depaneling breakaway-tab remnant, which is normal.
- In the inspected areas I found **no burnt marks, no charred or discoloured components, no corrosion on the LCD pads (clean gold), and no lifted pads**.
- The ribbon/FFC connector is on the other side (the red connector in E1/E2), so any reversed-insertion damage would show there or on the chip side, not here.

## Could not read

- The marking of the chip on the cutout tongue (no legible marking; e3_tongue_part_zoom.jpg).
- Any marking on the black 4-cavity part.
- The meaning of the switch cover embossing (`5`, `1`, `G`, `0/6`), so no switch part number.
- LED part markings: none visible, and colour can't be determined while unlit.
- The full text of the top-right copper box (`3557?4?`).
- Exact package sizes, which are estimated only from relative scale (low confidence).

## Extra photo (E3)

- E3 is a full overview of the button side. It shows that the pan covers about 2/3 of the board, and that the pan is rotated 180° relative to E3.
- From E3 I took the totals (16 switches, 28+9 LEDs, 6 LCD strips/68 pads), the positions of the 3 MELFs and the 11 chip resistors (all in the lower band around "22K7"), and the parts outside the pan's coverage: the cutout tongue chip, the black 4-cavity part, `TOP`, the UL/KCE text, the DataMatrix label and the top-right box.
- E1 and E2 (other side), at a glance only: 12 oval gold contact pads, a red multi-pin connector, a QFP MCU, an SO IC, and the same semicircular cutout with the tongue going through the board. There is also a diagonal row of 4 plated holes next to the cutout, which is the footprint of the skewed black 4-cavity part (e2_otherside_cutout_diagonal_pads.jpg).
- E3 crops: e3_count_annotated.jpg, e3_scuff_area_near_L28_102.jpg, e3_speck_area_between_L7_L9.jpg, e3_tile_r1c1_topleft.jpg, e3_tile_r1c2.jpg, e3_tile_r1c3.jpg, e3_tile_r1c4_topright.jpg, e3_tile_r2c1_bottomleft.jpg, e3_tile_r2c2.jpg, e3_tile_r2c3.jpg, e3_tile_r2c4_bottomright.jpg, e3_connector_cutout_tongue.jpg, e3_tongue_part_zoom.jpg, e3_4pin_black_part_zoom.jpg, e3_silk_UL_KCE.jpg, e3_label_datamatrix.jpg, e3_silk_topright_box.jpg.
