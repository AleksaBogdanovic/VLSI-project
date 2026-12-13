module top;
    reg [2:0]oc;
    reg [3:0]a;
    reg [3:0]b;
    wire [3:0]f;

    alu alu_unit(oc, a, b, f);

    reg clk, rst_n, cl, ld, inc, dec, sr, ir, sl, il;
    reg [3:0] in;
    wire [3:0] out;

    register reg_unit(.clk(clk), .rst_n(rst_n), .cl(cl), .ld(ld), .in(in), .inc(inc),
                         .dec(dec), .sr(sr), .ir(ir), .sl(sl), .il(il), .out(out));

    integer i;

    initial clk = 1'b0;
    always #5 clk = ~clk;

   
    initial
        $monitor("%t oc=%3b a=%4b b=%4b f=%b", $time, oc, a, b, f);


    always @(out)
        $display("%t cl=%b ld=%b in=%4b inc=%b dec=%b sr=%b ir=%b sl=%b il=%b out=%4b",
                 $time, cl, ld, in, inc, dec, sr, ir, sl, il, out);

    initial begin
        rst_n = 1'b0; clk = 1'b0; cl = 1'b0; ld = 1'b0; inc = 1'b0; 
        dec = 1'b0; in = 4'h0; sr = 1'b0; sl = 1'b0; ir = 1'b0; il = 1'b0;
        #2 rst_n = 1'b1;

        for(i = 0; i < 2**11; i = i + 1) begin
            {oc, a, b} = i;
            #5;
        end

        $stop;
      

        repeat(1000) begin
            #5; 
            cl = $urandom_range(1);
            ld = $urandom_range(1);
            inc = $urandom_range(1);
            dec = $urandom_range(1);
            sr = $urandom_range(1);
            ir = $urandom_range(1);
            sl = $urandom_range(1);
            il = $urandom_range(1);
            in = $urandom_range(15);

        end

        #10 $finish;
    end


endmodule