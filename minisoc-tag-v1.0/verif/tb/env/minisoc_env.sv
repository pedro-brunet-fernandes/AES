class minisoc_env extends uvm_env;
  `uvm_component_utils(minisoc_env)
  aes_virtual_sequencer virtual_sequencer;
  aes_refmod refmod;
  clock_agent clk_agt;
  reset_agent rst_agt;
  spi_agent spi_agt;
  memory_agent mem_agt;


  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    refmod = aes_refmod::type_id::create("refmod", this);
    virtual_sequencer = aes_virtual_sequencer::type_id::create("virtual_sequencer", this);
    clk_agt = clock_agent::type_id::create("clk_agt", this);
    rst_agt = reset_agent::type_id::create("rst_agt", this);
    spi_agt = spi_agent::type_id::create("spi_agt", this);
    mem_agt = memory_agent::type_id::create("mem_agt", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    spi_agt.monitor.ap.connect(refmod.spi_in);
    mem_agt.monitor.ap.connect(refmod.memory_in);
    rst_agt.monitor.ap.connect(refmod.reset_in);
    virtual_sequencer.clk_seqr = clk_agt.sequencer;
    virtual_sequencer.rst_seqr = rst_agt.sequencer;
    virtual_sequencer.spi_seqr = spi_agt.sequencer;
    virtual_sequencer.mem_seqr = mem_agt.sequencer;

  endfunction
endclass