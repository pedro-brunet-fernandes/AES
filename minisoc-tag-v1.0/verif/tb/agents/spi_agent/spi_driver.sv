class spi_driver extends uvm_driver #(spi_item);
  `uvm_component_utils(spi_driver)
  virtual spi_if vif;
  function new(string name,uvm_component parent); super.new(name,parent); endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if(!uvm_config_db#(virtual spi_if)::get(this,"","vif",vif))
      `uvm_fatal("NOVIF","SPI interface missing")
  endfunction
  task run_phase(uvm_phase phase);
    forever begin
      seq_item_port.get_next_item(req);
      // 25 MHz, CPOL=0/CPHA=0. MOSI stable before each rising edge.
      vif.cs_n=0;
      for(int i=39;i>=0;i--) begin
        vif.mosi=req.tx[i];
        #20ns; vif.sclk=1;
        req.rx[i]=vif.miso;
        #20ns; vif.sclk=0;
      end
      vif.cs_n=1; vif.mosi=0;
      // Idle gap also allows the reference-domain command CDC to settle.
      #40ns;
      seq_item_port.item_done();
    end
  endtask
endclass
