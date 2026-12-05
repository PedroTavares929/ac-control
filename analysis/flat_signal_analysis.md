# 18-contact ribbon: signal analysis of the multimeter data (Audi A4 B7 Climatronic)

I derived everything here from `flat_raw_measurements.md` and the datasheets in `../datasheets/`. I compared against ChatGPT's claims only at the end (section 7).

## Evidence labels

| Tag | Meaning |
|---|---|
| **[DS]** | datasheet-confirmed (page cited) |
| **[MEAS]** | measurement-supported (raw reading cited, validated set unless noted) |
| **[INF]** | inference from the numbers. Plausible, but not directly measured. |
| **[UNV]** | unverified. No data either way. |
| **[CONTRA]** | contradicted by measurement or datasheet |

## Page conventions

- **LC75854:** the PDF page number equals the printed page "No. 5066-N/25". For example, PDF p.4 is printed 5066-4/25.
- **HEF4894B:** Nexperia Rev.10, pages "N/15".
- **ESP32:** Series Datasheet v5.3, PDF pages.
- **SN74LVC245A** (SCAS218X), **CD4050B** (SCHS046L), **MC9S12DG256** (Device User Guide V03.07): PDF pages.

## Ground rules I applied

- **Units.** I read `m`/`M` as MΩ. This reading is forced by internal consistency [MEAS]. If `m` meant mΩ, then GND→13 = "3.20m" would be a VDD–GND short, and contacts 8, 15 and 17 would be shorted to both rails at once. That is impossible on a board that powers up with 13 = 5 V.
- **Readings with no unit.**
  - "1.01" (HEF2→16, turn 48) and "1.009" are kΩ, because they agree with the arithmetic in §1.2.
  - "1.8 (?)" (LC61→1) and the "10 (?)" entries are ambiguous. I do not use them as evidence.
- **Which ribbon state the readings come from.** The unpowered sweeps are front-board readings, apparently with the ribbon unplugged: GND→15 = 3.23 MΩ, although contact 15 is ~0 V when powered. The powered voltages were taken with the ribbon in place. Any pull resistor on the main board is therefore invisible in §2 but present in §3 [INF].
- **MΩ readings.** Values of 3–23 MΩ are leakage or ESD-diode paths through unpowered CMOS, plus the front board's own VDD–GND resistance (GND→13 = 3.20 MΩ). They are not designed parts [INF].

---

## 1. Contact → signal map

### 1.1 Chip pin anchoring (prerequisite)

LC75854 pins: VDD 56, VSS 59, DO 61, CE 62, CL 63, DI 64 [DS LC p.5–6]. HEF4894B pins: STR 1, D 2, CP 3, VSS 10, OE 19, VDD 20 [DS HEF p.3].

Two independent checks confirm that the user numbered both chips correctly.

- **Supply pins:** HEF10↔LC59 = 0.002 Ω and HEF20↔LC56 = 0.003 Ω. That is VSS↔VSS and VDD↔VDD [MEAS].
- **Logic pins:**
  - HEF2 (D) ↔ LC64 (DI) = 1.111 kΩ.
  - HEF3 (CP) ↔ LC63 (CL) = 1.109 kΩ.
  - The data-to-data and clock-to-clock pairing is exactly what a shared bus needs [MEAS].

### 1.2 Series-resistor arithmetic (validated, turn 48)

| Net | Chip-to-chip | LC pin → contact | HEF pin → contact | Sum | Error |
|---|---|---|---|---|---|
| DATA | HEF2↔LC64 = 1.111 k (1.116 k reversed) | LC64→16 = 100 Ω | HEF2→16 = 1.01 k | 1.110 k | 0.1 % |
| CLOCK | HEF3↔LC63 = 1.109 k | LC63→7 = 99.7 Ω | HEF3→7 = 1.009 k | 1.1087 k | 0.03 % |

**The bus is a star, not a chain [MEAS].**

- Each chip hangs off the contact node through its own resistor: about 100 Ω on the LC side and about 1.0 kΩ on the HEF side.
- A chain (contact → 100 Ω → LC pin → 1 k → HEF pin) would give HEF→contact = 1.11 k. The validated readings are 1.009 k and 1.01 k.
- The chip-to-chip "1.1 k" is a sum of two resistors. It is not one 1.1 kΩ part.
- The early readings HEF2→16 = 1.106 k (turn 30) and "1100" (turn 32) contradict the validated 1.01 k [CONTRA]. They were probably taken to the LC64 node, or two contacts were bridged.

The same pattern holds on every logic line [MEAS]:

| Line | Series resistor | Reading |
|---|---|---|
| CE | ~100 Ω | LC62→8 = 100 Ω |
| DO | ~100 Ω | LC61→17 = 100 Ω |
| STR | ~1.0 k | HEF1→3 = 1.01 k |
| OE | ~1.0 k | HEF19→4 = 1.001 k (turns 50 and 52) |

### 1.3 Derived map

