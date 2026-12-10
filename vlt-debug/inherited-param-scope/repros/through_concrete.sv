// FAIL: the taint is transitive. 'f' extends 'e', a concrete class with no
// specialization wrapper on its own extends clause, yet MONITOR_T still
// can't serve as '::' scope: the param's binding passed through
// 'e extends base#(empty)' further up.
// The trigger is "the param was bound via #(...) somewhere in its resolution
// history", not "the lookup class's own extends clause is specialized".
class mon;
  typedef logic [31:0] REQ_ITEM_T;
endclass

class base #(type MONITOR_T = mon);
  MONITOR_T m;
endclass

class bad extends base #(mon);
  typedef MONITOR_T mon_t;
endclass


module tb;
  bad b;
  initial b = new();
endmodule
