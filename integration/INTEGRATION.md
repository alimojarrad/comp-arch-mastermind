# Mastermind – Integration, Verification and Board (Member 4 – Muhammet Necati)

This folder joins every member's modules into the full game, tests the whole design
through the board pins, and contains what is needed to build it for the Basys 3.

| File | Contents |
|---|---|
| `INTEGRATION.md` | This document |
| `datapath.v` | Datapath: Member 2's and Member 3's modules joined into one block |
| `mastermind_top.v` | Top module: buttons → debounce → edge detect → FSM ↔ datapath → LEDs and 7-segment |
| `basys3.xdc` | Pin constraints (from Digilent's official Basys-3-Master.xdc) |
| `tb_mastermind.v` | Self-checking full-game testbench: every PDF Section 8 test + arrow coverage |
| `Makefile` | `make` / `make eq` / `make all` / `make synth` (Icarus Verilog, Yosys) |
| `plot_waves.py` | Draws the waveform figures from the VCD |
| `figures/waveform_*.png` | Waveform images of the state sequence for the slides |
| `tb_mastermind.gtkw` | GTKWave layout (`make wave`) |
| `build_vivado.tcl`, `program_basys3.tcl` | Vivado batch build (bitstream) and board programming |

---

## 1. How the parts are connected

```
            ┌────────────── mastermind_top.v ────────────────────────────────────────┐
 BTNU ──> debounce ──> edge_detect ──> start ─┐                                    │
 BTNC ──> debounce ──> edge_detect ──> submit ┼──> mastermind_fsm (M1)            │
 BTND ──> 2-FF sync ─┐                         │     │ control: code_load, attempt_clr,
 power-on reset ─────┴─ OR ──> rst (all)      │     │ fb_clr, input_en, exact_load,
                                               │     │ partial_load, fb_load, attempt_inc
                                               │     ▼                  ▲ status: V, E4, AL
 SW[11:0] ────────────────────────────────────┴──> datapath.v ─────────┘
                                                     │ leds[15:0] ───────────────> LED[15:0]
                                                     │ code
 display mux (show_code / win / SW) ──> seg7_driver ──> AN[3:0], SEG[6:0];  DP = ~ready
            └──────────────────────────────────────────────────────────────────────┘

 datapath.v
   lfsr16 ── candidate_code ─┬─> distinct_check ──> code_valid (V)
                             └─> code_reg (en: code_load) ──> code ─┐
   SW ──> guess_reg (en: input_en & submit) ──> guess ──────────────┼─> match_logic
                                                                     │     │ exact, partial
   attempt_counter (clr: attempt_clr, inc: attempt_inc) ─ attempt ──┼─> feedback_regs
        └─> attempt_last (AL)                                             ├─> exact_four (E4)
                                                                          └─> leds[15:0]
```

All modules from the other members are used **unchanged** (except the missing
`edge_detect` module, see section 6). Port names are exactly the ones in
`FSM_DESIGN.md`, `CODEGEN_DESIGN.md` and `TARIK_OZET.md`.

### Timing of one guess (one clock per state)

| State | What happens on the clock edge that leaves it |
|---|---|
| INPUT | the `submit` pulse loads `guess_reg` and the FSM moves to CHECK_EXACT (same edge) |
| CHECK_EXACT | `exact_reg <= exact` (match_logic already sees the new guess) |
| CHECK_PARTIAL | `partial_reg <= partial`; `exact_four` is now valid |
| SHOW_FEEDBACK | `leds <= {attempt bar, partial bar, exact bar}`, `attempt <= attempt + 1`; FSM reads E4 and AL |

`attempt_last` = `attempt >= 7`: during SHOW_FEEDBACK of the 8th guess the counter
still holds 7, so AL = 1 exactly when the FSM needs it. E4 is checked first, so a
correct 8th guess is a win.

### GEN_CODE

`distinct_check` looks at the LFSR output itself, and `code_reg` loads it every
cycle while in GEN_CODE. On the edge where V = 1 the FSM leaves GEN_CODE and
`code_reg` keeps exactly the value that was checked. Because the LFSR runs every
clock, the code depends on when the player presses Start.

## 2. Design decisions in the top module

**What the 7-segment display shows:**

| State | Display | LEDs |
|---|---|---|
| IDLE | live switches, **all 4 decimal points on** (= "ready, press Start") | off |
| GEN_CODE, INPUT, CHECK_*, SHOW_FEEDBACK | live switches = the guess being typed | last feedback |
| WIN | the code, **blinking** (~1.5 Hz) | last feedback (4 exact) |
| LOSE | the **hidden code** (`show_code`) | last feedback, 8 attempt LEDs |

**Power-on reset.** After the FPGA is configured every flip-flop starts at 0. The
LFSR only gets its non-zero seed from `rst`, and an all-zero LFSR stays 0 forever
(0000 is never a valid code, so the game would hang in GEN_CODE until someone
presses BTND). The top module therefore holds `rst` high for the first 15 clocks
after power-up. The testbench checks this (T0: no reset button is pressed).

**Reset button.** BTND goes through a 2-FF synchronizer, not a debouncer: bouncing
only repeats the reset, which is harmless, and the debouncers themselves use `rst`.

**Parameters.** `DEBOUNCE_CNT` (1 000 000 = 10 ms), `REFRESH_BITS` (18 → ~1.5 kHz
digit rate), `BLINK_BITS` (26) are big on the board and tiny in the testbench, as
the PDF suggests. `USE_EQ_FSM = 1` builds the controller from Member 1's D2/D1/D0
equations instead of the `case` version.

## 3. Full-game testbench (`tb_mastermind.v`)

The testbench only drives the **board pins** (`btnU`, `btnC`, `btnD`, `sw`) and reads
`led`, `an`, `seg`, `dp`, so the whole chain is tested, including debounce (every
press starts with a bounce) and the 7-segment multiplexing (the display is decoded
back into digits). A known code is forced by overriding the LFSR register (bypassing
the LFSR, as the PDF asks). Expected exact/partial values come from an independent
reference model (general Mastermind formula Σ min(count in code, count in guess)),
not from the `common − exact` idea used in `match_logic`.

| # | Test (PDF Section 8 + extra) | Checked | Result |
|---|---|---|---|
| T0 | Power-on, no button | IDLE, ready, DP on, LEDs off, LFSR seeded, display = SW | PASS |
| T1 | New game | code loaded, attempts 0, LEDs cleared, display = guess | PASS |
| T2 | All wrong 1234 / 5677 | exact 0, partial 0, LEDs | PASS |
| T3 | Only partial 1234 / 4321 | exact 0, partial 4 | PASS |
| T4 | Mixed 1234 / 1326 | exact 1, partial 2 | PASS |
| T5 | Repeated guess digits 1234 / 1111 | exact 1, partial 0 | PASS |
| T6 | Start pressed during a game | ignored | PASS |
| T7 | Out of attempts (8 wrong) | LOSE, show_code, 8 attempt LEDs, **display shows 1234** | PASS |
| T8 | Submit in LOSE | ignored, counter saturated at 8 | PASS |
| T9 | Invalid code rejected (1123, 3303) | FSM stays in GEN_CODE, V = 0 | PASS |
| T10 | Restart from LOSE | new code, attempts 0, LEDs cleared | PASS |
| T11 | Win on last attempt (7 wrong, 8th right) | WIN, LEDs FF0F | PASS |
| T12 | WIN screen | code blinks, submit ignored | PASS |
| T13 | Perfect guess 1234 / 1234 + restart from WIN | WIN, exact 4, partial 0 | PASS |
| T14 | BTND during a game | IDLE, LEDs and counter cleared | PASS |
| T15 | Game with the real LFSR (no forcing) | stored code has distinct digits, guessing it wins | PASS |
| T16 | 200 random games | every guess vs reference model | PASS |
| T17 | **Every arrow of the state diagram** | all 15 arrows + reset taken, no illegal arrow | PASS |

```
$ make            (case FSM)                 $ make eq        (equation FSM)
 tests passed : 18 / 18                       tests passed : 18 / 18
 checks       : 12786                         checks       : 12786
 errors       : 0                             errors       : 0
 ALL TESTS PASSED                             ALL TESTS PASSED
```

Arrow coverage printed by the testbench:

```
  IDLE->IDLE 1  IDLE->GEN 1  GEN->GEN 1  GEN->INPUT 1
  INPUT->INPUT 1  INPUT->CHK_E 1  CHK_E->CHK_P 1  CHK_P->SHOW 1
  SHOW->WIN 1  SHOW->LOSE 1  SHOW->INPUT 1
  WIN->WIN 1  WIN->GEN 1  LOSE->LOSE 1  LOSE->GEN 1  reset->IDLE 1
```

**Does the testbench really catch bugs?** It was run against three deliberately
broken copies; every one failed:

| Injected bug | Tests that failed |
|---|---|
| FSM checks LOSE before WIN | T11, T12, T16 (23 errors) |
| `partial = common` (no `− exact`) | T4, T5, T11, T13, T14, … |
| `attempt_last` at 8 instead of 7 | T7, T11, T16 (364 errors) |

`make all` also runs every other member's testbench (FSM compare, LFSR, unit tests,
button, feedback, 7-segment): all pass.

