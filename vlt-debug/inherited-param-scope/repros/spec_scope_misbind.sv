// SILENT WRONG BINDING (compiles, no error). The explicit-specialization
// spelling B#(args)::P::member IGNORES 'args': MONITOR_T resolves to its
// declared default 'mon', not the spelled 'empty'.
// Discriminator: mon::REQ_ITEM_T is 32 bits, empty::REQ_ITEM_T is 8.
// The $error below fires iff the typedef picked the default binding.
// ctrl_spec_scope.sv "passed" only because its argument equals the default.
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