| Contact | Signal | Confidence | Supporting raw readings |
|---|---|---|---|
| 16 | **DATA** (LC DI via 100 Ω, HEF D via 1.01 k) | High [MEAS+DS] | LC64→16 = 100; HEF2→16 = 1.01 k (t48); HEF3→16 = OL |
| 7 | **CLOCK** (LC CL via 99.7 Ω, HEF CP via 1.009 k) | High [MEAS+DS] | LC63→7 = 99.7; HEF3→7 = 1.009 k (t48) |
| 8 | **CE** (LC62 via 100 Ω). Whether it has a 10 k pull-up is **conflicting**; see §2. | High for CE [MEAS+DS]. The pull-up is unresolved. | LC62→8 = 100 (t48); VDD→8 = 10.02 k (t50) **vs** LC62→17 = OL, LC61→8 = OL, LC62→15 = OL (t38) |
| 17 | **DO** (LC61 via 100 Ω), **10 k pull-up to VDD** | High [MEAS+DS] | LC61→17 = 100 (t48); VDD→17 = 10.01 k (t50); LC61→13 = 9.91 k (t38) |
| 3 | **STR** (HEF1 via 1.01 k) | High [MEAS+DS] | HEF1→3 = 1.01 k (t38, t48) |
| 4 | **OE** (HEF19 via 1.001 k), no pull resistor on the front board | High [MEAS+DS] | HEF19→4 = 1.001 k (t50, t52); GND→4 = 8 M; VDD→4 = 20 M |
| 2 | **GND** | High [MEAS] | HEF10→2 = 0.01 / 0.001; LC59→2 = 0.001 |
| 13 | **VDD 5 V** | High [MEAS] | HEF20→13 = 0.1 / 0.001; LC56→13 = 0.001; 5.0 V powered |
| 1 | **12 V**, to LEDs per the user (backlight) | Medium. The voltage is [MEAS]; "backlight" is [UNV]. | OL to GND, VDD, OE and all chip pins; 12 V powered |
| 15 | **Bottom of G56 NTC** (VDD–12.97k–A–NTC–15). Most likely the **sensor return**, not the signal. See §4. | Medium [MEAS+INF] | VDD→15 = 22.1 k; user's trace S2→15; 0.7 mV powered |
| 10 | **V42 fan-driver circuit** (R1 1.496 k → U1). Drive or feedback unknown. | Medium [MEAS] for the connection, [UNV] for the function | User trace; V42-3→10 = 10.12 k; VDD→10 = 1.7 MΩ (t52) |
| 11 | **10 k to GND on the front board**. Function unknown. | Medium [MEAS] | GND→11 = 9.95 k; 0.5 V powered |
| 12 | **10 k to GND on the front board**. Function unknown. | Medium [MEAS] | GND→12 = 9.965 k; 3.2 mV powered |
| 9 | **46.6 k to GND on the front board**. Not NC. | Medium [MEAS] | GND→9 = 46.6 k; 1.13 V powered |
| 5, 14 | **5 V supplied from the main board**. No path to any front-board rail or chip pin seen. | Low for function | OL in every sweep; 5.0 V powered |
| 6 | No low-resistance path on the front board. **Driven to 1.95 V by the main board.** | Low | GND 3.3 M; VDD 23 M; OE 10 M; 1.95 V powered |
| 18 | NC on the front board. ~0 V powered. | Medium [MEAS] | OL in every sweep; 1.19 mV |

### 1.4 Physical layout from the "contaminated" readings

Four pre-validation readings disagree with the validated set. Each one looks like the value at contact N+9. Two of the matches are clean and two are doubtful [MEAS for the values, INF for the mechanism]:

| Pre-validation reading | Matches | Strength |
|---|---|---|
| LC61 (DO)→4 = 9.91 k | DO→13 = 9.91 k | **Clean.** The validated 4→13 path is OL and VDD→4 = 20 M. |
| HEF10 (GND)→3 = 9.95 k (t44) | GND→12 = 9.965 k | **Clean.** The validated GND→3 = 8 M. |
| LC62 (CE)→6 = 32.8 k (t38) | CE→15 ≈ 9.92 k + 22.1 k = 32.0 k | **Doubtful.** It needs the disputed CE pull-up (§2), and the direct LC62→15 reads OL. |
| LC61 (DO)→1 = "1.8 (?)" | DO→10 = 1.8 M | **Doubtful.** It relies on an ambiguous, unit-less reading. |

**Inference, medium confidence:** the user's numbering is two parallel rows, 1–9 and 10–18, with **contact N directly opposite N+9**. A U-shaped numbering (N opposite 19−N) explains neither clean match.

Everything below that depends on this layout is [INF] at the same confidence:

- **180° rotation of a plug maps N → 19−N.** That pairs 1↔18, 2↔17, 3↔16, 4↔15, 5↔14, 6↔13, 7↔12, 8↔11 and 9↔10. This matters for H5 in §3 and for the 5↔14 mirror pair in §5.
- **Contact 6 probably has no kΩ path on the front board.** If the 32.8 k reading came from bridging to 15, the validated readings show nothing else.
- **8 and 17 also face each other.** That matters for the CE pull-up conflict in §2.

---

## 2. Passive paths implied by the numbers

