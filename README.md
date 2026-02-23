# FP8 Floating Point Unit - Project Summary

## What Is It?

A compact 8-bit floating point arithmetic processor designed for silicon fabrication through TinyTapeout. This chip performs ADD, SUB, MUL, DIV, and FMA operations on FP8 E4M3 format numbers, making it ideal for edge AI, IoT devices, and embedded systems where memory and power are limited.

## Key Features

- **5 Operations**: Addition, subtraction, multiplication, division, and fused multiply-add
- **FP8 E4M3 Format**: 1 sign bit, 4 exponent bits, 3 mantissa bits
- **Compact Design**: Only 805 cells, fits in one TinyTapeout tile (10,069 μm²)
- **Low Power**: ~2-8 mW @ 50 MHz
- **Hardware Verified**: Comprehensive SystemVerilog testbench validation

## How It Works

Input numbers sequentially through an 8-bit bus, select an operation, execute, and read the result. The chip uses a pipelined architecture for efficient arithmetic processing while maintaining minimal silicon footprint.

## Applications

Perfect for resource-constrained applications like neural network accelerators, sensor data processing, physics simulations, and any embedded system requiring floating point math without the overhead of 32-bit or 64-bit formats.

## Technical Specs

- **Format**: FP8 E4M3 (range: ±448, precision: ~10%)
- **Clock**: Up to 50 MHz
- **Latency**: 3-10 cycles depending on operation
- **Language**: SystemVerilog
- **Target**: TinyTapeout ASIC fabrication

---

*An open-source hardware project demonstrating efficient floating point arithmetic in minimal silicon.*
