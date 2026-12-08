# Mastermind Code Generation & Gate-Level Controller (Member 2 – Sena)

This folder contains Member 2's deliverables for the Mastermind project:
the 16-bit LFSR, distinct-digit checker, code/guess registers, attempt counter,
unit/LFSR testbenches, and the Logisim Evolution gate-level FSM circuit.

| File | Contents |
|---|---|
| `CODEGEN_DESIGN.md` | This document: module specs, port list, timing notes, handoff |
| `lfsr16.v` | 16-bit maximal-length Fibonacci LFSR (`x^16 + x^14 + x^13 + x^11 + 1`) |
| `distinct_check.v` | Combinational 4-digit distinctness checker (`code_valid`) |
| `code_reg.v` | 12-bit secret code register |
| `guess_reg.v` | 12-bit player guess register |
| `attempt_counter.v` | 4-bit attempt counter (`0..8`) and `attempt_last` signal |
| `tb_lfsr.v` | Verifies full 65,535-cycle period and counts valid codes |
| `tb_codegen_units.v` | Self-checking unit tests for checker, registers, and counter |
| `Makefile` | `make` runs both testbenches with Icarus Verilog |
| `mastermind_fsm.circ` | Logisim Evolution gate-level FSM built from Member 1's equations |

---

## 1. Module Specifications & Ports (Handoff to Member 3 & Member 4)

### 1.1 `lfsr16` (`lfsr16.v`)
- **Parameter:** `SEED = 16'hACE1` (non-zero; guarded against `16'h0000`)
- **Polynomial:** $x^{16} + x^{14} + x^{13} + x^{11} + 1$ (taps `15, 13, 12, 10`, maximal period $2^{16}-1 = 65535$)
- **Ports:**
  - `input  wire        clk`
  - `input  wire        rst` (synchronous reset to `SEED`)
  - `output reg  [15:0] lfsr_out`
  - `output wire [11:0] candidate_code` (`lfsr_out[11:0]`)

### 1.2 `distinct_check` (`distinct_check.v`)
- **Function:** Combinational 6-comparator check on 4 × 3-bit digits (`code[11:9]`, `code[8:6]`, `code[5:3]`, `code[2:0]`).
- **Ports:**
  - `input  wire [11:0] code`
  - `output wire        code_valid` (`1` if all 4 digits are pairwise distinct)
- **Integration note:** Connect `distinct_check.code` to `lfsr16.candidate_code` (not `code_reg.code`). When `code_valid == 1` in `GEN_CODE`, `code_reg` latches `candidate_code` on the same clock edge that the FSM transitions to `INPUT`.

### 1.3 `code_reg` (`code_reg.v`)
- **Ports:**
  - `input  wire        clk`
  - `input  wire        rst`
  - `input  wire        code_load` (from FSM `GEN_CODE`)
  - `input  wire [11:0] candidate_code`
  - `output reg  [11:0] code`

### 1.4 `guess_reg` (`guess_reg.v`)
- **Ports:**
  - `input  wire        clk`
  - `input  wire        rst`
  - `input  wire        guess_load` (connect to `input_en & submit` in `datapath.v`)
  - `input  wire [11:0] sw_guess` (`SW[11:0]`)
  - `output reg  [11:0] guess`

### 1.5 `attempt_counter` (`attempt_counter.v`)
- **Ports:**
  - `input  wire       clk`
  - `input  wire       rst`
  - `input  wire       attempt_clr` (from FSM `GEN_CODE`)
  - `input  wire       attempt_inc` (from FSM `SHOW_FEEDBACK`)
  - `output reg  [3:0] attempt` (`0..8`, saturates at `8`)
  - `output wire       attempt_last` (`attempt >= 4'd7`)
- **Timing note:** In `SHOW_FEEDBACK` on the 8th guess, `attempt` is `7` (7 previous guesses completed), so `attempt_last` is `1`. On that clock edge, the FSM transitions to `LOSE` (unless `exact_four == 1`) while `attempt_inc` advances `attempt` to `8` so all 8 attempt LEDs (`LD15-LD8`) light up.

---

## 2. Running the Simulation

With Icarus Verilog installed:

```sh
cd codegen
make        # runs tb_lfsr and tb_codegen_units
```

(Or upload `lfsr16.v`, `distinct_check.v`, `code_reg.v`, `guess_reg.v`, `attempt_counter.v`, and either testbench to EDA Playground.)

---

## 3. Logisim Evolution Gate-Level FSM (`mastermind_fsm.circ`)

Built directly from Member 1's equations in `fsm/FSM_DESIGN.md` (Section 8):

- `D2 = Q2'Q1Q0 + Q2Q1'Q0' + Q2Q1'E4 + Q2Q1'AL + Q2Q1S'`
- `D1 = Q1'Q0V + Q2'Q1Q0' + Q2Q1'Q0 + Q2Q1S'`
- `D0 = Q2Q1'Q0' + Q1'Q0'S + Q2'Q1'Q0V' + Q2'Q1Q0'Sb + Q2Q0E4'AL + Q2Q1Q0 + Q2Q1S`
- Synchronous reset: each `D` input is ANDed with `rst'` before its D flip-flop.
- Output decode: 8 three-input AND gates decoding `Q2 Q1 Q0` for all Moore outputs.

### How to test a full game in Logisim Evolution
1. Open `codegen/mastermind_fsm.circ` in Logisim Evolution.
2. Pulse `rst = 1` + `clk` rising edge -> `STATE_Q2Q1Q0` becomes `000` (`IDLE`, `ready = 1`). Set `rst = 0`.
3. Set `S = 1`, toggle `clk` -> `001` (`GEN_CODE`).
4. Keep `V = 0` and toggle `clk` -> stays in `001` (retry loop). Set `V = 1`, toggle `clk` -> `010` (`INPUT`).
5. Set `Sb = 1`, toggle `clk` -> `011` (`CHECK_EXACT`) -> `100` (`CHECK_PARTIAL`) -> `101` (`SHOW_FEEDBACK`).
6. Test `WIN`: in `101` set `E4 = 1`, toggle `clk` -> `110` (`WIN`, `win = 1`).
7. Test `LOSE`: in `101` set `E4 = 0, AL = 1`, toggle `clk` -> `111` (`LOSE`, `lose_show_code = 1`).

---

## 4. Slides Outline (Member 2 Section)

1. 16-bit LFSR design: polynomial, taps, non-zero seed, maximal period ($65535$).
2. Distinct-digit checker: 6 × 3-bit comparators, valid code ratio ($1680 / 4096 \approx 41\%$).
3. Code register, guess register, and attempt counter (`attempt_last` timing).
4. Verification: `tb_lfsr` and `tb_codegen_units` results.
5. Gate-level FSM controller in Logisim Evolution (`mastermind_fsm.circ`) + full-game walkthrough.
