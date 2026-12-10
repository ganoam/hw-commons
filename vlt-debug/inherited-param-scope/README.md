# Verilator bug: inherited type param unusable as `::` scope under explicit base specialization

Fork: `Verilator 5.055 devel rev v5.054-65-g4dece87d7` (`~/workspaceconfig/deps/verilator`, uvm-verilator port)
Re-verified on `v5.054-582-g3b026d650`: still present (all FAIL repros unchanged); the adjacent #6814 shape (`param_arg.sv`) is fixed upstream.
Trigger re-characterized 2026-12-10 on the same rev: the failure is transitive through concrete subclasses, the concrete derived name `e::` cannot reach the param either, and the `B#(args)::P` spelling silently binds the parameter's declared default (its earlier "PASS" was vacuous).

Found while fixing `dv_base_agent.sv:82` for the sim build: the intended spelling `MONITOR_T::REQ_ITEM_T` inside `push_pull_agent` (a subclass whose base is explicitly specialized) cannot be expressed.

## Trigger

A type parameter whose binding passed through a `#(...)` specialization cannot serve as the scope of `::` in a *type* context (`P::member_type`):

```systemverilog
class mon;
  typedef int ITEM_T;
endclass
class base #(type MONITOR_T = mon);
  MONITOR_T m;
endclass
class bad extends base #(mon);
  typedef MONITOR_T::ITEM_T item_t;   // %Error: 'MONITOR_T' not found
  item_t x;
endclass
```

```
%Error: Package/class for 'class/package reference' not found: 'MONITOR_T'
```

Not a binding problem: positional vs named binding and concrete vs parameter-reference bindings all fail identically (`named_bind.sv`, `param_ref_bind.sv`).
The taint is transitive: once a param's binding passed through `#(...)`, no spelling can use it as a `::` scope.
The bare inherited name inside the specializing subclass (`repro.sv`), the concrete specialized derived name from inside or outside (`e_scope.sv`), and a subclass whose own base is concrete and unspecialized (`through_concrete.sv`, `f extends e`) all fail with the same error.

## Resolution map (all verified on `v5.054-582-g3b026d650`)

| Spelling | Result | Repro |
|---|---|---|
| `MONITOR_T::ITEM_T`, bare inherited name in a specialized subclass | **%Error: 'MONITOR_T' not found** | `repro.sv` |
| `e::MONITOR_T::REQ_ITEM_T`, concrete specialized derived name | same error | `e_scope.sv` |
| `MONITOR_T::` in `f extends e` (own base concrete) | same error, taint is transitive | `through_concrete.sv` |
| `base::MONITOR_T::REQ_ITEM_T` | resolves the DEFAULT binding: correct, `base` is the generic name | `trap_default_scope.sv` |
| `base#(empty)::MONITOR_T::REQ_ITEM_T` | resolves the DEFAULT binding: silently wrong, should be `empty` | `spec_scope_misbind.sv` |
| `extends base` without `#(...)` + `MONITOR_T::ITEM_T` | clean: specialization is the trigger | `ctrl_default.sv` |
| same-class `T::ITEM_T` | clean | `ctrl_own_param.sv` |
| own-param `::` typedef inherited by a specialized subclass | clean | `ctrl_own_param_inherited.sv` |
| own `MONITOR_T` param shadows inherited | clean | `shadow.sv` |
| plain use `MONITOR_T m2; bit[W-1:0] v;` | clean | `ctrl_plain.sv` |
| method call `MONITOR_T::f()` | clean: different resolution path | `ctrl_method.sv` |
| concrete bound class `empty::REQ_ITEM_T` | clean: the sound spelling | real code uses `push_pull_monitor#(..)::` |

So ordinary name lookup reaches inherited params under explicit specialization fine; only the `X::type_member` package/class-scope lookup path fails.
Method calls (`X::f()`) take a different resolution path and work.
A consistent mechanism covers every row: `::`-scope resolution resolves type parameters on the generic class declaration and ignores specialization bindings, so param-name spellings fail to find the param while `B::`/`B#(args)::` spellings find it with its declared default.

## Trap: spellings that resolve the DEFAULT binding

`base::MONITOR_T` resolves the parameter in the *generic* class, i.e. its default binding.
That is correct semantics, not a defect: an unspecialized parameterized-class name denotes the default specialization, and `e extends base #(empty)` binds `e`'s inherited param without retargeting the global name `base`.
It is a trap only for intent: a programmer meaning "the param my base was specialized with" silently gets `mon::REQ_ITEM_T` and a clean compile (`trap_default_scope.sv`, compiles even though `empty` has no `REQ_ITEM_T`).
The spellings that would express the intent are exactly the ones the bug rejects: `MONITOR_T::REQ_ITEM_T` and `e::MONITOR_T::REQ_ITEM_T`.

`base#(empty)::MONITOR_T` looks like the fix and is not: the `#(empty)` specialization is ignored and the result is again the default `mon` (`spec_scope_misbind.sv`, verified with a `$bits` discriminator: 32 bits where `empty` would give 8).
`ctrl_spec_scope.sv` passed only because its argument `mon` equals the default: it never witnessed the binding.
Never use `B::P::member` or `B#(args)::P::member` as the workaround: both bind the default.

