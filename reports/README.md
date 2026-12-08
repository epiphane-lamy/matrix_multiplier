# Vivado Reports

Raw Vivado reports for every configuration studied in [docs/RESULTS.md](../docs/RESULTS.md). Tool: Vivado 2022.1, device `xc7a100ticsg324-1L`, 100 MHz clock constraint, out-of-context synthesis.

## Naming convention

```
reports/
└── mat_MxN_NxP/
    └── config_PAR_MxPAR_P/
```

- `mat_MxN_NxP`: sizes of the multiplied matrices. $A$ is `M×N`, $B$ is `N×P`, and the result is `M×P`.
- `config_PAR_MxPAR_P`: dimensions of the systolic grid (`PAR_M × PAR_P`). The suffix `_BRAM` means that matrices $A$ and $B$ are stored in BRAM instead of LUTRAM.

Examples: `mat_64x64_64x64/config_8x16` is $64 \times 64$ times $64 \times 64$ on an $8 \times 16$ grid. `mat_4x2_2x4/config_2x2` is a $4 \times 2$ matrix times a $2 \times 4$ matrix on a $2 \times 2$ grid.

## Files in each configuration folder

| File | Content |
|---|---|
| `toplevel_utilization_synth.rpt` | `report_utilization` after synthesis |
| `toplevel_utilization_placed.rpt` | `report_utilization` after implementation (placement). **This is the one used in the study.** |
| `toplevel_timing_summary_routed.rpt` | `report_timing_summary` after routing |

## Where to find the numbers

| Quantity | Report | Row |
|---|---|---|
| LUT | `utilization_placed` | Slice LUTs |
| LUTRAM | `utilization_placed` | LUT as Memory → LUT as Distributed RAM |
| FF | `utilization_placed` | Slice Registers |
| BRAM | `utilization_placed` | Block RAM Tile |
| DSP | `utilization_placed` | DSPs |
| WNS | `timing_summary_routed` | Design Timing Summary → WNS(ns) |

The maximum frequency is estimated as $F_{\max} \approx 1/(T_{clk} - \text{WNS})$ with $T_{clk} = 10$ ns. It is a lower bound, since Vivado stops optimizing timing once the constraint is met.

Analysis of these reports: [docs/RESULTS.md](../docs/RESULTS.md).
