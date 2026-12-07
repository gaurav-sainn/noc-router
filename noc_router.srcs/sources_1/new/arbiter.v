`timescale 1ns / 1ps

module arbiter (
    input  wire       clk,
    input  wire       rst,
    input  wire [4:0] req,        // Requests from 5 inputs [W, E, S, N, L]
    input  wire       out_ready,  // Downstream ready signal
    input  wire [4:0] is_tail,    // Tail bit of each input's front flit
    output reg  [4:0] grant       // One-hot grant to crossbar & input FIFOs
);

    reg [2:0] rr_ptr;       // Round-robin priority pointer (0..4)
    reg       locked;
    reg [4:0] locked_grant;

    reg [4:0] rot_req;
    reg [4:0] rot_grant;
    reg [4:0] next_grant;

    // 1. Rotate requests so rr_ptr aligns to bit 0 (replaces slow % 5)
    always @(*) begin
        case (rr_ptr)
            3'd0:    rot_req = req;
            3'd1:    rot_req = {req[0],   req[4:1]};
            3'd2:    rot_req = {req[1:0], req[4:2]};
            3'd3:    rot_req = {req[2:0], req[4:3]};
            3'd4:    rot_req = {req[3:0], req[4]};
            default: rot_req = req;
        endcase
    end

    // 2. Priority encode (lowest bit wins)
    always @(*) begin
        if      (rot_req[0]) rot_grant = 5'b00001;
        else if (rot_req[1]) rot_grant = 5'b00010;
        else if (rot_req[2]) rot_grant = 5'b00100;
        else if (rot_req[3]) rot_grant = 5'b01000;
        else if (rot_req[4]) rot_grant = 5'b10000;
        else                 rot_grant = 5'b00000;
    end

    // 3. Rotate grant back to original port positions
    always @(*) begin
        case (rr_ptr)
            3'd0:    next_grant = rot_grant;
            3'd1:    next_grant = {rot_grant[3:0], rot_grant[4]};
            3'd2:    next_grant = {rot_grant[2:0], rot_grant[4:3]};
            3'd3:    next_grant = {rot_grant[1:0], rot_grant[4:2]};
            3'd4:    next_grant = {rot_grant[0],   rot_grant[4:1]};
            default: next_grant = rot_grant;
        endcase
    end

    // 4. Active grant selection (hold grant during multi-flit packet)
    always @(*) begin
        if (locked)
            grant = locked_grant;
        else
            grant = next_grant;
    end

    wire grant_valid  = |grant;
    wire granted_tail = |(grant & is_tail);
    wire flit_sent    = grant_valid && out_ready;

    // 5. Update lock state and round-robin pointer
    always @(posedge clk) begin
        if (rst) begin
            rr_ptr       <= 3'd0;
            locked       <= 1'b0;
            locked_grant <= 5'b00000;
        end else if (flit_sent) begin
            if (!locked && !granted_tail) begin
                locked       <= 1'b1;
                locked_grant <= grant;
            end else if (granted_tail) begin
                locked       <= 1'b0;
                locked_grant <= 5'b00000;
                case (grant)
                    5'b00001: rr_ptr <= 3'd1;
                    5'b00010: rr_ptr <= 3'd2;
                    5'b00100: rr_ptr <= 3'd3;
                    5'b01000: rr_ptr <= 3'd4;
                    5'b10000: rr_ptr <= 3'd0;
                    default:  rr_ptr <= 3'd0;
                endcase
            end
        end
    end

endmodule