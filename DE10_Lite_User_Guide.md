# FP8 FPU on DE10-Lite Board - User Guide

## Overview
This guide explains how to use the FP8 Floating Point Unit on the Terasic DE10-Lite development board.

## Hardware Requirements
- **Board**: Terasic DE10-Lite
- **FPGA**: 10M50DAF484C7G (MAX 10)
- **Clock**: 50 MHz (MAX10_CLK1_50)

## Board Interface

### Push Buttons (Active LOW - Press to activate)
**Note: DE10-Lite has only 2 buttons, so we use a sequential load approach**
- **KEY[1]**: Load/Next - Cycles through loading Operand A → B → C → Opcode
- **KEY[0]**: Execute FPU operation (or User Reset when SW[9:7] = 111)

### Slide Switches (10 switches)
- **SW[7:0]**: 8-bit data input for operands
- **SW[9:7]**: 3-bit opcode (loaded separately on 4th KEY[1] press)
  - **Special**: SW[9:7] = 111 enables User Reset mode

### LEDs (10 red LEDs)
- **LEDR[7:0]**: 8-bit result output
- **LEDR[8]**: Valid result indicator (lights when result is ready)
- **LEDR[9]**: Error/Busy indicator (lights during computation or on errors)

### 7-Segment Displays
- **HEX5-HEX4**: Operand A display (HEX5=upper nibble, HEX4=lower nibble)
- **HEX3-HEX2**: Operand B display (HEX3=upper nibble, HEX2=lower nibble)
- **HEX1-HEX0**: Operand C display (HEX1=upper nibble, HEX0=lower nibble)

**Note:** Operands are displayed in order A, B, C from left to right

## Operation Codes

| Opcode | SW[9:7] | Operation | Description |
|--------|---------|-----------|-------------|
| 000    | 000     | ADD       | result = A + B |
| 001    | 001     | SUB       | result = A - B |
| 010    | 010     | MUL       | result = A × B |
| 011    | 011     | FMA       | result = A × B + C |
| 100    | 100     | DIV       | result = A ÷ B |
| 101    | 101     | SQRT      | result = √A |
| 111    | 111     | **RESET** | User reset (press KEY[0] to reset all) |

## FP8 E4M3 Format
- **Bit 7**: Sign bit
- **Bits 6-3**: Exponent (4 bits)
- **Bits 2-0**: Mantissa (3 bits)

### Example Values
```
0x38 (0011_1000) = +1.0
0x3C (0011_1100) = +1.5
0x40 (0100_0000) = +2.0
0x46 (0100_0110) = +3.5
0x48 (0100_1000) = +4.0
0x50 (0101_0000) = +8.0
0x51 (0101_0001) = +9.0
0x30 (0011_0000) = +0.5
0x00 (0000_0000) = +0.0
0xB8 (1011_1000) = -1.0
```

## User Reset Feature

**To reset everything and start fresh:**

1. Set **SW[9:7]** = `111` (all three switches up)
2. Press **KEY[0]**
3. The system will perform a complete reset:
   - All operands (A, B, C) cleared to 0x00
   - Opcode reset to 000 (ADD)
   - Load state reset (ready to load Operand A)
   - Result cleared to 0x00
   - All displays show "00"

**When to use User Reset:**
- Lost track of which operand you're loading
- Want to start a new calculation from scratch
- System is in an error state (LEDR[9] stuck on)
- Need to clear all previous values quickly

**Note:** After reset, you can immediately begin loading operands. Set SW[9:7] back to the desired opcode when loading Operand C.

## Step-by-Step Usage (Sequential Load Mode)

The DE10-Lite has only 2 buttons, so we use **KEY[1]** to sequentially load operands:
- **1st press of KEY[1]**: Loads Operand A
- **2nd press of KEY[1]**: Loads Operand B
- **3rd press of KEY[1]**: Loads Operand C
- **4th press of KEY[1]**: Loads Opcode
- **5th press of KEY[1]**: Cycles back to loading Operand A

### Example: Calculate 2.0 + 1.5

#### Step 1: Load Operand A (2.0 = 0x40)
1. Set **SW[7:0]** = `01000000` (0x40)
2. Press **KEY[1]** for the **1st time** (loads into Operand A)
3. Verify on **HEX5-HEX4**: should show "40"

