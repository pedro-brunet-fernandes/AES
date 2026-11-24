// Uma operacao por execucao. O teste escolhe escrita/leitura, endereco e dado.
class memory_seq extends uvm_sequence #(memory_item);
  `uvm_object_utils(memory_seq)
  bit write;
  bit [9:0] addr;
  bit [31:0] data;
  logic [31:0] read_data;

  function new(string name="memory_seq"); super.new(name); endfunction

  task body();
    memory_item tr=memory_item::type_id::create("tr");
    start_item(tr);
    tr.write=write;
    tr.addr=addr;
    tr.data=data;
    finish_item(tr);
    // O driver atualiza o proprio item antes de chamar item_done().
    read_data=tr.read_data;
  endtask
endclass
