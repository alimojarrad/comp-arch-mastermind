#!/usr/bin/env python3
"""
plot_waves.py - draws the state-sequence waveforms for the slides
(Member 4 - Muhammet Necati)

Reads tb_mastermind.vcd (made by `make`) and saves three PNG timing diagrams
into figures/:
  waveform_full_round.png    Start -> GEN_CODE -> INPUT -> one full guess cycle
  waveform_gencode_retry.png invalid codes keep the FSM in GEN_CODE
  waveform_last_attempt.png  8th guess wrong -> LOSE, 8th guess right -> WIN

Usage:  python3 plot_waves.py [tb_mastermind.vcd]
Needs:  matplotlib
"""
import sys
import os
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import matplotlib.ticker

VCD = sys.argv[1] if len(sys.argv) > 1 else "tb_mastermind.vcd"
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "figures")
CLK_PERIOD = 10_000  # 10 ns in VCD time units (1 ps)

STATE_NAMES = ["IDLE", "GEN_CODE", "INPUT", "CHECK_EXACT",
               "CHECK_PARTIAL", "SHOW_FEEDBACK", "WIN", "LOSE"]

# (label, scope path inside the VCD, kind)
SIGNALS = [
    ("clk",          "tb_mastermind.clk",              "bit"),
    ("btnU (raw)",   "tb_mastermind.btnU",             "bit"),
    ("btnC (raw)",   "tb_mastermind.btnC",             "bit"),
    ("start (S)",    "tb_mastermind.dut.start",        "bit"),
    ("submit (Sb)",  "tb_mastermind.dut.submit",       "bit"),
    ("state",        "tb_mastermind.dut.state",        "state"),
    ("code_valid (V)",   "tb_mastermind.dut.code_valid",   "bit"),
    ("exact_four (E4)",  "tb_mastermind.dut.exact_four",   "bit"),
    ("attempt_last (AL)","tb_mastermind.dut.attempt_last", "bit"),
    ("code",         "tb_mastermind.dut.code",         "oct"),
    ("guess",        "tb_mastermind.dut.guess",        "oct"),
    ("attempt",      "tb_mastermind.dut.attempt",      "dec"),
    ("exact_reg",    "tb_mastermind.dut.exact_reg",    "dec"),
    ("partial_reg",  "tb_mastermind.dut.partial_reg",  "dec"),
    ("led[15:0]",    "tb_mastermind.dut.led",          "hex"),
]


def parse_vcd(path, wanted):
    """Return {path: [(time, int_value), ...]} for the wanted scope paths."""
    id_of = {}
    scope = []
    changes = {}
    with open(path) as f:
        for line in f:
            tok = line.split()
            if not tok:
                continue
            if tok[0] == "$scope":
                scope.append(tok[2])
            elif tok[0] == "$upscope":
                scope.pop()
            elif tok[0] == "$var":
                full = ".".join(scope + [tok[4]])
                if full in wanted:
                    id_of.setdefault(tok[3], []).append(full)
            elif tok[0] == "$enddefinitions":
                break
        for p in wanted:
            changes[p] = []
        t = 0
        for line in f:
            if not line or line[0] in "$\n":
                continue
            c = line[0]
            if c == "#":
                t = int(line[1:])
            elif c == "b":
                val, ident = line[1:].split()
                if ident in id_of:
                    v = int(val, 2) if set(val) <= {"0", "1"} else 0
                    for p in id_of[ident]:
                        changes[p].append((t, v))
            elif c in "01xz":
                ident = line[1:].strip()
                if ident in id_of:
                    v = 1 if c == "1" else 0
                    for p in id_of[ident]:
                        changes[p].append((t, v))
    return changes


def value_at(ch, t):
    v = 0
    for tt, vv in ch:
        if tt > t:
            break
        v = vv
    return v


def segments(ch, t0, t1):
    """List of (start, end, value) covering [t0, t1]."""
    segs = []
    cur = value_at(ch, t0)
    start = t0
    for tt, vv in ch:
        if tt <= t0:
            continue
        if tt >= t1:
            break
        if vv != cur:
            segs.append((start, tt, cur))
            start, cur = tt, vv
    segs.append((start, t1, cur))
    return segs


