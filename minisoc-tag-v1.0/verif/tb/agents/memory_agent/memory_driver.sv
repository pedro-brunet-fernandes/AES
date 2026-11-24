class memory_driver extends uvm_driver #(memory_item);
  `uvm_component_utils(memory_driver)
  virtual memory_if vif;
  function new(string name, uvm_component parent); super.new(name, parent); endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual memory_if)::get(this, "", "vif", vif))
      `uvm_fatal("NOVIF", "Memory driver interface missing")
  endfunction
  task run_phase(uvm_phase phase);
    forever begin
      seq_item_port.get_next_item(req);
      // One clock pulse per operation; controls are stable before the edge.
      vif.addr = req.addr;
      vif.wdata = req.data;
      vif.wr_en = req.write;
      #5ns; vif.clk = 1;
      #1ps; // Read data is updated by the RTL in the NBA region.
      if (!req.write) req.read_data = vif.rdata;
      #4.999ns; vif.clk = 0;
      seq_item_port.item_done();
    end
  endtask
endclass
