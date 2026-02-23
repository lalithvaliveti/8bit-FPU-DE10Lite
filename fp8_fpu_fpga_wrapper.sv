//=============================================================================
// Module: fp8_fpu_fpga_wrapper
// Description: FPGA wrapper for FP8 FPU testing
//              Provides interface to switches, buttons, and LEDs for
//              testing the FP8 FPU on an FPGA development board
// Author: Cognichip Co-Designer
//=============================================================================

module fp8_fpu_fpga_wrapper (
    input  logic        clk_board,        // Board clock (e.g., 100MHz)
    input  logic        btn_reset,        // Reset button (active high)
    input  logic        btn_execute,      // Execute button to start operation
    input  logic [2:0]  sw_opcode,        // Operation select switches
    input  logic [7:0]  sw_operand_a,     // Operand A input switches
    input  logic [7:0]  sw_operand_b,     // Operand B input switches
    input  logic [7:0]  sw_operand_c,     // Operand C input switches (for FMA)
    output logic [7:0]  led_result,       // Result display LEDs
    output logic        led_valid,        // Valid output LED
    output logic        led_overflow,     // Overflow flag LED
    output logic        led_underflow,    // Underflow flag LED
    output logic        led_div_by_zero,  // Division by zero LED
    output logic        led_invalid_op,   // Invalid operation LED
    output logic        led_busy          // Busy/processing LED
);

    //=========================================================================
    // Internal Signals
    //=========================================================================
    logic        clock;
    logic        reset;
    logic        reset_sync;
    logic        btn_execute_sync;
    logic        btn_execute_pulse;
    logic        btn_execute_prev;
    
    // FPU interface signals
    logic        fpu_valid_in;
    logic [2:0]  fpu_opcode;
    logic [7:0]  fpu_operand_a;
    logic [7:0]  fpu_operand_b;
    logic [7:0]  fpu_operand_c;
    logic [7:0]  fpu_result;
    logic        fpu_valid_out;
    logic        fpu_overflow;
    logic        fpu_underflow;
    logic        fpu_div_by_zero;
    logic        fpu_invalid_op;
    
    // State machine
    typedef enum logic [1:0] {
        IDLE    = 2'b00,
        EXECUTE = 2'b01,
        WAIT    = 2'b10
    } state_t;
    
    state_t state, state_next;
    
    // Result capture registers
    logic [7:0] result_reg;
    logic       overflow_reg;
    logic       underflow_reg;
    logic       div_by_zero_reg;
    logic       invalid_op_reg;
    logic       result_valid;

    //=========================================================================
    // Clock Assignment
    //=========================================================================
    assign clock = clk_board;

    //=========================================================================
    // Reset Synchronizer
    //=========================================================================
    always_ff @(posedge clock) begin
        reset_sync <= btn_reset;
        reset <= reset_sync;
    end

    //=========================================================================
    // Button Synchronizer and Edge Detector
    //=========================================================================
    logic btn_execute_sync1, btn_execute_sync2;
    
    always_ff @(posedge clock or posedge reset) begin
        if (reset) begin
            btn_execute_sync1 <= 1'b0;
            btn_execute_sync2 <= 1'b0;
            btn_execute_prev  <= 1'b0;
        end else begin
            btn_execute_sync1 <= btn_execute;
            btn_execute_sync2 <= btn_execute_sync1;
            btn_execute_prev  <= btn_execute_sync;
        end
    end
    
    assign btn_execute_sync = btn_execute_sync2;
    
    // Rising edge detector for execute button
    assign btn_execute_pulse = btn_execute_sync && !btn_execute_prev;

    //=========================================================================
    // Input Register Stage
    //=========================================================================
    always_ff @(posedge clock or posedge reset) begin
        if (reset) begin
            fpu_opcode    <= 3'b000;
            fpu_operand_a <= 8'b0;
            fpu_operand_b <= 8'b0;
            fpu_operand_c <= 8'b0;
        end else if (state == IDLE && btn_execute_pulse) begin
            fpu_opcode    <= sw_opcode;
            fpu_operand_a <= sw_operand_a;
            fpu_operand_b <= sw_operand_b;
            fpu_operand_c <= sw_operand_c;
        end
    end

    //=========================================================================
    // State Machine - Sequential Logic
    //=========================================================================
    always_ff @(posedge clock or posedge reset) begin
        if (reset) begin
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
        
        case (state)
            IDLE: begin
                if (btn_execute_pulse) begin
                    state_next = EXECUTE;
                end
            end
            
            EXECUTE: begin
                fpu_valid_in = 1'b1;
                state_next = WAIT;
            end
            
            WAIT: begin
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
    always_ff @(posedge clock or posedge reset) begin
        if (reset) begin
            result_reg       <= 8'b0;
            overflow_reg     <= 1'b0;
            underflow_reg    <= 1'b0;
            div_by_zero_reg  <= 1'b0;
            invalid_op_reg   <= 1'b0;
            result_valid     <= 1'b0;
        end else if (fpu_valid_out) begin
            result_reg       <= fpu_result;
            overflow_reg     <= fpu_overflow;
            underflow_reg    <= fpu_underflow;
            div_by_zero_reg  <= fpu_div_by_zero;
            invalid_op_reg   <= fpu_invalid_op;
            result_valid     <= 1'b1;
        end else if (btn_execute_pulse) begin
            result_valid     <= 1'b0;
        end
    end

    //=========================================================================
    // FPU Instance
    //=========================================================================
    fp8_fpu_e4m3 u_fpu (
        .clock       (clock),
        .reset       (reset),
        .valid_in    (fpu_valid_in),
        .opcode      (fpu_opcode),
        .operand_a   (fpu_operand_a),
        .operand_b   (fpu_operand_b),
        .operand_c   (fpu_operand_c),
        .result      (fpu_result),
        .valid_out   (fpu_valid_out),
        .overflow    (fpu_overflow),
        .underflow   (fpu_underflow),
        .div_by_zero (fpu_div_by_zero),
        .invalid_op  (fpu_invalid_op)
    );

    //=========================================================================
    // Output Assignments
    //=========================================================================
    assign led_result       = result_reg;
    assign led_valid        = result_valid;
    assign led_overflow     = overflow_reg;
    assign led_underflow    = underflow_reg;
    assign led_div_by_zero  = div_by_zero_reg;
    assign led_invalid_op   = invalid_op_reg;
    assign led_busy         = (state == EXECUTE) || (state == WAIT);

endmodule
