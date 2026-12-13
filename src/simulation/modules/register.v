module register (
    clk,
    rst_n,
    cl,
    ld,
    in,
    inc,
    dec,
    sr,
    ir,
    sl,
    il,
    out
);

    input clk, rst_n, cl, ld, inc, dec, sr, ir, sl, il;
    input [3:0]in;
    output [3:0]out;

    reg [3:0]out_reg;
    reg [3:0]out_next;
    assign out = out_reg;

    always @(posedge clk, negedge rst_n) begin
        if(!rst_n)
            out_reg <= 4'h0;
        else
            out_reg <= out_next;
    end

    always @(*) begin
        casex ({cl, ld, inc, dec, sr, sl})
            6'b1xxxxx: out_next = 4'h0;
            6'b01xxxx: out_next = in;
            6'b001xxx: out_next = out_reg + 4'h1;
            6'b0001xx: out_next = out_reg - 4'h1;
            6'b00001x: out_next = {ir, out_reg[3:1]};
            6'b000001: out_next = {out_reg[2:0], il};
            default: out_next = out_reg;
        endcase
    end


    
endmodule