// Copyright lowRISC contributors (OpenTitan project).
// Modifications by ganoam.
// Licensed under the Apache License, Version 2.0, see LICENSE for details.
// SPDX-License-Identifier: Apache-2.0
//
// Binds stream_reg functional coverage interface to the stream_reg module.
module stream_reg_cov_bind;

  bind stream_reg stream_reg_cov_if u_stream_reg_cov_if (.*);

endmodule : stream_reg_cov_bind
