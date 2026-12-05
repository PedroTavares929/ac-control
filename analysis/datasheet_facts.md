# Datasheet facts: LC75854, HEF4894B, ESP32, SN74LVC245A, CD4050B

Every fact below was read from the PDFs in `../datasheets/`. Page numbers are PDF page indexes. In the LC75854 file the PDF index equals the printed "No. 5066-N/25" number.

File tags used in citations:
- **LC** = LC75854_Sanyo.pdf (ENN5066B, Oct 1999)
- **HEF** = HEF4894B_Nexperia.pdf (Rev. 10)
- **ESP** = ESP32_Espressif.pdf (v5.3)
- **WROOM** = ESP32-WROOM-32E_Espressif.pdf (v2.1)
- **LVC** = SN74LVC245A_TI.pdf (SCAS218X)
- **CD** = CD4050B_TI.pdf (SCHS046L)

Items marked **[derived]** are arithmetic or a reading of a figure, not a sentence in the PDF. Items marked **not stated in datasheet** were searched for and not found.

---

## A. LC75854E / LC75854W

### A.1 Pinout and packages

- E and W share one pin-assignment drawing, labelled "LC75854E, 75854W" (Top view). The pin-function table also has a single "Pin No." column. **The E and W pin numbers are identical.** (LC p.5, p.6)
- Pins 1–16: P1/S1, P2/S2, P3/S3, P4/S4, S5 … S16. (LC p.5)
- Pins 17–39: S17 … S39. (LC p.5, p.6)
- Pins 40–43: COM1, COM2, COM3, COM4. (LC p.5, p.6)
- Pins 44–49: KS1/S40 (44), KS2/S41 (45), KS3–KS6 (46–49). (LC p.5, p.6)
- Pins 50–54: KI1–KI5. (LC p.5, p.6)
- Pins 55–64: TEST 55, VDD 56, VDD1 57, VDD2 58, VSS 59, OSC 60, DO 61, CE 62, CL 63, DI 64. (LC p.5, p.6)
  - **Pin 56 = VDD, 59 = VSS, 61 = DO, 62 = CE, 63 = CL, 64 = DI, in both packages.** (LC p.5, p.6)
- VDD1 and VDD2 are the inputs for the external 2/3 and 1/3 LCD bias voltages. Leave them open if unused. For 1/2 bias they must be tied together. (LC p.6)
- TEST "must be connected to ground". (LC p.6)
- If unused: CE/CL/DI → GND, OSC → VDD, KI → GND, outputs open. (LC p.6)
- **There is no INH pin and no VLCD pin.** The LCD drive comes from VDD through an internal divider to VDD1/VDD2 (Figure 1). (LC p.3, p.5, p.6)
- S1/P1–S4/P4 can be general-purpose outputs P1–P4. KS1/S40 and KS2/S41 can be segment outputs S40/S41. Both are selected by control data. (LC p.6, p.9)
- **LC75854E package: 3159-QFP64E.**
  - Body 14.0 × 14.0 mm; 17.2 × 17.2 mm over leads.
  - Lead pitch 0.8 mm; lead width 0.35 mm.
  - Height 3.0 mm max; seated stand-off 2.7 mm.
  - (LC p.1)
- **LC75854W package: 3190-SQFP64.**
  - Body 10.0 × 10.0 mm; 12.0 × 12.0 mm over leads.
  - Lead pitch 0.5 mm; lead width 0.18 mm.
  - Height 1.7 mm max.
  - (LC p.1)
  - [derived] A caliper or a ruler in the photo separates them: about 17 mm (E) versus about 12 mm (W) across the leads, and 0.8 mm versus 0.5 mm pitch.

### A.2 Electrical

- VDD operating range: 4.5 to 6.0 V. VDD absolute max: −0.3 to +7.0 V. (LC p.2)
- **CE, CL, DI:**
  - Absolute max VIN1 = −0.3 to **+7.0 V**. This limit does not depend on VDD. (LC p.2)
  - VIH1 = **0.8 VDD** min to 6.0 V max. (LC p.2)
  - VIL = 0 to **0.2 VDD**. (LC p.2)
  - Hysteresis 0.1 VDD typ. (LC p.3)
  - IIH ≤ 5 µA at VI = 6.0 V; IIL ≥ −5 µA. (LC p.3)
