# Report draft: unanchored upward name references rejected

Status: draft for review; owner files personally.

## Title

Unanchored upward name references do not resolve ("Can't find definition of variable")

## Body

Verilator rejects unanchored upward name references with
`%Error: Can't find definition of variable`, while anchored forms of the same
reference work. Per IEEE 1800-2017 23.8, a name unresolved in the declaration
scope continues searching upward through the scopes of enclosing instances;
VCS and Xcelium resolve both forms.

Minimal reproducer (`t_bind_scope.v` in `vlt-debug/bare-upward-ref/repros/`):

```systemverilog
module target(input logic clk);
  logic internal_sig;
  always_ff @(posedge clk) internal_sig <= ~internal_sig;
endmodule

interface probe_if;
  initial $display("%b", internal_sig);  // upward ref to target.internal_sig
endmodule

module binds;
  bind target probe_if u_probe_if ();
endmodule
```

```
%Error: t_bind_scope.v:8:45: Can't find definition of variable: 'internal_sig'
```

Not bind-specific: the same reference in a unit instantiated directly inside
`target` fails identically (`t_bind_scope_ctrl.v`). The bound-unit case is the
real-world trigger: it is how OpenTitan-style `*_cov_if` coverage interfaces
reach DUT internals.

Anchored forms work (`t_upward_anchored.v`, `t_upward_member.v`):

- `target.internal_sig` (module-name anchor): PASS
- `u_child.child_sig` (instance-name anchor): PASS
- `target.reg_q.a` (module anchor + struct member): PASS

Verilator 5.055 devel rev v5.054-582-g3b026d650 (source build).
Command: `verilator --binary --timing -Wno-fatal t_bind_scope.v --top-module tb`.
