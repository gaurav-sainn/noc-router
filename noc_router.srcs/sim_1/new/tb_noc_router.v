`timescale 1ns / 1ps

module tb_noc_router;

    reg         clk;
    reg         rst;

    reg  [31:0] local_in_data, north_in_data, south_in_data, east_in_data, west_in_data;
    reg         local_in_valid, north_in_valid, south_in_valid, east_in_valid, west_in_valid;
    wire        local_in_ready, north_in_ready, south_in_ready, east_in_ready, west_in_ready;

    wire [31:0] local_out_data, north_out_data, south_out_data, east_out_data, west_out_data;
    wire        local_out_valid, north_out_valid, south_out_valid, east_out_valid, west_out_valid;
    reg         local_out_ready, north_out_ready, south_out_ready, east_out_ready, west_out_ready;

    // Router placed at coordinate (1, 1)
    noc_router_top #(
        .DATA_WIDTH(32),
        .FIFO_DEPTH(8),
        .CURR_X(4'd1),
        .CURR_Y(4'd1)
    ) dut (
        .clk(clk), .rst(rst),
        .local_in_data(local_in_data), .local_in_valid(local_in_valid), .local_in_ready(local_in_ready),
        .north_in_data(north_in_data), .north_in_valid(north_in_valid), .north_in_ready(north_in_ready),
        .south_in_data(south_in_data), .south_in_valid(south_in_valid), .south_in_ready(south_in_ready),
        .east_in_data(east_in_data),   .east_in_valid(east_in_valid),   .east_in_ready(east_in_ready),
        .west_in_data(west_in_data),   .west_in_valid(west_in_valid),   .west_in_ready(west_in_ready),
        .local_out_data(local_out_data), .local_out_valid(local_out_valid), .local_out_ready(local_out_ready),
        .north_out_data(north_out_data), .north_out_valid(north_out_valid), .north_out_ready(north_out_ready),
        .south_out_data(south_out_data), .south_out_valid(south_out_valid), .south_out_ready(south_out_ready),
        .east_out_data(east_out_data),   .east_out_valid(east_out_valid),   .east_out_ready(east_out_ready),
        .west_out_data(west_out_data),   .west_out_valid(west_out_valid),   .west_out_ready(west_out_ready)
    );

    // 100 MHz Clock (10 ns period)
    always #5 clk = ~clk;

    // Helper function to build a 32-bit flit
    function [31:0] make_flit;
        input        head;
        input        tail;
        input [3:0]  dx;
        input [3:0]  dy;
        input [3:0]  sx;
        input [3:0]  sy;
        input [13:0] payload;
        begin
            make_flit = {head, tail, dx, dy, sx, sy, payload};
        end
    endfunction

    initial begin
        clk = 0;
        rst = 1;
        local_in_valid = 0; north_in_valid = 0; south_in_valid = 0; east_in_valid = 0; west_in_valid = 0;
        local_in_data  = 0; north_in_data  = 0; south_in_data  = 0; east_in_data  = 0; west_in_data  = 0;
        local_out_ready = 1; north_out_ready = 1; south_out_ready = 1; east_out_ready = 1; west_out_ready = 1;

        #20 rst = 0;

        // Test 1: Local -> East (Dest=(2,1) from (1,1))
        @(posedge clk);
        local_in_valid <= 1;
        local_in_data  <= make_flit(1, 0, 4'd2, 4'd1, 4'd1, 4'd1, 14'h0001); // Header
        @(posedge clk);
        local_in_data  <= make_flit(0, 0, 4'd0, 4'd0, 4'd0, 4'd0, 14'h0002); // Body
        @(posedge clk);
        local_in_data  <= make_flit(0, 1, 4'd0, 4'd0, 4'd0, 4'd0, 14'h0003); // Tail
        @(posedge clk);
        local_in_valid <= 0;

        // Test 2: Contention! North & West both send to South (Dest=(1,0))
        @(posedge clk);
        north_in_valid <= 1;
        north_in_data  <= make_flit(1, 0, 4'd1, 4'd0, 4'd1, 4'd2, 14'h00A1);
        west_in_valid  <= 1;
        west_in_data   <= make_flit(1, 0, 4'd1, 4'd0, 4'd0, 4'd1, 14'h00B1);

        @(posedge clk);
        north_in_data  <= make_flit(0, 1, 4'd0, 4'd0, 4'd0, 4'd0, 14'h00A2);
        west_in_data   <= make_flit(0, 1, 4'd0, 4'd0, 4'd0, 4'd0, 14'h00B2);

        @(posedge clk);
        north_in_valid <= 0;
        west_in_valid  <= 0;

        #100;
        $finish;
    end

endmodule