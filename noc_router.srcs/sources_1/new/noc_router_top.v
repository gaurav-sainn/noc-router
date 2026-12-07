`timescale 1ns / 1ps

module noc_router_top #(
    parameter DATA_WIDTH = 32,
    parameter FIFO_DEPTH = 8,
    parameter CURR_X     = 4'd1,
    parameter CURR_Y     = 4'd1
)(
    input  wire                  clk,
    input  wire                  rst,

    // Input Ports (Local, North, South, East, West)
    input  wire [DATA_WIDTH-1:0] local_in_data,
    input  wire                  local_in_valid,
    output wire                  local_in_ready,

    input  wire [DATA_WIDTH-1:0] north_in_data,
    input  wire                  north_in_valid,
    output wire                  north_in_ready,

    input  wire [DATA_WIDTH-1:0] south_in_data,
    input  wire                  south_in_valid,
    output wire                  south_in_ready,

    input  wire [DATA_WIDTH-1:0] east_in_data,
    input  wire                  east_in_valid,
    output wire                  east_in_ready,

    input  wire [DATA_WIDTH-1:0] west_in_data,
    input  wire                  west_in_valid,
    output wire                  west_in_ready,

    // Output Ports (Local, North, South, East, West)
    output wire [DATA_WIDTH-1:0] local_out_data,
    output wire                  local_out_valid,
    input  wire                  local_out_ready,

    output wire [DATA_WIDTH-1:0] north_out_data,
    output wire                  north_out_valid,
    input  wire                  north_out_ready,

    output wire [DATA_WIDTH-1:0] south_out_data,
    output wire                  south_out_valid,
    input  wire                  south_out_ready,

    output wire [DATA_WIDTH-1:0] east_out_data,
    output wire                  east_out_valid,
    input  wire                  east_out_ready,

    output wire [DATA_WIDTH-1:0] west_out_data,
    output wire                  west_out_valid,
    input  wire                  west_out_ready
);

    // Internal wires for 5 ports: 0=L, 1=N, 2=S, 3=E, 4=W
    wire [DATA_WIDTH-1:0] in_data  [0:4];
    wire                  in_valid [0:4];
    wire                  fifo_full  [0:4];
    wire                  fifo_empty [0:4];
    wire [DATA_WIDTH-1:0] fifo_dout  [0:4];
    wire                  fifo_rd_en [0:4];

    wire [4:0] req_from_in [0:4]; // req_from_in[in_port][out_port]
    wire [4:0] req_to_out  [0:4]; // req_to_out[out_port][in_port]
    wire [4:0] grant_out   [0:4]; // grant_out[out_port][in_port]
    wire [4:0] out_ready_arr;
    wire [4:0] is_tail_vec;

    // Map named ports to arrays
    assign in_data[0]  = local_in_data;  assign in_valid[0] = local_in_valid;  assign local_in_ready = !fifo_full[0];
    assign in_data[1]  = north_in_data;  assign in_valid[1] = north_in_valid;  assign north_in_ready = !fifo_full[1];
    assign in_data[2]  = south_in_data;  assign in_valid[2] = south_in_valid;  assign south_in_ready = !fifo_full[2];
    assign in_data[3]  = east_in_data;   assign in_valid[3] = east_in_valid;   assign east_in_ready  = !fifo_full[3];
    assign in_data[4]  = west_in_data;   assign in_valid[4] = west_in_valid;   assign west_in_ready  = !fifo_full[4];

    assign out_ready_arr = {west_out_ready, east_out_ready, south_out_ready, north_out_ready, local_out_ready};

    assign local_out_valid = |grant_out[0];
    assign north_out_valid = |grant_out[1];
    assign south_out_valid = |grant_out[2];
    assign east_out_valid  = |grant_out[3];
    assign west_out_valid  = |grant_out[4];

    assign is_tail_vec = {fifo_dout[4][30], fifo_dout[3][30], fifo_dout[2][30], fifo_dout[1][30], fifo_dout[0][30]};

    genvar i, j;
    generate
        // 1. Input FIFOs + XY Routers
        for (i = 0; i < 5; i = i + 1) begin : gen_in_ports
            fifo #(
                .DATA_WIDTH(DATA_WIDTH),
                .DEPTH     (FIFO_DEPTH)
            ) u_fifo (
                .clk      (clk),
                .rst      (rst),
                .wr_en    (in_valid[i]),
                .data_in  (in_data[i]),
                .rd_en    (fifo_rd_en[i]),
                .data_out (fifo_dout[i]),
                .full     (fifo_full[i]),
                .empty    (fifo_empty[i])
            );

            // Pop FIFO when any output port grants this input AND downstream is ready
            assign fifo_rd_en[i] =
                (grant_out[0][i] & out_ready_arr[0]) |
                (grant_out[1][i] & out_ready_arr[1]) |
                (grant_out[2][i] & out_ready_arr[2]) |
                (grant_out[3][i] & out_ready_arr[3]) |
                (grant_out[4][i] & out_ready_arr[4]);

            xy_router #(
                .CURR_X(CURR_X),
                .CURR_Y(CURR_Y)
            ) u_xy (
                .clk        (clk),
                .rst        (rst),
                .flit_valid (!fifo_empty[i]),
                .flit_in    (fifo_dout[i]),
                .flit_sent  (fifo_rd_en[i]),
                .req_vec    (req_from_in[i])
            );
        end

        // Transpose request matrix: req_to_out[out][in] = req_from_in[in][out]
        for (i = 0; i < 5; i = i + 1) begin : gen_out_arb
            for (j = 0; j < 5; j = j + 1) begin : gen_transpose
                assign req_to_out[i][j] = req_from_in[j][i];
            end

            // 2. Output Arbiters
            arbiter u_arbiter (
                .clk       (clk),
                .rst       (rst),
                .req       (req_to_out[i]),
                .out_ready (out_ready_arr[i]),
                .is_tail   (is_tail_vec),
                .grant     (grant_out[i])
            );
        end
    endgenerate

    // 3. 5x5 Crossbar Switch
    crossbar #(
        .DATA_WIDTH(DATA_WIDTH)
    ) u_crossbar (
        .in_local    (fifo_dout[0]),
        .in_north    (fifo_dout[1]),
        .in_south    (fifo_dout[2]),
        .in_east     (fifo_dout[3]),
        .in_west     (fifo_dout[4]),
        .grant_local (grant_out[0]),
        .grant_north (grant_out[1]),
        .grant_south (grant_out[2]),
        .grant_east  (grant_out[3]),
        .grant_west  (grant_out[4]),
        .out_local   (local_out_data),
        .out_north   (north_out_data),
        .out_south   (south_out_data),
        .out_east    (east_out_data),
        .out_west    (west_out_data)
    );

endmodule