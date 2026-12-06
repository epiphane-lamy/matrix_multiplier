# Parameterized Systolic Matrix Multiplier on FPGA

Parameterized VHDL implementation of matrix multiplication on FPGA, exploring configurable parallelism, DSP resource utilization, and latency optimization using AMD Vivado synthesis and implementation analysis.

![Architecture overview](docs/img/archi_matrix_multiplier.png)

## Key results

Target: Nexys 7 (Artix-7 `xc7a100ticsg324-1L`), Vivado 2022.1, 100 MHz clock constraint. Results below are for $64 \times 64 \times 64$ matrices with 8-bit coefficients and 32-bit accumulators.

- **Exact DSP control**: the number of DSP48E1 equals `PAR_M × PAR_P` in every configuration tested (1 to 196 DSPs out of 240).
- **Predictable latency**: a simple analytical model reproduces the measured compute latency exactly on all 11 LUTRAM configurations (5 on $4 \times 4$ matrices, 6 on $64 \times 64$ matrices). Compute latency scales as $1/\text{DSP}$, up to a **160× speed-up** with 196 DSPs.
- **No frequency degradation**: the estimated maximum frequency stays flat from 1 to 196 processing elements, thanks to the purely local connections of the systolic array.
- **Memory type under parameter control**: BRAM or LUTRAM per matrix. Moving $A$ and $B$ to BRAM on the $2 \times 2$ design frees 35 % of the LUTRAM and 31 % of the LUTs at identical latency.
- **I/O becomes the bottleneck**: beyond about 64 DSPs, loading and reading the matrices (one coefficient per cycle) dominates the total latency (up to 83 %), so the total speed-up saturates at about 27×.

| Grid | DSP | $T_\text{calc}$ (cycles) | $T_\text{tot}$ (cycles) | Gain on $T_\text{tot}$ |
|---|---:|---:|---:|---:|
| 1×1 | 1 | 262,149 | 270,341 | 1.00× |
| 4×4 | 16 | 16,395 | 24,587 | 11.0× |
| 8×8 | 64 | 4,115 | 12,307 | 22.0× |
| 8×16 | 128 | 2,075 | 10,267 | 26.3× |
| 14×14 | 196 | 1,631 | 9,823 | 27.5× |

Full tables, analysis and plots: [docs/RESULTS.md](docs/RESULTS.md).

## Overview

Matrix multiplication is the core operation of neural network inference: a fully connected layer is a matrix–vector product, or a matrix–matrix product when inputs are batched. On an FPGA it can be implemented in very different ways, and the choice is a trade-off between **latency** and **resources** (LUT, LUTRAM, BRAM, FF, DSP).

Given $A$ of size $M \times N$ and $B$ of size $N \times P$, the IP computes $C = A \times B$ of size $M \times P$:

$$C_{r,c} = \sum_{k=0}^{N-1} A_{r,k}\, B_{k,c}$$

The matrix coefficients are streamed in at the start of each operation over AXI-Stream, and the result is streamed back out. The architecture is fully controlled by generics: matrix sizes $(M, N, P)$, number of DSPs, degree of parallelism, data widths, and memory type.

## Architecture

The design is built around a **systolic array** of $\text{PAR\_M} \times \text{PAR\_P}$ processing elements (PE), each containing one multiply-accumulate (MAC) unit mapped onto one DSP48E1. Data of $A$ flows left to right and data of $B$ flows top to bottom, so only the edges of the array are fed and every connection is local (no high fan-out signal, short critical paths).

The array is smaller than the output matrix in general, so a **tiling controller** reuses it over $NT_i \times NT_j$ tiles of $C$:

$$NT_i = \left\lceil \frac{M}{\text{PAR\_M}} \right\rceil, \qquad NT_j = \left\lceil \frac{P}{\text{PAR\_P}} \right\rceil$$

Operands are stored in on-chip memory banks (one per fed edge stream) loaded through AXI-Stream, and each PE writes its results into its own output bank.

