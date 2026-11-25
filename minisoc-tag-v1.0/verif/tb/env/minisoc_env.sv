class minisoc_env extends uvm_env;
  `uvm_component_utils(minisoc_env)
  clock_agent clk_agt;
  reset_agent rst_agt;
  spi_agent spi_agt;
  memory_agent mem_agt;


  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    clk_agt = clock_agent::type_id::create("clk_agt", this);
    rst_agt = reset_agent::type_id::create("rst_agt", this);
    spi_agt = spi_agent::type_id::create("spi_agt", this);
    mem_agt = memory_agent::type_id::create("mem_agt", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);

  endfunction
endclass