- **KI1–KI5:**
  - VIH2 = 0.6 VDD to VDD. VIL = 0 to 0.2 VDD. (LC p.2)
  - Absolute max −0.3 to **VDD + 0.3 V**. (LC p.2)
- **DO is open-drain** and needs a pull-up of 1–10 kΩ. (LC p.2 note *1, p.6, p.12, p.19)
  - Absolute max output voltage −0.3 to **+7.0 V**. (LC p.2)
  - VOL5 = 0.1 V typ, 0.5 V max at IO = 1 mA. (LC p.3)
  - Off-state leakage ≤ 6.0 µA at VO = 6.0 V. (LC p.3)
  - Maximum DO sink current: not stated in datasheet. There is no IOUT row for DO; the only DO current figure is the 1 mA VOL test condition. (LC p.2, p.3)
- Oscillator:
  - With R = 62 kΩ and C = 680 pF: 40 / 50 / 60 kHz (min / typ / max). (LC p.3)
  - Guaranteed oscillation range: 25–100 kHz. (LC p.2)
- Supply current:
  - Sleep: ≤ 100 µA.
  - Normal operation: 250 µA typ (1/2 bias) and 200 µA typ (1/3 bias), at 6 V.
  - (LC p.3)

### A.3 CCB protocol

- **CCB address for display-data write: 42H. CCB address for key-data read: 43H.** (LC p.8, p.11)
- Address bits are drawn in the order B0 B1 B2 B3 A0 A1 A2 A3. (LC p.7, p.8, p.11)
  - Write address bit values: 0 1 0 0 0 0 1 0.
  - Read address bit values: 1 1 0 0 0 0 1 0.
- [derived] Matching those bit patterns to 42H and 43H means the **first bit on the wire is the LSB**. The datasheet does not say "LSB first" in words. The data bits that follow are also sent in drawn order: D1 first, D44 last.
- **CE during the address and data:**
  - The 8 address bits are clocked while **CE is LOW**.
  - CE then goes HIGH and the data bits are clocked while **CE is HIGH**.
  - CE goes LOW after the last bit.
  - (LC p.7, p.8, p.4 Fig. 2)
- **Clock edges** [figure reading, LC p.4 Fig. 2]:
  - tds/tdh are drawn around the CL **rising** edge in both cases ("CL stopped low" and "CL stopped high"), so DI is latched on the rising edge.
  - DO changes tdc after the CL **falling** edge.
  - Both idle polarities of CL are allowed. (LC p.4, p.7, p.8)
- **Each transfer is 8 address bits + 56 data bits = 64 clocks** [counted on the 300 dpi crops, LC p.7]:
  - Transfer 1: D1–D44 (44 bits), then `0 0 S0 S1 K0 K1 P0 P1 SC DR` (10 bits, the control data), then DD = `0 0`.
  - Transfer 2: D45–D84 (40 bits), then 14 fixed zeros, then DD = `0 1`.
  - Transfer 3: D85–D124, then 14 zeros, then DD = `1 0`.
  - Transfer 4: D125–D164, then 14 zeros, then DD = `1 1`.
  - DD means "Direction data". (LC p.7, p.8)
- **A full display update is 4 transfers.** "The display data (D1 to D164) is transferred … in four operations. All of the display data should be transferred within 30 ms." (LC p.22)
- **The only control bits are S0, S1, K0, K1, P0, P1, SC and DR.** BU, KC, KM, P2 and P3 do not exist on this part. (LC p.8)
  - **S0, S1 (sleep):**
    - 00 = normal mode; KS1–KS6 all H during key-scan standby.
    - 01 = sleep; KS1–KS5 L, KS6 H.
    - 10 = sleep; KS1–KS4 L, KS5 and KS6 H.
    - 11 = sleep; KS1 L, KS2–KS6 H.
    - In sleep the OSC oscillator stops and the segment and common outputs go L.
    - (LC p.9, p.12)
  - **K0, K1 (KS pin function):**
    - 00 = KS1, KS2 (30 keys).
    - 01 = S40, KS2 (25 keys).
    - 1x = S40, S41 (20 keys).
    - (LC p.9)
  - **P0, P1 (P-port function):**
    - 00 = all S1–S4.
    - 01 = P1, P2.
    - 10 = P1–P3.
    - 11 = P1–P4.
    - The port levels follow D1, D5, D9 and D13 (1 = high). (LC p.9)
  - **SC (segments):** 0 = on, 1 = off. "Off" outputs segment-off waveforms. (LC p.9)
  - **DR (bias):** 0 = 1/3 bias, 1 = 1/2 bias. (LC p.10)
