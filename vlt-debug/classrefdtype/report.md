# classrefdtype: comment on verilator/verilator#8588

The bug is tracked upstream as verilator/verilator#8588 (open, filed by a lowRISC collaborator, direct-assignment repro).
Owner posted the comment below on 2026-12-10, adding the `T::type_id::create` surface with a three-variant minimal reproducer.
All three variants verified on `v5.054-582-g3b026d650`: bare and `#(32)` fail with the identical-print CLASSREFDTYPE error, `#(32,32)` passes.

---

Submitted code (verbatim):
Reproduced on a recent build (`Verilator 5.055 devel rev v5.054-582-g3b026d650`).

Surfaced in UVM factory `T::type_id::create` call.
Equivalent minimal (UVM-free) reproducer:

```systemverilog
class factory #(type T);
  static function T create();
    return null;
  endfunction
endclass

class comp_c #(parameter int W = 32, parameter int D = W);
  typedef factory#(comp_c#(W, D)) type_id;
endclass

module tb;
  comp_c #(32, 32) c;
  initial begin
    c = comp_c::type_id::create();             // default specialization -> fails
    // c = comp_c#(32)::type_id::create();     // free parameter specialized, dependent parameter derived -> fails
    // c = comp_c#(32, 32)::type_id::create(); // both params explicit -> works
  end
endmodule
```
Result:
```
%Error: repro.sv:18:7: Assign RHS expects a CLASSREFDTYPE 'comp_c#(32,32)', got CLASSREFDTYPE 'comp_c#(32,32)'
                     : ... note: In instance 'tb'
   18 |     c = comp_c::type_id::create();
      |       ^
        ... See the manual at https://verilator.org/verilator_doc.html?v=5.055 for more assistance.
```

Verified on `v5.054-582-g3b026d650`: `comp_c#(32)::type_id::create()` produces the identical CLASSREFDTYPE error (no NONSTD, the ref is not bare); `comp_c#(32,32)::type_id::create()` compiles clean.
