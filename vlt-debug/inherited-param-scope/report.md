# Inherited type param unusable as `::` scope under explicit base specialization

Filed upstream as [verilator/verilator#9569](https://github.com/verilator/verilator/issues/9569) on 2026-12-10; this file keeps the submitted text.

## Description

A type parameter inherited from an explicitly specialized base class cannot serve as the scope of `::` to name a member type.
The parameter name is looked up as a package/class and not found.

## Minimal Reproducer

### Failing examples
- Compile error: `FAIL: %Error: Package/class for 'class/package reference' not found: 'MONITOR_T'`

```systemverilog
class mon;
  typedef int ITEM_T;
endclass

class base #(type MONITOR_T = mon);
  MONITOR_T m;
endclass

// variations of extended class declarations: all failing
class bad extends base #(mon);                 // variation: named bind, FAIL
// class bad extends base #(.MONITOR_T(mon));     // variation: named bind, FAIL
// class bad #(type M2 = mon) extends base #(M2); // variation: cascade type param, FAIL

  typedef MONITOR_T mon_t;               // OK: direct reference to type param
  typedef MONITOR_T::ITEM_T item_t;      // FAIL (variation): reference to inherited type through bare type param
  // typedef bad::MONITOR_T::ITEM_T item_t; // FAIL (variation): reference type param through self-reference
  item_t x;
endclass

module tb;
  bad b;
  initial b = new();
endmodule

// Actual output:
// %Error: ../repros/repro.sv:13:11: Package/class for 'class/package reference' not found: 'MONITOR_T'
//    13 |   typedef MONITOR_T::ITEM_T item_t;
//       |           ^~~~~~~~~
//         ... See the manual at https://verilator.org/verilator_doc.html?v=5.055 for more assistance.
// %Error: Exiting due to 1 error(s)

// Expected output:
// clean compile.
```

- SILENT wrong binding: Compiles without error. Instantiation resolves typedef carried by explicit specialization class to default specialization

```systemverilog
class mon;
  typedef logic [31:0] REQ_ITEM_T;
endclass

class alt_mon;
  typedef logic [7:0] REQ_ITEM_T;
endclass

class base #(type MONITOR_T = mon);
  MONITOR_T m;
endclass

class e extends base #(alt_mon);
  typedef base#(alt_mon)::MONITOR_T::REQ_ITEM_T req_item_t;
endclass

module tb;
  e v;
  localparam int W = $bits(e::req_item_t);
  if (W != 8) $error("base#(alt_mon)::MONITOR_T bound to DEFAULT binding (W=%0d)", W);
  initial v = new();
endmodule

// Actual output:
// %Warning-USERERROR: ../repros/spec_scope_misbind.sv:26:15: base#(alt_mon)::MONITOR_T bound to DEFAULT binding (W=32)

// Expected output:
// clean compile. (base#(alt_mon)::MONITOR_T correctly bound to alt_mon)

```

### Passing examples

- Using default specialization
```systemverilog
class mon;
  typedef int ITEM_T;
endclass

class base #(type MONITOR_T = mon);
  MONITOR_T m;
endclass

// OK; extends without specialization
class ok extends base;
  typedef MONITOR_T::ITEM_T item_t;
  item_t x;
endclass

module tb;
  ok b;
  initial b = new();
endmodule
```
- Type parameter in base class (no `extends`)

```systemverilog
class mon;
  typedef int ITEM_T;
endclass

class ok #(type T = mon);
  typedef T::ITEM_T item_t;
  item_t x;
endclass

module tb;
  ok b;
  initial b = new();
endmodule

```
- Type parameter renamed in base class

```systemverilog
class mon;
  typedef int ITEM_T;
endclass

class base #(type T = mon);
  typedef T::ITEM_T item_t;
endclass

class ok extends base #(mon);
  item_t x;
endclass

module tb;
  ok b;
  initial b = new();
endmodule
```
- Direct utilization of type params; no `::` scoping through them

```systemverilog
class mon;
  typedef int ITEM_T;
endclass

class base #(type MONITOR_T = mon, parameter int W = 8);
  MONITOR_T m;
endclass

class ok extends base #(mon);
  MONITOR_T m2;        // inherited type param as a plain type: OK
  bit [W-1:0] v;       // inherited value param: OK
endclass

module tb;
  ok b;
  initial b = new();
endmodule
```
- Resolving through function call

```systemverilog
class mon;
  static function int f();
    return 1;
  endfunction
endclass

class base #(type MONITOR_T = mon);
  MONITOR_T m;
endclass

class ok extends base #(mon);
  function int g();
    return MONITOR_T::f();
  endfunction
endclass

module tb;
  ok b;
  initial b = new();
endmodule
```


## Original Context

Found experimenting with UVM libs on verilator: Specializing TLM analysis port in `agent` class with inherited `MONITOR_T::ITEM_T`.
AI assisted Bug isolation: [here](ganoam/hw-commons/vlt-debug/inherited-param-scope)

## Related Issues

- verilator/verilator#6814 (fixed): inherited type params used as #(...) arguments faied with `%Error: Parameter type pin value isn't a type` and `Internal Error: AstNode is not of expected type, but instead has type 'PARSEREF'`
- verilator/verilator#7000 (fixed): similar symptoms, interface-specific.
- verilator/verilator#5833 (deferred): Looks to be the same problem, surfacing in uvm_object factory code.


## Environment

Verilator 5.055 devel rev v5.054-582-g3b026d650 on Ubuntu 26.04 (7.0.0-44-generic)
