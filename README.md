# hw-commons - Design Verification Methodology, Infrastructure and IP library

A reusable DV **methodology + infrastructure + primitive-IP library**, built as an **independent framework on top of the lowRISC/OpenTitan baseline.**

- Aims to provide a project-independent library of fully verified IP
- Uses open-source tools only (OpenTitan uses vcs simulator, we will try to use verilator)

---

## Repo Organization

| Path | Content | Original Source |
|---|---|---|
| `hw/dv/sv/` | generic UVM agents, scoreboard, RAL bases, `csr_utils`, `common_ifs` | lowrisc/opentitan  |
| `util/reggen`, `util/uvmdvgen` | register + env generators | lowrisc/opentitan |
| `doc/contributing/dv/` | methodology documents | lowrisc/opentitan |
| `DVCodingStyle.md` | DV style guide, binding on authored DV code | lowRISC/style-guides |
| `hw/ip/<name>/` | per-IP main directory | mixed |
| `./rtl` | IP RTL | mixed |
| `./data` | hjson specs: register spec + `<ip>_testplan.hjson` | mixed |
| `./doc` | IP documentation (`doc/dv/` holds DV docs) | mixed |
| `./dv` | OT-generated env + hand edits | mixed |
| `./dv/env` | env pkg, agents, `seq_lib` | mixed |
| `./dv/sva` | bound assertions (`<ip>_bind`) | mixed |
| `./dv/cov` | bound functional coverage (`<ip>_cov_if` + `_cov_bind`) | mixed |
| `./dv/tests` | test cores | mixed |
| `./lint` | lint waivers/config | mixed |
| `./pre_dv` | ad-hoc TB | mixed |
| `./pure_uvm` | hand-rolled UVM bench (pilot IP only) | ganoam |
| `vlt-debug/` | Verilator bug repros + workaround docs | ganoam|
| `deps/scripts` | git hooks + utilities (submodule) | ganoam |
| `deps/workflows` | agent workflow docs (submodule) | ganoam |
| `deps/uvm-verilator` | UVM-on-Verilator port (submodule) | chipsalliance/uvm-verilator |

Vendored subtrees keep their full upstream history.
Consult `git log` for detailed provenance.

---
## Why it exists: For me, to learn.

- Verification has not been taught in enough detail for my taste.
- So I am building this project to teach myself.
- Potentially to be useful, one day.
---
## The plan