- Segment mapping: output pin Sn uses bits D(4n−3) to D(4n) for COM1 to COM4. Examples: S1 = D1–D4, S11 = D41–D44, KS2/S41 = D161–D164. A bit value of 1 means the segment is on. (LC p.10)
- **Timing minimums** (Allowable Operating Ranges, all at 160 ns): tds, tdh, tcp (CE wait), tcs (CE setup), tch (CE hold), tøH, tøL. (LC p.2)
  - tr and tf are given as **160 ns typ**, not as limits. (LC p.2)
  - tdc (DO output delay) and tdr (DO rise) are each ≤ 1.5 µs with RPU = 4.7 kΩ and CL = 10 pF. (LC p.2)
- Maximum CL frequency: not stated in datasheet.
  - [derived] tøH + tøL ≥ 320 ns gives at most about 3.1 MHz for writes.
  - [derived] For key reads, DO can take up to 1.5 µs (tdc) to settle after each CL falling edge, so a read clock must be much slower, roughly ≤ 300 kHz.

### A.4 Key scan and DO

- **Key data read request (DO goes low):** "It outputs a key data read request (a low level on DO) 800 T (s) after starting a key scan", where T = 1/fOSC. (LC p.12)
  - The chip scans twice. It accepts a key only if both scans agree; otherwise it rescans, which takes 1600 T. (LC p.12, p.23 t3/t4)
  - "The LC75854E/W cannot detect a key press shorter than 800 T." (LC p.12)
  - A key scan runs only while a key is pressed. (LC p.1, p.12)
- Key scan period = **384 T**. The figure shows two scans in 768 T, with KS1→KS6 each driven HIGH in turn while the others are LOW. (LC p.12)
  - [derived] At 50 kHz typ: T = 20 µs, so the scan period is 7.68 ms, the minimum press is 16 ms, and a rescan takes 32 ms. Over the 40–60 kHz oscillator spread, 800 T = 13.3–20 ms.
- **DO versus CE:**
  - The request is valid only while CE is LOW. The controller "must check the DO state when CE is low". (LC p.23, p.24)
  - "If CE is high during a serial data transfer, DO will be set high." (LC p.12, p.13)
  - The p.13 and p.14 charts show DO going high during a display-data transfer and low again after CE falls, while the request is still pending. (LC p.13, p.14)
- **Key-data read sequence:**
  1. With CE LOW, send address 43H.
  2. Raise CE.
  3. DO outputs a don't-care bit **X**, then **KD1 … KD30**, then **SA**: 31 meaningful bits.
  4. Each new bit appears on a CL falling edge.
  5. When CE falls, DO is released high (tdr).
  - (LC p.11 figure, p.4 Fig. 2)
- **Key-bit polarity:** "the key output data corresponding to that key will be set to 1." (LC p.11)
  - The electrical DO level for a "1" is **not stated in datasheet**.
  - [inference] The reset table says "all the key data is set to low" (LC p.17), which points to positive logic: a pressed key = 1 = DO released (high through the pull-up).
- **Key-bit order** (KS row × KI column): (LC p.11)
  - KS1: KD1–KD5 for KI1–KI5.
  - KS2: KD6–KD10.
  - KS3: KD11–KD15.
  - KS4: KD16–KD20.
  - KS5: KD21–KD25.
  - KS6: KD26–KD30.
  - If KS1/KS2 are set as segment outputs, KD1–KD10 read 0.
- **SA (sleep acknowledge):** 1 in sleep mode, 0 in normal mode. (LC p.11)
- "If a key data read operation is executed when DO is high, the read key data (KD1 to KD30) and sleep acknowledge data (SA) will be invalid." (LC p.11, p.23, p.24)
- **Clearing the request:** reading the key data clears the request, DO goes high, and the chip starts another key scan. (LC p.12)
  - While a key is held, the timing charts show DO going low again after each 800 T scan, giving a repeated request.
  - Once all keys are released, DO stays high. The controller treats "DO high at check" as key-off.
  - (LC p.13, p.23, p.24)
