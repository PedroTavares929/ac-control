# Main PCB: overview, connector, power and motor-driver area (photos #20-#29)

Method: originals were opened with PIL and EXIF-transposed. Native-resolution crops were taken and upscaled 1.5-4x (LANCZOS); some crops also use grayscale with autocontrast or equalize. All crops cited are in `analysis/crops/main_power/`. "?" marks an unreadable character. Orientation terms (left, right, top, bottom) follow photo #20: vehicle connectors along the top edge, ribbon cable exiting at the bottom centre.

Web searches were used only to decode SMD codes, as allowed. "JS" was checked against BAS21 datasheets (Diodes Inc., others) and confirmed as the BAS21 code. "W25" returned only one weak, non-authoritative lead. "S4" with the Vishay logo was not resolved.

## Parts table

| Location | Marking verbatim | Package/pins | Identification | Qty | Confidence | Photo# | Crop |
|---|---|---|---|---|---|---|---|
| Centre, 3 stacked ICs beside MCU (motor drivers) | `Infineon` (logo) / `TLE 4208 G` / `NP738074.04` / `0724` | DSO-28 (14 leads per side, counted) | Infineon TLE4208G, dual half-bridge (DC motor/flap) driver, date code 0724 | 3 | high (top two). The third (nearest the ribbon) has a faint marking and reads `Infineon` / `TLE ?208 G` / `NP738074.?4` / `0724` | 24, 29, 23, 20 | p24_U_TLE4208_a.jpg, p24_U_TLE4208_b.jpg, p24_U_TLE4208_c.jpg, p29_U_TLE4208_c.jpg, p23_U_TLE4208_c.jpg, p24_TLE4208_b_leads.jpg |
| Right of TLE4208s, beside the 220 uF can | none legible on body. Ejector-pin dimple reads `M60`. Faint `BH?..` near one corner | TO-263-7 (D2PAK-7), 7 full leads | Not identifiable. The dimple text is a mould mark, not a part number | 1 | illegible | 25, 29 | p25_U_M60_TO263-7.jpg, p25_U_M60_body_eq.jpg, p29_U_M60_body_eq.jpg, p29_U_M60_body_rot90.jpg |
| Right power section, next to MELF resistors | body illegible. Dimple reads `T31`. Faint traces at the bottom edge are unreadable | TO-263-7 (6 leads + centre lead trimmed to a stub) | Not identifiable | 1 | illegible | 26, 27, 20 | p26_U_T31_TO263-7.jpg, p26_U_T31_body_eq.jpg, p27_U_T31_body.jpg, p27_U_T31_text_rot180.jpg, p20_U_T31_body.jpg |
| Right power section, left of T31 | `L7?05AB?T` (could be `L7805ABD2T`) / `??L5 VH` / `?MN 737`. ST logo, dimple `B 03`, e3 mark | D2PAK (TO-263-3), 2 leads + tab, centre lead cut | Probably ST L7805ABD2T, 5 V linear regulator | 1 | medium-low | 26, 27 | p26_U_ST_D2PAK.jpg, p26_U_ST_D2PAK_text.jpg, p27_U_ST_D2PAK_text.jpg |
| Bottom-right corner, next to the mounting hole | `S 0737` / `BSP452` | SOT-223 (3 leads + tab) | Infineon (Siemens "S" logo) BSP452, smart high-side power switch, date 0737 | 1 | high | 26, 27 | p26_U_BSP452_SOT223.jpg |
| Bottom-right, left of BSP452 | mostly illegible: `…8A` plus a partial clover logo (same style as the Vishay logo on the S4 diode) | 2-terminal power package: small lead on one side, large body/tab | Unidentified. Could be a TVS or rectifier, but this is not confirmed | 1 | low/illegible | 26, 27, 20 | p26_U_DPAK_brown_lump.jpg, p27_U_DPAK_brown_lump.jpg, p27_U_DPAK_text_ac.jpg, p26_U_DPAK_text_ac.jpg |
| Top, between the 220 uF can and the unpopulated pads | `S4` / `79A`, cathode band, Vishay General Semiconductor clover logo | DO-214 style (SMB/SMC class), 2 terminals | Vishay GS diode, type code "S4", lot/date "79A". Exact type not decoded (web search inconclusive) | 1 | medium (marking), low (type) | 29, 25, 20 | p29_D_S4_79A.jpg, p29_D_S4_79A_rot180.jpg |
| Top centre, beside TLE4208 #1 | `92P` / `220` / `35V`, oval logo, cross vent, negative stripe | SMD aluminium electrolytic (V-chip, can on plastic base) | 220 uF 35 V electrolytic. Maker not identified (oval logo) | 1 | high (value) | 29, 24, 25, 20 | p29_C_elko_220u35V.jpg, p29_C_elko_rot.jpg |
| Below the 220 uF can (smaller) | `474E` / `90133` (or `70133`) | Tantalum, small case (A/B), polarity band | 0.47 uF tantalum. "E" is probably the 25 V code (AVX/Kemet convention) | 1 | medium | 29, 24, 25 | p29_C_tant1.jpg, p24_C_tant1.jpg, p25_C_tant1.jpg |
| Below the above (larger) | `476A` / `?2BP2` | Tantalum, larger case (B/C), polarity band | 47 uF tantalum. "A" is probably the 10 V code | 1 | medium | 24, 29 | p24_C_tant2.jpg |
| Left of the ribbon connector, under MCU | logo (triangle over circle) / `103K` / `7386` (or `7366`) | Yellow moulded SMD block, no polarity band | 10 nF +/-10 % capacitor (probably a film capacitor, not tantalum). Maker not identified | 1 | medium (value) | 23, 24, 29 | p23_C_tant3_103K.jpg |
| Lower centre-right | `LM2902D` (the 6th char, which separates 2901 from 2902, reads clearly as `2`) / ON logo `PAC735` | SO-14 | ON Semiconductor LM2902D, quad op-amp | 1 | high | 25, 26 | p25_U_SO14_LM2902.jpg |
| Lower centre-right, left of LM2902 | `2?03` / ST logo `E7?3?` | SO-8 | Probably ST LM2903 (dual comparator, marked "2903") | 1 | low | 25, 26, 29, 20 | p25_U_SO8_right_ga.jpg (primary, upright), p25_U_SO8_right.jpg (saved upside down), p26_U_SO8_right.jpg, p29_U_SO8_right.jpg |
| Lower centre-right | `JS?` (3rd glyph looks like `p`/`t`/`r`. It is not a 2/3/4, so this is not the dual JS2/JS3/JS4 variant) | SOT-23 | BAS21 switching diode (code "JS" confirmed by web search) | 1 | medium-high | 25, 26 | p25_Q_sot23_d.jpg |
| Lower centre-right | `W25` + small `≈`-like mark. The upright orientation was checked against the 180-degree view, and `W25` is the correct reading | SOT-23 | Unconfirmed. One weak, non-authoritative chart lead points to PDTC123JT (digital transistor). Not verified | 1 | low | 26 | p26_Q_sot23_M25_rot180.jpg (file name says M25 but the marking reads W25) |
| Lower centre-right | no readable marking | SOT-23 | unidentified | 3 | illegible | 25, 26 | p25_Q_sot23_a.jpg, p25_Q_sot23_b.jpg, p25_Q_sot23_c.jpg, p25_area_sot23s.jpg, p26_area_sot23s.jpg |
| Left area (row of 3 SOT-23) | `JS?` (each, 3rd glyph not 2/3/4) | SOT-23 | BAS21 | 3 | medium-high | 21, 22 | p21_Q_sot23_JS_x3.jpg |
| Left area | `?A1041T` (could be `TJA1041T`) / `N7H7K906` / `HnG07381`, partial NXP/Philips logo | SO-14 (7 leads per side visible) | Probably NXP TJA1041T, high-speed CAN transceiver | 1 | medium | 21, 22 | p21_U_SO16_left.jpg |
| Left area, bottom | `LM2?0?D`. A mould pit covers the 4th char; the 6th char (which separates 2901 from 2902) is not clearly readable / ON logo `PAB734` | SO-14 | ON Semi LM290xD: LM2901D (quad comparator) or LM2902D (quad op-amp), **undetermined** | 1 | medium (family), undetermined (type) | 21, 22 | p21_U_SO14_LM2901.jpg, p22_U_SO14_LM2901.jpg |
| Left area, bottom-left | `L?M2?0?` / ST logo `9?38` (or `?738`) | SO-8 | ST LM29xx family (maybe LM2904/LM2903). Not certain | 1 | low | 21 | p21_U_SO8_left.jpg |
| Row of 3 SO-16 under the connectors (left of the resonator, above-left of the MCU) | Rightmost: `HC4851A` / ON logo `PAC?94`, white pin-1 bar. The other two show only the same white pin-1 bar and a fragment `H?`/`b?` at the same text position (seen from #21) | SO-16 (8 leads per side, counted in #20) | Rightmost: ON Semi MC74HC4851A, 8-channel analog mux (high). The other two are probably the same type, but only a fragment is visible (low) | 3 (1 read + 2 partial) | high / low | 23, 21, 20 | p23_U_SO16_HC4851.jpg, p20_U_3xSO16_row.jpg, p21_U_SO16_row_1_end.jpg, p21_U_SO16_row_2_end.jpg, p21_U_SO16_row_3_end.jpg |
| Above MCU | faint `?Ypc?` on metal-lid 3-pad part | 3-pad SMD resonator/crystal | Ceramic resonator or crystal (MCU clock). Marking unreadable | 1 | low | 23 | p23_X_crystal.jpg |
| MCU (centre-left), covered by the other agent | Freescale logo / `MC9S12DG256` / `CFV` / `0L01Y`? / `…734`?. Separate hand ink: `12K7` and a scribble/signature | QFP (about 112 pins, not counted) | Freescale MC9S12DG256 (HCS12) | 1 | high (part number) | 21, 22, 23 | p23_U_MCU_text.jpg |
| Top-left corner of #21/#22 (left of the SO-16 row) | marking blurred, illegible | SOT-23-class small part | unidentified | 1 | illegible | 21, 22 | p21_Q_topleft_sot.jpg, p22_Q_topleft_sot.jpg |
| Far left edge, top-left (in #20 only) | not read | small ICs/SOT parts at the far-left edge, out of frame in #21-#29 | see other agent / photos #30+ | ? | - | 20 | p20_left_half.jpg |
| Power section, right edge | colour bands only (not decoded) | MELF resistors | resistors (shunt/series) | 4 (plus about 6 more MELFs at left/top-left) | n/a | 26, 27, 20 | p20_right_half.jpg |

Unpopulated power footprints: there are 5 large tab footprints, each with a 7-finger lead comb, in the TO-263-7 style.
- Two are below the connectors, next to the M60 part, and carry yellow residue.
- Three are at the upper right and are clean.
- Several small SMD pad pairs around them are also empty.

All of this looks like variant/option positions (see Damage/residue). Crops: p25_residue_yellow_pads.jpg, p26_clean_unpopulated_pads.jpg, p20_right_half.jpg.

## Connectors

### Ribbon connector (main board)
- **Connector:** a red IDC-type socket on the bottom edge, centre (photos #20, #23-#25, #29).
- **Cable:** the brown ribbon is pressed in and covers the whole socket face. Rows, contact count, silkscreen and pad-1 marks are **not visible** in any of #20-#29. No triangle is visible on the visible red housing ends; the right end (#25) shows only a latch/polarisation moulding.
- **Conductor count: 18.**
  - Cross-check: cable width / conductor pitch is about 17.3-17.5 in both #29 (edges about 1317-2404 px, pitch about 62.8 px) and #24 (pitch about 87 px). This fits 18 conductors slightly foreshortened at the curved edges and rules out 17.
  - Note: `p29_ribbon_count.jpg` shows only 17 red ticks because the leftmost conductor was not ticked. There are 18 bright bands.
  - Counted from intensity profiles across the cable in #29 (17 inter-conductor grooves, so 18 conductors) and #24 (18 ridges, the last one foreshortened by the cable curvature).
  - Confirmed by eye in #20: 18 ridges at the connector entry.
  - Crops: p29_ribbon_count.jpg, p24_ribbon_count.jpg, p20_ribbon_connector.jpg, p24_ribbon.jpg, p29_ribbon.jpg.
- **Inference only (not observed):** an 18-way IDC suggests a 2x9 contact socket (dual row). The physical rows and pin 1 must be checked with the cable unplugged.
- **Behind the socket:** the PCB behind the socket shows two 0603 resistors and several vias. No PCB header is visible; the socket probably sits over pads or pins hidden under the red housing (p24_ribbon_header_area.jpg, p29_ribbon_header_area.jpg).

### Vehicle connectors (top edge, #20)
One continuous black housing block with **5 cavities**, left to right (p20_conn_left.jpg, p20_conn_left_ac.jpg, p20_conn_right.jpg, p20_conn_mid_ac.jpg):

| Cavity | Pins | Notes |
|---|---|---|
| A | 2 x 7 = **14** small pins | |
| B | 2 x 10 = **20** small pins | |
| C | 2 x 6 = **12** small pins | |
| D | 2 x 8 = **16** larger flat pins | |
| E | power connector, **5 blades** | Top row: 2 blades with an empty/dark slot between them. Bottom row: 3 blades. Possibly 6 positions with 1 unused |

- Total visible: 62 signal pins + 5 power blades.
- Pin counts are as visible from the front. Positions may exist that are unpopulated or hidden in shadow.
- Red/black bench wires run behind the board at the top (#20, #28). Their attachment point is not visible in these photos.

## Labels / stickers
- White DataMatrix label at top right (#20, #27, #28). The human-readable text is **`531892750`** (p28_label_datamatrix.jpg).
- Silkscreen reads `TOP` near the right mounting hole (#26/#27).
- The MCU carries ink `12K7` and a hand-drawn scribble/signature (#21-#24).

## Damage / residue / suspicious areas

1. **Two unpopulated TO-263-7 tab pads below the connectors carry amber-yellow residue** (#20, #25-#28; p25_residue_yellow_pads.jpg, p25_residue_yellow_pad_left_zoom.jpg).
   - **Appearance:** a glassy, crazed (cracked) film over tinned pads, the typical look of hardened rosin flux. The pad centres are dull and matte with an irregular rounded outline. The adjacent 7-finger combs have slight yellow between the fingers.
   - **Comparison:** the three other large footprints at upper right are clean, flat-tinned and free of residue (p26_clean_unpopulated_pads.jpg). No torn pads, lifted copper or solder balls are visible.
   - **Open question:** factory-unpopulated with flux left over, or parts removed/reworked? The photos do not settle it.
2. **Granular, cauliflower-like deposit on the upper terminal solder joint of the unidentified 2-terminal power part beside BSP452** (#20, #26, #27; p26_damage_lump_on_terminal.jpg, p27_damage_lump_on_terminal.jpg, p20_damage_lump_on_terminal.jpg).
   - **Appearance:** light-brown/grey crystalline nodules, about 1.5-2 mm, sitting on and above the fillet and onto the pad edge. Thin whitish branching streaks lie on the solder mask just beside it.
   - **Possible causes:** corrosion product, solder dross or contamination. The streaks could be residue, fibres or migration/dendrites.
   - **Rating:** the most suspicious spot in this region. Inspect under a microscope, and check this joint and part for continuity or short.
3. **Whitish frosted haze on the solder mask near the bottom edge** in the lower centre-right SOT-23/SO-14 area (#25, #26; p26_area_sot23s.jpg, p25_area_sot23s.jpg). It looks like a cleaning/flux residue film or moisture bloom. No corrosion of pads is visible in the photos.
4. **Very dark area of PCB directly above the ribbon connector** (#20, #24, #25, #29; p24_ribbon_header_area.jpg, p25_dark_area_above_ribbon.jpg, p20_dark_area_above_ribbon.jpg).
   - **For shadow:** traces and vias stay visible inside it, there is no surface texture or char, and the darkening also covers the lower half of the adjacent TLE4208 body. Other parts in the same photos also cast shadows toward the top of the frame, which fits the cable/socket casting this one. This makes it most likely a **shadow cast by the raised ribbon cable/connector**.
   - **Status:** not confirmed as charring. Re-check with the ribbon unplugged and with side lighting.
5. **Not damage, for reference:**
   - small mould void/pit on the left LM290xD body (#21/#22)
   - green breakout-tab stub at the right board edge (p26_green_blob_board_edge.jpg)
   - normal grainy lead-free-looking fillets on the TLE4208 leads (p24_TLE4208_b_leads.jpg).

## Could not read
- The M60 TO-263-7 body marking (only a faint `BH…`) and the T31 TO-263-7 body marking. Both are laser marks with very low contrast; the dimple codes are not part numbers.
- The 2-terminal power part beside BSP452 (only `…8A` and a partial logo).
- 3 of the 5 SOT-23s in the power area (no visible marking).
- The 3-pad resonator/crystal above the MCU.
- The right SO-8 first line (`2?03`) and the left SO-8 (`L?M2?0?`) are only partly readable.
- The 6th character (2901 vs 2902) of the left LM290xD. The right one reads LM2902D.
- Two of the three SO-16s in the row under the connectors (fragments only) and the small part at the top-left corner of #21/#22.
- The ribbon connector's contact rows and pin-1 markings (hidden by the seated cable).
- Parts at the far-left edge visible only in #20 (not covered by #21-#29).
