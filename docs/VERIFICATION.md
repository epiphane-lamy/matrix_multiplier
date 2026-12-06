# Verification

This document describes how the IP was validated before synthesis: the testbenches, the reference example, and the test cases covering the tricky situations (matrix dimensions that are not multiples of the grid, back-pressure, gaps in the input streams). For the design, see [ARCHITECTURE.md](ARCHITECTURE.md).

## Testbenches

Three testbenches are provided in [`tb/`](../tb/), one per level of the hierarchy:

| Testbench | Unit under test | Purpose |
|---|---|---|
| `MAC_tb.vhd` | `MAC` (one processing element) | Multiply-accumulate behaviour, `valid_result` pulse, operand forwarding |
| `matrix_multiplier_tb.vhd` | `matrix_multiplier` (systolic core) | Skewed feeding and propagation through the grid |
| `toplevel_tb.vhd` | `toplevel` (complete IP) | End-to-end test over AXI-Stream |

The full-IP testbench instantiates the complete module and sends $A$ and $B$ from two independent processes (one AXI-Stream master per port, respecting the `tvalid` / `tready` handshake). It receives $C$ by driving `tready`.

## Reference example

Configuration: $M = P = 4$, $N = 2$, $2 \times 2$ grid, with

$$A = \begin{pmatrix} 1 & 2 \\ 3 & 4 \\ 5 & 6 \\ 7 & 8 \end{pmatrix}, \qquad B = \begin{pmatrix} 1 & 2 & 3 & 4 \\ 5 & 6 & 7 & 8 \end{pmatrix}$$

Result obtained:

$$C = \begin{pmatrix} 11 & 14 & 17 & 20 \\ 23 & 30 & 37 & 44 \\ 35 & 46 & 57 & 68 \\ 47 & 62 & 77 & 92 \end{pmatrix}$$

For instance $C_{0,0} = 1 \cdot 1 + 2 \cdot 5 = 11$ and $C_{3,3} = 7 \cdot 4 + 8 \cdot 8 = 92$.

![Testbench waveform](img/tb_mat.png)

*Waveform of the full-IP testbench on the reference example.*

## Test cases

The cases below cover the delicate situations, in particular the borders (dimensions that are not multiples of the grid).

| # | Configuration | What is tested | Result |
|:---:|---|---|:---:|
| 1 | $M{=}P{=}4$, $N{=}2$, $1 \times 1$ | Sequential case | OK |
| 2 | $M{=}P{=}4$, $N{=}2$, $2 \times 2$ | Standard tiling | OK |
| 3 | $M{=}P{=}4$, $N{=}2$, $4 \times 4$ | Fully parallel core | OK |
| 4 | $M{=}3$, $P{=}3$, $2 \times 2$ | Incomplete tiles on rows and columns | OK |
| 5 | $M{=}1$, $N{=}4$, $P{=}4$, grids $1 \times 1$, $1 \times 2$, $1 \times 4$ | Row vector, non-square grid | OK |
| 6 | $M{=}4$, $N{=}1$, $P{=}1$ | Limit cases $N = 1$ and $P = 1$ | OK |
| 7 | Random `TREADY` on $C$ | Data stability under back-pressure | OK |
| 8 | `TVALID` of $A$ and $B$ with gaps | Robustness of the loading | OK |

## Running the testbenches

The 8 cases were run with `toplevel_tb`, by changing its generics and stimulus. **As committed, `toplevel_tb.vhd` runs the reference example only** ($A$ is $4 \times 2$, $B$ is $2 \times 4$). To reproduce another case:

1. Edit the generics (`M`, `N`, `P`, `PAR_M`, `PAR_P`) of the testbench and of the `toplevel` instance.
2. Adapt the matrices sent by the AXI-Stream master processes, row by row for $A$ and column by column for $B$.
3. For cases 7 and 8, randomize `tready` of the receiver and insert gaps in `tvalid` of the senders.
4. Run a behavioral simulation in Vivado (see the Quick start in the [README](../README.md#quick-start-vivado)).

## Synthesis constraints

Ports are not placed by a constraint file (out-of-context mode). Only the clock is constrained, to set the 100 MHz frequency (10 ns period), in [`constraints/constraints_Nex100.xdc`](../constraints/constraints_Nex100.xdc).