## 4. Waveforms (state sequence)

Made with `python3 plot_waves.py` from `tb_mastermind.vcd` (the same file opens in
GTKWave with `make wave`).

![Full round](figures/waveform_full_round.png)

Left: Start → one-clock `start` pulse after debounce → IDLE → GEN_CODE → INPUT, code
1234 loaded. Right: guess 1326 → CHECK_EXACT stores exact = 1, CHECK_PARTIAL stores
partial = 2, SHOW_FEEDBACK updates the LEDs (0731) and the attempt counter.

![GEN_CODE retry](figures/waveform_gencode_retry.png)

Restart from LOSE with invalid codes: the FSM stays in GEN_CODE while V = 0 and moves
to INPUT on the first valid code (4170). Attempts and LEDs are cleared in GEN_CODE.

![Last attempt](figures/waveform_last_attempt.png)

8th guess wrong → LOSE (AL = 1). 8th guess right → WIN even though AL = 1 (E4 has
priority).

## 5. Synthesis and board

**Synthesis check (Yosys, `make synth`, Xilinx 7-series):** synthesizes without
errors with both FSM versions. About 130 LUTs, 167 flip-flops, 27 CARRY4, 1 BUFG,
16 inputs, 28 outputs (under 1 % of the XC7A35T LUTs).

