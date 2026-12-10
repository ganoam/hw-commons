// FAIL: the taint is transitive. 'f' extends 'e', a concrete class with no
// specialization wrapper on its own extends clause, yet MONITOR_T still
// can't serve as '::' scope: the param's binding passed through
// 'e extends base#(empty)' further up.
// The trigger is "the param was bound via #(...) somewhere in its resolution
// history", not "the lookup class's own extends clause is specialized".
class mon;
  typedef logic [31:0] REQ_ITEM_T;
endclass

class empty;
  typedef logic [7:0] REQ_ITEM_T;
endclass

class base #(type MONITOR_T = mon);
  MONITOR_T m;
endclass

class e extends base #(empty);
endclass

class f extends e;
  typedef MONITOR_T::REQ_ITEM_T req_item_t;
  req_item_t x;
endclass

module tb;
  f v;
  initial v = new();
endmodule
