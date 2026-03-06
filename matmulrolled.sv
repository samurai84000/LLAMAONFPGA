`include "params.svh"

module matmul_head_sequential #(
    parameter GS         = `GS,
    parameter INT_WIDTH  = `INT_WIDTH,
    parameter IVAL_WIDTH = IVAL_WIDTH
)(
    input  logic clock,
    input  logic reset,
    input  logic start,
    
    // Single element inputs (Streaming)
    input  logic signed [INT_WIDTH-1:0] w_q,
    input  logic signed [INT_WIDTH-1:0] x_q,
    
    // Scales (Only updated once per GS cycles)
    input  logic [31:0] w_s, x_s,
    
    output logic [31:0] result_float,
    output logic        done
);

    // --- 1. The Integer MAC (Multiply-Accumulate) ---
    logic signed [IVAL_WIDTH-1:0] accumulator;
    logic [$clog2(GS):0]          count;
    logic                         accum_done;

    always_ff @(posedge clock) begin
        if (reset || (start && count == GS)) begin
            accumulator <= '0;
            count       <= '0;
            accum_done  <= 1'b0;
        end else if (start && count < GS) begin
            // The core "Sequential" step
            accumulator <= accumulator + (w_q * x_q);
            count       <= count + 1;
            
            if (count == GS-1) accum_done <= 1'b1;
        end else begin
            accum_done <= 1'b0;
        end
    end

    // --- 2. The Scaling Stage ---
    // This only fires once every GS cycles
    always_ff @(posedge clock) begin
        if (accum_done) begin
            // Result = (Scale_W * Scale_X) * Sum
            result_float <= (w_s * x_s) * 32'(accumulator);
        end
    end

    assign done = accum_done;

endmodule