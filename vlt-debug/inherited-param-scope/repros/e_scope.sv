// FAIL: the inherited param can't serve as '::' scope even through the
// concrete specialized class name. 'e' binds MONITOR_T to 'empty', so
// e::MONITOR_T::REQ_ITEM_T should denote empty::REQ_ITEM_T, but the ::-scope
// lookup still can't find the param. Same failure when spelled inside 'e'.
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

module tb;
  typedef e::MONITOR_T::REQ_ITEM_T t_t;
  t_t x;
  e v;
  initial v = new();
endmodule
