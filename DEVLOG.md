# Devlog

Chronology of work on this repository (reconstructed from shell history and git log).

## Pre-history [inferred from git log]: `~/code/dv` scratch environment

Before this repo existed, experiments happened in a scratch checkout:

- Hand-rolled Verilator TB for `stream_reg` (`ganoam:util:stream_reg_tb:0`), iterated `fusesoc run --target=sim/--target=lint` + binary runs
- `deps/` submodule setup: `fusesoc`, `verilator`, `opentitan` (sparse checkout), `bin/fusesoc` wrapper scripts
- `gen_flist.py` driven filelists (`toplevels.list` -> `vcode.f`)

Conclusion: submodules+sparse-checkout for OpenTitan was awkward; switched to vendoring with `git filter-repo` instead.

## 2026-11-04 [inferred from git log]: repo setup and OpenTitan vendoring

- `mv dv hw-commons`; initial README
- `git clone` OpenTitan -> `git filter-repo --path ...` (several rounds refining the path list): `hw/dv/sv/{dv_base_agent,push_pull_agent,common_ifs,mem_model,...}`, `hw/ip/prim_generic`, `util/uvmdvgen`, methodology docs
- Merge filtered tree via `remote add ot-filtered /tmp/opentitan` + `git merge --allow-unrelated-histories`
- Second filter-repo pass for `hw/ip/prim` and `DVCodingStyle.md`
- `LICENSES/` + per-part license column + attribution table in README
- Several `git rebase -i HEAD^^` cleanup cycles on the merge artifacts

## 2026-11-05 [inferred from git log]: UVM-on-Verilator bring-up

- Added `deps/uvm-verilator` submodule (`ganoam/uvm-verilator` fork of the IEEE 1800.2 UVM kit); fumbled branch config (dev -> master)
- `prim_lfsr_sim` made Verilator-compatible (`mode: binary`, `--timing`, `-Wno-fatal`, FST trace opts in the `.core`); builds via `fusesoc --target=sim lowrisc:dv:prim_lfsr_sim:0.1`
- `prim_trivium_tb` pre_dv scratch bench verified end-to-end
- Wrote `plan.md` (reusability map for AXI-Lite work) and `ROADMAP.md`

## 2026-11-06 [inferred from git log]: stream_reg DV environment

