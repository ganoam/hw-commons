module dut;
  import push_pull_agent_pkg::*;
  push_pull_agent #(32, 32) agt;
  initial begin
    agt = new("agt", null);
    agt.connect_phase(null);
  end
endmodule

module min_tb;
  dut d();
endmodule
