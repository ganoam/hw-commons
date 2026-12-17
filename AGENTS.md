# AGENTS.md: notes for anyone working in this repo

Generic binding rules and operating workflow live in `~/workspaceconfig/deps/workflows/agents/` (`rules.md`, `workflow.md`) and the prose style guide `~/workspaceconfig/deps/workflows/MdStyle.md`; all apply in full here.
Resolve them through the checkout chain: `~/workspaceconfig/deps/workflows`, then `deps/workflows` in this repo, then `../workflows` for dependency checkouts; if none exists, warn the owner and prompt them to clone the workflows repo.
This file holds only repo-specific guidance.
Keep it current per the shared rules.

## What this is

A learning project with an ambition beyond itself: an OpenTitan-style (lowRISC) UVM verification methodology + infrastructure + IP library, ported to run on fully open-source tools (Verilator plus the `uvm-verilator` UVM port) instead of VCS.
It started as self-teaching ("For me, to learn") but is meant to become useful to the community: reusable verification infrastructure others can pick up, not a one-person experiment.

That ambition shapes how work is done here:

- **Everything is written for an outside reader.**
  Code and docs must be clean, reusable, sustainable, maintainable, extensible, not clever shortcuts that only work in this tree.
- **Every binding decision gets documented somewhere**: doc roles per `deps/workflows/agents/workflow.md` (layering).
  Repo-specific addition: `vlt-debug/WORKAROUNDS.md` indexes reversible workarounds.

Docs: `README.md` (charter + repo-layout/source table), `ROADMAP.md` (port phases + IP-level roadmap; absorbed the old planning docs), `DEVLOG.md` (chronology).

## Repo-specific rules

- **Minimal changes to vendored files.**
  "You may modify the sv files in the repo, but try to touch as little as possible."
- **Never file upstream reports.**
  Verilator bug reports and PRs (this repo or `deps/uvm-verilator`): draft for review, owner posts personally.
  Doubly important here: history rewrites happen and the vendored-vs-authored boundary must be reviewed by a human.
- **Reversible workarounds only.**
  Every Verilator workaround must be revertible when the upstream bug is fixed: tag it `VLT-WORKAROUND`, show the intended code, register it in `vlt-debug/WORKAROUNDS.md`.
- `DVCodingStyle.md` (root, vendored lowRISC DV style guide): binding on all authored DV code.
  `DVNamingConventions.md` (root): binding DV naming layer one below it, current and future.
- Commit style: `[area] short lowercase summary` (see `git log`).
  Git history may be rewritten (README warns of force-pushes); vendored history is preserved via `git filter-repo` merges.
- `DEVLOG.md`: dated sections, newest at the bottom
- README upkeep specifics: the **Repo Layout table's `Original Source` column** must stay true.
  Add/adjust a row when vendoring new subtrees or adding authored components; per-path provenance detail lives in `git log`, not the README.
  New vendored imports also get a row in the `Import history` table (date, upstream SHA, imported paths).
  Cross-check `ROADMAP.md` checkboxes when milestones land.
- This file holds permanent rules and conventions only.
  No status, in-flight work, per-bug data, or design rationale: those live in README/ROADMAP/DEVLOG and the per-directory docs they point to.
- Non-obvious tool/command knowledge does NOT go in this repo.
  It lives in `deps/workflows/tricks/` (style rules: `agents/workflow.md`).

## Reusable workflows

`deps/workflows/recipes/` documents reusable detailed workflows (vendoring, upstream bug handling, deps management, ...).
When a task falls under one, read and follow it; the prose targets human readers but the content binds agents too.

Project-local recipes live in `recipes/` here and layer on top: `dv-library-extraction.md` (generalizing a testbench into reusable parameterized infra), `uvm-on-verilator.md` (porting UVM envs to Verilator: known limits, triage order).
Plus `vlt-debug/WORKAROUNDS.md` (reversible-workaround registry, convention below).

## Branching: public `main` vs. `private`

