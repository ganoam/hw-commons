// Copyright lowRISC contributors (OpenTitan project).
// Generated from lowRISC uvmdvgen templates; modifications by ganoam.
// Licensed under the Apache License, Version 2.0, see LICENSE for details.
// SPDX-License-Identifier: Apache-2.0

class stream_reg_env extends stream_env #(.DataWidth(DataWidth),
                                          .CFG_T(stream_reg_env_cfg),
                                          .COV_T(stream_reg_cov));
  `include "uvm_macros.svh"
  `include "dv_macros.svh"

  `uvm_component_utils(stream_reg_env)

  `uvm_component_new

endclass