| Path | Value | Meaning |
|---|---|---|
| DO pin (LC61) → VDD | 9.91 k | Pull-up on the **chip side** of the 100 Ω. 9.91 k + 0.100 k = 10.01 k = VDD→17 [MEAS]. The datasheet requires 1–10 kΩ on DO [DS LC p.12, p.13, p.18 note 7]. 10 k is the top of that range, so edges will be slow (§6). |
| VDD → 8 (CE) | 10.02 k (t50) | **Conflicting.** The single validated reading supports a pull-up on CE. A real 10 k from CE to VDD would also predict LC62→17 ≈ 20 k, LC61→8 ≈ 20 k and LC62→15 ≈ 32 k, but turn 38 reads **OL for all three** [CONTRA]. Probe bridging adds paths; it cannot turn a real 20 k into OL. Contacts 8 and 17 face each other (§1.4), so the t50 reading at 8 (10.02 k, plus GND→8 = 3.22 M ≈ GND→17) may really be contact 17 seen through a bridge [INF]. A pull-up on an active-high CE would also be an unusual design. **To decide:** measure LC62 (pin) → 13, and 8↔17 contact to contact. That reads ≈ 20 k only if both pull-ups exist. |
| VDD → 15 | 22.1 k | 12.97 k (MELF) + NTC ≈ 9.13 k at the turn-50 temperature [MEAS]. See §4. |
| DO pin → 15 | 33.9 k | DO pull-up 9.91 k + 12.97 k + NTC → NTC = 11.02 k (turn 38). The 1.9 k difference from turn 50 is about 4–5 °C of drift for a B≈3950 NTC (ln(11.02/9.13) / 0.044 per °C), so it fits [INF]. It cannot be a parallel-path effect, because parallel paths only lower a reading. |
| GND → 11, GND → 12 | 9.95 k, 9.965 k | Two ~10 k resistors to GND on the front board [MEAS]. Typical uses: pull-downs that define main-board inputs, or a variant/coding resistor [INF]. |
| GND → 9 | 46.6 k | ~47 k (E-series) to GND [MEAS]. A coding/identification resistor or part of a resistive ladder [INF]. |
| VDD → 10 | 1.7 MΩ (t52 says "M" explicitly) | Leakage through C1/U1 in the fan circuit, not a pull-up [INF]. Matches "C1 top → 13 = 1.8 M". |
| GND → {8, 13, 15, 17} | 3.20–3.23 M | The front board's VDD–GND resistance (about 3.2 MΩ) plus the small series parts [MEAS]. This is consistent: there is no low-value load across the rails. |
| OE (4) | no pull either way | Floats if the MCU does not drive it [MEAS]. A floating CMOS input on the HEF is illegal [DS HEF p.1, "unused inputs must be connected"]. |
| STR (3), DATA (16), CLOCK (7) | no pull resistor | GND→3 = 8 M, VDD→3 = OL; VDD→7 = 22 M; VDD→16 = OL [MEAS]. |
| 1, 5, 14, 18 | OL to everything | Either nothing connects on the front board, or only through LEDs or reverse-biased junctions that a DMM in Ω mode does not forward-bias [INF]. |

Some readings stay ambiguous; I did not use them:

- HEF1→17 "10 (?)" is contradicted by HEF1→17 = OL in turn 40.
- HEF19→8 and HEF19→13 "10 (?)" are probably 10 MΩ, since HEF19→13 = 9.5 M in turn 44.

---

## 3. Powered bench voltages

### 3.1 Conditions and caveat

- The module was on 12 V, the ribbon was connected, and the LCDs were blank.
- **A DMM shows the time average.** About 0.4 V on a 5 V logic line is not a logic level. It is either a duty-cycle average of a toggling line or a fault.
- **Static low levels are near 0 V.** STR reads 2 mV and DATA 26 mV.
- **A healthy MC9S12 driver cannot explain 0.4 V as a static low on DO.**
  - The spec is VOL ≤ 0.8 V at 2 mA in partial drive [DS MC9S12 p.96, Table A-6].
  - Scaled to the 0.46 mA the 10 k pull-up on DO draws at 0.4 V, that is at most about 0.18 V [INF].
  - The same argument covers CE only if the disputed CE pull-up exists (§2).
  - CL has no pull-up at all, so a static 0.38 V on CL is not a healthy driven low. It would point to a damaged pin, a collapsed MCU rail, or contention [INF].

### 3.2 Expected vs measured