def draw(ax_list, ch, t0, t1, title):
    for ax, (label, path, kind) in zip(ax_list, SIGNALS):
        ax.set_yticks([])
        ax.set_ylim(-0.3, 1.3)
        ax.set_ylabel(label, rotation=0, ha="right", va="center", fontsize=9)
        for s in ("top", "right", "left"):
            ax.spines[s].set_visible(False)
        segs = segments(ch[path], t0, t1)
        x = lambda t: (t - t0) / CLK_PERIOD
        if kind == "bit":
            xs, ys = [], []
            for a, b, v in segs:
                xs += [x(a), x(b)]
                ys += [v, v]
            color = "#888888" if label == "clk" else "#1f5fbf"
            ax.plot(xs, ys, color=color, lw=1.0 if label == "clk" else 1.6,
                    drawstyle="default")
        else:
            for a, b, v in segs:
                if kind == "state":
                    txt = STATE_NAMES[v]
                    face = "#fde9c9" if v in (6, 7) else "#e3edf9"
                elif kind == "oct":
                    txt = f"{v:04o}"
                    face = "#f3eefa"
                elif kind == "hex":
                    txt = f"{v:04X}"
                    face = "#eef6ea"
                else:
                    txt = str(v)
                    face = "#eef6ea"
                xa, xb = x(a), x(b)
                ax.fill_between([xa, xb], 0, 1, color=face, lw=0)
                ax.plot([xa, xb], [0, 0], color="#555555", lw=0.8)
                ax.plot([xa, xb], [1, 1], color="#555555", lw=0.8)
                ax.plot([xa, xa], [0, 1], color="#555555", lw=0.8)
                w = xb - xa
                if kind == "state":
                    short = {"CHECK_EXACT": "CHK_E", "CHECK_PARTIAL": "CHK_P",
                             "SHOW_FEEDBACK": "SHOW", "GEN_CODE": "GEN"}
                    if w < 4.5:
                        txt = short.get(txt, txt)
                    if w < 2.2:
                        txt = {"CHK_E": "CE", "CHK_P": "CP", "SHOW": "SF",
                               "GEN": "G", "INPUT": "IN"}.get(txt, txt[:2])
                if w >= 0.9:
                    ax.text((xa + xb) / 2, 0.5, txt, ha="center", va="center",
                            fontsize=7.5 if kind == "state" else 8)
    ax_list[-1].set_xlabel("clock cycles (10 ns each)")
    ax_list[0].set_title(title, fontsize=11, loc="left")
    for ax in ax_list:
        ax.set_xlim(0, (t1 - t0) / CLK_PERIOD)
        ax.tick_params(axis="x", labelsize=8)
        ax.xaxis.set_major_locator(matplotlib.ticker.MultipleLocator(5))
    for ax in ax_list[:-1]:
        ax.tick_params(axis="x", labelbottom=False)


def figure(ch, windows, fname):
    n = len(SIGNALS)
    cols = len(windows)
    fig, axes = plt.subplots(n, cols, figsize=(8.5 * cols, 0.42 * n + 1.0),
                             sharex="col", squeeze=False)
    for c, (t0, t1, title) in enumerate(windows):
        draw(axes[:, c], ch, t0, t1, title)
    fig.tight_layout(h_pad=0.05)
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, fname)
    fig.savefig(path, dpi=140)
    plt.close(fig)
    print("saved", path)


def main():
    ch = parse_vcd(VCD, {p for _, p, _ in SIGNALS})
    st = ch["tb_mastermind.dut.state"]
    trans = [(st[i][0], st[i - 1][1], st[i][1]) for i in range(1, len(st))
             if st[i][1] != st[i - 1][1]]
    P = CLK_PERIOD

    # 1) first game: press Start ... first guess fully processed
    t_gen = next(t for t, a, b in trans if a == 0 and b == 1)
    t_back = next(t for t, a, b in trans if t > t_gen and a == 5 and b == 2)
    btn_u = ch["tb_mastermind.btnU"]
    t_press = max(t for t, v in btn_u if t < t_gen and v == 1)
    # first guess starts later; show from Start press to the first feedback
    # third guess of game 1 (1234 / 1326 -> exact 1, partial 2)
    t_ce = [t for t, a, b in trans if t > t_gen and a == 2 and b == 3][2]
    t_back = next(t for t, a, b in trans if t > t_ce and a == 5 and b == 2)
    btn_c = ch["tb_mastermind.btnC"]
    t_cpress = max(t for t, v in btn_c if t < t_ce and v == 1) - 3 * P
    figure(ch, [
        (t_press - 3 * P, t_gen + 14 * P, "Start pressed: IDLE -> GEN_CODE -> INPUT"),
        (t_cpress - 2 * P, t_back + 6 * P,
         "Guess 1326 for code 1234: CHECK_EXACT stores 1, CHECK_PARTIAL stores 2"),
    ], "waveform_full_round.png")

    # 2) GEN_CODE retry loop (stays in GEN_CODE for many cycles)
    gen_runs = [(t, nt) for (t, a, b), (nt, _, _) in zip(trans, trans[1:])
                if b == 1 and nt - t > 5 * P]
    t_g, t_g_end = gen_runs[0]
    figure(ch, [(t_g - 12 * P, t_g_end + 8 * P,
                 "Invalid codes (1123, 3303) rejected: FSM loops in GEN_CODE until V = 1")],
           "waveform_gencode_retry.png")

    # 3) 8th guess -> LOSE, and 8th guess correct -> WIN
    t_lose = next(t for t, a, b in trans if a == 5 and b == 7)
    att = ch["tb_mastermind.dut.attempt"]
    t_win8 = next(t for t, a, b in trans
                  if a == 5 and b == 6 and value_at(att, t + P) == 8)
    figure(ch, [
        (t_lose - 22 * P, t_lose + 8 * P, "8th guess wrong: SHOW_FEEDBACK -> LOSE (AL = 1)"),
        (t_win8 - 22 * P, t_win8 + 8 * P,
         "8th guess right: SHOW_FEEDBACK -> WIN (E4 has priority over AL)"),
    ], "waveform_last_attempt.png")


if __name__ == "__main__":
    main()
