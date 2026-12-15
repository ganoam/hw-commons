// Copyright lowRISC contributors (OpenTitan project).
// Generated from lowRISC uvmdvgen templates; modifications by ganoam.
// Licensed under the Apache License, Version 2.0, see LICENSE for details.
// SPDX-License-Identifier: Apache-2.0
//
// White-box functional coverage for stream_reg, bound into the DUT by
// stream_reg_bind. Ports connect to internal state (reg_q, the skid buffer
// occupancy), which the interface-level covergroups in push_pull_agent_cov
// cannot express jointly. Instantiation is gated by +en_cov=1 via
// DV_FCOV_INSTANTIATE_CG, matching the UVM-side en_cov chain.

module stream_reg_dut_cov #(
  parameter int unsigned DataWidth = 32
) (
  input  logic clk_i,
  input  logic rst_ni,
  input  logic in_data_valid,  // reg_q.in_data_valid: skid slot occupied
  input  logic out_data_valid, // reg_q.out_data_valid: output reg holds data
  input  logic in_ready_o,     // bound port: checked against ~in_data_valid
  input  logic out_valid_o,    // bound port: checked against out_data_valid
  input  logic in_valid_i,
  input  logic out_ready_i
);

  `include "dv_fcov_macros.svh"

  // Joint skid-buffer occupancy {in_data_valid, out_data_valid} and its arcs.
  // 2'b10 is unreachable in the RTL ($fatal) and re-flagged as illegal here.
  // cp_in_hs / cp_out_hs use the same {valid, ready} encoding as the agent-side
  // valid_ready_cg, so the cross reads as fill-state x interface activity.
  covergroup state_cg(string name) with function sample(
      logic [1:0] state, logic [1:0] in_hs, logic [1:0] out_hs);
    option.per_instance = 1;
    option.name         = name;

    cp_state: coverpoint state {
      bins empty       = {2'b00};
      bins loaded      = {2'b01};
      bins full        = {2'b11};
      illegal_bins bad = {2'b10};
    }
    cp_trans: coverpoint state {
      bins fill      = (2'b00 => 2'b01); // empty -> loaded
      bins stash     = (2'b01 => 2'b11); // loaded -> full (skid write)
      bins move      = (2'b11 => 2'b01); // full -> loaded (skid -> out)
      bins drain     = (2'b01 => 2'b00); // loaded -> empty
      bins hold      = (2'b01 => 2'b01); // loaded stays (stall or flow-through)
      bins full_hold = (2'b11 => 2'b11); // full stays (input backpressured)
    }
    cp_in_hs: coverpoint in_hs {
      bins xfer    = {2'b11};
      bins blocked = {2'b10};
      bins silent  = {2'b00, 2'b01};
    }
    cp_out_hs: coverpoint out_hs {
      bins drain   = {2'b11};
      bins stalled = {2'b10};
      bins silent  = {2'b00, 2'b01};
    }
    // Fill state x interface activity. Cells that cannot occur as long as the
    // DUT's own assigns hold (in_ready_o==~in_data_valid,
    // out_valid_o==out_data_valid, stream_reg.sv) are illegal_bins: upstream
    // convention is documentation of "reachable only through a bug", the
    // checking layer exists independently of coverage (scoreboard compare,
    // prim_assert protocol checks in the RTL), so per DVCodingStyle no
    // coverage-adjacent check is needed here. 2'b10 state rows are merely
    // ignored; cp_state.bad already flags that encoding.
    state_io_cross: cross cp_state, cp_in_hs, cp_out_hs {
      ignore_bins bad_state           = binsof(cp_state) intersect {2'b10};
      illegal_bins empty_out          = binsof(cp_state) intersect {2'b00} &&
                                        binsof(cp_out_hs) intersect {2'b11, 2'b10};
      illegal_bins full_in_xfer       = binsof(cp_state) intersect {2'b11} &&
                                        binsof(cp_in_hs)  intersect {2'b11};
      illegal_bins blocked_unless_full = binsof(cp_state) intersect {2'b00, 2'b01} &&
                                         binsof(cp_in_hs)  intersect {2'b10};
      illegal_bins out_silent_nonempty = binsof(cp_state) intersect {2'b01, 2'b11} &&
                                         binsof(cp_out_hs) intersect {2'b00, 2'b01};
    }
  endgroup

  // Which source wrote the output register this cycle. Distinguishes the cases
  // cp_trans cannot: a 01 -> 01 hold vs. a 01 -> 01 flow-through write.
  covergroup wrsrc_cg(string name) with function sample(logic [1:0] wrsrc);
    option.per_instance = 1;
    option.name         = name;

    cp_wrsrc: coverpoint wrsrc {
      bins none   = {2'd0};              // no write to out_data
      bins direct = {2'd1};              // empty + in_valid: in_data -> out_data
      bins flow   = {2'd2};              // loaded + in&out hs: in_data -> out_data
      bins move   = {2'd3};              // full + out_ready: skid -> out_data
    }
  endgroup

  `DV_FCOV_INSTANTIATE_CG(state_cg, $test$plusargs("en_cov"), ($sformatf("%m.state_cg")))
  `DV_FCOV_INSTANTIATE_CG(wrsrc_cg, $test$plusargs("en_cov"), ($sformatf("%m.wrsrc_cg")))

  // Decodes the same conditions as the RTL case arms to identify which source
  // fed out_data this cycle. For coverage only; not a correctness check.
  function automatic logic [1:0] wrsrc();
    unique case ({in_data_valid, out_data_valid})
      2'b00:   return in_valid_i ? 2'd1 : 2'd0;
      2'b01:   return (in_valid_i && out_ready_i) ? 2'd2 : 2'd0;
      2'b11:   return out_ready_i ? 2'd3 : 2'd0;
      default: return 2'd0;
    endcase
  endfunction

  always @(posedge clk_i) begin
    if (rst_ni) begin
      if (state_cg_inst != null) begin
        state_cg_inst.sample({in_data_valid, out_data_valid},
                             {in_valid_i, in_ready_o},
                             {out_valid_o, out_ready_i});
      end
      if (wrsrc_cg_inst != null) wrsrc_cg_inst.sample(wrsrc());
    end
  end

  // Module-side equivalent of UVM report_phase: this is not a uvm_component,
  // so the coverage summary is printed in a final block.
  final begin
    if (state_cg_inst != null) begin
      $display("[%m] state_cg coverage = %0.2f%%", state_cg_inst.get_inst_coverage());
    end
    if (wrsrc_cg_inst != null) begin
      $display("[%m] wrsrc_cg coverage = %0.2f%%", wrsrc_cg_inst.get_inst_coverage());
    end
  end

endmodule
