class minisoc_spi_test extends minisoc_base_test;
  `uvm_component_utils(minisoc_spi_test)
  bit [31:0] spi_data=32'h12345678;
  bit completed;
  int comparisons;

  function new(string name,uvm_component parent); super.new(name,parent); endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    void'($value$plusargs("SPI_DATA=%h",spi_data));
    // KEY0 sera alterado. Defaults continuam obrigatorios durante reset.
    uvm_config_db#(bit)::set(this,"env.clock_reset_checker","check_idle_defaults",0);
  endfunction

  task frame(bit read_request, bit [5:0] addr, bit [31:0] value,
             output logic [39:0] response);
    spi_seq seq=spi_seq::type_id::create("frame_seq");
    seq.tx={read_request,addr,1'b0,value};
    seq.start(env.spi_agt.sequencer);
    response=seq.rx;
  endtask

  task read_reg(bit [5:0] addr, output logic [31:0] value);
    logic [39:0] response;
    frame(1,addr,0,response);         // Solicita a leitura.
    frame(0,6'h3f,0,response);       // NOP recebe a resposta anterior.
    value=response[31:0];
  endtask

  task run_phase(uvm_phase phase);
    logic [31:0] version_read, key_read;
    logic [39:0] ignored;
    phase.raise_objection(this);
    start_clock_and_reset();
    `uvm_info("SPI_CONFIG",$sformatf("SPI_DATA=%08h",spi_data),UVM_LOW)
    read_reg(6'h0d,version_read);
    frame(0,6'h00,spi_data,ignored);
    read_reg(6'h00,key_read);

    comparisons++;
    if(version_read !== 32'h00010100)
      `uvm_error("SPI_VERSION",$sformatf("expected=00010100 observed=%08h",version_read))
    comparisons++;
    if(key_read !== spi_data)
      `uvm_error("SPI_KEY",$sformatf("expected=%08h observed=%08h",spi_data,key_read))
    `uvm_info("SPI_CHECK",$sformatf("VERSION=%08h KEY0=%08h",version_read,key_read),UVM_LOW)
    completed=1;
    phase.drop_objection(this);
  endtask

  function void check_phase(uvm_phase phase);
    super.check_phase(phase);
    if(!completed || comparisons!=2 || env.spi_agt.monitor.frames!=5)
      `uvm_error("SPI_INCOMPLETE","Esperadas 2 comparacoes e 5 quadros")
  endfunction
endclass