- **Multiple keys:** these are recognised from multiple KD bits being set. (LC p.12)
  - Without diodes, the chip handles 2-key presses, 3-key presses on the KI lines, and multiple presses on the KS lines.
  - Other combinations can produce ghost keys, so "a diode must be inserted in series with each key". (LC p.14)
  - Sleep-mode wake-up with only KS6 high needs diodes on the KS1–KS5 keys (note *4). (LC p.13)
  - Software should ignore key data with three or more 1 bits if it does not use 3+ key combinations. (LC p.14)
- KS outputs "will not be damaged by shorting" because they are "unbalanced CMOS transistor outputs". (LC p.6)
- **Sleep mode:**
  - The OSC oscillator stops. It restarts when a key on a KS line that is set HIGH is pressed.
  - A key scan and read request then follow as in normal mode.
  - Reading the key data does not clear sleep mode.
  - Sleep is cleared only by sending S0 = S1 = 0.
  - (LC p.12, p.13)
- **What holds DO low for a long time:** the datasheet states no "stuck low" condition. Text: the request is cleared only when the controller reads the key data. (LC p.12)
  - [inference] A pending request that is never read keeps DO low while CE is low.
  - [inference] A held key re-asserts DO low about every 800 T after each read.
  - During reset, DO is held HIGH, "even if a key data read operation is performed". (LC p.18)

### A.5 KS and KI electrical behaviour

- **KS1–KS6:**
  - VOH1 = VDD − 1.2 (min), VDD − 0.5 (typ), VDD − 0.2 (max) V at IO = −500 µA.
  - VOL1 = 0.2 / 0.5 / 1.5 V (min / typ / max) at only **25 µA**, so the low side is weak ("unbalanced CMOS").
  - Absolute max output current IOUT3 = 1 mA. Output voltage −0.3 to VDD + 0.3 V.
  - (LC p.2, p.3, p.6)
- **KS levels:**
  - Normal-mode idle (key-scan standby): all KS outputs HIGH.
  - During a scan: one KS line HIGH at a time, the rest LOW.
  - Sleep: as set by S0/S1 (see A.3).
  - (LC p.9, p.12)
- **KI1–KI5:**
  - Built-in pull-down RPD = **50 / 100 / 250 kΩ** (min / typ / max) at VDD = 5.0 V.
  - Input floating voltage ≤ 0.05 VDD.
  - VIH2 = 0.6 VDD.
  - Active level is H.
  - (LC p.3, p.2, p.6)

### A.6 Power-on, reset and INH

- An on-chip VDET reset circuit resets the chip at power-on and on brown-out. VDET = 2.7 / 3.0 / 3.3 V (min / typ / max). It needs VDD rise and fall times of at least 1 ms. (LC p.3, p.17)
- **The reset clears only when all serial data (D1–D164 and the control data) has been transferred**, "on the fall of the CE signal on the transfer of the last direction data". In practice that means after all four transfers. (LC p.17)
- **During reset:** (LC p.17, p.18)
  - Display off: S, COM, KS1/S40 and KS2/S41 are all held L. Display data can still be loaded.
  - Key scan disabled; all key data low.
  - Base clock stopped.
  - KS6 = H; KS3–KS5 undefined until S0/S1 are received.
  - **DO = H** (via the pull-up).
  - The CCB interface still works.
- **INH:** not stated in datasheet. This part has no INH pin.
- [inference] A bench-powered panel with no controller traffic should therefore show a blank LCD, ignore key presses, and keep DO high. That matches "LCDs blank".

---

## B. HEF4894B (HEF4894BT = SO20)

### B.1 Pinout

- Pin assignments: (HEF p.3 Fig. 4, p.4 Table 2)
  - Pin 1: STR (strobe input)
  - Pin 2: D (serial input)
  - Pin 3: CP (clock input)
  - Pins 4–9: QP0–QP5
  - Pin 10: VSS
  - Pin 11: QS1
  - Pin 12: QS2
  - Pin 13: QP11
  - Pin 14: QP10
  - Pin 15: QP9
  - Pin 16: QP8
  - Pin 17: QP7
  - Pin 18: QP6
  - Pin 19: OE
  - Pin 20: VDD
  - **This confirms 1 STR, 2 D, 3 CP, 10 VSS, 19 OE, 20 VDD.**
