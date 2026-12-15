// Repro: bound unit internals should resolve unqualified names in the
// bind-target scope (LRM 23.11: bound instance elaborates as if instantiated
// inside the target). VCS/upstream cov_ifs rely on this.
module target(input logic clk);
  logic internal_sig;
  always_ff @(posedge clk) internal_sig <= ~internal_sig;
endmodule

interface probe_if;
  initial $display("if-probe internal_sig=%b", internal_sig);
endinterface

module probe_mod;
  initial $display("mod-probe internal_sig=%b", internal_sig);
endmodule

module binds;
  bind target probe_if  u_probe_if  ();
  bind target probe_mod u_probe_mod ();
endmodule

module tb;
  logic clk = 0;
  target u_target(.clk(clk));
  binds u_binds();
  initial begin
    #10 clk = 1;
    #10 $write("*-* All Finished *-*\n");
    $finish;
  end
endmodule
