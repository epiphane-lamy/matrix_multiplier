# Architecture

This document explains the design of the matrix multiplier step by step: from a single MAC to a systolic grid, how tiling makes the parallelism adjustable, and how data is fed to and collected from the core. For usage, see the [README](../README.md).

**Notation.** $A$ is $M \times N$, $B$ is $N \times P$, $C = A \times B$ is $M \times P$. The systolic grid has $\texttt{PAR\_M} \times \texttt{PAR\_P}$.
processing elements (generics `PAR_M`, `PAR_P`).

![Complete architecture](img/archi_matrix_multiplier.png)

## Contents

1. [From a single MAC to a systolic grid](#1-from-a-single-mac-to-a-systolic-grid)
2. [The systolic core](#2-the-systolic-core)
3. [Tiling: adjustable parallelism](#3-tiling-adjustable-parallelism)
4. [Feeding the core: internal memories](#4-feeding-the-core-internal-memories)
5. [Loading matrices over AXI-Stream](#5-loading-matrices-over-axi-stream)
6. [The result matrix](#6-the-result-matrix)
7. [Block summary](#7-block-summary)

---

## 1. From a single MAC to a systolic grid

### Single MAC

The simplest architecture is one multiply-accumulate unit. It receives two values per cycle, accumulates the product, and delivers a valid coefficient after $N$ cycles. It must then restart for each of the $M \cdot P$ coefficients of $C$. It uses one DSP and its latency is about $M \cdot N \cdot P$ cycles. There is no lever for parallelism: going faster requires more compute units.

### Several MACs in parallel

The natural next step is to instantiate several MACs computing different coefficients of $C$ at the same time. The number of MACs becomes a parameter, and the difficulty moves to **operand delivery**: the right operands must reach every MAC at every cycle. In a broadcast organization, the same row of $A$ or column of $B$ is sent to several MACs at once, which creates high fan-out signals, long critical paths, and complex feeding logic.

### Systolic architecture

A systolic architecture exploits parallelism more simply. MACs are arranged in a grid of identical **processing elements (PE)**. Each PE contains one MAC and the means to forward its inputs to its neighbours: data of $A$ crosses the grid from left to right, data of $B$ from top to bottom. Only the PEs on the left and top edges are fed from outside, and all connections are **local**. There is no signal broadcast to the whole grid, so paths stay short and the maximum frequency stays high as the grid grows.

---

## 2. The systolic core

Each PE $(i, j)$ computes one coefficient of the output tile. Row $i$ of the grid receives a stream of coefficients of $A$, and column $j$ a stream of coefficients of $B$. Data entering from the edge crosses the grid with one register per PE, i.e. a delay of one cycle per PE. PE $(i, j)$ therefore receives its $k$-th pair of operands at cycle $k + i + j$. For the pairs $(A_{r,k}, B_{k,c})$ to meet at the right PE, the feeding logic introduces a **skew** of one cycle per row and per column.

![Systolic core](img/core_systolic.png)

*Systolic core $M \times P$: $A$ propagates to the right, $B$ downwards, one MAC per PE (each arrow carries data and its `valid` signal).*

### The MAC

Each MAC multiplies two signed integers of `DATA_W_A` and `DATA_W_B` bits and accumulates the product into an `ACCU_W`-bit register. The Vivado `use_dsp` attribute forces the inference of **one DSP48E1 per MAC**, provided that the operand and accumulator widths fit within the DSP48E1 arithmetic capabilities. In particular, the multiplier input widths must not exceed the DSP48E1 multiplier input limits (25 × 18 bits), and the accumulator width must not exceed its 48-bit internal datapath.

The number of DSPs is therefore equal to the number of PEs, so controlling the DSP count means controlling the grid size.

An internal counter tracks the $N$ valid operands received. It has two roles:

- On the **first operand** of a dot product (counter at zero), the accumulator is *overwritten* by the product instead of being added to the previous value.
- On the **$N$-th operand**, a one-cycle `valid_result` pulse signals that the register holds the final result. On the next cycle the accumulator may already be overwritten, so the result **must be captured on this pulse**.

The MAC also forwards its operands and their validity signal through a register to the next PE: this register is what creates the one-cycle-per-PE delay.

---

## 3. Tiling: adjustable parallelism

### Principle

A core as large as the output matrix would use $M \cdot P$ DSPs. It would be fully parallel but impossible to size to a given device. The computation of $C$ is a triple loop:

```
for r in 0..M-1          -- rows of C
  for c in 0..P-1        -- columns of C
    for k in 0..N-1      -- accumulation
      C[r][c] += A[r][k] * B[k][c]
```

In hardware one chooses which loops are **unrolled** (one DSP per iteration, in parallel) and which stay **sequential** (driven by a state machine). The loop on $k$ is sequential inside each MAC. Tiling unrolls only PAR_M values of $r$ and PAR_P values of $c$, and makes the two remaining loops sequential:

$$
NT_i = \left\lceil \frac{M}{\texttt{PAR\_M}} \right\rceil,
\qquad
NT_j = \left\lceil \frac{P}{\texttt{PAR\_P}} \right\rceil
$$


$C$ is split into $NT_i \cdot NT_j$ **tiles** of size PAR_M $\times$ PAR_P, and the same PE grid is reused for each tile.

| Tile $(t_i, t_j)$ | Rows of $A$ sent | Columns of $B$ sent |
|:---:|:---:|:---:|
| (0,0) | 0, 1 | 0, 1 |
| (0,1) | 0, 1 | 2, 3 |
| (1,0) | 2, 3 | 0, 1 |
| (1,1) | 2, 3 | 2, 3 |

![Tiling example](img/tuiles.png)

*Example $M = P = 4$, $N = 2$ on a $2 \times 2$ grid (4 DSPs reused over 4 tiles): the grid does not change, only the presented data does.*

Parallelism is therefore continuously adjustable:

- PAR_M = PAR_P = 1: a single DSP and maximum latency ($\approx M \cdot N \cdot P$ compute cycles).
- PAR_M = M and PAR_P = P: fully parallel core ($M \cdot P$ DSPs).
- In between, any product PAR_M $\cdot$ PAR_P is possible.

When $M$ is not a multiple of PAR_M or P is not a multiple of PAR_P, the last tile is incomplete: the extra PEs compute values that are never written to the result matrix.

### Tiling controller

The controller (`tiling_ctrl`) is a two-state FSM (IDLE, RUN). A **reference stream**, the one feeding the first row and first column of the grid, walks over the tiles using three counters: $k$ (innermost), $t_j$, then $t_i$. At each cycle it produces an address for the memories of $A$, an address for the memories of $B$, and a validity signal.

- The **skew** comes from a delay line: stage $i$ of the delay line is the reference stream delayed by $i$ cycles.
- The **addresses** are simple $+1$ counters, thanks to the bank organization described below. When moving to the next tile in the same band of rows, the address of $A$ goes back by $N - 1$ to re-read the same rows.

The compute latency is approximately

$$
T_\text{calc} = NT_i \cdot NT_j \cdot N + (\texttt{PAR\_M} - 1) + (\texttt{PAR\_P} - 1) + \delta,
\qquad \delta = 5
$$

where $\delta$ gathers the fixed pipeline latencies (memory read, validity registers, MAC output). This model is validated against measurements in [RESULTS.md](RESULTS.md).

---

## 4. Feeding the core: internal memories

How do the coefficients reach the compute core? A first idea is to send them over AXI-Stream and consume them **on the fly**, with no intermediate memory. This was rejected for two reasons:

- **Bandwidth.** An $8 \times 8$ grid needs $8 + 8 = 16$ coefficients per cycle; with 8-bit data this is already a 128-bit bus.
- **Redundant transfers.** As soon as the grid is smaller than the output matrix (tiling), the same coefficients must be presented several times, which complicates the feeding of the IP. An internal memory lets each coefficient be sent **only once**.

The core therefore reads its operands from internal memories.

### Bank organization

Each memory must deliver one coefficient per cycle to the core. Each memory is modelled with one write port and one read port, so there must be **one memory per stream fed in parallel**, called a *bank*. Since only the edges of the systolic grid are fed:

| Matrix | Number of banks | Bank depth |
|:---:|:---:|:---:|
| $A$ | PAR_M | $NT_i \cdot$ N |
| $B$ | PAR_P | $NT_j \cdot$ N |
| $C$ | PAR_M $\cdot$ PAR_P | $NT_i \cdot NT_j$ |

Word widths are `DATA_W_A` for $A$, `DATA_W_B` for $B$ and `ACCU_W` for $C$.

The number of input banks grows as PAR_M + PAR_P, while the output matrix needs one bank per PE, i.e. PAR_M $\times$ PAR_P.

The placement of coefficients is chosen so that addresses are computed with simple counters:
$$
A_{r,k} \rightarrow \text{bank } r \bmod \texttt{PAR\_M},
\quad \text{address } \left\lfloor \frac{r}{\texttt{PAR\_M}} \right\rfloor N + k
$$

$$
B_{k,c} \rightarrow \text{bank } c \bmod \texttt{PAR\_P},
\quad \text{address } \left\lfloor \frac{c}{\texttt{PAR\_P}} \right\rfloor N + k
$$

$$
C_{r,c} \rightarrow
\text{bank } (r \bmod \texttt{PAR\_M})\,\texttt{PAR\_P} + (c \bmod \texttt{PAR\_P}),
\quad \text{address } \left\lfloor \frac{r}{\texttt{PAR\_M}} \right\rfloor NT_j
+ \left\lfloor \frac{c}{\texttt{PAR\_P}} \right\rfloor
$$


Band $t_i$ of $A$ corresponds to addresses $t_i N$ to $t_i N + N - 1$ of every bank, which makes the re-reads of $A$ for successive tiles trivial. Reads are synchronous: data arrives one cycle after the address, and the validity signal sent to the core is delayed by one cycle to stay aligned.

### BRAM or LUTRAM

The resource type of each bank family is chosen by a parameter (`USE_BRAM_A`, `USE_BRAM_B`, `USE_BRAM_C`) that drives the Vivado `ram_style` attribute: `1` gives `"block"` (BRAM), otherwise `"distributed"` (LUTRAM).

BRAM is sized for large memories: a bank occupies at least one full primitive regardless of its depth. For small matrices or shallow banks, BRAM is therefore wasted and LUTRAM is preferable. Conversely, LUTRAM is limited in quantity, so large matrices must be stored in BRAM. A measured example is given in [RESULTS.md](RESULTS.md#memory-type-bram-vs-lutram).

---

## 5. Loading matrices over AXI-Stream

Coefficients are sent in bursts, one per transfer, over two AXI-Stream slave ports (one for $A$, one for $B$), which can therefore be loaded in parallel. A loading block (`matrix_loader`) stores each coefficient in the right bank at the right address from its arrival order alone. The order is chosen to simplify the block:

- $A$ is sent **row by row**.
- $B$ is sent **column by column**, so both ports share exactly the same logic.

Three nested counters are enough: $k$ advances at each coefficient and wraps after $N - 1$. When $k$ wraps, the bank counter advances (from $0$ to PAR_M - 1 for $A$, $0$ to PAR_P - 1 for $B$). When the bank counter wraps, an address base register advances by $N$. The address is the sum of the base and $k$.

The implemented AXI-Stream protocol is minimal: `tvalid`, `tready` and `tdata`, plus `tlast` so the IP can be connected to a Xilinx DMA.

- A transfer happens on a clock edge when `tvalid` **and** `tready` are both 1.
- `tready` is 1 as long as the matrix is not fully loaded, then drops to 0 during the computation. This protects the banks read by the core against writes.
- The transfer carrying `tlast` ends the loading and resets the counters.
- The compute start pulse is generated on the rising edge of "$A$ loaded **and** $B$ loaded".

---

## 6. The result matrix

The result follows the inverse principle. PEs on the same anti-diagonal of the grid finish at the same cycle. To avoid write conflicts, **each PE writes into its own bank**. The write enable is the PE's `valid_result`, the data is its accumulator, and a counter local to the bank gives the address: the $n$-th result of a PE corresponds to tile $n = t_i NT_j + t_j$, i.e. to coefficient $C_{t_i \texttt{PAR\_M} + i,\; t_j \texttt{PAR\_P} + j}$
. Each PE produces exactly $NT_i \cdot NT_j$ results per computation, so the counter wraps by itself at this value. The end of the computation is detected on the last result of the PE at the opposite corner of the grid.

An emission block (`mem_matrix_sender`) then reads $C$ row by row and transmits it on an AXI-Stream master port, with `tlast` on the last coefficient. For each coefficient $C_{r,c}$ it must select the bank and address given by the formulas above. The block maintains counters for $c \bmod \texttt{PAR\_P}$, $\lfloor c / \texttt{PAR\_P} \rfloor$, $r \bmod \texttt{PAR\_M}$, $\lfloor r / \texttt{PAR\_M} \rfloor$, plus two address accumulators that advance by $NT_j$ and $\texttt{PAR\_P}$.
. It also handles matrices whose dimensions are not multiples of the grid: the end of a row is detected on the last real element, and coefficients of incomplete tiles are never read.

Two details are needed for correct emission with a synchronous memory read and a variable `tready`:

- The address is computed from the **next** state of the counters, while the output multiplexer uses the **current** state. The data read is thus aligned, and stays stable when the downstream consumer blocks (`tready` = 0).
- A latch stores the start request, so it can never be lost even if `tready` = 0 at the instant of the pulse.

---

## 7. Block summary

| Block | Role |
|---|---|
| `matrix_loader` | AXI-Stream reception of $A$ and $B$, storage in the banks, start trigger |
| `matrix_mem` | Input banks (`PAR_M` for $A$, `PAR_P` for $B$) |
| `tiling_ctrl` | Address and valid generation with skew, tile traversal |
| `matrix_multiplier` | Systolic PAR_M $\times$ PAR_P grid of PEs |
| `MAC` | Multiply-accumulate (1 DSP) and forwarding to neighbours |
| `result_matrix_mem` | One bank per PE for $C$, end-of-compute detection |
| `mem_matrix_sender` | Serialization of $C$ onto the AXI-Stream master port |
| `toplevel` | Interconnection of the blocks |
