class minisoc_memory_test extends minisoc_base_test;
  `uvm_component_utils(minisoc_memory_test)
  bit completed;
  int comparisons;

  function new(string name,uvm_component parent); super.new(name,parent); endfunction

  task write_mem(bit [9:0] addr, bit [31:0] data);
    memory_seq seq=memory_seq::type_id::create("write_seq");
    seq.write=1;
    seq.addr=addr;
    seq.data=data;
    seq.start(env.mem_agt.sequencer);
  endtask

  task expect_mem(bit [9:0] addr, bit [31:0] expected);
    memory_seq seq=memory_seq::type_id::create("read_seq");
    seq.write=0;
    seq.addr=addr;
    seq.start(env.mem_agt.sequencer);
    comparisons++;
    `uvm_info("MEMORY_CHECK",$sformatf("addr=%0d expected=%08h observed=%08h",addr,expected,seq.read_data),UVM_LOW)
    if(seq.read_data !== expected)
      `uvm_error("MEMORY_READ","Leitura diferente do valor escrito")
  endtask

  task run_phase(uvm_phase phase);
    phase.raise_objection(this);
    start_clock_and_reset();
    // Reset deixa MEM_SEL_AES=0: acesso externo, sem iniciar AES.
    // A memoria nao e inicializada por reset: escrevemos antes de ler.
    write_mem(10'd3,32'hA5A55A5A);
    write_mem(10'd4,32'h12345678);
    expect_mem(10'd3,32'hA5A55A5A);
    expect_mem(10'd4,32'h12345678);
    completed=1;
    phase.drop_objection(this);
  endtask

  function void check_phase(uvm_phase phase);
    super.check_phase(phase);
    if(!completed || comparisons!=2 || env.mem_agt.monitor.operations!=4)
      `uvm_error("MEMORY_INCOMPLETE","Esperadas 2 comparacoes e 4 operacoes")
  endfunction
endclass
