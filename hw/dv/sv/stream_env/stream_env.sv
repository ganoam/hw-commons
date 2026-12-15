// Copyright lowRISC contributors (OpenTitan project).
// Modifications by ganoam.
// Licensed under the Apache License, Version 2.0, see LICENSE for details.
// SPDX-License-Identifier: Apache-2.0

class stream_env #(parameter int DataWidth = 32,
                   type CFG_T               = stream_env_cfg,
                   type VIRTUAL_SEQUENCER_T = stream_virtual_sequencer,
                   type SCOREBOARD_T        = stream_scoreboard,
                   type COV_T               = stream_env_cov
 ) extends dv_base_env #(.CFG_T              (CFG_T),
                         .COV_T              (COV_T),
                         .VIRTUAL_SEQUENCER_T(VIRTUAL_SEQUENCER_T),
                         .SCOREBOARD_T       (SCOREBOARD_T)
  );
  `include "uvm_macros.svh"
  `include "dv_macros.svh"
  `uvm_component_param_utils(stream_env#(DataWidth))

  push_pull_agent #(.HostDataWidth(DataWidth), .DeviceDataWidth(DataWidth)) m_in_agent;
  push_pull_agent #(.HostDataWidth(DataWidth), .DeviceDataWidth(DataWidth)) m_out_agent;

  `uvm_component_new

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    // create components
    m_in_agent = push_pull_agent#(.HostDataWidth(DataWidth), .DeviceDataWidth(DataWidth))::type_id::create("m_in_agent", this);
    uvm_config_db#(push_pull_agent_cfg#(.HostDataWidth(DataWidth), .DeviceDataWidth(DataWidth)))::set(this, "m_in_agent*", "cfg", cfg.m_in_agent_cfg);
    cfg.m_in_agent_cfg.en_cov = cfg.en_cov;
    // create components
    m_out_agent = push_pull_agent#(.HostDataWidth(DataWidth), .DeviceDataWidth(DataWidth))::type_id::create("m_out_agent", this);
    uvm_config_db#(push_pull_agent_cfg#(.HostDataWidth(DataWidth), .DeviceDataWidth(DataWidth)))::set(this, "m_out_agent*", "cfg", cfg.m_out_agent_cfg);
    cfg.m_out_agent_cfg.en_cov = cfg.en_cov;
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    if (cfg.en_scb) begin
      m_in_agent.monitor.analysis_port.connect(scoreboard.in_fifo.analysis_export);
      m_out_agent.monitor.analysis_port.connect(scoreboard.out_fifo.analysis_export);
    end
    if (cfg.en_cov) begin
      m_in_agent.monitor.analysis_port.connect(cov.stream_in_imp);
      m_out_agent.monitor.analysis_port.connect(cov.stream_out_imp);
    end
    if (cfg.is_active && cfg.m_in_agent_cfg.is_active) begin
      virtual_sequencer.in_sequencer_h = m_in_agent.sequencer;
    end
    if (cfg.is_active && cfg.m_out_agent_cfg.is_active) begin
      virtual_sequencer.out_sequencer_h = m_out_agent.sequencer;
    end
  endfunction

endclass
