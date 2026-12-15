# DV Naming Conventions

Binding on all DV code in this repo, current and future.
Vendored OpenTitan code is not edited to match; it is the source of these conventions.

One layer below the vendored `DVCodingStyle.md` (root, lowRISC/style-guides).
Its naming rules are summarized below so this doc is self-contained; the source file governs where they differ.
This file holds whatever further naming constraints we find worth fixing; sections are appended as conventions get surveyed, citing upstream examples.

Distilled from an upstream usage survey (~180 TLM declaration sites, ~550 coverpoints).
Where upstream is uniform the rule is stated plainly; where it is mixed the repo rule picks the dominant form and the mixed reality is noted.

## Component and handle naming (from `DVCodingStyle.md`)

Summarized from the **Naming and Style** and **Directory Structure** sections; quoted rules apply verbatim.

| Testbench component | Style |
|---|---|
| Virtual interface | `virtual <if_name>_if <if_name>_vif` |
| Environment | `<dut>_env env` |
| Env config object | `rand <dut>_env_cfg cfg` |
| Env coverage object | `<dut>_env_cov cov` |
| Agent | `<dut>_agent m_<dut>_agent` |
| Agent config object | `rand <dut>_agent_cfg m_<dut>_agent_cfg` |
| Agent coverage object | `<dut>_agent_cov cov` |
| Driver | `<dut>_driver driver` |
| Monitor | `<dut>_monitor monitor` |
| Scoreboard | `<dut>_scoreboard scoreboard` |
| Virtual sequencer | `<dut>_virtual_sequencer virtual_sequencer` |
| Sequencer | `<dut>_sequencer <dut>_sequencer` |

- Top-level testbench: file `tb.sv`, module `tb`, DUT instance `dut`.
- The `name` argument to `type_id::create()`/`new()` matches the variable being assigned.
- Package-scope names get unique prefixes (typedefs, enum types/values, parameters, localparams, functions/tasks, macros); not needed inside class, module, or interface scope.
- Package variables carry a specified type.
- Class-object member variables take the `m_` prefix (`<class> m_<name>`); arrays use `m_<plural>` or `m_<name>_array` (recommended, not required).
- One class per file, filename matches the class, files are `` `include``-ed into the package.
- Scoreboard subscribers use `uvm_tlm_analysis_fifo` (from the `uvm_scoreboard` section).

## TLM analysis wiring

Suffix marks the *mechanism*, stem names the *flow* (the item flow: `req`, `rsp`, `a_chan`, `kmac_req`, `edn`, `stream_in`).
Direction words live in the stem, never in the mechanism suffix.

| construct | shape | upstream examples |
|---|---|---|
| `uvm_analysis_port` (producer, broadcasts) | `[m_]<flow>_port`, `[m_]<flow>_analysis_port` | `m_alert_port`, `m_esc_port`, `req_analysis_port`, `rsp_analysis_port` (dv_base_monitor uses bare `analysis_port`) |
| `uvm_tlm_analysis_fifo` (pull consumer) | `<flow>_fifo`, `<flow>_fifos[…]` | `csrng_cmd_fifo`, `alert_fifo[NUM_ALERTS]`, `edn_fifos[]`, `item_fifos[string]` (scoreboard) |
| `uvm_analysis_imp` (push consumer, terminal) | `[m_]<sfx>_imp`, sfx = `imp_decl` suffix | `m_kmac_req_imp`, `m_kmac_txn_imp`, `outstanding_accesses_imp` |
| `uvm_analysis_export` (hierarchy forwarding only) | `<flow>_export` | `external_errors_export`, `internal_errors_export` (chip_scoreboard → predictor) |
| fifo's built-in terminal endpoint | `analysis_export` (fixed member name) | `monitor.ap.connect(sb.csrng_fifo.analysis_export)` |

Rules:

- `uvm_analysis_imp_decl(_<sfx>)` instance names mirror the suffix: `<sfx>_imp`, dispatched method `write_<sfx>` (`` `uvm_analysis_imp_decl(_stream_in) `` → `stream_in_imp` → `write_stream_in`).
- Use `uvm_analysis_imp_decl` whenever one component receives two imp flows of the same item type (`write()` would collide).
- Bare `analysis_export` is for hierarchy forwarding only, never a plain subscriber endpoint; consumers terminate in an imp or a fifo.
- `m_` prefix on member handles: follow the style of the framework layer the code belongs to.
- Do not copy upstream outliers: `rsp_sts_ap` (`_ap`, csrng), `item_collected_port` (a fifo typed `*_port`, core_ibex).

