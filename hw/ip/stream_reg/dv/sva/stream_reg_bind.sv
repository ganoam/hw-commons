// Copyright lowRISC contributors (OpenTitan project).
// Generated from lowRISC uvmdvgen templates; modifications by ganoam.
// Licensed under the Apache License, Version 2.0, see LICENSE for details.
// SPDX-License-Identifier: Apache-2.0

module stream_reg_bind;

  // White-box coverage on the skid-buffer internals; see stream_reg_dut_cov.
  bind stream_reg stream_reg_dut_cov #(
    .DataWidth      (DataWidth)
  ) u_dut_cov (
    .clk_i          (clk_i),
    .rst_ni         (rst_ni),
    .in_data_valid  (reg_q.in_data_valid),
    .out_data_valid (reg_q.out_data_valid),
    .in_ready_o     (in_ready_o),
    .out_valid_o    (out_valid_o),
    .in_valid_i     (in_valid_i),
    .out_ready_i    (out_ready_i)
  );

endmodule