| Contact | Healthy expectation for this topology | Measured | Verdict |
|---|---|---|---|
| 13 VDD | 5.0 V | 5 V | OK [MEAS] |
| 2 GND | ~0 (return current offset) | 6.4 mV | OK [MEAS] |
| 1 | 12 V if the LED supply is fed | 12 V | OK [MEAS] |
| 16 DATA | ~0 V when idle low. With traffic, the average is (fraction of ones) × (traffic duty) × 5 V. | 26 mV | **Fits traffic carrying almost only zeros.** That would be blank display data [INF]: the 42H address has 2 ones in 8 [DS LC p.7], so about 6 % ones over 4 frames × 8.9 % clocking gives ≈ 27 mV. |
| 7 CL | Idle low (CL "stopped at low" is allowed, p.4) → 0 V with no traffic, a few hundred mV with periodic traffic. Idle high → ~5 V. | 0.38 V | **Imperfect fit** [INF]. If CL idles low with 50 % duty while clocking, the averaging model predicts ≈ 0.22 V (8.9 % × 0.5 × 5 V), not 0.38 V. That needs a CL high time of ~85 % per bit, or longer transfers. A static abnormal level is also possible. A DMM cannot decide. |
| 8 CE | Active high, idle low. No traffic with MCU driving: ~0 V. Traffic: duty × 5 V. MCU high-impedance (reset): ~5 V **if** the disputed pull-up exists, otherwise floating. | 0.39 V | Fits about 7.8 % CE duty [INF]. It argues against "MCU in reset" only if the CE pull-up is real. |
| 17 DO | **No key pressed: ~5 V** (pull-up, I_OFF ≤ 6 µA × 10 k ≤ 60 mV drop) [DS LC p.3]. A pending key-read request holds DO low, but DO is forced high while CE is high [DS LC p.12]. During LC reset (before the first complete transfer) DO stays high and key scan is off [DS LC p.17–18]. | 0.41 V | **Anomalous for a healthy idle module** [DS + MEAS]. Numerically it equals "low except while CE is high": 7.8 % × 5 V + 92 % × ~0.05 V ≈ 0.44 V vs 0.41 measured [INF]. That fit assumes clean probing, since 8 and 17 face each other. |
| 3 STR | Low with short pulses → ~0 | 2 mV | OK [MEAS] |
| 4 OE | Static 5 V (always on), 0 V (LEDs off), or a PWM average | 2.85 V | OK only if it is PWM (~57 % duty). A **static** 2.85 V is illegal: it is above VIL 1.5 V and below VIH 3.5 V [DS HEF p.6]. That would mean a floating line or contention. |
| 15 | Sensor return → ~0 V. ADC node → ~1–3 V. | 0.7 mV | Lower than front GND (6.4 mV). Hard-referenced to the main-board ground by a separate return [MEAS]. See §4. |
| 10 | Fan-circuit node | 1 V | Unknown function [UNV] |
| 11 | Front 10 k to GND | 0.5 V | Means **≈50 µA injected by the main board**. That matches an MC9S12 internal pull-up (10–130 µA range [DS MC9S12 p.96]) or an ~90 k external pull-up [INF]. |
| 12 | Front 10 k to GND | 3.2 mV | No pull-up from the main side, or the main side drives it low [INF] |
| 9 | Front 46.6 k to GND | 1.13 V | ≈24 µA from the main board: an internal or ~160 k pull-up [INF] |
| 6 | Front has no path | 1.95 V | **Driven from the main board.** A floating contact would read ~0 into a 10 MΩ DMM [INF]. |
| 5, 14 | Unknown | 5 V | Main-board 5 V outputs [MEAS] |
| 18 | NC | 1.19 mV | OK [MEAS] |

### 3.3 Hypotheses, ranked

A DMM cannot separate H1 from H2b; only the captures in §3.4 can. The order below is my estimate, not a finding.

**H1, consistent candidate: the MCU runs and talks over CCB (the DMM sees averages), the LCD is deliberately blanked, and a key-read request is pending that the MCU does not service** [INF].

- It accounts for CE, DO and DATA together:
  - CE duty ≈ 8 %.
  - DO ≈ CE, because DO is low except when CE is high [DS LC p.12]. This assumes clean probing of the facing pair 8/17.
  - DATA is consistent with all-zero display data.
  - OE would be ≈ 57 % PWM.
- **CL is a weak point.** The model predicts ≈ 0.22 V and 0.38 V was measured.
- If the MCU did read 43H regularly, DO would go high after each read for at least 800 T ≈ 16 ms (at 50 kHz) before a still-pressed key re-asserts it [DS LC p.12]. The DO average would then sit clearly above the CE average. DO ≈ CE suggests few or no 43H reads [INF].
- The request could come from:
  - a stuck key, which includes damage in the key matrix [INF];
  - the MCU sitting in a standby or "no-wake" state on the bench and ignoring keys, for example with no ignition or CAN wake-up [UNV].

**H2b, consistent candidate: a common static cause on the MCU side** [INF].

- Three lines within 30 mV (0.38 / 0.39 / 0.41 V), despite different front-side networks, is also what a shared fault would produce. Examples:
  - MCU port pins sitting about one junction drop above a collapsed or unpowered port rail;
  - a damaged port shared by CL, CE and DO;
  - an MCU held in a faulty state.
- **Prediction:** flat ~0.4 V on all three with no edges, while DATA and STR stay near 0.
- That is compatible with "this module is probably dead" [UNV].

**H2: healthy module in bench standby.** It explains everything except DO. A healthy module with no key pressed must show DO ≈ 5 V [DS LC p.12, p.18]. H2 survives only if combined with a stuck key, in which case it becomes H1.

**H3: DO alone pulled low externally.** For example by a damaged LC75854 DO cell, a damaged MCU input, or a main-board fault. This needs a static ~0.4 V on DO, i.e. a sink of about 0.9 kΩ [INF]. On its own it does not explain why CE and CL also sit near 0.4 V.

**H4: MCU not initialising (reset, no clock), with high-impedance pins.** Disfavoured by DO:

- An uninitialised LC75854 keeps DO **high** [DS LC p.18].
- DO = 0.41 V therefore needs an extra pull-down.
- CE counts against H4 only if the disputed CE pull-up exists (§2). Without it, CE would float, and a DMM could read anything there.
- MC9S12 ports come out of reset as inputs [INF, standard for HCS12; not checked in the PDF].

**H5: damage from the earlier reversed ribbon.** Low, but not excluded.

- With a 180° rotation (N→19−N):
  - Main 12 V (1) lands on front 18, which is OL to everything, so nothing is fed.
  - Main GND lands on front DO (17).
  - Main 5 V lands on front 6 (NC).
  - The front VDD would be fed only by main contact 6 (weak, ~1.95 V).