| Block | Role |
|---|---|
| `matrix_loader` | AXI-Stream reception of $A$ and $B$, bank addressing, start trigger |
| `matrix_mem` | Input banks (`PAR_M` for $A$, `PAR_P` for $B$) |
| `tiling_ctrl` | Address and valid generation with skew |
| `matrix_multiplier` | Systolic grid of PEs |
| `MAC` | Multiply-accumulate (1 DSP) and neighbour forwarding |
| `result_matrix_mem` | One bank per PE for $C$, end-of-compute detection |
| `mem_matrix_sender` | Serialization of $C$ onto the AXI-Stream master port |
| `toplevel` | Interconnection of all blocks |

Details of each design step and choice: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Usage

### Parameters

All settings are made through the generics of `toplevel`.

| Generic | Type | Description |
|---|---|---|
| `M`, `N`, `P` | positive integer | Dimensions: $A$ is $M \times N$, $B$ is $N \times P$, $C$ is $M \times P$ |
| `PAR_M`, `PAR_P` | positive integer | Systolic grid dimensions. Number of DSPs = `PAR_M × PAR_P` |
| `DATA_W_A` | positive integer | Width (bits) of the signed coefficients of $A$ |
| `DATA_W_B` | positive integer | Width (bits) of the signed coefficients of $B$ |
| `ACCU_W` | positive integer | Width (bits) of the coefficients of $C$ (accumulator) |
| `USE_BRAM_A`, `USE_BRAM_B`, `USE_BRAM_C` | natural | Memory type per matrix: `1` → `"block"` (BRAM), otherwise `"distributed"` (LUTRAM) |

**Constraints on the parameters**

- To avoid accumulator overflow: `ACCU_W ≥ DATA_W_A + DATA_W_B + ⌈log2(N)⌉`.
- The DSP count `PAR_M × PAR_P` must not exceed the 240 DSP48E1 available on the target.

### Interfaces

| Port | Direction | Description |
|---|---|---|
| `clk`, `rst` | in | Clock, synchronous reset |
| `S_AXIS_A_*` | in | Stream of $A$ (`TVALID`, `TREADY`, `TDATA` on `DATA_W_A` bits, `TLAST`) |
| `S_AXIS_B_*` | in | Stream of $B$ (same signals, `TDATA` on `DATA_W_B` bits) |
| `M_AXIS_C_*` | out | Stream of $C$ (`TDATA` on `ACCU_W` bits) |
| `busy`, `issue_done` | out | Status of the address issuing done by the tiling controller |

### Protocol

1. Set the generics of `toplevel` and recompile.
2. Apply a reset (`rst`).
3. Send $A$ **row by row** on `S_AXIS_A`, with `TLAST` on the last coefficient.
4. Send $B$ **column by column** on `S_AXIS_B`, with `TLAST` on the last coefficient. Both transfers can happen simultaneously.
5. The computation starts automatically once both $A$ and $B$ are loaded (`TREADY` stays low during the computation).
6. Read $C$ **row by row** on `M_AXIS_C`, with `TLAST` on the last coefficient.

### Quick start (Vivado)

1. Create a Vivado project for the part `xc7a100ticsg324-1L`.
2. Add `rtl/*.vhd` as design sources, `tb/*.vhd` as simulation sources, and `constraints/constraints_Nex100.xdc` as constraints.
3. **Simulation**: set `toplevel_tb` as the simulation top and run a behavioral simulation. See [docs/VERIFICATION.md](docs/VERIFICATION.md).
4. **Synthesis / implementation**: set `toplevel` as the top, edit the generics, then run synthesis in *out-of-context* mode and implementation. The constraint file only defines the 100 MHz clock (10 ns period); ports are not placed.
5. Read the results with `report_utilization` and `report_timing_summary`.

## Verification