### Background (context, not rules)

TLM chains are `port → [export →]* → imp|fifo`: ports broadcast, exports forward, imps terminate by dispatching `write()` to a method on the `IMP` component named in the imp type.
The fifo's `analysis_export` member is itself a terminal imp, which is why connects read `fifo.analysis_export`.
`uvm_analysis_imp_decl(_<sfx>)` generates a subclass `uvm_analysis_imp_<sfx>` so each flow can dispatch to a distinct `write_<sfx>` instead of colliding on `write()`.
Scoreboards pull through fifos for order tolerance and EOT content dump; imps are the zero-copy push endpoint when the subscriber only needs `write()`.

## Coverage constructs

- Covergroup type: `<name>_cg` (`valid_ready_cg`, `req_ack_cg`, `stream_item_cg`).
- Coverpoint: `cp_<name>`.
  Upstream is roughly split (547 `cp_` vs. 530 bare); repo rule is `cp_` for all new code.
- Cross: `<name>_cross` (`nvm_req_lock_cross`, `cp_sign_cross`, `reset_cross`); describe the crossed quantities in the stem, e.g. `state_io_cross`.
- Bins: lowercase descriptive names; `ignore_bins`/`illegal_bins` per `DVCodingStyle.md` (illegal_bins documents impossibility, never the check).

## Bound design-side coverage (`dv/cov/`)

White-box coverage bound into the DUT lives in `dv/cov/`, a lane separate from `dv/sva/` assertions.
Upstream reference: `csrng` (`dv/cov/csrng_cov_if.sv` + `csrng_cov_bind.sv` + `csrng_cov.core`), `cip_mubi_cov_if`, `pwrmgr_cov_bind`.

| construct | shape | upstream examples |
|---|---|---|
| coverage unit | `interface <ip>_cov_if`, file `dv/cov/<ip>_cov_if.sv` | `csrng_cov_if`, `edn_cov_if`, `entropy_src_cov_if` |
| bind file | `dv/cov/<ip>_cov_bind.sv`, module `<ip>_cov_bind` | `csrng_cov_bind`, `pwrmgr_cov_bind` |
| bound instance | `u_<ip>_cov_if` | `u_csrng_cov_if`, `u_rom_ctrl0_good_mubi_cov_if` |
| FuseSoC core | `dv/cov/<ip>_cov.core`, own core per IP | `lowrisc:dv:csrng_cov` |

Rules:

- The coverage unit is an `interface`, never a module: only an interface gives a virtual-interface handle, which is what lets `tb` publish `dut.u_<ip>_cov_if` through config_db when env code needs to reach it.
- `dv/sva/<ip>_bind.sv` (module `<ip>_bind`) is reserved for assertion binds (`tlul_assert`, `<ip>_csr_assert_fpv`); coverage binds never go in it.
- DUT internals are referenced hierarchically inside the cov_if (IEEE 23.8 upward references: `u_csrng_core.*` instance-name anchor, `entropy_src.*` module-name anchor), keeping ports to clock/reset so the bind can use `(.*)`.
  Anchor every upward reference on the Verilator fork; bare unanchored names do not resolve.
- Covergroup instantiation is gated by `DV_FCOV_INSTANTIATE_CG`; upstream toggles an `en_full_cov` bit via config_db, our `+en_cov` plusarg is the equivalent.
- Bind modules are extra toplevels: `sim_tops` entries under dvsim, tb.sv instantiations under the fusesoc flow.
