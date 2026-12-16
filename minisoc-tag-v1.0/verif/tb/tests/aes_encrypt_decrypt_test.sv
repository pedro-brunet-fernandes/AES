class aes_encrypt_decrypt_test extends minisoc_base_test;
  `uvm_component_utils(aes_encrypt_decrypt_test)

  aes_scoreboard scoreboard;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    scoreboard = aes_scoreboard::type_id::create("scoreboard", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    env.refmod.expected_ap.connect(scoreboard.expected_fifo.analysis_export);
    env.mem_agt.monitor.ap.connect(scoreboard.memory_fifo.analysis_export);
  endfunction

  task run_phase(uvm_phase phase);
    aes_virtual_sequencer_sequence seq =
      aes_virtual_sequencer_sequence::type_id::create("seq");

    phase.raise_objection(this);
    void'($value$plusargs("AES_MODE=%d", seq.mode));
    void'($value$plusargs("AES_BLOCKS=%d", seq.num_blocks));
    scoreboard.mode = seq.mode;
    scoreboard.num_blocks = seq.num_blocks;
    `uvm_info("AES_CONFIG", $sformatf("mode=%0d blocks=%0d", seq.mode, seq.num_blocks), UVM_LOW)
    seq.start(env.virtual_sequencer);
    phase.drop_objection(this);
  endtask
endclass