## Workaround

Spell the member type through the concrete bound class:

```systemverilog
typedef mon::ITEM_T item_t;   // concrete bound class
```

NOT `base #(mon)::MONITOR_T::ITEM_T`: it resolves but silently binds the default (see the trap above).
In the real code (`push_pull_agent extends dv_reactive_agent#(.MONITOR_T(push_pull_monitor#(HostDataWidth,DeviceDataWidth)), ...)`), the desired `MONITOR_T::REQ_ITEM_T` must be written `push_pull_monitor#(HostDataWidth,DeviceDataWidth)::REQ_ITEM_T`.

## Upstream

Related, probably the same mechanism (inherited params under an explicitly specialized base not resolving in derived scope):

- **verilator/verilator#6814** (closed 2026-11, fixed): inherited type params used as `#(...)` arguments in the derived class (`extends drv#(my_item)` + `port#(REQ,RSP)` member) fails with `Parameter type pin value isn't a type` + `PARSEREF` internal error.
  Reproduced on this fork (`param_arg.sv`): now passes.
- **#5833** (closed 2026-10 as not planned): `BUSTYPE::type_id` through a type param, same `::`-through-param family; the exact case still fails upstream, deprioritized once its UVM sponsor case started working.
  kbieganski's analysis there (LinkDot links through the default parameter; default instances survive past V3Param) matches the resolution map observed here.
- **#7000** (closed, fixed): `X::td_t` typedef access through a forwarded type param (interfaces).

Could not find an upstream report of this exact shape (param-as-`::`-scope vs explicit spec): filed as [verilator/verilator#9569](https://github.com/verilator/verilator/issues/9569) on 2026-12-10 (submitted text: `report.md`).
Every previously-filed cousin is fixed as of v5.054-582.

## Repro index (`repros/`)

Run each: `verilator --lint-only <file> --top-module tb` (no `--timing` needed)

| File | Result | Tests |
|---|---|---|
| `repro.sv` | **FAIL** | minimal: `extends base#(mon)` + `MONITOR_T::ITEM_T` |
| `named_bind.sv` | FAIL | named binding `#(.MONITOR_T(mon))`, same |
| `param_ref_bind.sv` | FAIL | bound to a param ref `#(M2)`, binding irrelevant |
| `two_level.sv` | FAIL | redeclare+forward chain, the real dv-agent shape |
| `e_scope.sv` | FAIL | `e::MONITOR_T::` concrete specialized name can't reach the param |
| `through_concrete.sv` | FAIL | `f extends e` (concrete base): the taint is transitive |
| `spec_scope_misbind.sv` | clean, wrong binding | `base#(alt_mon)::P::` silently binds DEFAULT (`$bits` check) |
| `param_arg.sv` | clean | #6814 shape: params as `#()` args, fixed upstream on v5.054-582 |
| `ctrl_default.sv` | clean | `extends base` (no spec), same typedef works |
| `ctrl_spec_scope.sv` | clean, vacuous | `B#(mon)::P::` resolves, but arg == default: no binding signal |
| `ctrl_plain.sv` | clean | `MONITOR_T m;`, `[W-1:0]`, ordinary use resolves |
| `ctrl_method.sv` | clean | `MONITOR_T::f()`, method path unaffected |
| `ctrl_own_param.sv` | clean | same-class `T::ITEM_T`, never affected |
| `ctrl_own_param_inherited.sv` | clean | own-param `::` typedef inherited by specialized subclass |
| `shadow.sv` | clean | own `MONITOR_T` param shadows inherited |
| `trap_default_scope.sv` | clean | `base::MONITOR_T` = DEFAULT binding: correct generic-name semantics, wrong intent |

## Using the rig

```shell
cd vlt-debug/inherited-param-scope/rig
verilator --lint-only +define+UVM -f min.vc --top-module min_tb
```

- `min.vc`: same real lint filelist as `../classrefdtype/rig` (uvm-verilator + opentitan dv libs + push_pull).
  Paths are `../../../…`: **the rig must stay 3 levels below the repo root**.
- `min_tb.sv`: `probe` (FAIL: `MONITOR_T::REQ_ITEM_T` in a `push_pull_agent#(32,32)` subclass, the exact error above) and `probe_ok` (clean: `push_pull_monitor#(32,32)::REQ_ITEM_T`).
  Edit to bisect; comment out `probe` to check `probe_ok` alone.
- Expected: exactly one error, `min_tb.sv:16`.
- ~970 unrelated WIDTHTRUNC/WIDTHEXPAND warnings on v5.054-582 (the csr_utils "output automatic variable after timing control" errors are fixed upstream): filter with `grep "not found"`.

## Relevance to stream_reg_sim

The `connect()` workaround for the classrefdtype bug wants the *exact* type node a port was specialized with.
For monitor ports the natural spelling is `MONITOR_T::REQ_ITEM_T` / `MONITOR_T::RSP_ITEM_T`, which is fine inside `dv_reactive_agent` (own param) but unreachable in `push_pull_agent` (inherited param, spec'd base), hence `push_pull_agent.sv` spells it via `push_pull_monitor#(...)`.