The IP is validated with pre-synthesis testbenches at three levels (PE, systolic core, full IP). The full-IP testbench drives the AXI-Stream ports with independent master processes and a randomizable `TREADY`, and covers 8 test cases including non-square grids, dimensions that are not multiples of the grid, `N = 1`, back-pressure, and gaps in the input streams. See [docs/VERIFICATION.md](docs/VERIFICATION.md).

## Resource / latency study

Two experiments compare resources and latency across grid configurations: small matrices ($4 \times 2$ by $2 \times 4$, five grids) and large matrices ($64 \times 64$ by $64 \times 64$, six grids plus one BRAM variant). Resources come from Vivado post-implementation reports (versioned in [`reports/`](reports/)), and latencies are measured in simulation and compared to an analytical model. Method, tables, plots and analysis: [docs/RESULTS.md](docs/RESULTS.md).

## Limitations and perspectives

**Limitations**

- Loading and reading use one coefficient per cycle, which dominates total latency once the compute is parallelized.
- One computation at a time: no overlap between loading, computing and reading.
- BRAM is under-used when banks are shallow.
- The MAC is not pipelined: the maximum frequency is limited by a multiply-add in a single cycle.

**Perspectives**

- Pack several coefficients per memory word (e.g. nine 8-bit coefficients per 72-bit word) to reduce BRAM usage, and apply the temporal skew with registers *after* the memory read.
- Pack several coefficients per AXI-Stream transfer and write several banks at once.
- Overlap the readout of $C$ with the computation (the first band of $C$ is complete after $NT_j$ tiles).
- Pipeline the MAC (DSP input and multiplier registers) to raise $F_{\max}$ at the cost of a few cycles of latency.

## Reproducibility

- Tool: AMD Vivado 2022.1
- Device: `xc7a100ticsg324-1L` (Nexys 7, Artix-7), 240 DSP48E1, 135 BRAM (RAMB36 equivalent), 63,400 LUT, 126,800 FF
- Clock constraint: 100 MHz (10 ns), out-of-context synthesis
- Raw reports for every configuration: [`reports/`](reports/)
- The figures of the study are generated by the Python script in [`scripts/`](scripts/)

$F_{\max}$ is estimated as $1/(T_{clk} - \text{WNS})$. This is a **lower bound**, since Vivado stops optimizing timing once the constraint is met.

## Repository structure

```
.
├── README.md
├── constraints/
│   └── constraints_Nex100.xdc     # 100 MHz clock only (out-of-context)
├── docs/
│   ├── ARCHITECTURE.md            # design steps and architecture choices
│   ├── RESULTS.md                 # resource / latency study
│   ├── VERIFICATION.md            # testbenches and test cases
│   └── img/                       # figures used by the Markdown files
├── reports/                       # Vivado utilization and timing reports
│   ├── README.md                  # naming convention and summary table
│   ├── mat_4x2_2x4/               # 5 grid configurations
│   └── mat_64x64_64x64/           # 6 grid configurations + BRAM variant
├── rtl/
│   ├── toplevel.vhd               # top level
│   ├── matrix_loader.vhd          # AXI-Stream input
│   ├── matrix_mem.vhd             # input memory banks
│   ├── bank_ram.vhd               # single memory bank
│   ├── tiling_ctrl.vhd            # tiling controller
│   ├── matrix_multiplier.vhd      # systolic core
│   ├── MAC.vhd                    # processing element
│   ├── result_matrix_mem.vhd      # result banks
│   ├── mem_matrix_sender.vhd      # AXI-Stream output
│   └── matrix_multiplier_pkg.vhd  # package
├── scripts/                       # Python script generating the figures
└── tb/
    ├── toplevel_tb.vhd            # full IP
    ├── matrix_multiplier_tb.vhd   # systolic core
    └── MAC_tb.vhd                 # single PE
```

## Author

Epiphane Lamy, engineering student at ENSEIRB-MATMECA, 3rd-year FPGA project supervised by Frédéric Druillole (2026–2027).
