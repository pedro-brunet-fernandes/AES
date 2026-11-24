// Um quadro físico completo; as leituras de registradores são compostas pelo teste.
class spi_seq extends uvm_sequence #(spi_item);
  `uvm_object_utils(spi_seq)
  bit [39:0] tx;
  logic [39:0] rx;
  function new(string name="spi_seq"); super.new(name); endfunction
  task body();
    spi_item tr=spi_item::type_id::create("tr");
    start_item(tr); tr.tx=tx; finish_item(tr); rx=tr.rx;
  endtask
endclass
