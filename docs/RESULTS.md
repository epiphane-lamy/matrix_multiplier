# Resource / Latency Study

This document demonstrates that the IP parameters directly control the resources produced by Vivado, and compares resources against latency across grid configurations. For the design itself, see [ARCHITECTURE.md](ARCHITECTURE.md).

**Setup.** Nexys 7 (Artix-7 `xc7a100ticsg324-1L`), Vivado 2022.1, 100 MHz clock constraint (10 ns), out-of-context synthesis. 8-bit signed coefficients (`DATA_W_A = DATA_W_B = 8`) and `ACCU_W = 32` in both experiments.

| Resource | Available |
|---|---:|
| DSP48E1 | 240 |
| BRAM (RAMB36 equivalent) | 135 |
| LUT | 63,400 |
| LUTRAM (LUTs usable as memory) | 19,000 |
| FF | 126,800 |

Raw reports for every configuration are in [`../reports/`](../reports/README.md).

## Contents

1. [Method and latency model](#1-method-and-latency-model)
2. [Experiment 1: small matrices (4×4 output)](#2-experiment-1-small-matrices-4x4-output)
3. [Experiment 2: large matrices (64×64×64)](#3-experiment-2-large-matrices-646464)
4. [Study summary](#4-study-summary)

---

## 1. Method and latency model

**Resources and frequency.** Resources are taken after implementation (`report_utilization`). The maximum frequency is estimated as

$$F_{\max} \approx \frac{1}{T_{clk} - \text{WNS}}$$

where WNS is the worst negative slack from `report_timing_summary`. This estimate is a **lower bound**: once the constraint is met, Vivado stops optimizing timing, so the true maximum frequency can be higher.

**Latency.** Latency is split into three terms, all measured in simulation in clock cycles: loading of $A$ and $B$ ($T_\text{charge}$), computation ($T_\text{calc}$, from the start pulse to the last `valid_result`), and readout of $C$ ($T_\text{lect}$). The total is $T_\text{tot} = T_\text{charge} + T_\text{calc} + T_\text{lect}$.

The following model was derived from the architecture:

$$T_\text{charge} = \max(M \cdot N,\; N \cdot P)$$

$$T_\text{calc} = NT_i \cdot NT_j \cdot N + (\mathrm{PAR}_M - 1) + (\mathrm{PAR}_P - 1) + \delta, \qquad \delta = 5$$

$$T_\text{lect} = M \cdot P$$

$$NT_i = \left\lceil \frac{M}{\mathrm{PAR}_M} \right\rceil, \qquad NT_j = \left\lceil \frac{P}{\mathrm{PAR}_P} \right\rceil$$

The constant $\delta = 5$ gathers the fixed pipeline latencies (memory read, validity registers, MAC output). Only $T_\text{calc}$ benefits from parallelism: loading and readout are done at one coefficient per cycle.

---

## 2. Experiment 1: small matrices (4×4 output)

Configuration: $M = P = 4$, $N = 2$ ($A$ is $4 \times 2$, $B$ is $2 \times 4$), memories in LUTRAM, five grids.

| Grid | DSP | LUT | LUTRAM | FF | BRAM | $F_{\max}$ (MHz) | $T_\text{charge}$ | $T_\text{calc}$ | $T_\text{lect}$ | $T_\text{tot}$ |
|:---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 1×1 | 1 | 36 | 34 | 76 | 0 | 248 | 8 | 37 | 16 | 61 |
| 1×2 | 2 | 55 | 62 | 112 | 0 | 203 | 8 | 22 | 16 | 46 |
| 1×4 | 4 | 78 | 118 | 190 | 0 | 223 | 8 | 16 | 16 | 40 |
| 2×2 | 4 | 71 | 112 | 184 | 0 | 225 | 8 | 15 | 16 | 39 |
| 4×4 | 16 | 192 | 48 | 1178 | 0 | 194 | 8 | 13 | 16 | 37 |

![Latency breakdown, 4x4 matrix](img/fig_exp1_latence.png)

*Breakdown of the total latency for the $4 \times 4$ output matrix.*

**DSP control.** The number of implemented DSP48E1 is exactly $\mathrm{PAR}_M \cdot \mathrm{PAR}_P$ for the five grids (1, 2, 4, 4 and 16). Choosing the grid dimensions sets the number of DSPs (one per PE).

**Frequency.** The estimated frequency stays between 194 and 248 MHz with no trend linked to grid size: it does not degrade when going from 1 to 16 PEs. This is a consequence of the systolic architecture, where fan-out and critical path remain small. Remember that these values are lower bounds.

**Grid shape at equal DSP count.** The $1 \times 4$ and $2 \times 2$ grids both use 4 DSPs, but the first needs $1 + 4 = 5$ input banks against $2 + 2 = 4$ for the second. This translates into a slightly lower cost for the square grid (71 vs 78 LUT, 112 vs 118 LUTRAM, 184 vs 190 FF) and one compute cycle less (15 vs 16).

**Observation on the $4 \times 4$ grid.** Its LUTRAM count (48) is lower than for smaller grids while its FF count jumps to 1178. This is likely because the very shallow banks (depth 2 for $A$ and $B$, 1 for $C$) are implemented by Vivado in registers rather than LUTRAM. This was not investigated further.

**Limit of this experiment.** The model reproduces the five measurements of $T_\text{calc}$ exactly. But computation is only a minor part of the latency here: going from $1 \times 1$ to $4 \times 4$ divides $T_\text{calc}$ by 2.8 (37 to 13 cycles) while $T_\text{tot}$ is only divided by 1.65 (61 to 37), with loading and readout representing 65 % of the total on the $4 \times 4$ grid. To study the effect of parallelism on latency, larger matrices are needed.

---

## 3. Experiment 2: large matrices (64×64×64)

With $M = N = P = 64$, computation dominates at low parallelism. Six grids are studied, from 1 to 196 DSPs (the platform offers 240): $1 \times 1$, $2 \times 2$, $4 \times 4$, $8 \times 8$, $8 \times 16$ and $14 \times 14$. The last case is deliberately ill-suited, since 64 is not a multiple of 14. A seventh run repeats the $2 \times 2$ grid with $A$ and $B$ stored in BRAM.

| Grid | Memory | DSP | LUT | LUTRAM | FF | BRAM tiles | $F_{\max}$ (MHz) | $T_\text{charge}$ | $T_\text{calc}$ | $T_\text{lect}$ |
|:---:|:---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 1×1 | LUTRAM | 1 | 1165 | 4352 | 264 | 0 | 101.5 | 4096 | 262,149 | 4096 |
| 2×2 | LUTRAM | 4 | 1338 | 4352 | 395 | 0 | 102.6 | 4096 | 65,543 | 4096 |
| 2×2 | **BRAM** (A, B) | 4 | 917 | 2816 | 333 | 2 | 101.6 | 4096 | 65,543 | 4096 |
| 4×4 | LUTRAM | 16 | 1351 | 4352 | 1021 | 0 | 102.3 | 4096 | 16,395 | 4096 |
| 8×8 | LUTRAM | 64 | 1700 | 4352 | 3853 | 0 | 104.2 | 4096 | 4,115 | 4096 |
| 8×16 | LUTRAM | 128 | 2802 | 4608 | 6849 | 0 | 109.7 | 4096 | 2,075 | 4096 |
| 14×14 | LUTRAM | 196 | 5951 | 6376 | 10542 | 0 | 102.3 | 4096 | 1,631 | 4096 |

Gains relative to the $1 \times 1$ grid (LUTRAM configurations):

| Grid | DSP | $T_\text{tot}$ | Gain on $T_\text{calc}$ | Gain on $T_\text{tot}$ |
|:---:|---:|---:|---:|---:|
| 1×1 | 1 | 270,341 | 1.00 | 1.00 |
| 2×2 | 4 | 73,735 | 4.00 | 3.67 |
| 4×4 | 16 | 24,587 | 15.99 | 11.00 |
| 8×8 | 64 | 12,307 | 63.70 | 21.97 |
| 8×16 | 128 | 10,267 | 126.34 | 26.33 |
| 14×14 | 196 | 9,823 | 160.73 | 27.52 |

![Latency vs DSP count](img/fig_exp2_latence.png)

*Latency versus number of DSPs (log-log). Compute follows the ideal $1/\text{DSP}$ line; total latency saturates on the floor $T_\text{charge} + T_\text{lect}$.*

### Compute latency and DSP count

The model ($\delta = 5$) reproduces the six $T_\text{calc}$ measurements of this experiment exactly, and the five of experiment 1: **11 configurations out of 11** (all with LUTRAM memories). The BRAM variant has the same $T_\text{calc}$ as its LUTRAM counterpart, since memory type does not change the schedule. Compute latency follows a $1/\text{DSP}$ law: the gain reaches 15.99 for 16 DSPs and 63.70 for 64 DSPs. Controlling latency through the DSP count is therefore direct and predictable.

### Adapting the grid to the matrix

For grids whose dimensions divide 64, PE utilization stays optimal. The $14 \times 14$ grid loses efficiency because not all PEs are used on every tile: $NT_i = NT_j = \lceil 64/14 \rceil = 5$, so 25 tiles are processed, and only $4096 / (25 \cdot 196) \approx 84\,\%$ of the PE slots compute useful coefficients. A grid matched to the matrix dimensions matters as much as the DSP count.

### Loading and readout limit the gain

$T_\text{charge}$ and $T_\text{lect}$ are 4096 cycles each whatever the grid: they do not benefit from parallelism, because loading and readout are done at one coefficient per cycle. This floor of 8192 cycles represents 67 % of the total latency at 64 DSPs and 83 % at 196 DSPs. The gain on $T_\text{tot}$ therefore saturates at 27.5 while the gain on computation reaches 160.7: beyond roughly 64 DSPs, the bottleneck is I/O bandwidth rather than computation.

### Resource evolution

![Resources vs DSP count](img/fig_exp2_ressources.png)

*Logic resources versus number of DSPs.*

- **FF** grow linearly with the number of PEs, at about 53 FF per PE (from 264 at 1 PE to 10,542 at 196 PEs).
- **LUT** grow much more slowly, since the logic cost of feeding stays low: the systolic architecture only feeds the edges of the grid.
- **LUTRAM** stay constant at 4352 up to $8 \times 8$, because the total memory capacity does not change; only its split into banks does. They then increase (6376 for $14 \times 14$, +46 %), probably because of the incomplete tiles.
- **BRAM**: none used in this comparison, memories being in LUTRAM.

### Frequency

The estimated frequency stays between 101 and 110 MHz from 1 to 196 PEs, a small variation. This again shows that the systolic architecture does not degrade performance as parallelism grows. These values sit just above the 100 MHz constraint, consistent with Vivado stopping timing optimization once the constraint is met: they are lower bounds, not true maximum frequencies.

### Memory type: BRAM vs LUTRAM

All matrices were stored in LUTRAM so far, hence the 0 BRAM above. For the $2 \times 2$ BRAM row, matrices $A$ and $B$ are stored in BRAM. This configuration is a particularly good fit: each matrix is split into 2 banks of 2048 words of 8 bits, which corresponds exactly to the $2048 \times 9$ mode of a RAMB18 primitive. Each bank therefore fills one primitive with no wasted depth (only the ninth bit is unused). The report shows 4 RAMB18, i.e. 2 BRAM tiles.

In exchange for these 2 BRAM tiles, the memories of $A$ and $B$ are no longer built from LUTRAM:

| Metric | LUTRAM | BRAM (A, B) | Change |
|---|---:|---:|---:|
| LUTRAM | 4352 | 2816 | −35 % |
| LUT | 1338 | 917 | −31 % |
| FF | 395 | 333 | −16 % |
| $T_\text{tot}$ | 73,735 | 73,735 | unchanged |
| $F_{\max}$ (est.) | 102.6 MHz | 101.6 MHz | ≈ unchanged |

The choice therefore depends on bank depth. BRAM is worthwhile when banks approach the capacity of a primitive (here 2048 words). Shallow banks would leave most of the primitive unused (for the $8 \times 8$ grid, banks of $A$ and $B$ have 512 words, a quarter of a RAMB18) and are better placed in LUTRAM. The output matrix banks, 32 bits wide, were not tested in BRAM.

---

## 4. Study summary

- **Resource control.** The number of DSPs is exactly $\mathrm{PAR}_M \cdot \mathrm{PAR}_P$ for all tested configurations (up to 196 of 240), and the memory type is driven by a parameter.
- **Latency control.** Compute latency follows an analytical model that reproduces all 11 LUTRAM measurements exactly, and decreases as $1/\text{DSP}$ as long as the grid fits the matrix.
- **Frequency.** No degradation of the estimated frequency with grid size, thanks to the local connections of the systolic architecture.
- **Trade-off.** Going from $8 \times 8$ to $8 \times 16$ reduces total latency by 16.6 % (12,307 to 10,267 cycles) for 64 more DSPs. Going next to $14 \times 14$ only gains 4.3 % (9,823 cycles) for 68 more DSPs: PE utilization is key to keeping efficiency high. The best compromise lies between $8 \times 8$ and $8 \times 16$.
- **Limit.** Beyond about 64 DSPs, latency is bounded by loading and readout at one coefficient per cycle (floor of 8192 cycles). The next improvement targets I/O bandwidth (coefficient packing, overlapping readout and computation), not the number of DSPs.
