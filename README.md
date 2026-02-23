# FP8 Floating Point Unit - Project Summary (DE10-Lite)

## What Is It?

An 8-bit floating point arithmetic processor implemented on the **Terasic DE10-Lite FPGA board**. This design performs ADD, SUB, MUL, DIV, and FMA operations on FP8 E4M3 format numbers using the board's switches, buttons, LEDs, and 7-segment displays for a hands-on demonstration of hardware floating point arithmetic.

## Key Features

- **5 Operations**: Addition, subtraction, multiplication, division, and fused multiply-add
- **FP8 E4M3 Format**: 1 sign bit, 4 exponent bits, 3 mantissa bits
- **Interactive Interface**: Use physical switches to input numbers, buttons to load/execute, view results on LEDs and HEX displays
- **Real-time Visualization**: See operands A, B, C on 7-segment displays while computing
- **Hardware Verified**: Comprehensive SystemVerilog testbench validation

## How It Works

Using the DE10-Lite board interface:
1. **Load operands** using 10 slide switches (SW[7:0] for data, SW[9:7] for opcode)
2. **Press KEY[1]** four times to sequentially load A, B, C, and operation
3. **Press KEY[0]** to execute the calculation
4. **Read result** on LEDR[7:0] LEDs or watch status on LEDR[8] (valid) and LEDR[9] (busy/error)
5. **Monitor operands** on six 7-segment displays showing A, B, C in real-time

For a more detailed version on how it works please check out the guide in the github repository.

## Applications

Educational tool for learning:
- Floating point number representation and arithmetic
- FPGA design and hardware implementation
- Pipelined processor architectures
- Interactive hardware interfaces with switches, LEDs, and displays

Perfect for demonstrating how calculators and processors perform math operations in hardware!

## Technical Specs

- **Format**: FP8 E4M3 (range: ±448, precision: ~10%)
- **Clock**: 50 MHz (MAX10_CLK1_50)
- **Latency**: 3-10 cycles depending on operation
- **Language**: SystemVerilog
- **Platform**: Terasic DE10-Lite (MAX 10 FPGA: 10M50DAF484C7G)
- **Resources**: ~1,000 logic elements, 174 registers

---

*An open-source FPGA project demonstrating efficient floating point arithmetic with hands-on hardware interaction.*

