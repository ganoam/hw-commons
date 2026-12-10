// PASS: correct resolution of what was spelled, wrong type for the intent.
// 'base::MONITOR_T' names the GENERIC class: an unspecialized parameterized
// class reference denotes the default specialization, so this is 'mon'
// ('mon::REQ_ITEM_T' = int). 'e extends base#(empty)' binds e's inherited
// param; it does not retarget the global name 'base'.
// A programmer meaning "the param my base was specialized with" gets the
// default binding with no error. But 'B#(args)::P::member' is NOT the fix
// either: it also binds the default (spec_scope_misbind.sv). The only sound
// spellings are the concrete bound class ('empty::REQ_ITEM_T') or an own
// (shadowing) param.
class mon;
  typedef int REQ_ITEM_T;
endclass

class empty;
endclass

class base #(type MONITOR_T = mon);
  MONITOR_T m;
endclass

class e extends base #(empty);
  typedef base::MONITOR_T::REQ_ITEM_T req_item_t;   // = mon::REQ_ITEM_T (!)
  req_item_t x;
endclass

module tb;
  e v;
  initial v = new();
endmodule