- Packages:
  - HEF4894BT: SO20 (SOT163-1), body width 7.5 mm, pitch 1.27 mm.
  - HEF4894BTT: TSSOP20, body width 4.4 mm, pitch 0.65 mm.
  - (HEF p.1, p.11, p.12)

### B.2 Behaviour and ratings

- **Clock and strobe:**
  - Data shifts on the CP **rising** edge. (HEF p.1, p.4)
  - STR is **level-sensitive**. "Transferred to the storage register when the strobe (STR) input is HIGH." The logic diagram shows D-latches with LE = STR. The timing diagram shows QP following the shift register while STR is HIGH and holding while it is LOW. (HEF p.1, p.3, p.5)
- **OE is active HIGH.** OE = L puts every QPn in Z (high-impedance OFF). OE = H enables the outputs. (HEF p.1, p.4)
- **Outputs:**
  - QPn are **open-drain**. (HEF p.2 Fig. 2)
  - A stored 1 (D = H) gives QPn = **L** (sinking). A stored 0 gives **Z**. So 1 = LED on with the LED anode to a supply. (HEF p.4, p.5)
- **QPn voltage when off:**
  - No upper limiting value is given for QPn. (HEF p.5)
  - IOZ is specified at **VO = 15 V with VDD = 5 V**: ≤ 2 µA at 25 °C, ≤ 15 µA at 85 °C. (HEF p.6)
  - [inference] A 12 V LED supply with VDD = 5 V lies within the tested condition.
- **QPn current and power:**
  - IO ≤ 40 mA per output (absolute max).
  - VOL ≤ 0.75 V at |IO| < 20 mA (25 °C); ≤ 1.5 V at 85 °C.
  - 100 mW per output; Ptot 500 mW.
  - (HEF p.5, p.6)
- **Inputs at VDD = 5 V:**
  - **VIH ≥ 3.5 V, VIL ≤ 1.5 V.** (HEF p.6)
  - Input voltage range VI = 0 to VDD (recommended); absolute max VDD + 0.5 V. (HEF p.5)
  - Input rise/fall rate ≤ 3.75 µs/V. (HEF p.6)
  - Supply 3–15 V. (HEF p.5)
- **Timing at 5 V:** (HEF p.7, p.8)
  - fclk(max) = **5 MHz min**, 10 MHz typ.
  - tW(CP) ≥ 60 ns.
  - tW(STR high) ≥ 80 ns.
  - tsu (D→CP) ≥ 60 ns.
  - th ≥ +5 ns.
- **Serial outputs:** (HEF p.1, p.4, p.7)
  - QS1 = stage-10 data, which updates on the CP **rising** edge.
  - QS2 = the same data, which updates on the next CP **falling** edge.
  - Both are push-pull CMOS. VOH ≥ 4.95 V and VOL ≤ 0.05 V at |IO| < 1 µA.
  - CP→QS1 propagation delay ≤ 320 ns at 5 V.

---

## C. ESP32 and level shifting

### C.1 ESP32 GPIO

- **Absolute max voltage on a GPIO:** not stated in datasheet.
  - Table 5-1 lists only the supply pins (−0.3 to 3.6 V). (ESP p.51)
  - The module datasheet lists only VDD33 (−0.3 to 3.6 V). (WROOM p.28)
  - The DC limit is **VIH max = VDD + 0.3 V**. (ESP p.52; WROOM p.28)
- **Input and output levels:** (ESP p.52; WROOM p.28)
  - **VIH ≥ 0.75 × VDD; VIL ≤ 0.25 × VDD.**
  - VOH ≥ 0.8 × VDD; VOL ≤ 0.1 × VDD.
  - Internal pull-up and pull-down are 45 kΩ typ.
- Default drive strength is setting 2, about 20 mA. (ESP p.62)
- **Input-only pins:** GPIO34–39. They have no output driver and no internal pull-up or pull-down. (ESP p.17, p.61; WROOM p.11)
- **Strapping pins:** (ESP p.22; WROOM p.13)
  - GPIO0: pull-up.
  - GPIO2: pull-down.
  - MTDI = GPIO12: pull-down.
  - MTDO = GPIO15: pull-up.
  - GPIO5: pull-up.