- MCU outputs (DATA→front 3, CL→12, CE→11, OE→15) would push current through the 1 k / 10 k / NTC networks into unpowered chips. That is at most about 5 mA, against an input clamp rating of IIK ±10 mA [DS HEF p.5]. Likely survivable [INF].
- With a row swap (N↔N±9), main 12 V would reach front 10, the fan driver, via R1 1.496 k (about 7 mA into U1). That is a plausible damage path. However, the fan works now, and a row swap is not the usual way a plug ends up reversed.
- Both scenarios depend on the unanchored numbering [INF].

### 3.4 Captures that separate the hypotheses

1. **Cheapest and most decisive.** Put the **known-good second module** on the identical bench hookup and repeat the same DMM readings.
   - If CE, CL and DO read the same ~0.4 V and the LCD is also blank: the bench setup is the cause (no wake), not damage.
   - If the good unit shows DO ≈ 5 V: the dead unit has a pending key or a DO fault.
2. **Logic analyzer**, ≥4 MS/s (24 MS/s is ideal), on 16, 7, 8, 17, 3 and 4, referenced to contact 2. Trigger on the first CE rising edge after power-on, and record about 2 s plus a few seconds of steady state.
   - No edges on CE or CL means H2b or H4: check the MCU RESET pin, the crystal and the VDD pins.
   - Bursts carrying 42H frames mean the MCU is alive. Decode the display data (all zeros?) and the control bits S0, S1 and DR [DS LC p.8–10; the DR bit is on p.10].
   - Presence or absence of 43H reads, and their KD bits [DS LC p.11], identifies the "pressed" key.
   - DO low outside CE separates H1 from H3.
   - OE shows whether it is PWM or static.
3. **Oscilloscope on DO (17) and OE (4).** Check the true low level: about 0.05 V is a normal VOL at 0.5 mA [DS LC p.3]; a flat 0.4 V means H3. Also check that OE is a square wave rather than DC.
4. **With the ribbon unplugged**, power the front board alone with 5 V on 13/2 through a current-limited supply.
   - DO should go to 5 V (LC in reset → DO high [DS LC p.18]). If it does not, the front side is pulling DO low.
   - On the scope, check that LC OSC (pin 60) does **not** oscillate while the LC is in reset; the clock stays stopped until it is configured [DS LC p.17].
5. **Stuck key.** Measure KI1–KI5 (pins 50–54) during scan. KI has 50–250 k internal pull-downs [DS LC p.3], so a KI pin with repetitive high pulses while no key is touched marks the stuck row/column.

Also clarify with the user whether "luzes a funcionar" means the 12 V backlight only (no information about the MCU) or HEF-driven indicator LEDs showing a pattern (which proves DATA, CLOCK and STR are working).

---

## 4. G56 interior-temperature circuit

**Topology** [MEAS, user trace]: VDD (B) – 12.97 k MELF – node A – NTC (G56) – contact 15.

**Fit.**

| Reading | Implied NTC | Notes |
|---|---|---|
| VDD→15 = 22.1 k | 22.1 − 12.97 = **9.13 kΩ** (turn 50) | |
| DO→15 = 33.9 k | 33.9 − 9.91 − 12.97 = **11.02 kΩ** (turn 38) | |
| CE→"6" = 32.8 k (possibly 15 through a bridge, §1.4) | ≈ 9.9 kΩ | Only if the disputed CE pull-up exists |

A 9–11 k spread is consistent with a nominal 10 kΩ @ 25 °C NTC drifting a few °C between turns [INF]. The nominal value is [UNV]. **The readings fit** [MEAS].

**Powered.** Contact 15 reads 0.7 mV with 5 V on VDD.

- About 0.23 mA flows through 22 k, so the effective resistance from 15 to ground is ≲ 3 Ω, or 15 is a driven low.
- Contact 15 even sits *below* the front ground (6.4 mV). So it returns to the main-board ground through its own conductor, which is a classic dedicated **sensor ground** [INF].
- **Contact 15 is therefore the sensor return**, or an MCU pin switching the sensor low. It is not a signal: 0.7 mV carries no temperature information [CONTRA to "15 = signal"].

**The node that carries the temperature** is A:

V_A = 5 × R_NTC / (12.97 k + R_NTC), which is ≈ 2.07 V at 9.13 k and ≈ 2.30 V at 11.0 k.

**The gap.** In the validated VDD sweep (t50), only 8, 13, 15 and 17 have kΩ paths to VDD. If A sat on a ribbon contact, that contact would show 12.97 k to VDD, and none does. So **A is not on the ribbon**, directly or through a resistor below ~MΩ [MEAS]. Yet the MCU must read it somehow.

- **The contact 6 coincidence.** Contact 6 reads 1.95 V powered, which would correspond to NTC ≈ 8.3 k, i.e. a slightly warm sensor. That is tempting, but VDD→6 = 23 MΩ argues against a direct link [CONTRA].
- **Possible explanations:**
  - The sweep or trace is incomplete. A might reach the ribbon via the "golden point", a via, or a part the user did not follow.
  - The design reads the sensor differently, for example by switching 15 between an ADC input and ground.
  - The sensor path is open when powered (unlikely, given 22.1 k unpowered).

  All of these are [UNV].

**Next measurements**, in order:

1. Unpowered: node A → every contact 1–18, in both probe polarities.
2. Powered, ribbon connected: V_A, V6, V15, V9, V11 and V12 at the same time.
3. Warm G56 with a finger or a hairdryer and note **which voltage moves**. That node or contact is the temperature signal.
4. Powered with the ribbon unplugged: measure contacts 6 and 15 on the **main-board side**. This shows whether the main board drives 1.95 V onto 6 and grounds 15.

