class memory_monitor extends uvm_monitor;
  `uvm_component_utils(memory_monitor)
  virtual memory_if vif;
  uvm_analysis_port #(memory_item) ap;
  int unsigned operations;
  function new(string name, uvm_component parent);
    super.new(name, parent); ap = new("ap", this);
  endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual memory_if)::get(this, "", "vif", vif))
      `uvm_fatal("NOVIF", "Memory monitor interface missing")
  endfunction
  task run_phase(uvm_phase phase);
    memory_item tr;
    forever begin
      @(posedge vif.clk);
      tr = memory_item::type_id::create("observed");
      tr.write = vif.wr_en;
      tr.addr = vif.addr;
      tr.data = vif.wdata;
      #1ps;
      if (!tr.write) tr.read_data = vif.rdata;
      operations++;
      ap.write(tr);
    end
  endtask
endclass