- ✔ **Baseline**:  lowRISC methodology, libraries, generators vendored; FuseSoC + Verilator flow up, scratch benches running
- ▸ **Pilot**: `stream_reg`
    - ✔ Pure-UVM testbench running
    - ✔ First module to exercise the opentitan flow
        - refine verification methods:
            - ✔ coverage collection
    - Test verilator maturity, [find bugs](https://github.com/verilator/verilator/issues?q=is%3Aissue+author%3Aganoam), [fixes](https://github.com/verilator/verilator/pulls?q=is%3Apr+author%3Aganoam), and workarounds
        - report remaining bugs in vlt-debug
- → **Grow the library**:
    - Explore and exercise and opentitan frameworks, improve verilator compatibilities
    - Not yet used: `mem_model`, `csr_utils`, RAL layers.
- → **Consolidate Guides and Instructions**:
    - Make it easy for people to find their way
    - Encourage other engineers to use and contribute


## Getting Started

Clone this repository including its submodules (`git clone --recursive`, or `git submodule update --init` in an existing clone).
The submodule in `deps/uvm-verilator` provides the UVM package required by the UVM testbenches.
`deps/scripts` provides git utility scripts and hooks.
`deps/workflows` provides the shared agent workflow docs (rules, recipes, tricks).

Once per clone, run the hook setup to point git at the hooks shipped in `deps/scripts/git-hooks/`:

```console
$ deps/scripts/git-util/setup-git-hooks.sh
```

This sets `core.hooksPath` relative to the repo root, so submodule updates refresh the hooks automatically.
If the submodule is not checked out, the hooks silently do not run.

Install FuseSoC and edalize into a Python virtual environment:

```console
$ python3 -m venv .venv
$ source .venv/bin/activate
$ pip install fusesoc edalize
```

Install Verilator separately, as described in https://verilator.org.
Make sure to build from source using the most recent upstream master branch.

Then run one of the Verilator testbenches, e.g. the ad-hoc `stream_reg` testbench (builds and runs, ends with `TEST PASSED`):

```console
$ fusesoc --cores-root=. run --target=sim ganoam:pre_dv:stream_reg_tb
```

or the pure-UVM `stream_reg` testbench (requires the `deps/uvm-verilator` submodule):

```console
$ fusesoc --cores-root=. run --target=sim ganoam:uvm_pure:stream_reg_tb
```

> [!WARNING]
> For the time being, I do not expect outside contributers.
> Breaking changes and git history rewrites are possible at any time.

## Attribution

The content of this repo heavily builds upon, and is in many cases directly taken from [lowRISC](https://github.com/lowRISC) repositories (lowRISC contributors: see `NOTICE` and the license texts in `LICENSES/`).
Original work in this repository is Apache-2.0; imported parts keep their upstream license (all Apache-2.0 except `DVCodingStyle.md`, CC-BY-4.0).

### Import history

Running index of vendored imports: `git filter-repo` rounds merged with `--allow-unrelated-histories` (later flattened by rebase).
The upstream SHA is the tip of the filtered history: the newest upstream commit touching the imported paths at import time.
Add a row for each new import.

| Import date | Source repository | Upstream SHA | Imported paths |
|-------------|-------------------|--------------|----------------|
| 2026-11-04 | [lowRISC/opentitan](https://github.com/lowRISC/opentitan) | [`9a6a31d`](https://github.com/lowRISC/opentitan/commit/9a6a31d0430709e4b97b1268232533af9827b244) | `hw/ip/prim` |
| 2026-11-04 | [lowRISC/opentitan](https://github.com/lowRISC/opentitan) | [`531b4bd`](https://github.com/lowRISC/opentitan/commit/531b4bd99bc6ff124b08a000f120e417eecdef80) | `doc/`, `hw/dv/sv/{common_ifs,dv_base_agent,mem_model,push_pull_agent}`, `hw/ip/prim_generic`, `util/uvmdvgen` |
| 2026-11-04 | [lowRISC/style-guides](https://github.com/lowRISC/style-guides) | [`735d911`](https://github.com/lowRISC/style-guides/commit/735d9112220033467e930b9afff250f76794a6fd) | `DVCodingStyle.md` |
| 2026-11-05 | [lowRISC/opentitan](https://github.com/lowRISC/opentitan) | [`eca6e35`](https://github.com/lowRISC/opentitan/commit/eca6e356681128b84276e7b2c5b31f49e724feb6) | `hw/dv/sv/{bus_params_pkg,dv_lib,dv_utils,scoreboard,str_utils}`, `hw/dv/tools/ralgen` |
| 2026-11-05 | [lowRISC/opentitan](https://github.com/lowRISC/opentitan) | [`8b74538`](https://github.com/lowRISC/opentitan/commit/8b745386bce195f5a0d4b7b781d2a457ad43b494) | `util/reggen` |
| 2026-11-06 | [lowRISC/opentitan](https://github.com/lowRISC/opentitan) | [`d87f8dc`](https://github.com/lowRISC/opentitan/commit/d87f8dca16128e729442251d894dffc9496f48b4) | `hw/dv/sv/{csr_utils,dv_base_reg}` |
| 2026-11-06 | [lowRISC/opentitan](https://github.com/lowRISC/opentitan) | [`3e8d137`](https://github.com/lowRISC/opentitan/commit/3e8d137fa29ce026b0365dcfb8c622aeada39a4d) | `hw/ip/tlul` |
| 2026-11-08 | [lowRISC/opentitan](https://github.com/lowRISC/opentitan) | [`e5dcea7`](https://github.com/lowRISC/opentitan/commit/e5dcea7e552c6dcbda5f79a3c107431f116d5267) | `hw/lint`, `hw/check_tool_requirements.*` |
| 2026-11-08 | [lowRISC/opentitan](https://github.com/lowRISC/opentitan) | [`dd5aa7f`](https://github.com/lowRISC/opentitan/commit/dd5aa7f65f1503c352adcde627aae537eadd7f36) | `hw/tool_requirements.py` |
