// Control: same probes instantiated inside the target (no bind).
module target(input logic clk);
  logic internal_sig;
  always_ff @(posedge clk) internal_sig <= ~internal_sig;
  probe_if u_probe_if();
  probe_mod u_probe_mod();
endmodule

interface probe_if;
  initial $display("if-probe internal_sig=%b", internal_sig);
endinterface

module probe_mod;
  initial $display("mod-probe internal_sig=%b", internal_sig);
endmodule

module tb;
  logic clk = 0;
  target u_target(.clk(clk));
  initial begin
    #10 clk = 1;
    #10 $write("*-* All Finished *-*\n");
    $finish;
  end
endmodule
