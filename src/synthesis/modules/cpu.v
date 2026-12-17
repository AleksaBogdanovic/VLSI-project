module cpu #(
    parameter ADDR_WIDTH = 6,
    parameter DATA_WIDTH = 16
) (
    input clk,
    input rst_n,
    input [DATA_WIDTH - 1:0] mem,
    input [DATA_WIDTH - 1:0] in,
    output reg we,
    output [ADDR_WIDTH - 1:0] addr,
    output [DATA_WIDTH - 1:0] data,
    output [DATA_WIDTH - 1:0] out,
    output [ADDR_WIDTH - 1:0] pc,
    output [ADDR_WIDTH - 1:0] sp
);

//--------------FINITE STATES-------------------------
localparam INIT = 6'd0,
           FETCH0 = 6'd1, 
           FETCH1 = 6'd2, 
           FETCH2 = 6'd3,
           FETCH3 = 6'd4, 
           FETCH4 = 6'd5, 
           FETCH5 = 6'd6, 
           DECODE = 6'd7,
           OP0 = 6'd8, 
           OP1 = 6'd9, 
           OP2 = 6'd10, 
           OP3 = 6'd11, 
           OP4 = 6'd12,
           OP_DONE = 6'd13, 
           IN0 = 6'd14, 
           EXEC = 6'd15,
           WB0 = 6'd16, 
           WB1 = 6'd17, 
           WB2 = 6'd18, 
           WB3 = 6'd19,
           STOP_X = 6'd20, 
           STOP_Y = 6'd21, 
           STOP_Z = 6'd22, 
           HALT = 6'd63;





//-------------------REGISTERS-----------------------------

// PC
reg pc_ld, pc_inc;
reg  [ADDR_WIDTH - 1:0] pc_in;
wire [ADDR_WIDTH - 1:0] pc_out;
register #(.DATA_WIDTH(ADDR_WIDTH)) pc_r (.clk(clk), .rst_n(rst_n), .cl(1'b0),
                                            .ld(pc_ld), .in(pc_in), .inc(pc_inc), .dec(1'b0),
                                            .sr(1'b0), .ir(1'b0), .sl(1'b0), .il(1'b0), .out(pc_out));

// SP
reg sp_cl, sp_ld, sp_inc, sp_dec;
reg  [ADDR_WIDTH - 1:0] sp_in;
wire [ADDR_WIDTH - 1:0] sp_out;
register #(.DATA_WIDTH(ADDR_WIDTH)) sp_r (.clk(clk), .rst_n(rst_n), .cl(sp_cl),
                                            .ld(sp_ld), .in(sp_in), .inc(sp_inc), .dec(sp_dec),
                                            .sr(1'b0), .ir(1'b0), .sl(1'b0), .il(1'b0), .out(sp_out));

// IR
reg ir_ld;
reg  [31:0] ir_in;
wire [31:0] ir_out;
register #(.DATA_WIDTH(32)) ir_r (.clk(clk), .rst_n(rst_n), .cl(1'b0),
                                            .ld(ir_ld), .in(ir_in), .inc(1'b0), .dec(1'b0),
                                            .sr(1'b0), .ir(1'b0), .sl(1'b0), .il(1'b0), .out(ir_out));

//MAR
reg mar_ld;
reg  [ADDR_WIDTH - 1:0] mar_in;
wire [ADDR_WIDTH - 1:0] mar_out;
register #(.DATA_WIDTH(ADDR_WIDTH)) mar_r (.clk(clk), .rst_n(rst_n), .cl(1'b0),
                                            .ld(mar_ld), .in(mar_in), .inc(1'b0), .dec(1'b0),
                                            .sr(1'b0), .ir(1'b0), .sl(1'b0), .il(1'b0), .out(mar_out));

//MDR
reg mdr_ld;
reg  [DATA_WIDTH - 1:0] mdr_in;
wire [DATA_WIDTH - 1:0] mdr_out;
register #(.DATA_WIDTH(DATA_WIDTH)) mdr_r (.clk(clk), .rst_n(rst_n), .cl(1'b0),
                                            .ld(mdr_ld), .in(mdr_in), .inc(1'b0), .dec(1'b0),
                                            .sr(1'b0), .ir(1'b0), .sl(1'b0), .il(1'b0), .out(mdr_out));