This repo runs the git-privacy workflow: `deps/workflows/recipes/git-privacy.md` (model, `.gitprivate` semantics, `publish.sh` mechanics, graduation recipe).
Local instance:

- `origin` = public GitHub repo (`main`); private mirror = `mirror` (`hw-commons-private`); `private` branch tracks `mirror/private` and is a superset of `main`.
  Day-to-day work happens on `private`.
- Private files in `.gitprivate` here: `BACKLOG.md` (invisible to all other docs) plus `.gitprivate` itself.
  The setup-script tombstones were dropped once publish-root markers made them unnecessary.
- Tooling: `deps/scripts` submodule (`git-hooks/` guards via `core.hooksPath`; `git-util/` ships `publish.sh`, `bump.sh`, `setup-git-hooks.sh`).
  Hooks installed once per clone.

## Workaround convention (established, use it)

Every source workaround is tagged in place:

```
// VLT-WORKAROUND(<bug-id>): <what it does>
// Intended: <the code that would be written without the bug>
```

`<bug-id>` names a directory under `vlt-debug/` (README + minimal repros + real-filelist rig).
Find all sites: `grep -rn "VLT-WORKAROUND" hw/`.
The reversal-tracking index is **`vlt-debug/WORKAROUNDS.md`**: update it when adding/removing a site.
Do NOT tag `` `ifdef VERILATOR `` feature gates or `/* verilator lint_off */` pragmas: those are legitimate platform gates, not workarounds to revert.

## Layout: vendored vs. authored

The README Repo Layout table's `Original Source` column is authoritative at path granularity for what is vendored vs. authored; `git log` holds the detailed upstream provenance.

`deps/uvm-verilator/` is a git submodule, a fork of the Accellera IEEE 1800.2 UVM kit adapted for Verilator.
**Version skew matters**: OT code is written against UVM 1.2 idioms; the port is 1800.2-2020 with lazily-initialized `phase_done` objections (prefer a compat layer in the fork over patching vendored files).

## Toolchain and build

- FuseSoC: `/home/ng/workspaceconfig/envs/main/bin/fusesoc` (2.4.8.dev15+g2ed5d3364); edalize 0.6.9.dev33; Python 3.14.
- Verilator: `/home/ng/workspaceconfig/deps/verilator/bin/verilator`, **the owner's source-built fork** (5.055 devel v5.054-582-g3b026d650) carrying the uvm-verilator port, NOT a release.
  That checkout has its own `AGENTS.md` + `src/AGENTS.md`: read them before touching it.
- `mold` linker speeds builds; `-CFLAGS -O0`, `-skip-identical`, `-j 16`, ccache are already configured.
  FST dumping: `--trace-fst --trace-structs`.
  `--vpi` is required by UVM (`uvm_hdl_*`, `uvm_cmdline_processor`).
  `+define+UVM` set in the sim core.

```console
$ git submodule update --init
$ fusesoc --cores-root=. run --target=sim  ganoam:pre_dv:stream_reg_tb     # ad-hoc TB (TEST PASSED)
$ fusesoc --cores-root=. run --target=sim  ganoam:uvm_pure:stream_reg_tb   # hand-rolled UVM
$ fusesoc --cores-root=. run --target=sim  ganoam:dv:stream_reg_sim:0.1   # OT-style env
$ fusesoc --cores-root=. run --target=lint --setup --build ganoam:dv:stream_reg_sim:0.1  # fast verilation check only
```

Build artifacts: `build/ganoam_dv_stream_reg_sim_0.1/{lint,sim}-verilator`.

## Where state lives

- `vlt-debug/`: the Verilator bug catalog: per-bug dir with README (trigger analysis), `repros/`, `rig/`; `WORKAROUNDS.md` is the site registry.
- `ROADMAP.md`: workstream status, known platform limitations (Workstream 3), next benches.
- `DEVLOG.md`: chronology, including workaround add/remove history.
- Design rationale and binding decisions for a piece of code live in READMEs colocated with that code.