**ESP32 ADC note.** If A is ever tapped, V_A approaches 5 V when the NTC is cold (high resistance). The ESP32 input limit is VDD + 0.3 = 3.6 V [DS ESP32 p.52, Table 5-3], so a divider or buffer would be needed [INF].

---

## 5. The "NC", unknown and "seat-heater potentiometer" labels

| Contact | User label | Verdict |
|---|---|---|
| 18 | NC | **Supported** [MEAS]. OL in every sweep; 1.19 mV powered. |
| 6 | NC | **Front side probably supported, main side not.** No kΩ path in the validated readings; the only kΩ reading (32.8 k, pre-validation) is probably bridging to 15 [INF, §1.4]. It reads 1.95 V powered, so the main board drives it. It is used or terminated on the main side. |
| 9 | NC | **Contradicted** [CONTRA]. 46.6 k to GND (validated t50) and 1.13 V powered. |
| 11, 12 | unknown | Each has a 10 k pull-down on the front board. 11 receives about 50 µA from the main board, 12 receives none. They could be inputs to the MCU (switch or variant sense) or a resistive pot path [INF]. |
| 5, 14 | right / left seat-heater pots | **Not supported** [INF, leaning CONTRA]. See the reasons below. |

Reasons the 5/14 pot label is not supported:

- A pot wiper always has a finite resistance to at least one pot end. Yet 5 and 14 are OL to GND, VDD, OE and every chip pin, and both read exactly 5.0 V powered.
- Two wipers both parked at the 5 V end is possible but unlikely.
- 5 and 14 form a **mirror pair under 180° rotation** (5↔14), if the §1.4 layout is right. Placing two identical supply pins symmetrically is a common anti-reversal choice, so these look more like supplies (e.g. a switched 5 V for LEDs, the fan or the pots) [INF, layout-dependent].

Decisive test:

- Unpowered, turn each seat-heat wheel through its range while logging the resistance of 5↔14, 5/14↔{1, 9, 10, 11, 12, 6, 18}, GND→9, GND→11 and GND→12.
- Also trace V42 pins 1–2 to 1, 5 and 14 to find the fan supply.

---

## 6. ESP32 interface review

### 6.1 Proposal under review

- 10 k series / 15 k to GND on DATA, CL, CE, STR and OE into GPIO 25, 26, 27, 33 and 23.
- 100 k / 150 k on DO into GPIO 32.
- GND taken from contact 2.
- ESP32 powered from laptop USB; module powered from the 12 V bench supply.

### 6.2 Static levels

- **GPIO choice is fine.** None of these GPIOs is a strapping pin (strapping pins are 0, 2, 5, 12, 15 [DS ESP32 p.22]).
- **ESP32 input thresholds:** VIH = 0.75 × 3.3 = 2.475 V, VIL = 0.825 V, CIN ≈ 2 pF, leakage ≤ 50 nA [DS ESP32 p.52].
- **10k/15k on push-pull lines:** 5.0 V → 3.00 V, a VIH margin of **0.52 V**. At VDD = 4.75 V the margin is 0.37 V. The extra load (25 k) is negligible on push-pull lines. OK statically.
- **DO with 100k/150k:** the 250 k load on the ~10 k pull-up gives DO-high = 4.81 V and 2.88 V at the GPIO, a margin of **0.41 V**. The MCU's VIH (0.65 × VDD = 3.25 V [DS MC9S12 p.96]) is unaffected.
- **Why a stiffer DO divider does not work.** With 10k/15k on DO, DO-high would drop to 3.57 V at the contact and 2.14 V at the GPIO, which fails VIH. A divider on an open-drain line forces a choice between loading and speed.

### 6.3 Timing

**CCB limits:** tøH, tøL, tds, tdh, tcs and tch are each ≥ 160 ns, and the bus allows tr/tf ≤ 160 ns [DS LC p.2]. The bus may therefore legally run at about 3 MHz. The actual MCU clock rate is unknown.

**10k/15k lines.** Thevenin resistance is 6 k. With 12–32 pF (2 pF pin plus jumper wires or breadboard):

- τ = 72–192 ns.
- Rising delay to VIH = 1.74 τ = **125–334 ns**.
- Falling delay to VIL = 1.29 τ = 93–248 ns.

That is comparable to or larger than the 160 ns setup and hold times [DS LC p.2 for the limits; the delays are calculated]. Different wire capacitance on DATA and CL creates skew. **The divider fails at maximum CCB speed and is probably fine at bit-bang rates (≤ 500 kHz)** [INF].

**DO (100k/150k).** Thevenin resistance is 60 k:

- τ = 0.72–1.9 µs.
- Delay to VIH = 1.95 τ = **1.4–3.8 µs**.
- This comes on top of DO's own rise through 10 k: the datasheet gives tdr ≤ 1.5 µs at 4.7 k / 10 pF [DS LC p.2].

The sniffer will see KD bits late, and will mis-sample them if the MCU clocks the 43H read at ≳ 100–200 kHz [INF].

**Firmware.** The software side is a hard constraint, not a detail.

- GPIO interrupts on the ESP32 cannot reliably capture µs-scale bits [INF; interrupt latency is not in the provided datasheet].
- Use I2S/LCD-cam parallel capture or the SPI slave peripheral [INF].
- **CE cannot serve as SPI CS** [DS]. The CCB address byte is clocked while **CE is low**, and CE rises only for the data [DS LC p.7, p.11].

