// Copyright lowRISC contributors (OpenTitan project).
// Modifications by ganoam.
// Licensed under the Apache License, Version 2.0, see LICENSE for details.
// SPDX-License-Identifier: Apache-2.0

/**
 * Covergroups that are dependent on run-time parameters that may be available
 * only in build_phase can be defined here
 * Covergroups may also be wrapped inside helper classes if needed.
 */

`uvm_analysis_imp_decl(_stream_in)
`uvm_analysis_imp_decl(_stream_out)

// Item-level coverage shared by both directions. Declared at package scope
// (matching push_pull_agent_cov): a class-scope covergroup is embedded, i.e.
// per LRM 19.4 its name is an instance variable of an anonymous type, not a
// type, and a class may not declare more than one instance of it. Two
// directions need two instances, so the type must live at package scope.
// Sample args are width-agnostic since DataWidth is not visible here; the
// caller pre-computes the corner flags.
covergroup stream_item_cg(string name) with function sample(
    bit data_zero, bit data_all_ones, bit [7:0] data_low);
  option.per_instance = 1;
  option.name         = name;

  cp_data_zero:     coverpoint data_zero     {bins seen = {1};}
  cp_data_all_ones: coverpoint data_all_ones {bins seen = {1};}
  cp_data_low:      coverpoint data_low; // low-byte spread, auto bins
endgroup

class stream_env_cov #(parameter int DataWidth = 32)
  extends dv_base_env_cov #(.CFG_T(stream_env_cfg#(DataWidth)));

  `include "uvm_macros.svh"
  `uvm_component_param_utils(stream_env_cov#(.DataWidth(DataWidth)))

  // the base class provides the following handles for use:
  // stream_env_cfg: cfg

  typedef push_pull_item #(.HostDataWidth(DataWidth), .DeviceDataWidth(DataWidth)) item_t;

  // One instance per direction, sampled per completed item on the monitor
  // analysis ports; complements the per-cycle {valid, ready} coverage in
  // push_pull_agent_cov with transaction values.
  stream_item_cg in_item_cg;
  stream_item_cg out_item_cg;

  uvm_analysis_imp_stream_in  #(item_t, stream_env_cov #(DataWidth)) stream_in_imp;
  uvm_analysis_imp_stream_out #(item_t, stream_env_cov #(DataWidth)) stream_out_imp;

  function new(string name, uvm_component parent);
    super.new(name, parent);
    stream_in_imp  = new("stream_in_imp", this);
    stream_out_imp = new("stream_out_imp", this);
    in_item_cg   = new("in_item_cg");
    out_item_cg  = new("out_item_cg");
  endfunction : new

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
  endfunction

  function void write_stream_in(item_t item);
    in_item_cg.sample(item.h_data == '0, item.h_data == '1, 8'(item.h_data));
  endfunction

  function void write_stream_out(item_t item);
    out_item_cg.sample(item.h_data == '0, item.h_data == '1, 8'(item.h_data));
  endfunction

  function void report_phase(uvm_phase phase);
    super.report_phase(phase);
    `uvm_info(`gfn, $sformatf("in_item_cg coverage = %0.2f%%",
              in_item_cg.get_inst_coverage()), UVM_LOW)
    `uvm_info(`gfn, $sformatf("out_item_cg coverage = %0.2f%%",
              out_item_cg.get_inst_coverage()), UVM_LOW)
  endfunction

endclass
