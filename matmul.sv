`include "params.svh"

module matmul_head_asic #(
    parameter GS         = `GS,
    parameter INT_WIDTH  = `INT_WIDTH,
    parameter IVAL_WIDTH = IVAL_WIDTH
)(
    input  logic clock,
    input  logic signed [GS-1:0][INT_WIDTH-1:0] w_vec,
    input  logic signed [GS-1:0][INT_WIDTH-1:0] x_vec,
    input  logic [31:0] w_s, x_s,
    output logic [31:0] result_float
);

    // Stage 0: 16-bit Multipliers
    logic signed [PROD_WIDTH-1:0] products [GS-1:0];
    always_ff @(posedge clock) begin
        for (int i = 0; i < GS; i++) products[i] <= w_vec[i] * x_vec[i];
    end

    // Recursive Adder Tree with Incremental Bit-Growth
    // This structure prevents the logic from being wider than mathematically necessary
    generate
        for (genvar s = 0; s < TREE_STAGES; s++) begin : stage
            localparam S_WIDTH = PROD_WIDTH + s + 1; // Grow by 1 bit per level
            localparam S_SIZE  = 1 << (TREE_STAGES - s - 1);
            logic signed [S_WIDTH-1:0] regs [S_SIZE-1:0];

            for (genvar i = 0; i < S_SIZE; i++) begin : node
                always_ff @(posedge clock) begin
                    if (s == 0) begin
                        // Initial sums from products
                        // Handle odd GS by padding with 0 if necessary
                        logic signed [PROD_WIDTH-1:0] a = products[2*i];
                        logic signed [PROD_WIDTH-1:0] b = ((2*i+1) < GS) ? products[2*i+1] : 16'd0;
                        regs[i] <= a + b;
                    end else begin
                        // Sums from previous stage
                        regs[i] <= stage[s-1].regs[2*i] + stage[s-1].regs[2*i+1];
                    end
                end
            end
        end
    endgenerate

    // Final result is the output of the last stage
    logic signed [IVAL_WIDTH-1:0] ival_final;
    assign ival_final = stage[TREE_STAGES-1].regs[0];

    // Dequantization Pipeline
    // Delayed to match (TREE_STAGES + 1) cycles of the adder tree
    logic [31:0] scale_pipe [TREE_STAGES:0];
    always_ff @(posedge clock) begin
        scale_pipe[0] <= w_s * x_s;
        for (int p = 1; p <= TREE_STAGES; p++) scale_pipe[p] <= scale_pipe[p-1];
        
        result_float <= scale_pipe[TREE_STAGES] * 32'(ival_final);
    end

endmodule