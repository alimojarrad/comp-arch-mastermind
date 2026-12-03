# Mastermind Controller – Moore FSM Design (Member 1)

This folder contains the controller of the Mastermind game: the state diagram, encoding,
truth tables, K-maps, next-state and output equations, and two Verilog versions of the FSM
that are checked against each other.

| File | Contents |
|---|---|
| `FSM_DESIGN.md` | This document: tables, K-maps, equations |
| `state_diagram.drawio` | Editable state diagram (open in draw.io / diagrams.net) |
| `figures/state_diagram.png` | State diagram image for the slides |
| `figures/kmap_D2.png`, `kmap_D1.png`, `kmap_D0.png` | K-map images for the slides |
| `full_truth_table.csv` | Full truth table: all 8 states × 32 input combinations (256 rows) |
| `mastermind_fsm.v` | FSM written with a `case` statement |
| `mastermind_fsm_eq.v` | Same FSM written with the K-map equations |
| `tb_fsm_compare.v` | Testbench that runs both versions side by side |
| `Makefile` | `make` runs the comparison (Icarus Verilog) |

---

## 1. Inputs and outputs

**Inputs (status signals from the datapath):**

| Symbol | Signal | Meaning |
|---|---|---|
| S | start | one-clock pulse when Start is pressed |
| Sb | submit | one-clock pulse when Submit is pressed |
| V | code_valid | the candidate code has 4 different digits |
| E4 | exact_four | exact count = 4 (code cracked) |
| AL | attempt_last | the current guess is the 8th attempt |

`rst` is a synchronous reset: when it is 1, the state goes to IDLE (000) on the next clock
edge, whatever the other inputs are. It is implemented in the flip-flops, so it does not
appear in the D equations.

**What the FSM expects from the datapath:** S and Sb last exactly one clock; V is valid
while in GEN_CODE; E4 and AL are valid while in SHOW_FEEDBACK.

## 2. State encoding and Moore outputs

3 D flip-flops (Q2 Q1 Q0), all 8 codes used.

| State | Q2 Q1 Q0 | Description | Moore outputs = 1 |
|---|---|---|---|
| IDLE | 0 0 0 | Waiting for Start | ready |
| GEN_CODE | 0 0 1 | Capture a code, repeat until digits are distinct | code_load, attempt_clr, fb_clr |
| INPUT | 0 1 0 | Player sets switches, waits for Submit | input_en |
| CHECK_EXACT | 0 1 1 | Store exact-match count | exact_load |
| CHECK_PARTIAL | 1 0 0 | Store partial-match count | partial_load |
| SHOW_FEEDBACK | 1 0 1 | Update LEDs, count the attempt | fb_load, attempt_inc |
| WIN | 1 1 0 | Code cracked | win |
| LOSE | 1 1 1 | Out of attempts, code revealed | lose, show_code |

Output table (one row per state, one column per output):

| Q2Q1Q0 | ready | code_load | attempt_clr | fb_clr | input_en | exact_load | partial_load | fb_load | attempt_inc | win | lose | show_code |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 000 | 1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 001 | 0 | 1 | 1 | 1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 010 | 0 | 0 | 0 | 0 | 1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 011 | 0 | 0 | 0 | 0 | 0 | 1 | 0 | 0 | 0 | 0 | 0 | 0 |
| 100 | 0 | 0 | 0 | 0 | 0 | 0 | 1 | 0 | 0 | 0 | 0 | 0 |
| 101 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 1 | 1 | 0 | 0 | 0 |
| 110 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 1 | 0 | 0 |
| 111 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 1 | 1 |

## 3. State diagram

![State diagram](figures/state_diagram.png)

15 arrows plus reset. In SHOW_FEEDBACK, **win is checked before lose** (E4 has priority),
so guessing the code on the 8th attempt is a win.

## 4. Next-state truth tables

### 4a. Transition table

| Current state | Condition | Next state |
|---|---|---|
| IDLE (000) | S = 0 | IDLE (000) |
| IDLE (000) | S = 1 | GEN_CODE (001) |
| GEN_CODE (001) | V = 0 | GEN_CODE (001) |
| GEN_CODE (001) | V = 1 | INPUT (010) |
| INPUT (010) | Sb = 0 | INPUT (010) |
| INPUT (010) | Sb = 1 | CHECK_EXACT (011) |
| CHECK_EXACT (011) | always | CHECK_PARTIAL (100) |
| CHECK_PARTIAL (100) | always | SHOW_FEEDBACK (101) |
| SHOW_FEEDBACK (101) | E4 = 1 | WIN (110) |
| SHOW_FEEDBACK (101) | E4 = 0, AL = 1 | LOSE (111) |
| SHOW_FEEDBACK (101) | E4 = 0, AL = 0 | INPUT (010) |
| WIN (110) | S = 0 | WIN (110) |
| WIN (110) | S = 1 | GEN_CODE (001) |
| LOSE (111) | S = 0 | LOSE (111) |
| LOSE (111) | S = 1 | GEN_CODE (001) |
| any | rst = 1 | IDLE (000) |

