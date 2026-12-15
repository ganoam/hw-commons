# Verilator bug: bare (unanchored) upward name references don't resolve

Fork: `Verilator 5.055 devel rev v5.054-582-g3b026d650` (`~/workspaceconfig/deps/verilator`, uvm-verilator port)

Found while restructuring `stream_reg` bound coverage into the upstream `dv/cov` lane: `stream_reg_cov_if` referenced `reg_q.in_data_valid` unqualified, relying on the bound unit being elaborated in the bind-target scope. `%Error: Can't find definition of variable`.

## Trigger

An unqualified (unanchored) name inside an instance resolves lexically (local scope → enclosing declarations → `$unit`) but is then never searched upward through the **instance** hierarchy. IEEE 1800-2017 23.8 upward name referencing applies to the leaf component too: a name unresolved in the declaration scope continues searching the scopes of instances above the referencing instance.

```systemverilog
module target(input logic clk);
  logic internal_sig;
endmodule

interface probe_if;
  initial $display("%b", internal_sig);   // legal: upward ref to target.internal_sig
endinterface

module binds;
  bind target probe_if u_probe_if ();
endmodule
```

```
%Error: Can't find definition of variable: 'internal_sig'
```

Not a `bind` problem: direct instantiation inside the target fails identically (`t_bind_scope_ctrl.v`). The gap is in plain name resolution, not bind machinery.

## Controls

Anchored upward references all work; only the *unanchored* form fails:

| Repro | Form | Result |
|---|---|---|
| `t_bind_scope.v` | bare `internal_sig` in bound interface AND bound module | FAIL x2 |
| `t_bind_scope_ctrl.v` | bare `internal_sig` in directly-instantiated units | FAIL x2 (bind-independent) |
| `t_upward_anchored.v` | `target.internal_sig` (module-name anchor), `u_child.child_sig` (instance-name anchor) | PASS |
| `t_upward_member.v` | `target.reg_q.a` (module anchor + struct member descent) | PASS |

Upstream cov_ifs are unaffected: they always anchor (`u_csrng_core.*` instance name, `entropy_src.*` module name).

## Diagnosis

`V3LinkDot.cpp` resolves dotted paths with an upward walk over cell scopes ("Move up and check cellname + modname"); plain `VarXRef` resolution walks only the lexical sym chain, so a name that lives in an enclosing *instance* is invisible. The upstream search also deliberately returns nullptr on `crossedCell && Var` in the dotted-middle path.

## Workaround

Anchor every upward reference (`<dut_modname>.<sig>` or `<child_inst>.<sig>`). No in-tree site: the anchored form is the upstream-conformant style anyway, so nothing to revert.

## Report draft

See `report.md`.
