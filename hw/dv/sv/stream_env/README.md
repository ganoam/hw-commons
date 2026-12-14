# stream_env: parameterized ready/valid streaming environment

Agent-generated

Reusable UVM environment for one-directional ready/valid streaming IPs, built on the vendored `push_pull_agent`.
Generalized out of the `stream_reg` environment; `stream_reg` binds it via thin subclasses and serves as the reference consumer.

## Parameterization

- One `DataWidth` parameter on the env and its components, NOT the `push_pull_*` `HostDataWidth`/`DeviceDataWidth` pair.
  Those are direction widths (req vs rsp) on a single interface; a width-converter IP would need `InDataWidth`/`OutDataWidth` per interface instead.
  That refactor was considered and deliberately not applied; if needed later: the env gets `#(InDataWidth, OutDataWidth = InDataWidth)` and each agent binds both direction widths to its own side's width.
- `stream_env` additionally takes type parameters (`CFG_T`, `COV_T`, `VIRTUAL_SEQUENCER_T`, `SCOREBOARD_T`) defaulting to the `stream_env_*` classes, so a per-IP env overrides only what it specializes.

## Binding it for a new IP

- Provide thin per-IP subclasses for `stream_env_cfg`, `stream_env_cov`, `stream_scoreboard`, `stream_virtual_sequencer` as needed: the factory and parameterized-type identity need concrete classes.
- The per-IP env subclass passes its concrete types through `#(...)` (`stream_reg` binds `CFG_T` and `COV_T` only).

## Usage conventions

- `push_pull_item` is overridden with `d_data == '0` in the `stream_reg` env (non-bidirectional); only `h_data` is used.
- Redundant `` `include "uvm_macros.svh"`/`` `include "dv_macros.svh"` `` in class files are intentional (keeps the LSP happy): do not remove them as duplicates.

## Deliberately not covered

- Pull-direction and req/ack (4-phase) protocols: both agents are configured as PushAgent, one-directional.
- Bidirectional `push_pull` items (`d_data` payloads).
