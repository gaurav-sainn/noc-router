`timescale 1ns / 1ps

module xy_router #(
    parameter CURR_X = 4'd1,
    parameter CURR_Y = 4'd1
)(
    input  wire        clk,
    input  wire        rst,
    input  wire        flit_valid,   // !fifo_empty
    input  wire [31:0] flit_in,      // Front flit from FIFO
    input  wire        flit_sent,    // 1 when flit is granted & accepted
    output reg  [4:0]  req_vec       // One-hot: [4]=W, [3]=E, [2]=S, [1]=N, [0]=L
);

    localparam [4:0] PORT_LOCAL = 5'b00001;
    localparam [4:0] PORT_NORTH = 5'b00010;
    localparam [4:0] PORT_SOUTH = 5'b00100;
    localparam [4:0] PORT_EAST  = 5'b01000;
    localparam [4:0] PORT_WEST  = 5'b10000;

    wire       is_head = flit_in[31];
    wire       is_tail = flit_in[30];
    wire [3:0] dest_x  = flit_in[29:26];
    wire [3:0] dest_y  = flit_in[25:22];

    reg        route_locked;
    reg  [4:0] locked_dir;
    reg  [4:0] xy_dir;

    // Combinational XY routing calculation
    always @(*) begin
        if (dest_x > CURR_X)
            xy_dir = PORT_EAST;
        else if (dest_x < CURR_X)
            xy_dir = PORT_WEST;
        else if (dest_y > CURR_Y)
            xy_dir = PORT_NORTH;
        else if (dest_y < CURR_Y)
            xy_dir = PORT_SOUTH;
        else
            xy_dir = PORT_LOCAL;
    end

    // Output request vector
    always @(*) begin
        if (!flit_valid)
            req_vec = 5'b00000;
        else if (route_locked)
            req_vec = locked_dir;
        else if (is_head)
            req_vec = xy_dir;
        else
            req_vec = 5'b00000;
    end

    // Lock route from header flit until tail flit is transmitted
    always @(posedge clk) begin
        if (rst) begin
            route_locked <= 1'b0;
            locked_dir   <= 5'b00000;
        end else if (flit_sent) begin
            if (!route_locked && is_head && !is_tail) begin
                route_locked <= 1'b1;
                locked_dir   <= xy_dir;
            end else if (route_locked && is_tail) begin
                route_locked <= 1'b0;
                locked_dir   <= 5'b00000;
            end
        end
    end

endmodule