# Mastermind Project – Work Split for 4 Members

Each member **designs, writes and tests** their own part in Verilog, then we integrate
everything in the top module. The split follows Section 10 of the project PDF, balanced so
that everyone has a similar load (~17–19 h each, rough estimate) and everyone presents
**design work + Verilog code + a test + a diagram**.

Rule for everyone: **every module gets its own small testbench before integration.**
Make long counters (debounce, display refresh) a parameter so simulation stays fast (PDF Section 5 tip).

## Roles

| Member | Name | Part |
|---|---|---|
| 1 | Ali | FSM controller (state diagram, K-maps, FSM code) |
| 2 | Sena | Code generation (LFSR, digit checker, counter) + Logisim circuit |
| 3 | Tarik | Match logic + buttons, display and LEDs |
| 4 | Muhammet Necati | Top module, full testing and the board demo |

Want to swap roles, or something is unclear? Say so in the group chat. Nothing is fixed yet.

## First steps

- [ ] Read the project PDF and your section below
- [ ] Learn Verilog basics (EDA Playground needs no install)
- [ ] Team call on **[day/time]**: go over the plan, confirm roles, agree on module ports, pick a slide template

---

## Member 1 – FSM Controller  ·  ~18 h

**Files:** `mastermind_fsm.v`, `mastermind_fsm_eq.v`, `tb_fsm_compare.v`

- [ ] Moore state diagram in draw.io (8 states, all arrows + reset, outputs inside each state)
- [ ] State encoding table (Q2 Q1 Q0 and Moore outputs per state)
- [ ] Next-state truth table, full version and version with don't-cares
- [ ] K-maps → D2, D1, D0 next-state equations
- [ ] Output equations
- [ ] Hand the equations to Member 2 for the Logisim circuit
- [ ] FSM in Verilog: state register, next-state logic with a case statement, output logic
- [ ] The same FSM written with your own D2/D1/D0 equations
- [ ] Testbench that runs both FSMs side by side with random inputs and checks they always match
- [ ] Slides: encoding, truth tables, state diagram, K-maps, equations, FSM code

## Member 2 – Code Generation + Gate-Level Controller  ·  ~17 h

**Files:** `lfsr16.v`, distinct-digit checker, code/guess registers and attempt counter, `tb_lfsr.v`

- [ ] 16-bit LFSR that runs every clock (choose the taps and a non-zero seed)
- [ ] Distinct-digit checker: code_valid is 1 when all 4 digits of the candidate code are different
- [ ] Code register, guess register and attempt counter (with attempt_last for the 8th guess)
- [ ] LFSR testbench: check the period and count how many values are valid codes
- [ ] Unit tests for the registers and counter
- [ ] Logisim Evolution gate-level circuit of the controller from Member 1's equations; test it by stepping through a full game
- [ ] Slides: LFSR, code generation, Logisim circuit

## Member 3 – Match Logic + Board I/O  ·  ~18 h

**Files:** `match_logic.v` (exact/partial part), exact/partial/feedback registers, `debounce.v`, `edge_detect.v`, `seg7_driver.v`, `tb_match.v`

- [ ] Exact-match logic: number of positions where the code digit equals the guess digit
- [ ] Partial-match logic: partial = common − exact (see PDF Section 4)
- [ ] Exact and partial registers, exact_four, and the feedback register that drives the LEDs
- [ ] Match testbench: all code/guess pairs from PDF Section 8, plus a reference model for many random cases
- [ ] Debouncer and edge detector; test that a bouncy press gives exactly one pulse
- [ ] 7-segment driver: multiplexing the 4 digits and decoding 0–7
- [ ] Datapath block diagram in draw.io (registers, match logic, LFSR, counter, control signals from the FSM)
- [ ] Slides: datapath diagram, match logic, buttons, display and LEDs

## Member 4 – Integration, Verification, Board  ·  ~18 h

**Files:** `mastermind_top.v`, `datapath.v`, `tb_mastermind.v`, `basys3.xdc`

- [ ] Pin constraints from the Basys 3 reference manual (switches, buttons, LEDs, 7-segment, clock)
- [ ] Datapath module joining Member 2's and Member 3's parts
- [ ] Top module: buttons → debounce → edge detect → FSM ↔ datapath → LEDs and 7-segment; decide what the display shows in each state
- [ ] Self-checking full-game testbench that runs every test in PDF Section 8 and checks that every arrow of the state diagram was taken
- [ ] Waveform screenshots of the state sequence (GTKWave or Vivado)
- [ ] Vivado synthesis, bitstream, board test; record a backup demo video
- [ ] Slides: integration, test results, waveforms, live demo

---

## Shared / Everyone

- [ ] Read the PDF, learn Verilog basics (EDA Playground or Icarus Verilog), install the tools
- [ ] Agree together on module names and ports before writing code, so the parts connect without changes
- [ ] Agree on one slide template first; each member builds their own slides in it
- [ ] Peer review: each member reviews one other member's code (1↔2, 3↔4)
- [ ] Rehearsal: each member presents their own slides, roughly equal speaking time

## Order of work

Some parts depend on others, so go roughly in this order:

1. Agree on module ports; Member 1 finishes the state diagram and truth table
2. Everyone writes and unit-tests their own modules; Member 1 derives the equations
3. Member 4 joins everything in the top module and runs the full-game testbench
4. Board test, Logisim circuit, bug fixes
5. Slides and a demo rehearsal

## Handoffs

| What | From → To | Needed for |
|---|---|---|
| D2/D1/D0 and output equations | M1 → M2 | Logisim circuit |
| Tested modules | M1, M2, M3 → M4 | integration |
| Block list for LFSR / registers / counter | M2 → M3 | datapath diagram |
| Waveform of the state sequence | M4 → M1 | slides, next to the state diagram |

## Signals between parts (from PDF Section 3)

| Signal | From → To | Meaning |
|---|---|---|
| start, submit | M3 (buttons) → M1 (FSM) | one pulse per button press |
| code_valid | M2 (checker) → M1 | candidate code has 4 different digits |
| exact_four | M3 (exact count) → M1 | exact count = 4 |
| attempt_last | M2 (counter) → M1 | the current guess is the 8th |
| code_load, attempt_clr, fb_clr | M1 → M2/M3 | active in GEN_CODE |
| input_en | M1 → M2 | player is entering a guess |
| exact_load, partial_load | M1 → M3 | active in CHECK_EXACT / CHECK_PARTIAL |
| fb_load, attempt_inc | M1 → M2/M3 | active in SHOW_FEEDBACK |
| ready, win, lose, show_code | M1 → M4 | what the display shows |
