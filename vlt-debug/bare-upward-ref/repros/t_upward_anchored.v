module child(input logic clk);
  logic child_sig;
  always_ff @(posedge clk) child_sig <= ~child_sig;
endmodule

module target(input logic clk);
  logic internal_sig;
  child u_child(.clk(clk));
  always_ff @(posedge clk) internal_sig <= ~internal_sig;
endmodule

interface probe_if;
  initial $display("mod   internal_sig=%b", target.internal_sig);
  initial $display("inst  child_sig=%b", u_child.child_sig);
endinterface

module binds;
  bind target probe_if u_probe_if ();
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
