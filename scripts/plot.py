#!/home/epiphane-lamy/Documents/mes_projets_python/mini_CNN/.venv/bin/python3
"""
Report figures: resources and latency of the matrix multiplier.

The figures are saved in ../docs/img (PNG).
To add a configuration, complete the EXP1 / EXP2 lists below.
"""
from dataclasses import dataclass
from pathlib import Path

import matplotlib.pyplot as plt
import numpy as np
from matplotlib.ticker import NullFormatter, ScalarFormatter

OUT = Path("../docs/img")
OUT.mkdir(exist_ok=True)

DELTA = 5  # fixed model pipeline latency

plt.rcParams.update({
    "font.size": 10,
    "axes.grid": True,
    "grid.alpha": 0.3,
    "figure.dpi": 150,
    "savefig.bbox": "tight",
})


# ---------------------------------------------------------------------------
# Data
# ---------------------------------------------------------------------------
@dataclass
class Row:
    pm: int
    pp: int
    dsp: int
    lut: int
    lutram: int
    ff: int
    bram: int
    fmax: float      # MHz
    t_charge: int    # cycles
    t_calc: int
    t_lect: int

    @property
    def label(self):
        return f"{self.pm}×{self.pp}"

    @property
    def t_tot(self):
        return self.t_charge + self.t_calc + self.t_lect


EXP1 = dict(M=4, N=2, P=4, rows=[
    #   pm pp dsp  lut lutram   ff bram fmax tload tcalc tlect
    Row(1, 1, 1,    36,  34,    76, 0,  248,   8,   37,   16),
    Row(1, 2, 2,    55,  62,   112, 0,  203,   8,   22,   16),
    Row(1, 4, 4,    78, 118,   190, 0,  223,   8,   16,   16),
    Row(2, 2, 4,    71, 112,   184, 0,  225,   8,   15,   16),
    Row(4, 4, 16,  192,  48,  1178, 0,  194,   8,   13,   16),
])

EXP2 = dict(M=64, N=64, P=64, rows=[
    Row(1,   1,   1,   1165, 4352,   264, 0, 101.5, 4096, 262149, 4096),
    Row(2,   2,   4,   1338, 4352,   395, 0, 102.6, 4096,  65543, 4096),
    Row(4,   4,   16,  1351, 4352,  1021, 0, 102.3, 4096,  16395, 4096),
    Row(8,   8,   64,  1700, 4352,  3853, 0, 104.2, 4096,   4115, 4096),
    Row(8,   16,  128, 2802, 4608,  6849, 0, 109.7, 4096,   2075, 4096),
    Row(14,  14,  196, 5951, 6376, 10542, 0, 102.3, 4096,   1631, 4096),
])


# ---------------------------------------------------------------------------
# Model
# ---------------------------------------------------------------------------
def t_calc_model(M, N, P, pm, pp, delta=DELTA):
    nti = -(-M // pm)
    ntj = -(-P // pp)
    return nti * ntj * N + (pm - 1) + (pp - 1) + delta


def check_model(name, exp):
    print(f"\n--- Model verification: {name} ---")
    for r in exp["rows"]:
        m = t_calc_model(exp["M"], exp["N"], exp["P"], r.pm, r.pp)
        status = "OK" if m == r.t_calc else f"MISMATCH (model {m})"
        print(f"  {r.label:>6} : measured {r.t_calc:>7}  {status}")


# ---------------------------------------------------------------------------
# Utilities
# ---------------------------------------------------------------------------
def save(fig, name):
    fig.savefig(OUT / f"{name}.png", dpi=200)
    plt.close(fig)


def dsp_axis(ax, dsp):
    """Logarithmic x-axis with one tick per DSP value."""
    ax.set_xscale("log")
    ax.set_xticks(sorted(set(dsp)))
    ax.xaxis.set_major_formatter(ScalarFormatter())
    ax.xaxis.set_minor_formatter(NullFormatter())
    ax.set_xlabel("Number of DSPs (= number of PEs)")


# ---------------------------------------------------------------------------
# Figures
# ---------------------------------------------------------------------------
def fig_exp1_latency():
    rows = EXP1["rows"]
    x = np.arange(len(rows))
    charge = np.array([r.t_charge for r in rows])
    calc = np.array([r.t_calc for r in rows])
    lect = np.array([r.t_lect for r in rows])
    tot = charge + calc + lect

    fig, ax = plt.subplots(figsize=(6, 3.8))
    ax.bar(x, charge, label="Loading")
    ax.bar(x, calc, bottom=charge, label="Computation")
    ax.bar(x, lect, bottom=charge + calc, label="Reading")
    for xi, t in zip(x, tot):
        ax.text(xi, t + 1, str(t), ha="center", va="bottom")
    ax.set_xticks(x)
    ax.set_xticklabels([f"{r.label}\n({r.dsp} DSPs)" for r in rows])
    ax.set_ylabel("Latency (cycles)")
    ax.set_xlabel("PE grid")
    ax.set_ylim(0, tot.max() * 1.15)
    ax.grid(axis="x", visible=False)
    ax.legend()
    save(fig, "fig_exp1_latency")


def fig_exp2_latency():
    rows = EXP2["rows"]
    dsp = np.array([r.dsp for r in rows])
    calc = np.array([r.t_calc for r in rows])
    tot = np.array([r.t_tot for r in rows])
    floor = rows[0].t_charge + rows[0].t_lect

    fig, ax = plt.subplots(figsize=(6, 4))
    ax.loglog(dsp, calc[0] / dsp, "--", color="grey",
              label=r"Ideal $T_{calc}(1)/\mathrm{DSP}$")
    ax.loglog(dsp, calc, "o-", label=r"$T_{calc}$ (measured = model)")
    ax.loglog(dsp, tot, "s-", label=r"$T_{tot}$ (loading + computation + reading)")
    ax.axhline(floor, ls=":", color="tab:red",
               label=r"Lower bound $T_{charge}+T_{lect}$")
    dsp_axis(ax, dsp)
    ax.set_ylabel("Latency (cycles)")
    ax.legend(fontsize=8)
    save(fig, "fig_exp2_latency")


def fig_exp2_ressources():
    rows = EXP2["rows"]
    dsp = np.array([r.dsp for r in rows])
    lut = np.array([r.lut for r in rows])
    ff = np.array([r.ff for r in rows])
    lutram = np.array([r.lutram for r in rows])

    slope = (ff[-1] - ff[0]) / (dsp[-1] - dsp[0])

    fig, ax = plt.subplots(figsize=(6, 4))
    ax.plot(dsp, ff, "o-", label="FF")
    ax.plot(dsp, lut, "s-", label="LUT")
    ax.plot(dsp, lutram, "^-", label="LUTRAM")
    ax.annotate(f"≈ {slope:.0f} FF / PE", xy=(dsp[-1], ff[-1]),
                xytext=(dsp[-3], ff[-1] * 0.8),
                arrowprops=dict(arrowstyle="->"))
    dsp_axis(ax, dsp)
    ax.set_ylabel("Used resources")
    ax.legend()
    save(fig, "fig_exp2_ressources")


# ---------------------------------------------------------------------------
# Table ready to be copied into LaTeX (speedup, efficiency)
# ---------------------------------------------------------------------------

def main():
    check_model("Experiment 1", EXP1)
    check_model("Experiment 2", EXP2)
    print("\n--- Generating figures ---")
    fig_exp1_latency()
    fig_exp2_latency()
    fig_exp2_ressources()


if __name__ == "__main__":
    main()
