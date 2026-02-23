//=============================================================================
// Module: fp8_fpu_de10lite_top
// Description: Top-level module for FP8 FPU on DE10-Lite Board
//              Uses simplified interface due to only 2 buttons available
// Board: Terasic DE10-Lite
// Author: Cognichip Co-Designer
//=============================================================================

module fp8_fpu_de10lite_top (
    // Clock
    input  logic        MAX10_CLK1_50,    // 50 MHz clock
    
    // Switches (10 switches)
    input  logic [9:0]  SW,               // SW[9:8]=mode/opcode, SW[7:0]=data input
    
    // Push buttons (Active LOW!)
    input  logic [1:0]  KEY,              // KEY[1]=Load/Next, KEY[0]=Execute
    
    // LEDs
    output logic [9:0]  LEDR,             // LEDR[9]=busy, LEDR[8]=valid, LEDR[7:0]=result
    
    // 7-Segment Displays
    output logic [7:0]  HEX0,             // Rightmost display - Result[3:0]
    output logic [7:0]  HEX1,             // Result[7:4]
    output logic [7:0]  HEX2,             // Operand A[3:0]
    output logic [7:0]  HEX3,             // Operand A[7:4]
    output logic [7:0]  HEX4,             // Operand B[3:0]
    output logic [7:0]  HEX5              // Operand B[7:4]
);

    //=========================================================================
    // Internal Signals
    //=========================================================================
    logic        reset;
    logic        user_reset;       // User-initiated reset
    logic        combined_reset;   // Combined power-on and user reset
    
    // Button signals (converted to active high)
    logic        btn_load;
    logic        btn_execute;
    
    // Synchronized button signals
    logic [1:0]  key_sync1, key_sync2;
    logic [1:0]  key_prev;
    logic [1:0]  key_pulse;
    
    // Load state counter (0=Load A, 1=Load B, 2=Load C, 3=Load Opcode)
    logic [1:0]  load_state;
    
    // FPU signals
    logic [2:0]  fpu_opcode;
    logic [7:0]  operand_a_reg;
    logic [7:0]  operand_b_reg;
    logic [7:0]  operand_c_reg;
    logic [7:0]  fpu_result;
    logic        fpu_valid_in;
    logic        fpu_valid_out;
    logic        fpu_overflow;
    logic        fpu_underflow;
    logic        fpu_div_by_zero;
    logic        fpu_invalid_op;
    
    // Status registers
    logic [7:0]  result_reg;
    logic        result_valid;
    logic        busy;
    
    // State machine
    typedef enum logic [1:0] {
        IDLE    = 2'b00,
        EXECUTE = 2'b01,
        WAIT    = 2'b10
    } state_t;
    
    state_t state, state_next;

    //=========================================================================
    // Reset Logic (Power-On Reset)
    //=========================================================================
    logic [3:0] reset_counter;
    
    always_ff @(posedge MAX10_CLK1_50) begin
        if (reset_counter != 4'hF) begin
            reset_counter <= reset_counter + 1'b1;
            reset <= 1'b1;
        end else begin
            reset <= 1'b0;
        end
    end
    
    //=========================================================================
    // User Reset Logic
    // Activated when SW[9:7] = 111 and KEY[0] is pressed
    //=========================================================================
    always_comb begin
        user_reset = (SW[9:7] == 3'b111) && btn_execute;
    end
    
    // Combined reset signal
    assign combined_reset = reset | user_reset;

    //=========================================================================
    // Button Synchronizer and Edge Detector
    //=========================================================================
    always_ff @(posedge MAX10_CLK1_50 or posedge combined_reset) begin
        if (combined_reset) begin
            key_sync1 <= 2'b11;
            key_sync2 <= 2'b11;
            key_prev  <= 2'b11;
        end else begin
            key_sync1 <= KEY;
            key_sync2 <= key_sync1;
            key_prev  <= key_sync2;
        end
    end
    
    // Convert to active high and detect falling edge (button press)
    assign btn_load    = key_pulse[1];
    assign btn_execute = key_pulse[0];
    
    // Falling edge detector (button press on DE10-Lite)
    assign key_pulse = ~key_sync2 & key_prev;

    //=========================================================================
    // Load State Machine
    // KEY[1] cycles through: Load A -> Load B -> Load C -> Load Opcode -> Load A...
    //=========================================================================
    always_ff @(posedge MAX10_CLK1_50 or posedge combined_reset) begin
        if (combined_reset) begin
            load_state <= 2'b00;
        end else if (btn_load) begin
            if (load_state == 2'b11)
                load_state <= 2'b00;  // Wrap around after loading Opcode
            else
                load_state <= load_state + 1'b1;
        end
    end

    //=========================================================================
    // Operand Registers with Sequential Load Control
    //=========================================================================
    always_ff @(posedge MAX10_CLK1_50 or posedge combined_reset) begin
        if (combined_reset) begin
            operand_a_reg <= 8'h00;
            operand_b_reg <= 8'h00;
            operand_c_reg <= 8'h00;
            fpu_opcode    <= 3'b000;
        end else if (btn_load) begin
            case (load_state)
                2'b00: begin
                    // Load Operand A: SW[7:0] = data
                    operand_a_reg <= SW[7:0];
                end
                
                2'b01: begin
                    // Load Operand B: SW[7:0] = data
                    operand_b_reg <= SW[7:0];
                end
                
                2'b10: begin
                    // Load Operand C: SW[7:0] = data
                    operand_c_reg <= SW[7:0];
                end
                
                2'b11: begin
                    // Load Opcode: SW[9:7] = 3-bit opcode
                    fpu_opcode    <= SW[9:7];
                end
                
                default: begin
                    // Do nothing
                end
            endcase
        end
    end

    //=========================================================================
    // State Machine - Sequential Logic
    //=========================================================================
    always_ff @(posedge MAX10_CLK1_50 or posedge combined_reset) begin
        if (combined_reset) begin
            state <= IDLE;
        end else begin
            state <= state_next;
        end
    end

    //=========================================================================
    // State Machine - Combinational Logic
    //=========================================================================
    always_comb begin
        state_next = state;
        fpu_valid_in = 1'b0;
        busy = 1'b0;
        
        case (state)
            IDLE: begin
                if (btn_execute && !user_reset) begin
                    state_next = EXECUTE;
                end
            end
            
            EXECUTE: begin
                fpu_valid_in = 1'b1;
                busy = 1'b1;
                state_next = WAIT;
            end
            
            WAIT: begin
                busy = 1'b1;
                if (fpu_valid_out) begin
                    state_next = IDLE;
                end
            end
            
            default: begin
                state_next = IDLE;
            end
        endcase
    end

    //=========================================================================
    // Result Capture
    //=========================================================================
    always_ff @(posedge MAX10_CLK1_50 or posedge combined_reset) begin
        if (combined_reset) begin
            result_reg    <= 8'h00;
            result_valid  <= 1'b0;
        end else begin
            if (user_reset) begin
                // Clear result on user reset
                result_reg    <= 8'h00;
                result_valid  <= 1'b0;
            end else if (fpu_valid_out) begin
                result_reg   <= fpu_result;
                result_valid <= 1'b1;
            end else if (btn_execute) begin
                result_valid <= 1'b0;
            end
        end
    end

    //=========================================================================
    // FPU Wrapper Instance
    //=========================================================================
    fp8_fpu_fpga_wrapper u_fpu_wrapper (
        .clk_board       (MAX10_CLK1_50),
        .btn_reset       (combined_reset),
        .btn_execute     (fpu_valid_in),
        .sw_opcode       (fpu_opcode),
        .sw_operand_a    (operand_a_reg),
        .sw_operand_b    (operand_b_reg),
        .sw_operand_c    (operand_c_reg),
        .led_result      (fpu_result),
        .led_valid       (fpu_valid_out),
        .led_overflow    (fpu_overflow),
        .led_underflow   (fpu_underflow),
        .led_div_by_zero (fpu_div_by_zero),
        .led_invalid_op  (fpu_invalid_op),
        .led_busy        ()  // Not used, we have our own busy signal
    );

    //=========================================================================
    // LED Outputs
    //=========================================================================
    assign LEDR[7:0] = result_reg;
    assign LEDR[8]   = result_valid;
    assign LEDR[9]   = busy | fpu_overflow | fpu_underflow | fpu_div_by_zero | fpu_invalid_op;

    //=========================================================================
    // Seven-Segment Display Outputs (DE10-Lite has 8-bit segments)
    // Displays A, B, C in order from left to right
    //=========================================================================
    logic [6:0] hex0_seg, hex1_seg, hex2_seg, hex3_seg, hex4_seg, hex5_seg;
    
    // HEX0: Operand C[3:0] (rightmost)
    hex_to_7seg u_hex0 (.hex(operand_c_reg[3:0]), .seg(hex0_seg));
    assign HEX0 = {1'b1, hex0_seg};  // MSB is decimal point (off)
    
    // HEX1: Operand C[7:4]
    hex_to_7seg u_hex1 (.hex(operand_c_reg[7:4]), .seg(hex1_seg));
    assign HEX1 = {1'b1, hex1_seg};
    
    // HEX2: Operand B[3:0] (middle)
    hex_to_7seg u_hex2 (.hex(operand_b_reg[3:0]), .seg(hex2_seg));
    assign HEX2 = {1'b1, hex2_seg};
    
    // HEX3: Operand B[7:4]
    hex_to_7seg u_hex3 (.hex(operand_b_reg[7:4]), .seg(hex3_seg));
    assign HEX3 = {1'b1, hex3_seg};
    
    // HEX4: Operand A[3:0] (leftmost)
    hex_to_7seg u_hex4 (.hex(operand_a_reg[3:0]), .seg(hex4_seg));
    assign HEX4 = {1'b1, hex4_seg};
    
    // HEX5: Operand A[7:4]
    hex_to_7seg u_hex5 (.hex(operand_a_reg[7:4]), .seg(hex5_seg));
    assign HEX5 = {1'b1, hex5_seg};
    

endmodule

//=============================================================================
// Module: hex_to_7seg
// Description: Hexadecimal to 7-segment display decoder
//              Outputs are active LOW for common anode displays
//=============================================================================
module hex_to_7seg (
    input  logic [3:0] hex,
    output logic [6:0] seg
);

    always_comb begin
        case (hex)
            4'h0: seg = 7'b1000000;  // 0
            4'h1: seg = 7'b1111001;  // 1
            4'h2: seg = 7'b0100100;  // 2
            4'h3: seg = 7'b0110000;  // 3
            4'h4: seg = 7'b0011001;  // 4
            4'h5: seg = 7'b0010010;  // 5
            4'h6: seg = 7'b0000010;  // 6
            4'h7: seg = 7'b1111000;  // 7
            4'h8: seg = 7'b0000000;  // 8
            4'h9: seg = 7'b0010000;  // 9
            4'hA: seg = 7'b0001000;  // A
            4'hB: seg = 7'b0000011;  // b
            4'hC: seg = 7'b1000110;  // C
            4'hD: seg = 7'b0100001;  // d
            4'hE: seg = 7'b0000110;  // E
            4'hF: seg = 7'b0001110;  // F
            default: seg = 7'b1111111;  // blank
        endcase
    end

endmodule