**Vivado (on a computer with Vivado installed):**

```sh
cd integration
vivado -mode batch -source build_vivado.tcl     # -> vivado_build/mastermind.bit
vivado -mode batch -source program_basys3.tcl   # board connected over USB
```

Or in the GUI: new RTL project, part `xc7a35tcpg236-1`, add the `.v` files listed in
`build_vivado.tcl` and `basys3.xdc`, top = `mastermind_top`, Generate Bitstream.
For behavioural simulation in Vivado add `tb_mastermind.v` as a simulation source.

**Board test checklist (live demo):**

1. After programming: 4 decimal points on, LEDs off (IDLE).
2. BTNU → decimal points off; set switches, the display follows them.
3. BTNC → LD3–0 exact, LD7–4 partial, LD15–8 one more attempt LED.
4. Guess right → display blinks the code. BTNU → new game.
5. 8 wrong guesses → display shows the code, all 8 attempt LEDs on.
6. BTND at any time → back to IDLE.
7. One press must count once: press BTNC slowly and quickly, the attempt bar grows by one.

## 6. Problems found during integration

- **`Tarık/edge_detect.v` contained the button testbench instead of the module**, and
  `Tarık/tb_button.v` was an empty Vivado template, so the `edge_detect` module was
  missing from the repo. Fixed: the testbench now lives in `tb_button.v` and
  `edge_detect.v` has the module (`pulse_out = sig_in & ~sig_d`, ports as used in the
  testbench). `tb_button` passes with it.
- **`Tarık/tb_match.v` is still an empty Vivado template** (only `module tb_match();
  endmodule`). Tarık's summary mentions 10 000 random tests, so the real file was
  probably not uploaded. The match logic is still fully tested by T2–T5 and T16 here.
- **Power-on LFSR lock-up** (section 2): solved with the power-on reset in the top
  module.

## 7. Limits and things to check

- **Not yet built with Vivado here.** The design was synthesized with Yosys only;
  `build_vivado.tcl` has not been run. Timing at 100 MHz is not a concern for logic
  this small, but read `timing.rpt` after the first build.
- **The board test and the backup demo video still have to be done** on a real Basys 3.
- The folder name `Tarık` has a non-ASCII letter. Vivado on Windows sometimes has
  trouble with such paths; if it does, rename the folder to `Tarik` (the build script
  already finds it with a wildcard; update the `M3` line in the Makefile).
- Icarus prints `sorry: procedural continuous assignments are not yet fully
  supported` for the `force` that sets the code. It is only a notice: the forced value
  is a constant, so it is evaluated correctly. Vivado's simulator supports `force` fully.
- `debounce.v` uses a 20-bit counter, so `DEBOUNCE_CNT` must stay below 1 048 576.
- The random games use one fixed seed; change `r` in T16 for a different set.

## 8. Slides (Member 4 section)

1. Integration block diagram (section 1) and the signal table between members
2. Top module: button chain, power-on reset, display mux and what each state shows
3. Pin constraints (Basys 3 I/O table from the PDF next to `basys3.xdc`)
4. Testbench structure: board-pin stimulus, forced code, reference model, arrow coverage
5. Test results table + "testbench catches injected bugs" table (section 3)
6. Waveforms of the state sequence (section 4) – give one to Member 1 for the FSM slides
7. Live demo on the board (or the backup video / simulation)