### 4b. Truth table with don't-cares (X)

Each state looks at no more than two inputs, so every other input is a don't-care.
These 16 rows cover all 256 combinations.

| Q2 | Q1 | Q0 | S | Sb | V | E4 | AL | Next | D2 | D1 | D0 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 0 | 0 | 0 | 0 | X | X | X | X | IDLE | 0 | 0 | 0 |
| 0 | 0 | 0 | 1 | X | X | X | X | GEN_CODE | 0 | 0 | 1 |
| 0 | 0 | 1 | X | X | 0 | X | X | GEN_CODE | 0 | 0 | 1 |
| 0 | 0 | 1 | X | X | 1 | X | X | INPUT | 0 | 1 | 0 |
| 0 | 1 | 0 | X | 0 | X | X | X | INPUT | 0 | 1 | 0 |
| 0 | 1 | 0 | X | 1 | X | X | X | CHECK_EXACT | 0 | 1 | 1 |
| 0 | 1 | 1 | X | X | X | X | X | CHECK_PARTIAL | 1 | 0 | 0 |
| 1 | 0 | 0 | X | X | X | X | X | SHOW_FEEDBACK | 1 | 0 | 1 |
| 1 | 0 | 1 | X | X | X | 1 | X | WIN | 1 | 1 | 0 |
| 1 | 0 | 1 | X | X | X | 0 | 1 | LOSE | 1 | 1 | 1 |
| 1 | 0 | 1 | X | X | X | 0 | 0 | INPUT | 0 | 1 | 0 |
| 1 | 1 | 0 | 0 | X | X | X | X | WIN | 1 | 1 | 0 |
| 1 | 1 | 0 | 1 | X | X | X | X | GEN_CODE | 0 | 0 | 1 |
| 1 | 1 | 1 | 0 | X | X | X | X | LOSE | 1 | 1 | 1 |
| 1 | 1 | 1 | 1 | X | X | X | X | GEN_CODE | 0 | 0 | 1 |

### 4c. Full truth table

The full version with every input written out (8 states × 2⁵ input combinations = 256 rows)
is in `full_truth_table.csv`. It opens in Excel or LibreOffice. Too big for a slide: show
the first rows, then explain that 4b is the same table compressed with X.

## 5. K-maps

The D functions have 8 variables (Q2 Q1 Q0 + 5 inputs), too many for an ordinary K-map.
Because each state depends on at most two inputs, we use **variable-entered K-maps
(VEM)**: a 3-variable map over Q2 Q1 Q0, where each cell holds the value of D for that
state, written as 0, 1, or a function of the inputs.

**Grouping rules for a VEM:**
1. Group cells that contain the **same input term** (e.g. two cells with S′) → product of the
   state variables of the group × that term.
2. A cell containing **1** may be included in any group (1 covers every term), but it still
   needs its own covering, since a term like Q1′Q0V only covers it when V = 1.
3. Cells with 0 are never included. Groups are rectangles of 1, 2 or 4 cells, as usual.

Columns are Q1Q0 in Gray order (00, 01, 11, 10); rows are Q2.

### D2

| Q2 \ Q1Q0 | 00 | 01 | 11 | 10 |
|---|---|---|---|---|
| 0 | 0 | 0 | 1 | 0 |
| 1 | 1 | E4 + AL | S′ | S′ |

![K-map D2](figures/kmap_D2.png)

- Cell 011 = 1 → **Q2′Q1Q0**
- Cell 100 = 1 → **Q2Q1′Q0′**
- Cell 101 = E4 + AL, grouped with 100 (a 1) → **Q2Q1′E4 + Q2Q1′AL**
- Cells 111 and 110 = S′ → **Q2Q1S′**

**D2 = Q2′Q1Q0 + Q2Q1′Q0′ + Q2Q1′E4 + Q2Q1′AL + Q2Q1S′**

### D1

| Q2 \ Q1Q0 | 00 | 01 | 11 | 10 |
|---|---|---|---|---|
| 0 | 0 | V | 0 | 1 |
| 1 | 0 | 1 | S′ | S′ |

![K-map D1](figures/kmap_D1.png)

- Cell 001 = V, grouped with 101 (a 1) → **Q1′Q0V**
- Cell 010 = 1 → **Q2′Q1Q0′**
- Cell 101 = 1 → **Q2Q1′Q0**
- Cells 111 and 110 = S′ → **Q2Q1S′**

**D1 = Q1′Q0V + Q2′Q1Q0′ + Q2Q1′Q0 + Q2Q1S′**

### D0

