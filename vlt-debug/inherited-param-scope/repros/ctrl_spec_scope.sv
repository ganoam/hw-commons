// PASS, but vacuous as a binding check: the specialization argument 'mon'
// equals the parameter's declared default, so the result cannot distinguish
// "bound arg of the specialization" from "default binding". With a
// non-default argument this spelling silently binds the DEFAULT
// (spec_scope_misbind.sv). Kept only to show the B#(args)::P::member
// spelling parses and resolves.
class mon;
  typedef int ITEM_T;
endclass

class base #(type MONITOR_T = mon);
  MONITOR_T m;
endclass

class ok extends base #(mon);
  typedef base #(mon)::MONITOR_T::ITEM_T item_t;
  item_t x;
endclass

module tb;
  ok b;
  initial b = new();
endmodule
