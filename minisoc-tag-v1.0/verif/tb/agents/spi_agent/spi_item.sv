class spi_item extends uvm_sequence_item;
  `uvm_object_utils(spi_item)
  bit [39:0] tx;
  logic [39:0] rx;
  function new(string name="spi_item"); super.new(name); endfunction
endclass
