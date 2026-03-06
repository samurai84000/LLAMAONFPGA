// params.svh
`ifndef PARAMS_SVH
`define PARAMS_SVH

// --- USER CONFIGURATION ---
`define TABLE_COUNT 30      // Parallelism (d-dimension)
`define GS          30      // Group Size (Inner-loop unroll)
`define INT_WIDTH   8       // Bit depth of weights/activations

// --- AUTOMATIC SCALING LOGIC ---
// These calculate the exact hardware requirements
parameter PROD_WIDTH   = `INT_WIDTH * 2;             // 16 bits
parameter TREE_STAGES  = $clog2(`GS);               // 5 stages for GS=30
parameter IVAL_WIDTH   = PROD_WIDTH + TREE_STAGES;  // 21 bits for GS=30

`endif