- **ADC channels:** (ESP p.46, p.14)
  - **ADC1:** GPIO36, 37, 38, 39, 32, 33, 34, 35.
  - **ADC2:** GPIO4, 0, 2, 15, 13, 12, 14, 27, 25, 26.
- **ADC2 versus Wi-Fi/Bluetooth restriction:** not stated in datasheet (neither ESP nor WROOM).
  - The only related text is the ADC characteristics test condition "Wi-Fi&Bluetooth off". (ESP p.43; WROOM p.25)
- **Per-pin notes:**
  - **GPIO23:** VDD3P3_CPU domain; VSPID / HS1_STROBE. At reset ie = 0; after reset ie = 1. (ESP p.15, p.69)
  - **GPIO25 / GPIO26:** VDD3P3_RTC domain; ADC2_CH8 / CH9; DAC_1 / DAC_2; RTC_GPIO6 / 7. ie = 0 both at and after reset. (ESP p.14, p.44, p.69)
  - **GPIO27:** ADC2_CH7, TOUCH7; ie = 0 at and after reset. (ESP p.14, p.69)
  - **GPIO32 / GPIO33:** 32 kHz crystal pins (32K_XP / 32K_XN); ADC1_CH4 / CH5; TOUCH9 / TOUCH8. (ESP p.14, p.45; WROOM p.11)
  - **GPIO34 / GPIO35:** input-only; ADC1_CH6 / CH7. (ESP p.14, p.61)
- On the WROOM-32E, GPIO6–11 go to the flash and are not brought out. On PSRAM variants, IO16 is used by the PSRAM. (WROOM p.12)

### C.2 Can a 3.3 V ESP32 drive these 5 V inputs directly? [derived]

- **LC75854:** VIH1 = 0.8 × 5.0 = **4.0 V**. Even at the lowest allowed VDD, 0.8 × 4.5 = 3.6 V.
  - ESP32 VOH min = 0.8 × 3.3 = 2.64 V, and the output can never exceed 3.3 V.
  - **No. This fails at every allowed LC75854 VDD.** (LC p.2; ESP p.52)
- **HEF4894B:** VIH = **3.5 V** at VDD = 5 V, and the ESP32 output is at most 3.3 V.
  - **No.** (HEF p.6)
- The low level is fine for both chips: ESP32 VOL ≤ 0.33 V, below VIL of 1.0 V (LC) and 1.5 V (HEF).

### C.3 Level shifters

- **SN74LVC245A at VCC = 3.3 V:**
  - Input voltage: recommended VI = 0–**5.5 V** at any valid VCC; absolute max −0.5 to 6.5 V. "Inputs Accept Voltages to 5.5 V"; "Inputs are overvoltage tolerant". **The inputs are 5 V tolerant.** (LVC p.1, p.4, p.5, p.9, p.10)
  - **VIH ≥ 2.0 V, VIL ≤ 0.8 V** for VCC = 2.7–3.6 V. (LVC p.5)
  - **tpd** for VCC = 3.3 V ± 0.3 V: 1.5 / 3.8 / 6.1 ns (min / typ / max) at 25 °C; 6.3 ns max over −40 to 85 °C. (LVC p.6)
  - Outputs: VO ≤ VCC in the high/low state. "Outputs should not be pulled above VCC." (LVC p.4, p.10)
  - Ioff supports partial power-down. (LVC p.1, p.9)
- **CD4050B:**
  - Operating VCC 3–18 V. (CD p.6)
  - The absolute-max table has **no input-voltage row**; only supply (−0.5 to 20 V) and IIK ±10 mA. (CD p.5)
  - At VCC = 5 V: VIH ≥ 3.5 V, VIL ≤ 1.5 V. (CD p.7)
  - **Input above VCC: the datasheet contradicts itself.**
    - Page 1 says "The input-signal high level (VIH) can exceed the VCC supply voltage when these devices are used for logic-level conversions". The AC table tests VIN = 10 V and 15 V at VCC = 5 V. (CD p.1, p.11)
    - Page 17 (application section, "not part of the TI component specification") says "Inputs are not overvoltage tolerant and must be below VCC level because of the presence of input clamp diodes to VCC". (CD p.17)
    - Left unresolved here.
  - **Propagation delay** at VCC = 5 V, VIN = 5 V (typ / max): tPLH 70 / 140 ns, tPHL 55 / 110 ns. With VIN = 10 V and VCC = 5 V: tPLH 45 / 90 ns, tPHL 50 / 100 ns. (CD p.11)
  - **Behaviour at 3.3 V:** not stated in datasheet. There are no parametrics below VCC = 5 V.
  - The CD4050B pin table on p.4 labels its outputs "Inverting output … G = A". The block diagram and the description say non-inverting (CD p.4, p.15). This looks like a datasheet typo.