### 6.4 Other faults in the proposal

1. **Back-powering.** If the ESP32 is unpowered while the module runs, each 10k/15k tap feeds about (5 − 0.6)/10 k ≈ 0.44 mA through the GPIO clamp. Five such lines give about 2.2 mA (DO adds ~0.04 mA through 100 k) into the dead 3.3 V rail. That is enough for phantom brown-out behaviour [INF].
2. **CE in reset or tri-state.** If CE really has the disputed 10 k pull-up, the 25 k divider against it gives 3.57 V, below the LC75854's VIH1 = 0.8 × VDD = 4.0 V [DS LC p.2]. This only matters while the MCU is high-impedance, but it changes bus behaviour exactly in the fault scenario you want to observe [INF]. Without the pull-up, CE simply floats near 0 V through the 15 k.
3. **Ground.**
   - A laptop on a mains charger may be earthed, or floating through Y-capacitors. The bench supply negative may be earthed too [INF].
   - Any ground-loop current then flows through the single thin ribbon GND conductor (6.4 mV offset already) [MEAS for the offset].
   - **Connect GND first and disconnect it last.** Prefer running the laptop on battery or through a USB isolator, and use one short ground lead at the main-board end of the ribbon.
4. **Unanchored numbering, with 12 V on contact 1.**
   - A 10k/15k tap landing on 12 V would put an unloaded 7.2 V at the divider, above the ESP32's VDD + 0.3 = 3.6 V limit [DS ESP32 p.52]. The 10 k limits the clamp current to under 1 mA, so failure is not certain, but the condition is out of spec [INF].
   - An LVC245 input on 12 V exceeds its 6.5 V absolute maximum [DS LVC245 p.4].
   - **Check every tap point with the DMM while powered before connecting anything.**
5. **STR and OE** are not needed for CCB decoding. They are optional, for HEF LED-state decoding [INF].

**Verdict:** marginal [INF]. It might work for a slow bit-banged bus. It has no margin at the speeds the datasheet allows, it is fragile on DO, and it has back-power and ground hazards.

### 6.5 Simplest robust alternative

1. **Start with a cheap 8-channel 24 MS/s USB logic analyzer** (FX2-class, sigrok/PulseView).
   - It answers the unknowns before you design anything: clock rate, CL idle polarity, whether traffic exists at all (§3.4), and DO behaviour.
   - Clone input stages are usually 5 V tolerant, but check the specific board [UNV].
   - A CCB decode can be improvised with the SPI decoder, CS ignored, then framed by CE manually [INF].
