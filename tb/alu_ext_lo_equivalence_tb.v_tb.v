module alu_ext_lo_equivalence_tb();

localparam MSB = 7;

reg  [2:0] alu_ctl;
reg [MSB:0] a;
reg [MSB:0] b;
reg inc;



wire [MSB:0] alu_res;
wire  [3:0] alu_flags;

reg [MSB:0] exp_res;

wire error = (alu_flags == ext_flags) && (alu_res == ext_lo);

alu #(.WIDTH(8)) alu (
	.ctl(alu_ctl),
	.a(a),
	.b(b),
	.increment(inc),
	.res(alu_res),
	.flags(alu_flags)
);

wire [MSB:0] ext_lo;
wire [MSB:0] ext_hi;
wire [3:0] ext_flags;

alu_ext ext (
	.ctl(alu_ctl),
	.a_lo(a),
	.b_lo(b),
	.a_hi(0),
	.b_hi(0),
	.increment(inc),
	.res_lo(ext_lo),
	.res_hi(ext_hi),
	.flags(ext_flags)
);

wire _unused = &{ext_hi};

initial begin

	for (int ia = 0; ia <= alu.MINUS_ONE; ia=ia+1) begin
	for (int ib = 0; ib <= alu.MINUS_ONE; ib=ib+1) begin
	for (int ictl = 0; ictl <= alu.SHR; ictl=ictl+1) begin
		a = ia[7:0]; b = ib[7:0]; alu_ctl = ictl[3:0];
	end end end

end;

endmodule