//A
reg a_ld, a_inc, a_dec;
reg  [DATA_WIDTH - 1:0] a_in;
wire [DATA_WIDTH - 1:0] a_out;
register #(.DATA_WIDTH(DATA_WIDTH)) a_r (.clk(clk), .rst_n(rst_n), .cl(1'b0),
                                            .ld(a_ld), .in(a_in), .inc(a_inc), .dec(a_dec),
                                            .sr(1'b0), .ir(1'b0), .sl(1'b0), .il(1'b0), .out(a_out));

//-----------------------IR-------------------------------------------------------
wire [3:0] op     = ir_out[31:28];
wire       x_ind  = ir_out[27];
wire [2:0] x_addr = ir_out[26:24];
wire       y_ind  = ir_out[23];
wire [2:0] y_addr = ir_out[22:20];
wire       z_ind  = ir_out[19];
wire [2:0] z_addr = ir_out[18:16];
//-----------------------------------------------------------------------------
reg [5:0] state_reg, state_next;

// connecting to the output ports
assign pc   = pc_out;
assign sp   = sp_out;
assign addr = mar_out;
assign data = mdr_out;



//used exclusively in FETCH2 state
wire two_words;
assign two_words = (mem[15:12] == 4'b0000) && (mem[3:0] == 4'b1000);


wire [3:0]  alu_sel = op - 4'd1;    // ADD 0001 -> 000, SUB -> 001, MUL -> 010
wire [15:0] alu_f;

alu #(.DATA_WIDTH(16)) alu_inst (
    .oc(alu_sel[2:0]),
    .a(a_out),          // Y
    .b(mdr_out),        // Z
    .f(alu_f)
);

reg [1:0] opnd_reg, opnd_next;   // 0 = Y, 1 = Z, 2 = X
reg [DATA_WIDTH-1:0] out_reg, out_next;
assign out = out_reg;

wire       cur_ind  = (opnd_reg == 2'd2) ? x_ind  : (opnd_reg == 2'd1) ? z_ind  : y_ind;
wire [2:0] cur_addr = (opnd_reg == 2'd2) ? x_addr : (opnd_reg == 2'd1) ? z_addr : y_addr;



//------------------------FINITE STATE MACHINE-----------------------------------------------------------------------------------------


