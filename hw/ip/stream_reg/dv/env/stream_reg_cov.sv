class stream_reg_cov #(parameter int DataWidth=32) extends stream_env_cov #(DataWidth);
  `include "uvm_macros.svh"
  `include "dv_macros.svh"
  `uvm_component_param_utils(stream_reg_cov#(.DataWidth(DataWidth)))

  function new(string name, uvm_component parent);
    super.new(name, parent);
    // [instantiate covergroups here]
  endfunction : new

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    // [or instantiate covergroups here]
  endfunction
endclass
