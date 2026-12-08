# 5-Port Network-on-Chip (NoC) Router

## Overview
This project implements a parameterized 5-port router with Local, North, South, East, and West ports. It uses per-input FIFOs, XY routing, output-side round-robin arbiters, and a 5×5 crossbar. The supplied FPGA wrapper includes an internal packet generator and four status LEDs.

## RTL architecture
- `noc_router_top.v` — top-level router interconnection.
- `xy_router.v` — destination-based XY route selection and packet route locking.
- `arbiter.v` — rotating-priority arbitration and packet grant locking.
- `fifo.v` — input FIFO used for each port.
- `crossbar.v` — 5-input selection for each output port.
- `fpga_noc_wrapper.v` — differential clock input, reset synchronization, internal traffic generator, and LED status.
- `tb_noc_router.v` — simulation of local-to-east traffic and north/west contention.
- `constraints.xdc` — pin, I/O-standard, clock, reset, and bitstream properties included in the source report.

## Router configuration
The supplied testbench instantiates:
- Data width: 32 bits
- FIFO depth: 8 entries per input
- Router coordinate: `(1, 1)`
- Simulation clock: 100 MHz (10 ns period)

The top-level parameters are `DATA_WIDTH`, `FIFO_DEPTH`, `CURR_X`, and `CURR_Y`.

## Flit format
The testbench helper constructs a 32-bit flit as:

| Field | Width | RTL bit positions |
|---|---:|---|
| Head flag | 1 | `[31]` |
| Tail flag | 1 | `[30]` |
| Destination X | 4 | `[29:26]` |
| Destination Y | 4 | `[25:22]` |
| Source X | 4 | `[21:18]` |
| Source Y | 4 | `[17:14]` |
| Payload | 14 | `[13:0]` |

The XY router compares destination coordinates with `CURR_X` and `CURR_Y`: it selects East/West based on X first, then North/South based on Y, otherwise Local. The route is locked from a head flit through the tail flit.

## Arbitration and data path
Each input FIFO supplies its front flit to an XY routing block. Requests are transposed into per-output request vectors. Each output has an arbiter that rotates priority among five inputs. The arbiter holds a grant while a multi-flit packet is in progress and advances its round-robin pointer after a tail flit is accepted by a ready output. The crossbar selects the granted input data for each output.

The FIFO exposes `full` and `empty` status. Input `ready` is driven from the corresponding FIFO's not-full status. Output transfer acceptance is tied to the output `ready` signal and the selected grant.

## Supplied simulation scenarios
The testbench:
1. Sends a three-flit packet from Local to destination `(2,1)` (East from router coordinate `(1,1)`).
2. Drives simultaneous North and West input traffic toward destination `(1,0)` to exercise contention for the South output.

The testbench drives output-ready signals high. It does not contain explicit scoreboard assertions or printed PASS/FAIL checks.

## FPGA wrapper and constraints
The wrapper uses Xilinx `IBUFDS` and `BUFG` primitives for a differential 200 MHz clock input, synchronizes the active-low external reset into an active-high internal reset, generates local packets periodically, and displays routed output activity on four SMA LEDs. The supplied XDC contains pin assignments, I/O standards, a 5 ns clock constraint, reset false-path constraint, and bitstream compression setting.

The wrapper and XDC are board/device dependent. Confirm the target FPGA part, package, pinout, and electrical standards before implementation. These constraints are not a DE10-Nano pin assignment set.

## Run the simulation
Compile the RTL files (`fifo.v`, `xy_router.v`, `arbiter.v`, `crossbar.v`, and `noc_router_top.v`) together with `tb_noc_router.v`. Set `tb_noc_router` as the simulation top.

## Scope and limitations
The supplied testbench demonstrates two traffic situations but does not automatically verify all routing directions, FIFO boundary conditions, backpressure, packet interleaving, or sustained contention. The source report includes FPGA wrapper and XDC material, but no synthesis or timing report.

## Future improvements
- Add a scoreboard for destination, flit ordering, and packet integrity.
- Test all five destinations, simultaneous independent outputs, backpressure, and FIFO full/empty boundaries.
- Verify arbitration fairness and packet lock release under stalls.
- Confirm the flit protocol and target FPGA constraints before hardware deployment.
