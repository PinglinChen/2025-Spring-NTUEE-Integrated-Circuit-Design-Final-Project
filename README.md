# 2025 Spring NTUEE Integrated Circuit Design Final Project

This is the final project from Professor Yi-Chang Lu's 2025 NTUEE "Integrated Circuit Design" course.

## Project Topic

A **2D Convolution Hardware Accelerator** implemented in Verilog, performing a fused convolution - ReLU - 2x2 max-pooling pipeline on a 64x64 input image. The design supports two configurable kernel sizes (3x3 and 5x5) selected by a `mode` input, and communicates with external memory via an AXI-style bus master interface.

## Implementation Overview

### I/O Interface

- **Bus:** AXI-Lite-style single-beat master with 14-bit address, 32-bit data, and valid/ready handshakes.
- **Control:** `clk`, `rst_n` (active-low async reset), `mode` (0 = 3x3, 1 = 5x5), `in_valid` (start), `out_valid` (done).
- **Memory map:** Input image at base 0 (64x64); convolution output (L0) at base 4096; max-pooled output (L1) at base 8192 (32x32).

### Architecture

- **FSM-controlled datapath:** A single top-level `CONV` module drives the state machine that reads pixels, computes convolution, applies ReLU, accumulates the 2x2 max, and writes back results.
- **Sliding-window line buffers:** Four 64-entry 16-bit line buffers cache recently fetched pixels so overlapping regions of adjacent convolution windows are reused instead of re-read from DRAM.
- **9-tap MAC:** Nine signed 20-bit kernel weights are hardwired; multiply-and-accumulate is performed combinationally each cycle with a signed bias.
- **ReLU:** Combinational `(result > 0) ? result : 0` before writing to L0.
- **2x2 Max Pooling (stride 2):** A running max register tracks the maximum within each 2x2 block; after four outputs are written to L0, the max is written to L1 at the downsampled address.

### FSM States

- **3x3 path (states 0-6):** IDLE -> read center -> read below -> read top-right -> read below-right -> write conv to L0 -> write maxpool to L1.
- **5x5 path (states 9-14):** Reads four 3x3 sub-windows of the 5x5 region, then writes conv results to L0 and maxpool to L1.
- **DONE (state 15):** Asserts `out_valid` upon completion.

For FSM diagrams, see `FSM_3_3.drawio.png` and `FSM_5_5.drawio.png`.

### Files

| File | Description |
|---|---|
| `CONV.v` | Final unified design supporting both 3x3 and 5x5 modes |
| `CONV_3x3.v` | Earlier development version (3x3 only) |
| `FSM_3_3.drawio.png` | FSM diagram for 3x3 convolution |
| `FSM_5_5.drawio.png` | FSM diagram for 5x5 convolution |
| `ICD final.pdf` | Project specification |
| `report.pdf` | Project report |