class spi_monitor extends uvm_monitor;
  `uvm_component_utils(spi_monitor)
  virtual spi_if vif;
  uvm_analysis_port #(spi_item) ap;
  int unsigned frames;
  function new(string name,uvm_component parent);
    super.new(name,parent); ap=new("ap",this);
  endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if(!uvm_config_db#(virtual spi_if)::get(this,"","vif",vif))
      `uvm_fatal("NOVIF","SPI monitor interface missing")
  endfunction
  task run_phase(uvm_phase phase);
    spi_item tr;
    int count;
    forever begin
      @(negedge vif.cs_n);
      tr=spi_item::type_id::create("observed"); count=0;
      fork
        begin
          forever begin
            @(posedge vif.sclk);
            tr.tx={tr.tx[38:0],vif.mosi};
            tr.rx={tr.rx[38:0],vif.miso}; count++;
          end
        end
        begin @(posedge vif.cs_n); end
      join_any
      disable fork;
      if(count!=40) `uvm_error("SPI_LENGTH",$sformatf("Expected 40 bits, observed %0d",count))
      else begin frames++; ap.write(tr); end
    end
  endtask
endclass
