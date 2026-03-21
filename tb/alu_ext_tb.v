module alu_ext_tb();

reg  [2:0] alu_ctl;
reg [15:0] a;
reg [15:0] b;
reg inc;

wire error = (alu_flags == exp_flags) && (alu_res == exp_res);

wire [7:0] ext_lo;
wire [7:0] ext_hi;
wire [15:0] alu_res = {ext_hi, ext_lo};
wire  [3:0] alu_flags;

reg [15:0] exp_res;
reg [3:0] exp_flags;

alu_ext ext (
	.ctl(alu_ctl),
	.a_lo(a[7:0]),
	.b_lo(b[7:0]),
	.a_hi(a[15:8]),
	.b_hi(b[15:8]),
	.increment(inc),
	.res_lo(ext_lo),
	.res_hi(ext_hi),
	.flags(alu_flags)
);

wire _unused = &{1'd0};

localparam
	AND = 3'b000,
	 OR = 3'b001,
	ADD = 3'b010,
	SUB = 3'b011,
	XOR = 3'b100,
	NOT = 3'b101,
	SHL = 3'b110,
	SHR = 3'b111;

localparam
	LT = 2'd0,
	EQ = 2'd1,
	GT = 2'd2,
	CF = 2'd3;

always @(a,b, inc) begin
	$display("a=%h b=%h +%b [%b] -> %h (%b)", a, b, inc, alu_ctl, alu_res, alu_flags);
end

initial begin

	alu_ctl = ADD;
	a = 0;
	b = 0;
	inc = 0;
	#1;
	inc = 1;
	#1;
	inc = 0; b =2;
	#1;

	// for (int ia = 0; ia <= 16'h00ff; ia=ia+1) begin
	// for (int ib = 0; ib <= 16'h00ff; ib=ib+1) begin
	// 	a = ia[7:0]; b = ib[7:0]; inc = 0;
	// 	#1;
	// 	inc = 1;
	// end end


	// for (int ia = 0; ia <= alu.MINUS_ONE; ia=ia+1) begin
	// for (int ib = 0; ib <= alu.MINUS_ONE; ib=ib+1) begin
	// for (int ictl = 0; ictl <= alu.SHR; ictl=ictl+1) begin
	// 	a = ia[7:0]; b = ib[7:0]; alu_ctl = ictl[3:0];
	// end end end

end;

endmodule
