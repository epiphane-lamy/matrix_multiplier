# Vivado Reports

Raw Vivado reports for every configuration studied in [docs/RESULTS.md](../docs/RESULTS.md). Tool: Vivado 2022.1, device `xc7a100ticsg324-1L`, 100 MHz clock constraint, out-of-context synthesis.

## Naming convention

```
reports/
└── mat_MxN_NxP/
    └── config_PARMxPARP/
```

- `mat_MxN_NxP`: sizes of the multiplied matrices. $A$ is `M×N`, $B$ is `N×P`, and the result is `M×P`.
- `config_PARMxPARP`: dimensions of the systolic grid (`PAR_M × PAR_P`). The suffix `_BRAM` means that matrices $A$ and $B$ are stored in BRAM instead of LUTRAM.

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

## Summary

Post-implementation results; latencies are measured in simulation.

### `mat_4x2_2x4` (8-bit data, 32-bit accumulator, LUTRAM)

| Config | DSP | LUT | LUTRAM | FF | BRAM | $F_{\max}$ (MHz) | $T_\text{calc}$ |
|:---:|---:|---:|---:|---:|---:|---:|---:|
| `config_1x1` | 1 | 36 | 34 | 76 | 0 | 248 | 37 |
| `config_1x2` | 2 | 55 | 62 | 112 | 0 | 203 | 22 |
| `config_1x4` | 4 | 78 | 118 | 190 | 0 | 223 | 16 |
| `config_2x2` | 4 | 71 | 112 | 184 | 0 | 225 | 15 |
| `config_4x4` | 16 | 192 | 48 | 1178 | 0 | 194 | 13 |

### `mat_64x64_64x64` (8-bit data, 32-bit accumulator)

| Config | Memory | DSP | LUT | LUTRAM | FF | BRAM tiles | $F_{\max}$ (MHz) | $T_\text{calc}$ |
|:---:|:---:|---:|---:|---:|---:|---:|---:|---:|
| `config_1x1` | LUTRAM | 1 | 1165 | 4352 | 264 | 0 | 101.5 | 262,149 |
| `config_2x2` | LUTRAM | 4 | 1338 | 4352 | 395 | 0 | 102.6 | 65,543 |
| `config_2x2_BRAM` | BRAM (A, B) | 4 | 917 | 2816 | 333 | 2 | 101.6 | 65,543 |
| `config_4x4` | LUTRAM | 16 | 1351 | 4352 | 1021 | 0 | 102.3 | 16,395 |
| `config_8x8` | LUTRAM | 64 | 1700 | 4352 | 3853 | 0 | 104.2 | 4,115 |
| `config_8x16` | LUTRAM | 128 | 2802 | 4608 | 6849 | 0 | 109.7 | 2,075 |
| `config_14x14` | LUTRAM | 196 | 5951 | 6376 | 10542 | 0 | 102.3 | 1,631 |

Analysis of these numbers: [docs/RESULTS.md](../docs/RESULTS.md).
