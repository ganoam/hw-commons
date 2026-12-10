// SILENT WRONG BINDING (compiles, no error): the explicit-specialization
// spelling B#(args)::P::member resolves the parameter's DEFAULT binding:
// 'mon' here, not the spelled 'alt_mon'.
// Discriminator: mon::REQ_ITEM_T is 32 bits, alt_mon::REQ_ITEM_T is 8; the
// $error fires iff the typedef picked the default (it does: W=32).
// The lookup is eager through the default and falls back to the
// specialization only on a miss: with 'mon' empty (no REQ_ITEM_T member) the
// same typedef binds 'alt_mon' correctly. ctrl_spec_scope.sv "passed" only
// because its argument equals the default.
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
