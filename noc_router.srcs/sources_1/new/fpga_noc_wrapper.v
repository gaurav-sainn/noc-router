`timescale 1ns / 1ps

module fpga_noc_wrapper (
    input  wire       sys_clk_200mhz_in_clk_p,
    input  wire       sys_clk_200mhz_in_clk_n,
    input  wire       sys_rstn_in,
    output reg  [3:0] sma_led
);

    // 1. Differential 200 MHz Clock Buffer -> Global Clock Network
    wire clk_ibuf;
    wire clk;

    IBUFDS #(
        .DIFF_TERM("FALSE"),
        .IOSTANDARD("LVDS_25")
    ) u_clk_ibufds (
        .I  (sys_clk_200mhz_in_clk_p),
        .IB (sys_clk_200mhz_in_clk_n),
        .O  (clk_ibuf)
    );

    BUFG u_clk_bufg (
        .I (clk_ibuf),
        .O (clk)
    );

    // 2. Active-low reset to active-high reset (2-FF synchronizer)
    reg rst_sync1, rst_sync2;
    always @(posedge clk or negedge sys_rstn_in) begin
        if (!sys_rstn_in) begin
            rst_sync1 <= 1'b1;
            rst_sync2 <= 1'b1;
        end else begin
            rst_sync1 <= 1'b0;
            rst_sync2 <= rst_sync1;
        end
    end
    wire rst = rst_sync2;

    // 3. Internal Packet Generator (cycles N -> S -> E -> W every 0.5s at 200 MHz)
    reg [26:0] timer_cnt;
    reg [1:0]  dir_sel;
    reg [31:0] local_in_data;
    reg        local_in_valid;

    wire [31:0] local_out_data, north_out_data, south_out_data, east_out_data, west_out_data;
    wire        local_out_valid, north_out_valid, south_out_valid, east_out_valid, west_out_valid;

    always @(posedge clk) begin
        if (rst) begin
            timer_cnt      <= 27'd0;
            dir_sel        <= 2'd0;
            local_in_valid <= 1'b0;
            local_in_data  <= 32'd0;
        end else begin
            timer_cnt      <= timer_cnt + 1'b1;
            local_in_valid <= 1'b0;

            if (timer_cnt == 27'd100_000_000) begin
                timer_cnt      <= 27'd0;
                dir_sel        <= dir_sel + 1'b1;
                local_in_valid <= 1'b1;

                case (dir_sel)
                    2'd0: local_in_data <= {2'b11, 4'd1, 4'd2, 4'd1, 4'd1, 14'h0001}; // -> North (1,2)
                    2'd1: local_in_data <= {2'b11, 4'd1, 4'd0, 4'd1, 4'd1, 14'h0002}; // -> South (1,0)
                    2'd2: local_in_data <= {2'b11, 4'd2, 4'd1, 4'd1, 4'd1, 14'h0003}; // -> East  (2,1)
                    2'd3: local_in_data <= {2'b11, 4'd0, 4'd1, 4'd1, 4'd1, 14'h0004}; // -> West  (0,1)
                endcase
            end
        end
    end

    // 4. Instantiate 5-Port NoC Router at coordinate (1, 1)
    noc_router_top #(
        .DATA_WIDTH(32),
        .FIFO_DEPTH(8),
        .CURR_X(4'd1),
        .CURR_Y(4'd1)
    ) u_router (
        .clk(clk),
        .rst(rst),

        .local_in_data(local_in_data), .local_in_valid(local_in_valid), .local_in_ready(),
        .north_in_data(32'd0),         .north_in_valid(1'b0),           .north_in_ready(),
        .south_in_data(32'd0),         .south_in_valid(1'b0),           .south_in_ready(),
        .east_in_data (32'd0),         .east_in_valid (1'b0),           .east_in_ready(),
        .west_in_data (32'd0),         .west_in_valid (1'b0),           .west_in_ready(),

        .local_out_data(local_out_data), .local_out_valid(local_out_valid), .local_out_ready(1'b1),
        .north_out_data(north_out_data), .north_out_valid(north_out_valid), .north_out_ready(1'b1),
        .south_out_data(south_out_data), .south_out_valid(south_out_valid), .south_out_ready(1'b1),
        .east_out_data (east_out_data),  .east_out_valid (east_out_valid),  .east_out_ready (1'b1),
        .west_out_data (west_out_data),  .west_out_valid (west_out_valid),  .west_out_ready (1'b1)
    );

    // 5. Display active routed port on sma_led[3:0]
    always @(posedge clk) begin
        if (rst) begin
            sma_led <= 4'b0000;
        end else begin
            if (north_out_valid)      sma_led <= 4'b0001; // sma_led[0]
            else if (south_out_valid) sma_led <= 4'b0010; // sma_led[1]
            else if (east_out_valid)  sma_led <= 4'b0100; // sma_led[2]
            else if (west_out_valid)  sma_led <= 4'b1000; // sma_led[3]
        end
    end

endmodule