always @(posedge clk, negedge rst_n) begin
    if (!rst_n) begin
        state_reg <= INIT;
        opnd_reg <= 2'd0;
        out_reg <= {DATA_WIDTH{1'b0}};
    end else begin
        state_reg <= state_next;
        opnd_reg <= opnd_next;
        out_reg <= out_next;
    end
end

always @(*) begin
    //DEFAULT VALUES
    state_next = state_reg;
    we = 1'b0;
    sp_cl = 1'b0;  a_inc = 1'b0;  a_dec = 1'b0;
    opnd_next = opnd_reg;
    out_next  = out_reg;
    pc_ld  = 1'b0;  pc_inc = 1'b0;  pc_in  = {ADDR_WIDTH{1'b0}};
    sp_ld  = 1'b0;  sp_inc = 1'b0;  sp_dec = 1'b0;  sp_in = {ADDR_WIDTH{1'b0}};
    ir_ld  = 1'b0;  ir_in  = 32'd0;
    mar_ld = 1'b0;  mar_in = {ADDR_WIDTH{1'b0}};
    mdr_ld = 1'b0;  mdr_in = {DATA_WIDTH{1'b0}};
    a_ld   = 1'b0;  a_in   = {DATA_WIDTH{1'b0}};
    // mozda fali jos nesto

    case (state_reg)
        INIT: begin
            pc_ld = 1'b1;  pc_in = 6'd8;
            sp_ld = 1'b1;  sp_in = 6'd63;
            state_next = FETCH0;
        end
         FETCH0: begin
            mar_ld = 1'b1;          // MAR <= PC
            mar_in = pc_out;
            pc_inc = 1'b1;          // PC <= PC + 1
            state_next = FETCH1;
        end
        FETCH1: state_next = FETCH2;    // WAIT
        FETCH2: begin
            ir_ld = 1'b1;
            ir_in = {mem, 16'h0000};    // load to IR[31:16]
            state_next = two_words ? FETCH3 : DECODE;
        end
        // IR2
        FETCH3: begin
            mar_ld = 1'b1;
            mar_in = pc_out;
            pc_inc = 1'b1;
            state_next = FETCH4;
        end
        FETCH4: state_next = FETCH5;
        FETCH5: begin
            ir_ld = 1'b1;
            ir_in = {ir_out[31:16], mem};   //second word IR15..0
            state_next = DECODE;
        end
       DECODE: begin
           case (op)
                4'b0000: begin
                    if ({z_ind, z_addr} == 4'b1000) begin //nece se desiti
                        mdr_ld = 1'b1;
                        mdr_in = ir_out[15:0];
                        state_next = WB0;
                    end else begin
                        opnd_next = 2'd0;
                        state_next = OP0;
                    end
                end
                4'b0001, 4'b0010, 4'b0011: begin
                    opnd_next = 2'd0;
                    state_next = OP0;
                end
                4'b0111: state_next = IN0;
                4'b1000: begin              //OUT
                    opnd_next = 2'd2;
                    state_next = OP0;
                end
                4'b1111: state_next = STOP_X;
                default: state_next = FETCH0;
            endcase
        end
        OP0: begin
            mar_ld = 1'b1;
            mar_in = {3'b000, cur_addr};
            state_next = OP1;
        end
        OP1: state_next = OP2;
        OP2: begin
            if (cur_ind) begin
                mar_ld = 1'b1;
                mar_in = mem[5:0];
                state_next = OP3;
            end else begin
                state_next = OP_DONE;
            end
        end
        OP3: state_next = OP4;
        OP4: state_next = OP_DONE;

       OP_DONE: begin
            if (op == 4'b1111) begin              // STOP
                out_next = mem;
                state_next = (opnd_reg == 2'd2) ? STOP_Y :
                            (opnd_reg == 2'd0) ? STOP_Z : HALT;
            end else if (opnd_reg == 2'd2) begin  // OUT
                out_next = mem;
                state_next = FETCH0;
            end else if (opnd_reg == 2'd0) begin  // Y
                a_ld = 1'b1;
                a_in = mem;
                opnd_next = 2'd1;
                state_next = (op == 4'b0000) ? EXEC : OP0;
            end else begin                        // Z
                mdr_ld = 1'b1;
                mdr_in = mem;
                state_next = EXEC;
            end
        end
        IN0: begin
            mdr_ld = 1'b1;
            mdr_in = in;
            state_next = WB0;
        end

        STOP_X: begin
            opnd_next = 2'd2;
            state_next = ({x_ind, x_addr} != 4'b0000) ? OP0 : STOP_Y;
        end
        STOP_Y: begin
            opnd_next = 2'd0;
            state_next = ({y_ind, y_addr} != 4'b0000) ? OP0 : STOP_Z;
        end
        STOP_Z: begin
            opnd_next = 2'd1;
            state_next = ({z_ind, z_addr} != 4'b0000) ? OP0 : HALT;
        end
        EXEC: begin
            mdr_ld = 1'b1;
            mdr_in = (op == 4'b0000) ? a_out : alu_f;   // MOV samo prosleđuje Y
            state_next = WB0;
        end

        // upis u X
        WB0: begin
            mar_ld = 1'b1;
            mar_in = {3'b000, x_addr};
            state_next = x_ind ? WB1 : WB3;
        end
        WB1: state_next = WB2;          // čitanje adrese iz memorije
        WB2: begin
            mar_ld = 1'b1;
            mar_in = mem[5:0];
            state_next = WB3;
        end
        WB3: begin
            we = 1'b1;                  // mem[MAR] <= MDR
            state_next = FETCH0;
        end
                // ... tvoja stanja
                HALT: state_next = HALT;
                default: state_next = INIT;
            endcase
        end

endmodule