class aes_actual_block extends uvm_sequence_item;
  `uvm_object_utils(aes_actual_block)

  int unsigned index;
  bit [2:0] mode;
  bit decrypt;
  logic [127:0] data;

  function new(string name = "aes_actual_block");
    super.new(name);
  endfunction
endclass