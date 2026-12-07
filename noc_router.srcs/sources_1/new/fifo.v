`timescale 1ns / 1ps

module fifo #(
    parameter DATA_WIDTH = 32,
    parameter DEPTH      = 8
)(
    input  wire                  clk,
    input  wire                  rst,
    input  wire                  wr_en,
    input  wire [DATA_WIDTH-1:0] data_in,
    input  wire                  rd_en,
    output wire [DATA_WIDTH-1:0] data_out,
    output wire                  full,
    output wire                  empty
);

    localparam ADDR_WIDTH = $clog2(DEPTH);

    reg [DATA_WIDTH-1:0] mem [0:DEPTH-1];
    reg [ADDR_WIDTH-1:0] wr_ptr;
    reg [ADDR_WIDTH-1:0] rd_ptr;
    reg [ADDR_WIDTH:0]   count;

    assign full     = (count == DEPTH);
    assign empty    = (count == 0);
    assign data_out = mem[rd_ptr];

    always @(posedge clk) begin
        if (rst) begin
            wr_ptr <= 0;
            rd_ptr <= 0;
            count  <= 0;
        end else begin
            // Write operation
            if (wr_en && !full) begin
                mem[wr_ptr] <= data_in;
                wr_ptr      <= wr_ptr + 1'b1;
            end

            // Read operation
            if (rd_en && !empty) begin
                rd_ptr <= rd_ptr + 1'b1;
            end

            // Update occupancy counter
            case ({(wr_en && !full), (rd_en && !empty)})
                2'b10:   count <= count + 1'b1; // Write only
                2'b01:   count <= count - 1'b1; // Read only
                default: count <= count;        // Neither or both
            endcase
        end
    end

endmodule