| Q2 \ Q1Q0 | 00 | 01 | 11 | 10 |
|---|---|---|---|---|
| 0 | S | V′ | 0 | Sb |
| 1 | 1 | E4′·AL | 1 | S |

![K-map D0](figures/kmap_D0.png)

- Cell 100 = 1 → **Q2Q1′Q0′**
- Cell 000 = S, grouped with 100 (a 1) → **Q1′Q0′S**
- Cell 001 = V′ → **Q2′Q1′Q0V′**
- Cell 010 = Sb → **Q2′Q1Q0′Sb**
- Cell 101 = E4′AL, grouped with 111 (a 1) → **Q2Q0E4′AL**
- Cell 111 = 1 → **Q2Q1Q0**
- Cell 110 = S, grouped with 111 (a 1) → **Q2Q1S**

**D0 = Q2Q1′Q0′ + Q1′Q0′S + Q2′Q1′Q0V′ + Q2′Q1Q0′Sb + Q2Q0E4′AL + Q2Q1Q0 + Q2Q1S**

(Factored form, same function: D0 = Q1′Q0′(Q2 + S) + Q2′Q1′Q0V′ + Q2′Q1Q0′Sb + Q2Q0E4′AL + Q2Q1(Q0 + S).)

### Check

The equations were checked against all 256 rows of `full_truth_table.csv` (0 differences)
and in simulation against the `case` version of the FSM (section 7).

## 6. Output equations

Moore outputs depend only on the state, so each output is the decode of its state code:

| Output | Equation | State |
|---|---|---|
| ready | Q2′Q1′Q0′ | 000 |
| code_load = attempt_clr = fb_clr | Q2′Q1′Q0 | 001 |
| input_en | Q2′Q1Q0′ | 010 |
| exact_load | Q2′Q1Q0 | 011 |
| partial_load | Q2Q1′Q0′ | 100 |
| fb_load = attempt_inc | Q2Q1′Q0 | 101 |
| win | Q2Q1Q0′ | 110 |
| lose = show_code | Q2Q1Q0 | 111 |

All 8 codes are used, so there are no unused-state don't-cares that could shorten these.

## 7. Verilog and verification

- **`mastermind_fsm.v`**: state register (`always @(posedge clk)` with synchronous reset),
  next-state logic (`always @(*)` with a `case` on the state), output logic (one `assign`
  per output).
- **`mastermind_fsm_eq.v`**: three D flip-flops whose inputs are the D2/D1/D0 equations
  above, plus the output equations.
- **`tb_fsm_compare.v`**: runs both FSMs side by side and compares state and all 12 outputs
  after every clock:
  1. 200 000 cycles of random inputs (with an occasional reset);
  2. an exhaustive pass that loads each of the 8 states and applies all 64 combinations of
     (rst, S, Sb, V, E4, AL).

Run it with `make` in this folder (needs Icarus Verilog). Result:

```
cycles compared : 200515
states visited  : 11111111
mismatches      : 0
ALL TESTS PASSED
```

## 8. Handoff to Member 2 – Logisim circuit

Build the controller from these equations (′ = NOT):

```
D2 = Q2'Q1Q0 + Q2Q1'Q0' + Q2Q1'E4 + Q2Q1'AL + Q2Q1S'
D1 = Q1'Q0V + Q2'Q1Q0' + Q2Q1'Q0 + Q2Q1S'
D0 = Q2Q1'Q0' + Q1'Q0'S + Q2'Q1'Q0V' + Q2'Q1Q0'Sb + Q2Q0E4'AL + Q2Q1Q0 + Q2Q1S
```

- **Parts:** 3 D flip-flops; NOT gates for Q2, Q1, Q0, S, V, E4; AND gates for the
  product terms (5 for D2, 4 for D1, 7 for D0); one OR gate per D input (5, 4 and 7 inputs).
- **Outputs:** 8 three-input AND gates, one per state (section 6). code_load, attempt_clr
  and fb_clr share one gate, as do fb_load/attempt_inc and lose/show_code.
- **Reset:** the reset is synchronous, so AND each D input with rst′ before the flip-flop
  (Logisim's built-in reset pin is asynchronous).
- **Test:** put a pin on each input and a probe on Q2Q1Q0, then step through one full game
  following the state diagram, including WIN, LOSE and the GEN_CODE retry loop.

## 9. Slides (Member 1 section)

1. Game description and inputs/outputs of the controller (section 1)
2. State encoding table (section 2)
3. Moore state diagram (`figures/state_diagram.png`)
4. Transition table and truth table with don't-cares (sections 4a, 4b)
5. Variable-entered K-map method (section 5 intro)
6. K-maps for D2, D1, D0 (`figures/kmap_*.png`)
7. Output equations (section 6)
8. FSM Verilog: `case` version next to the equation version
9. Verification: compare testbench result (section 7)
