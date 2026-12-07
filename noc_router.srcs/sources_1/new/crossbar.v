`timescale 1ns / 1ps

module crossbar #(
    parameter DATA_WIDTH = 32
)(
    input  wire [DATA_WIDTH-1:0] in_local,
    input  wire [DATA_WIDTH-1:0] in_north,
    input  wire [DATA_WIDTH-1:0] in_south,
    input  wire [DATA_WIDTH-1:0] in_east,
    input  wire [DATA_WIDTH-1:0] in_west,

    input  wire [4:0] grant_local,
    input  wire [4:0] grant_north,
    input  wire [4:0] grant_south,
    input  wire [4:0] grant_east,
    input  wire [4:0] grant_west,

    output wire [DATA_WIDTH-1:0] out_local,
    output wire [DATA_WIDTH-1:0] out_north,
    output wire [DATA_WIDTH-1:0] out_south,
    output wire [DATA_WIDTH-1:0] out_east,
    output wire [DATA_WIDTH-1:0] out_west
);

    function [DATA_WIDTH-1:0] mux5;
        input [4:0] sel;
        input [DATA_WIDTH-1:0] d0, d1, d2, d3, d4;
        begin
            case (sel)
                5'b00001: mux5 = d0;
                5'b00010: mux5 = d1;
                5'b00100: mux5 = d2;
                5'b01000: mux5 = d3;
                5'b10000: mux5 = d4;
                default:  mux5 = {DATA_WIDTH{1'b0}};
            endcase
        end
    endfunction

    assign out_local = mux5(grant_local, in_local, in_north, in_south, in_east, in_west);
    assign out_north = mux5(grant_north, in_local, in_north, in_south, in_east, in_west);
    assign out_south = mux5(grant_south, in_local, in_north, in_south, in_east, in_west);
    assign out_east  = mux5(grant_east,  in_local, in_north, in_south, in_east, in_west);
    assign out_west  = mux5(grant_west,  in_local, in_north, in_south, in_east, in_west);

endmodule