- Generated skeleton: `./util/uvmdvgen.py -ea push_pull push_pull -e -eo hw/ip/stream_reg/ stream_reg` -> `hw/ip/stream_reg/dv/` artifacts
- `uvmdvgen` templates renamed `lowrisc` -> `ganoam` (VLNV namespace)
- Vendored missing deps from `ot-filtered`: `hw/dv/sv/csr_utils`, `hw/dv/sv/dv_base_reg` (`dv_lib`/`scoreboard` wouldn't compile without)
- README attribution table updated for the new vendored parts
- Whole-history `git rebase -i --root` with a `GIT_SEQUENCE_EDITOR` awk script to move all own commits on top of upstream history; force-pushed
- `// Generated from lowRISC uvmdvgen templates; modifications by ganoam.` added to all `util/uvmdvgen/*.tpl` headers (sed, comment-prefix-aware)

## Current state [inferred from git log]

- `fusesoc --cores-root=. run --setup --build --target sim ganoam:dv:stream_reg_sim:0.1` fails on `ganoam:tlul:headers` dep in `stream_reg_sva.core` (uvmdvgen boilerplate; tlul not vendored)
- Next: fix generated env (double-named `push_pull_agent_agent` members, `top_pkg` import, empty bind), wire `tb.sv`, implement scoreboard + smoke vseq, see `plan.md`/`ROADMAP.md`

## 2026-11-08: Verilator UVM debugging

- `vlt-debug/classrefdtype/`: characterized the `expects CLASSREFDTYPE 'X', got CLASSREFDTYPE 'X'` bug (upstream #8588): dependent default param + omitted specialization.
  Repros + real-filelist rig.
- `vlt-debug/inherited-param-scope/`: second bug found while working around the first: inherited type params can't serve as `::` scope in type context when the base is explicitly specialized (`extends B#(...)`); `B::P` resolves the *default* binding (silent wrong type), `B#(a)::P` works.
  Related upstream #6814 (params as `#()` args also broken).
- Applied `connect()`/`fifo.get()` workarounds across dv_base_agent / dv_reactive_{agent,monitor,sequencer} / push_pull_agent / push_pull_device_seq using typedef members resolved through the provider class's own specialization (param-member `::` spellings hit REFDTYPE unlinks).
  Fixed bare `push_pull_item` in stream_reg_scoreboard.
- Build now reaches `csr_utils_pkg.sv` "output automatic variable after timing control" errors (Verilator --timing restriction), the next blocker.
- `hw/ip/stream_reg/pre_dv/stream_reg_tb.sv`: ad-hoc UVM-free TB (~200 lines): directed fill/drain + randomized soak (2000 tx, variable backpressure), queue scoreboard.
  `fusesoc run --target sim ganoam:pre_dv:stream_reg_tb:0` → TEST PASSED, 2007 transfers, ~0.01 s walltime.
  No fst emitted despite --trace-fst (uninvestigated).

## 2026-11-11: vlt-debug: output-after-timing documented

Third characterized Verilator blocker (the last frontend error class in `stream_reg_sim`): output *formals* of an automatic task bound into a timed **class** task's output ports under `fork` (IEEE 1800-2023 §13.2.2).
Refined the trigger: the caller's `fork` is what matters (callee internal timing irrelevant, class dispatch non-inlinable); static actuals and module-task callees pass.
Workaround verified: bind to locals, copy-out after `join`.
5 real errors: `csr_utils_pkg.sv` 359/362 (`csr_rd_sub` reads) + 664 (backdoor `ptr.read`, `data` formal).
Docs + repros + rig in `vlt-debug/output-after-timing/`.
Upstream context: verilator/verilator#7345 (merged, static-arg case only).

## 2026-11-13: vlt-debug: const-ref-under-fork documented + fixed

Fourth blocker, a codegen (not frontend) one: a `const ref` task formal read inside an outer `fork` block that spawns an inner `join_none` process is emitted as a non-const `&` parameter of the generated `__Vfork` function; g++ rejects binding the const actual ("discards qualifiers").
Only real site: `csr_aliasing_seq::randomize_chunk`.
Fix: pass the queue by value, matching sibling `read_back_chunk`.
Also applied the output-after-timing locals+copy-out fix to `csr_rd_sub`/`mem_rd_sub`.
Docs + repros in `vlt-debug/const-ref-fork/`.

## 2026-11-19: ROADMAP consolidation

- snippet: `deps/workflows` pin bumped.
- snippet: `master` merged into `private`.
- snippet: overall ROADMAP consolidated; disjointed planning documents removed, content now in `ROADMAP.md`.

## 2026-11-20: devlog rework

- Reworked DEVLOG.md onto `recipes/devlog.md` + MdStyle conventions: ISO-dated sections, one sentence per line, no em-dashes; sections before Nov 8 tagged `[inferred from git log]` (reconstructed when the log was started, not contemporaneously).
- snippet: `AGENTS.md` reworked for agent onboarding (slimmed onto the shared template).
- snippet: `deps/scripts` and `deps/workflows` pins bumped.

## 2026-11-24: bump workflows 7ea49fa9...720c0a39 (35 commits)

## 2026-11-24: bump scripts 3fdd1a5e...f4c1869c (22 commits)

## 2026-11-24 [inferred from git log]: agentic workflow made public

- owner: DEVLOG graduated out of `.gitprivate` and was published to `main`; AGENTS.md and `recipes/` went public in the same sweep and were published too.
- owner: the setup-script tombstones were dropped (deprecated by publish-root markers), leaving `.gitprivate` at a minimal list.
- owner: deps pins bumped on both branches; `main` merged into `private`.

## 2026-12-09 [inferred from git log]: .gitprivate extended

- owner: a second private path registered in `.gitprivate` and its file added; commit tagged `publish-base`, `private` one ahead of `mirror/private` (unpushed).

## 2026-12-09: MdStyle sweep + agent-docs upkeep

- AGENTS.md preamble synced verbatim to `deps/workflows/agents/template.md`; stale repo sections fixed: docs list, `main`/`mirror` branching model, `git-util` tooling, dead `OT-ROADMAP`/`debug.md`/`plan.md` refs retargeted to `ROADMAP.md`, `ot-filtered` remote dropped.
- `recipes/README.md` created (index covering `dv-library-extraction` + `uvm-on-verilator`); `README.md` gained the `deps/workflows` submodule row.
- MdStyle sweep across all authored, non-generated docs (README, ROADMAP, AGENTS, both recipes, `vlt-debug/` READMEs + WORKAROUNDS, `dependency-tree.md`): one sentence per line, em/en-dashes replaced with colons/commas/parens; ~650 scanner hits cleared.
- `dependency-tree.md` fenced as a code block (verbatim `fusesoc` output, not prose); `[multi]` hits inside table rows left per the table exemption.
- uvmdvgen md templates swept so generated docs conform: `checklist.md.tpl` + `index.md.tpl` comment blocks and split lines fixed, `README.md.tpl` already clean; verified by rendering a scratch env+agent through `uvmdvgen.py` and scanning the output (`index.md`, agent `README.md` fully clean).
- Remaining scanner noise in generated `checklist.md` is scanner limitation, not violation: OpenTitan tables lack a leading `|` and linkref defs are consecutive non-terminal lines, so ~217 `[wrap]` hits trip the heuristic while the spec's table exemption applies.
- `skills-drift-check.py` false positive confirmed: `first_sentence()` cuts at the `". "` inside `"(e.g. `uvm-verilator`)"`; `mdstyle-scan.py` shares the abbreviation blind spot (e.g. `esp.`) plus the table/linkdef gaps above. Hook fix pending in the owner's sweep.

## 2026-12-09: vlt-debug re-verified on verilator v5.054-582

- Verilator fork updated (v5.054-65 -> v5.054-582-g3b026d650, ~517 upstream commits); every `vlt-debug/*/repros/` re-run against the READMEs' expected results.
- Fixed upstream: `output-after-timing` (all 7 repros pass, csr_utils errors gone from the real filelist), `const-ref-fork` (repro + repro_nested compile and run), `inherited-randmember-scope` (V3Scope:120 internal error gone, likely upstream `042072b8c`).
- Their workarounds met the documented revert condition: 2 locals+copy-out sites in `csr_utils_pkg.sv`, the `csr_aliasing_seq` by-value signature, the `stream_reg_env_cfg` typedef alias.
- Still present: `classrefdtype` (bare `T::type_id::create` fails on repro/a/t_min3/t_min3_fix/t_uvm2; the omitted-`#(.W(32))` decl path is fixed; new `%Warning-NONSTD` on bare param-class refs), `inherited-param-scope` (4 FAIL repros unchanged; the adjacent #6814 shape `param_arg.sv` now passes).
- Rig check: 0 CLASSREFDTYPE on the worked-around dv-lib filelist; warning noise ~1100 -> ~970, all WIDTHTRUNC/WIDTHEXPAND.

## 2026-12-10: vlt-debug: inherited-param-scope trigger re-characterized

- Recheck of the "trap" spellings (owner challenge): `base::MONITOR_T` resolving the default is correct generic-name semantics, not a defect; but `base#(empty)::MONITOR_T` also binds the default, so `B#(args)::P` silently ignores its specialization args and `ctrl_spec_scope`'s PASS was vacuous.
- Widened the failure map: `e::MONITOR_T::` (concrete specialized name, inside or out) fails identically, and the taint is transitive (`f extends e` with a concrete base still fails): the trigger is "param bound via `#(...)` in its resolution history", not "own extends clause specialized".
- New repros: `e_scope.sv`, `through_concrete.sv`, `spec_scope_misbind.sv` (`$bits` discriminator).
- Corrected repro comments: `ctrl_spec_scope` (vacuous binding check), `trap_default_scope` (correct resolution, wrong intent), `two_level` (binding forwarded two levels, param declared one), `param_arg` (#6814 fixed upstream).
- `inherited-param-scope/README.md` reworked around a resolution map; only sound workaround spellings: the concrete bound class or an own param; run line dropped `--timing` (unneeded).
- AGENTS.md catalog row updated.
- owner: filed the `inherited-param-scope` report upstream as verilator/verilator#9569 (label `new`, Backlog); `report.md` keeps the submitted text, linked from the bug README and `WORKAROUNDS.md`.

## 2026-12-10: classrefdtype connect() surface verified dead on v5.054-582

- Tested the last unminimized surface: restored plain `connect()`/`get(req)` at all five former failure sites (`dv_base_agent.sv`, `dv_reactive_agent.sv` x2, `push_pull_agent.sv`, `push_pull_device_seq.sv`) and created the agent inside a `dut` module instance under `min_tb`, the "In instance 'tb.dut'" context never before replicated.
- Rig lint clean: 0 CLASSREFDTYPE. The instance-context note was elaboration decoration, not the trigger; the connect()/`get()` failures were the same formal-keyed spec-identity split as the omitted-decl path, fixed upstream together.
- The connect()/get() workaround sites are revertible; classrefdtype README's trigger section marked Resolved, `WORKAROUNDS.md` status updated, and the #8588 comment draft (`report.md`) dropped its stale connect() paragraph.
- owner: posted the classrefdtype comment on verilator/verilator#8588 (`T::type_id::create` surface, three-variant reproducer: bare and `#(32)` fail, `#(32,32)` works); `report.md` keeps the submitted text.

## 2026-12-10/12-11 [inferred from git log]: Verilator workarounds reverted

- owner: reverted the classrefdtype / inherited-param-scope workaround sites across `dv_base_agent` and `push_pull_agent` (the `connect()`/`get()` surface verified dead on v5.054-582).
- owner: reverted the three workaround families whose upstream fixes were verified on v5.054-582: output-after-timing locals+copy-out in `csr_utils_pkg.sv`, const-ref-fork by-value signature in `csr_aliasing_seq.sv`, and the `stream_reg_env_cfg` typedef alias.
  No `VLT-WORKAROUND` tags remain in `hw/`; the `vlt-debug/` bug docs stay as the catalog.
- owner: `stream_env` generalized to type parameters (`CFG_T`, `COV_T`, `SCOREBOARD_T`, `VIRTUAL_SEQUENCER_T`, defaulting to the stream classes); `stream_reg_env_cfg` is a real thin class again, no longer forced into a typedef alias.
- owner: `.gitignore` gained `__pycache__`, `obj_dir`.

## 2026-12-14 [inferred from git log]: stream_reg coverage collector skeleton

- owner: added `stream_reg_cov`, a thin `stream_env_cov` subclass bound into `stream_reg_env` via `COV_T`; `stream_reg_env_cfg` gained the macro includes for its factory registrations and `stream_env_cov`'s param-utils call switched to named parameter binding.

## 2026-12-14: AGENTS.md slimmed to rules-only + recipes drift fix

- AGENTS.md now carries permanent rules and conventions only (the constraint is recorded there as a rule).
  Tracking sections moved out: the bug-catalog table (`vlt-debug/` per-bug READMEs + `WORKAROUNDS.md` are the homes), known limitations (ROADMAP Phase 3 already held them), current state/next steps (ROADMAP/DEVLOG), and the `stream_env` design decisions (new `hw/dv/sv/stream_env/README.md`, per the dv-library-extraction recipe's library-docs prescription).
- `vlt-debug/WORKAROUNDS.md` statuses refreshed: the three fixed-upstream workarounds marked reverted; classrefdtype sites reverted with the #8588 comment posted.
- `recipes/uvm-on-verilator.md` intro reworded (`e.g.` -> `such as`) to stop the `skills-drift-check` `first_sentence()` false positive; the generated SKILL.md description refreshed to match.

## 2026-12-14: stream_reg functional coverage bring-up (three layers)

- Coverage targets in `stream_reg_sim.core`: `sim` unchanged; `sim_cov` (`--coverage`) and `sim_cov_user` (`--coverage-user`) via `<<: *sim_target` merges (FuseSoC deep-merges `tools`, each variant appends only its flag); `lint` gained `--coverage-user`.
- Ungated `DV_FCOV_DISABLE_CP` in the vendored `dv_fcov_macros.svh`: the `` `ifdef VERILATOR `` arm was stale, the fork supports covergroups. `DV_FCOV_*` macros are live for the first time.
- `stream_reg_cov_if` (new): functional-coverage interface bound into `stream_reg` via `stream_reg_cov_bind` (`bind stream_reg stream_reg_cov_if u_stream_reg_cov_if (.*)`, internals referenced hierarchically `stream_reg.reg_q.*`; instantiated `stream_reg_cov_bind u_stream_reg_cov_bind()` in `tb.sv`; own core `ganoam:dv:stream_reg_cov`). Matches the upstream `dv/cov/` lane (`<ip>_cov_if` + `<ip>_cov_bind` + `<ip>_cov.core`); `dv/sva/stream_reg_bind` stays assertion-only. Covergroups instantiated via `DV_FCOV_INSTANTIATE_CG(..., $test$plusargs("en_cov"), ...)`; `state_cg` (occupancy bins + named transitions + `illegal_bins` on 2'b10 + `state_io_cross` cross of fill state x each interface's {valid,ready}, with `illegal_bins` on the cells reachable only through an RTL bug (upstream convention: documentation, not check; checking lives in scoreboard/RTL assertions; DVCodingStyle-compliant since no hit-needs-failure requirement) and `wrsrc_cg` (direct/flow/move write source); a `final` block reports `get_inst_coverage()`.
- `stream_env_cov` filled: `stream_item_cg` at package scope (data corner flags + low-byte spread), one instance per direction, sampled in `write_stream_{in,out}` off new `uvm_analysis_imp`s; `stream_env::connect_phase` fans the monitor analysis ports out to them under `cfg.en_cov`. `stream_reg_cov` stays a thin subclass.
- Fork findings (covergroup support): a comma-declaration of two cg-typed handles fails type resolution, declare one per line; `--coverage` did not auto-extract `stream_reg`'s packed-struct `{a,b}`-case FSM (0 fsm points in the .dat), so the named bins are hand-written by necessity, not choice.
  Corrected interpretation: the "class-scope covergroup name is not a usable type" error is spec-correct per LRM 19.4 (embedded cg name is an instance variable of an anonymous type; multiple instances are illegal), not a fork gap; package-scope declaration + member handles (same as `push_pull_agent_cov`) is the only legal way to get multiple instances. Open adjacent upstream gap: coverpoints referencing enclosing-class members / cg-with-args in classes (verilator#7853).
- Fork finding (upward references): bare unanchored names inside a bound unit (or any instance) do not resolve against the enclosing instance scope (`%Error: Can't find definition of variable`); anchored forms per IEEE 23.8 all work (`<modname>.<sig>`, `<inst>.<sig>`, incl. struct-member descent).
  Bind-independent, cataloged as `vlt-debug/bare-upward-ref` with a report draft; upstream cov_ifs are unaffected since they always anchor (`u_csrng_core.*`, `entropy_src.*`).
- Results (`+UVM_TESTNAME=stream_reg_base_test +UVM_TEST_SEQ=stream_reg_base_vseq +en_cov=1`, num_trans=10): state_cg 98% (cp_state/cp_trans/cp_*_hs all 100%, state_io_cross 9/10 achievable cells); wrsrc_cg 75% (`flow` unhit). The single state_io_cross hole `<loaded,xfer,drain>` is the same physical event as `wrsrc_cg.flow` (flow-through under load): two independent covergroups corroborate the one real stimulus hole. stream_item_cg 4.69%, agent `valid_ready_cg` 100%. `verilator_coverage --report hier` reads the .dat.
- `stream_reg_testplan.hjson` covergroups section filled with the real names; `doc/dv/coverage.md` is the generated tracking doc; `.gitignore` gained `coverage.dat`.
- Note: `stream_reg_smoke_vseq` is still a `FIXME` stub (its body raises `uvm_error`); `stream_reg_common_vseq` has an empty body; real traffic comes from `stream_reg_base_vseq` inheriting `stream_base_vseq::body()`.

## 2026-12-15 [inferred from git log]: DVNamingConventions created, ROADMAP renamed

- snippet: `DVNamingConventions.md` created and made binding alongside `DVCodingStyle.md` (distilled DV naming layer; TLM and coverage constructs distilled so far).
- snippet: `ROADMAP.md` renamed Phase -> Workstream and gained coverage details.
- snippet: `.devin/` added to `.gitignore`.

## 2026-12-16: README layout + attribution collapsed

- owner reworked the top table into a single `Repo Layout` table (`Path | Content | Original Source`): a generic `hw/ip/<name>/` row plus the canonical per-IP subdirectory list, completed against the real OT layout in `~/code/opentitan` (`rtl`, `data`, `doc`, `dv/{env,sva,cov,tests}`, `lint`, `pre_dv`, plus repo-local `pure_uvm`).
- Attribution section collapsed to the legal boilerplate (lowRISC credit, `NOTICE`/`LICENSES/`, Apache-2.0 original work, the `DVCodingStyle.md` CC-BY exception); the heavy per-path description table was dropped in favor of `git log`, since vendored history is preserved.
  The `Import history` index stayed (restored at the end under Attribution): upstream SHA per import batch is the one datum git log doesn't answer cleanly.
- AGENTS.md: the keep-true duty retargeted from "attribution table" to the Repo Layout table's `Original Source` column.