---

## Implications for sniffing and injecting with an ESP32 — INFERENCE, not datasheet text

1. **Sniffing (5 V → 3.3 V).**
   - DATA, CLOCK, CE, STR and DO idle at 5 V.
   - An SN74LVC245A at VCC = 3.3 V with DIR fixed (bus → ESP32) is fully within spec: 5.5 V inputs, VIH 2.0 V, < 7 ns delay.
   - A CD4050B at 3.3 V relies on the disputed "input can exceed VCC" claim and has no 3.3 V timing data. Prefer the LVC245.
   - Never connect 5 V directly to an ESP32 pin: VIH max is VDD + 0.3 V.
2. **Framing LC75854 traffic.**
   - The 8 bits clocked just before CE rises are the CCB address: 42H = display, 43H = key read.
   - Bits are LSB first, sampled on the CL rising edge.
   - A display frame is 4 × 56 data bits, identified by DD = 00, 01, 10, 11.
   - Because DATA and CLOCK are shared, any clocks with CE low, such as HEF4894 traffic, also pass through the LC75854 address shift path. Only the last 8 bits before the CE rise matter.
   - HEF4894 data is committed when STR is HIGH. Decode it as "last 12 bits shifted when STR goes high" (D = 1 means LED on).
   - Bus speed: the LC75854 allows ≥ 160 ns clock phases and the HEF allows ≥ 60 ns at 5 V, so the MCU may clock at MHz rates. Plan for edge capture with the RMT/I2S/PCNT peripherals rather than GPIO interrupts.
3. **DO.**
   - DO is open-drain and rated to 7 V, and the board already has a 1–10 kΩ pull-up to 5 V (required).
   - Read DO through the buffer. Low with CE low means "key pending".
   - A key read returns X, then KD1..KD30, then SA. A "1" is most likely DO high (unconfirmed polarity, see A.4).
4. **Injecting onto DATA/CLOCK/CE.**
   - The ESP32 cannot meet VIH (4.0 V / 3.5 V) directly.
   - The LVC245 and CD4050B both output ≤ their VCC, so at 3.3 V neither is an up-shifter.
   - An up-shifter needs a part powered from 5 V with TTL-level inputs (for example a 74HCT/AHCT buffer, which is not among these datasheets), or open-drain with a 5 V pull-up.
   - Driving these lines also means contending with the 5 V MCU, which actively drives them. That needs isolation or arbitration and is a design decision for the parent.
5. **Simulating a key press (recommended path).**
   - A real key just connects KSn to KIm.
   - An analog switch or optocoupler across the matching KSn–KIm pair reproduces this exactly:
     - KS sources ≥ 500 µA at VDD − 1.2 V.
     - KI has a 50–250 kΩ pull-down and VIH2 = 0.6 VDD = 3.0 V.
     - KS is rated 1 mA absolute max.
     - So a switch on-resistance up to a few kΩ is fine.
   - **Do not drive KI from a static 3.3 V source.**
     - KI would read high during every KS phase, so all six keys in that column would appear pressed. The datasheet advises controllers to discard key data with three or more 1 bits (LC p.14), so the MCU may ignore it.
     - 3.3 V is also only 0.3 V above VIH2 at 5 V and fails if VDD > 5.5 V.
   - Hold the "press" for at least 800 T (≈ 16–20 ms; use ≥ 50 ms for margin). The chip then pulls DO low and the MCU reads the key normally.
   - Sleep mode only wakes on keys whose KS line is HIGH in the current S0/S1 setting.
6. **Bench check.**
   - Until the MCU sends all four display transfers, the LC75854 stays in reset: blank LCD, key scan disabled, DO high.
   - A blank panel on a bench with no MCU is therefore expected and is not a fault.