#### Step 2: Load Operand B (1.5 = 0x3C)
1. Set **SW[7:0]** = `00111100` (0x3C)
2. Press **KEY[1]** for the **2nd time** (loads into Operand B)
3. Verify on **HEX3-HEX2**: should show "3C"

#### Step 3: Load Operand C (not used for ADD)
1. Set **SW[7:0]** = `00000000` (0x00 - don't care for ADD)
2. Press **KEY[1]** for the **3rd time** (loads Operand C)
3. Verify on **HEX1-HEX0**: should show "00"

#### Step 4: Set Operation to ADD (opcode = 000)
1. Set **SW[9:7]** = `000` (ADD operation)
2. Press **KEY[1]** for the **4th time** (loads opcode)

#### Step 5: Execute
1. Press **KEY[0]** to execute the operation
2. **LEDR[9]** will light up briefly (busy indicator)
3. When complete, **LEDR[8]** lights up (valid result)
4. Read result from **LEDR[7:0]**
5. Expected result: 3.5 = 0x46

### Example: Calculate 4.0 × 2.0 + 1.0 (FMA)

#### Complete Sequence:
1. **Load A = 4.0 (0x48)**
   - Set SW[7:0] = `01001000`
   - Press KEY[1] (1st time)
   - HEX5-HEX4 shows "48"

2. **Load B = 2.0 (0x40)**
   - Set SW[7:0] = `01000000`
   - Press KEY[1] (2nd time)
   - HEX3-HEX2 shows "40"

3. **Load C = 1.0 (0x38)**
   - Set SW[7:0] = `00111000` (0x38 = 1.0)
   - Press KEY[1] (3rd time)
   - HEX1-HEX0 shows "38"

4. **Load Opcode = FMA (011)**
   - Set SW[9:7] = `011` (FMA operation)
   - Press KEY[1] (4th time)

5. **Execute**
   - Press KEY[0]
   - Wait for LEDR[8] to light
   - Read result from LEDR[7:0]
   - Result should be 9.0 = 0x51

## Load State Indicator

Since you cycle through load states with KEY[1], keep track mentally:
- After programming FPGA: Ready to load Operand A
- After 1 KEY[1] press: Ready to load Operand B
- After 2 KEY[1] presses: Ready to load Operand C
- After 3 KEY[1] presses: Ready to load Opcode
- After 4 KEY[1] presses: Cycles back to Operand A

**Tip**: Watch the 7-segment displays to confirm what was loaded!

## Quartus Project Setup

### 1. Create New Project
1. Open Quartus Prime
2. File → New Project Wizard
3. Set project directory and name
4. Select device: **10M50DAF484C7G**

### 2. Add Design Files
Add all the following files to your project:
- `fp8_fpu_de10lite_top.sv` (top-level module)
- `fp8_fpu_fpga_wrapper.sv` (FPU wrapper)
- `fp8_fpu_e4m3.sv` (FPU core)
- `fp8_fma_e4m3.sv` (FMA unit)
- `fp8_div_e4m3.sv` (Division unit)
- `fp8_sqrt_e4m3.sv` (Square root unit)

### 3. Import Pin Assignments
1. Assignments → Import Assignments
2. Select `DE10_Lite_pin_assignments.qsf`
3. Click OK

### 4. Import Timing Constraints
1. Copy `DE10_Lite_timing.sdc` to your project directory
2. Quartus will automatically detect it

### 5. Set Top-Level Entity
1. Assignments → Settings → General
2. Set top-level entity: **fp8_fpu_de10lite_top**
   (This should already be set from the QSF import)

### 6. Compile
1. Processing → Start Compilation
2. Wait for compilation to complete (may take several minutes)

### 7. Program FPGA
1. Tools → Programmer
2. Click "Hardware Setup" and select your USB-Blaster
3. Click "Auto Detect" if needed
4. Add your .sof file
5. Check "Program/Configure"
6. Click "Start"

## Troubleshooting

### Issue: No response when pressing buttons
- **Solution**: Buttons on DE10-Lite are active LOW. Make sure you're pressing them correctly.
- Check that your board is powered on and programmed.

### Issue: Lost track of load state
- **Solution 1 (Quick)**: Use User Reset:
  - Set SW[9:7] = 111
  - Press KEY[0]
  - All displays clear, you're back at load state 0 (ready for Operand A)
- **Solution 2 (Manual)**: Keep pressing KEY[1] and watch the displays:
  - When HEX5-HEX4 changes → you just loaded Operand A
  - When HEX3-HEX2 changes → you just loaded Operand B
  - When HEX1-HEX0 changes → you just loaded Operand C
  - After 4th press (opcode loaded), cycle repeats

### Issue: Incorrect results
- Verify your input values are correct FP8 E4M3 format
- Check the 7-segment displays to confirm loaded values
- Ensure you pressed KEY[1] four times before executing
- Make sure opcode (SW[9:7]) was set correctly on 4th KEY[1] press

### Issue: LEDR[9] stays lit
- This indicates an error condition (overflow, underflow, div by zero, or invalid operation)
- **Solution**: Use User Reset:
  - Set SW[9:7] = 111
  - Press KEY[0]
  - System clears and returns to normal operation
- Alternative: Reprogram the FPGA or power cycle the board

### Issue: 7-segment displays show incorrect values
- Verify the hex_to_7seg module is working correctly
- Check pin assignments in QSF file
- DE10-Lite displays have 8 bits (7 segments + decimal point)

## DE10-Lite vs DE1-SoC Differences

| Feature | DE10-Lite | DE1-SoC |
|---------|-----------|---------|
| FPGA | MAX 10 | Cyclone V SoC |
| Buttons | 2 | 4 |
| Load Method | Sequential (3 presses) | Individual buttons |
| 7-Seg Format | 8-bit (with DP) | 7-bit |
| Clock Pin | MAX10_CLK1_50 | CLOCK_50 |

## Advanced Tips

### Quick Test Sequence
After programming, test with simple addition:
1. SW[7:0]=0x38, press KEY[1] (Load A=1.0)
2. SW[7:0]=0x38, press KEY[1] (Load B=1.0)
3. SW[7:0]=0x00, press KEY[1] (Load C=0.0, not used for ADD)
4. SW[9:7]=000, press KEY[1] (Load Opcode=ADD)
5. Press KEY[0] (Execute)
6. Result should be 0x40 (2.0)

### Quick Reset
To clear everything and start over:
1. SW[9:7]=111 (all switches up)
2. Press KEY[0]
3. All displays show "00", ready to load Operand A

### Testing All Operations
1. **ADD**: 1.0 + 1.0 = 2.0 (0x38 + 0x38 = 0x40)
2. **SUB**: 2.0 - 1.0 = 1.0 (0x40 - 0x38 = 0x38)
3. **MUL**: 2.0 × 2.0 = 4.0 (0x40 × 0x40 = 0x48)
4. **DIV**: 4.0 ÷ 2.0 = 2.0 (0x48 ÷ 0x40 = 0x40)
5. **SQRT**: √4.0 = 2.0 (√0x48 = 0x40)

### Monitoring with SignalTap
For detailed debugging, use Intel SignalTap Logic Analyzer:
1. Tools → SignalTap Logic Analyzer
2. Add internal signals to monitor (e.g., load_state, operand registers)
3. Set trigger conditions
4. Capture and analyze waveforms

## Files Included (DE10-Lite Specific)
- `fp8_fpu_de10lite_top.sv` - Top-level DE10-Lite interface
- `DE10_Lite_pin_assignments.qsf` - Pin assignment constraints
- `DE10_Lite_timing.sdc` - Timing constraints
- `DE10_Lite_User_Guide.md` - This file

## Shared Files (Used by Both Boards)
- `fp8_fpu_fpga_wrapper.sv` - Generic FPGA wrapper
- `fp8_fpu_e4m3.sv` - FPU core
- `fp8_fma_e4m3.sv` - FMA unit
- `fp8_div_e4m3.sv` - Division unit
- `fp8_sqrt_e4m3.sv` - Square root unit

## Additional Resources
- [DE10-Lite User Manual](https://www.terasic.com.tw/cgi-bin/page/archive.pl?Language=English&CategoryNo=234&No=1021&PartNo=4)
- [MAX 10 Device Handbook](https://www.intel.com/content/www/us/en/programmable/documentation/sam1403480528213.html)
- FP8 E4M3 Format Reference: [OCP 8-bit Floating Point Specification](https://www.opencompute.org/documents/ocp-8-bit-floating-point-specification-ofp8-revision-1-0-2023-06-20-pdf)
