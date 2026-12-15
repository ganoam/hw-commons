module target(input logic clk);
  typedef struct packed {logic a; logic b;} reg_q_t;
  reg_q_t reg_q;
  always_ff @(posedge clk) reg_q.a <= ~reg_q.a;
endmodule

interface probe_if;
  initial $display("member reg_q.a=%b", target.reg_q.a);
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