2. **For a permanent ESP32 sniffer, use an SN74LVC245A at VCC = 3.3 V** (from the ESP32's 3V3).
   - Wiring: DIR fixed A→B, /OE = GND, a 100 k pull-down on each A input.
   - Up to 8 channels: DATA, CL, CE, DO, STR, OE and 2 spare.
   - Inputs accept 5 V while running at 3.3 V (VI up to 5.5 V recommended, 6.5 V absolute maximum) [DS LVC245 p.1, p.4–5].
   - VIH = 2.0 V and VIL = 0.8 V at VCC 2.7–3.6 V [DS p.5], with large margin on 5 V CMOS levels.
   - tpd ≤ 6.3 ns [DS p.1].
   - Ioff partial-power-down: no back-powering when unpowered [DS p.1, p.9].
   - Input leakage in the µA range, so no loading of DO.
3. **CD4050B as a fallback.** It runs from VCC 3–18 V [DS CD4050 p.6], and its inputs may exceed VCC [DS p.1]. However, propagation delay is specified only at ≥ 5 V: tPLH 70/140 ns and tPHL 55/110 ns typ/max at 5 V [DS p.11]. At 3.3 V it will be slower (≳ 150–250 ns [INF]), which is too close to the 160 ns CCB minimums. Hex package, so 6 channels.

### 6.6 Writing (injecting key presses)

**Driving the CCB lines from a 3.3 V GPIO fails.**

- LC75854 VIH1 = 0.8 × VDD = **4.0 V** [DS LC p.2].
- HEF4894B VIH = **3.5 V** at VDD 5 V [DS HEF p.6].
- A 74AHCT/HCT buffer at 5 V would fix the levels, but the MCU drives DATA, CL and CE push-pull. Injecting frames means **bus contention** unless you cut the lines and sit as a man-in-the-middle. Not recommended [INF].

**Wire-OR on DO is electrically possible but logically useless for injection.**

- Electrically: DO is open-drain with a pull-up [DS LC p.6]. Use a 2N7002, not a raw ESP32 pin, which would see 5 V when released (absolute maximum 3.6 V [DS ESP32 p.52]).
- You can pull DO low to fake a key-read request.
- During the 43H read, KD = 1 means "pressed" [DS LC p.11]. With the usual convention (1 = released/high [INF]: the datasheet does not state the bit polarity on DO), the LC actively drives 0 for unpressed keys. An open-drain tap can only force lows, so it can **mask** key presses but **cannot create** them.
- Confirm the polarity with one logic-analyzer capture of a real key press.

**Injecting at the KS/KI matrix: the simplest robust write path** [DS + INF].

- KS1–KS6 are CMOS outputs (high in normal mode). KI1–KI5 have 50–250 k internal pull-downs [DS LC p.3, p.6], and VIH2 = 0.6 × VDD = 3.0 V [DS p.2].
- Wire an optocoupler phototransistor or a photoMOS relay across a key: collector to KSn, emitter to KIm.
  - KI rises to about VDD − VCE(sat) ≈ 4.8 V at 50–100 µA.
  - Dark current (~0.1 µA) × 100 k ≈ 10 mV, far below VIL.
- Advantages: galvanically isolated, no contention, the LC75854 does the debounce, and the MCU sees a genuine key [INF].
- Hold each press ≥ 800 T, and ≥ 1600 T if the two scans disagree, i.e. ≥ 16–32 ms at 50 kHz [DS LC p.12, p.23].
- Caveats:
  - In sleep mode only KS lines set high are scanned [DS LC p.13].
  - Multi-key presses may need diodes [DS LC p.14].
- Solder to the key pads on the button side rather than to the QFP pins.

---

## 7. Comparison with ChatGPT's final claims

| # | ChatGPT claim | Verdict | Reason |
|---|---|---|---|
| a1 | 16 = DATA shared (LC DI 100 Ω, HEF D 1 kΩ) | **Agree** | LC64→16 = 100, HEF2→16 = 1.01 k; star arithmetic closes to 0.1 % |
| a2 | 7 = CLOCK shared (100 Ω / 1 kΩ) | **Agree** | 99.7 + 1009 = 1108.7 vs 1109 measured |
| a3 | 8 = CE | **Agree** | LC62→8 = 100 Ω. Whether CE has a 10 k pull-up is conflicting (t50 vs t38); see §2. |
| a4 | 17 = DO | **Agree** | LC61→17 = 100 Ω; the 9.91 k pull-up is on the chip side |
| a5 | 3 = STR | **Agree** | HEF1→3 = 1.01 k |
| a6 | 4 = OE via 1 kΩ | **Agree** | HEF19→4 = 1.001 k, with no pull resistor |
| a7 | 2 = GND, 13 = VDD 5 V | **Agree** | 0.001 Ω continuity to both chips; 5.0 V powered |
| a8 | 1 = backlight 12 V | **Agree (12 V) / Unverifiable (backlight)** | 12 V measured; LED function rests on the user's statement only |
| b1 | 5 = right, 14 = left seat-heater pot | **Unverifiable, and the readings argue against** | OL to every rail and pin; both exactly 5.0 V; they form a symmetric 5↔14 mirror pair |
| b2 | 15 = G56 sensor signal, readable by ESP32 ADC | **Disagree** | 0.7 mV powered (below GND contact 2), so it is a return or grounded node. The temperature is at node A, which is not on the ribbon per the t50 sweep. |
| b3 | 10 = V42 fan circuit | **Agree** (connection) / **Unverifiable** (role) | User trace R1/U1 and V42-3→10 = 10.12 k; drive vs feedback unknown |
| b4 | 6, 9, 18 = NC | **Disagree** for 9 (46.6 k to GND). **Partly** for 6 (front-side NC, but driven to 1.95 V by the main board). **Agree** for 18. | t50 validated sweep plus powered voltages |
| c | "Assuming OK, the voltages are plausible" (DO 0.41, CL 0.38, CE 0.39, G56 0.7 mV) | **Disagree** | A healthy idle DO must be ~5 V [DS LC p.12/18]. 0.4 V levels are averages a DMM cannot interpret. 0.7 mV is not a sensor signal. |
| d | "1.1 kΩ corresponds to SMD resistors marked 112" | **Disagree** | 1.109 k = 99.7 Ω + 1.009 k in series through the contact. The discrete part is ~1.0 k (102/1001). The 112 parts in crop `p06_resgroupA` are other parts, likely LED resistors [INF]. |
| e | 10k/15k and 100k/150k dividers are adequate | **Disagree** | 0.4–0.5 V VIH margin; 125–334 ns delay vs 160 ns CCB minimums; 1.4–3.8 µs on DO; back-powering; ground; no 12 V protection. Use a logic analyzer first, then an LVC245. |

---

## 8. Five largest anomalies / open items

1. **DO at 0.41 V** while a healthy idle module should show ~5 V.
   - CE, CL and DO all sit at 0.38–0.41 V. That fits either duty-cycle averaging with a pending, unserviced key request (H1) or a common static fault on the MCU side (H2b).
   - CL misses the averaging model: about 0.22 V predicted vs 0.38 V measured.
   - Only the logic analyzer or scope, or the known-good module on the same bench, can decide.
2. **CE pull-up conflict.**
   - VDD→8 = 10.02 k (t50) suggests one.
   - LC62→17, LC61→8 and LC62→15 all read OL (t38), against the ~20 k / 20 k / 32 k a pull-up would predict.
   - 8 and 17 face each other, so the t50 reading may be bridged.
   - Measure LC62→13 and 8↔17.
3. **The G56 signal node A is not on the ribbon** per the validated sweep, while contact 15 is ~0 V. Where the MCU reads the temperature is unresolved.
4. **Contact 9 is not NC** (46.6 k to GND, 1.13 V powered). **Contact 6 is driven to 1.95 V** by the main board, close to the expected V_A, but there is no front-side path.
5. **OE at 2.85 V**: legal only if it is PWM. **5 and 14** are both exactly 5 V and isolated from everything, so the "seat-heater pot" label is unsupported.
