module bcd (
    input [5:0] in,
    output [3:0] ones,
    output [3:0] tens
);

    reg [3:0] o;
    reg [3:0] t;
    assign ones = o;
    assign tens = t;

    always @(*) begin
        o = in % 10;
        t = in / 10;
    end 
endmodule