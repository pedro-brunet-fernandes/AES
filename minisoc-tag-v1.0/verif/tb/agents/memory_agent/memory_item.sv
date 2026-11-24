class memory_item extends uvm_sequence_item;
  `uvm_object_utils(memory_item)
  bit write;
  bit [9:0] addr;
  bit [31:0] data;
  logic [31:0] read_data;
  function new(string name="memory_item"); super.new(name); endfunction
endclass