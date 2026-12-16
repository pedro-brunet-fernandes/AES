class aes_virtual_sequencer_sequence extends uvm_sequence;
  `uvm_object_utils(aes_virtual_sequencer_sequence)
  `uvm_declare_p_sequencer(aes_virtual_sequencer)

  localparam bit [5:0] KEY0 = 6'h00, IV0 = 6'h04;
  localparam bit [5:0] COUNTER_HI = 6'h08, COUNTER_LO = 6'h09;
  localparam bit [5:0] NUM_BLOCKS = 6'h0a;
  localparam bit [5:0] AES_CONTROL = 6'h0b, AES_STATUS = 6'h0c;
  localparam bit [5:0] SYSTEM_CONTROL = 6'h0e, SYSTEM_STATUS = 6'h0f;
  localparam bit [5:0] NOP = 6'h3f;

  localparam bit [127:0] KEY = 128'h000102030405060708090a0b0c0d0e0f;
  localparam bit [127:0] IV = 128'h070a111fae9a364f0f94275f3e91b9ca;
  localparam bit [127:0] PLAIN0 = 128'h00112233445566778899aabbccddeeff;
  localparam bit [127:0] ECB_CIPHER0 = 128'h69c4e0d86a7b0430d8cdb78070b4c55a;

  int mode = 1;
  int num_blocks = 2;

  function new(string name = "aes_virtual_sequencer_sequence");
    super.new(name);
  endfunction

  task spi_write(bit [5:0] addr, bit [31:0] data);
    spi_seq frame = spi_seq::type_id::create("write_frame");
    frame.tx = {1'b0, addr, 1'b0, data};
    frame.start(p_sequencer.spi_seqr, this);
  endtask

  task spi_read(bit [5:0] addr, output logic [31:0] data);
    spi_seq request = spi_seq::type_id::create("read_request");
    spi_seq response = spi_seq::type_id::create("read_response");

    request.tx = {1'b1, addr, 1'b0, 32'b0};
    request.start(p_sequencer.spi_seqr, this);
    response.tx = {1'b0, NOP, 1'b0, 32'b0};
    response.start(p_sequencer.spi_seqr, this);
    data = response.rx[31:0];
  endtask

  task write_block(int index, bit [127:0] data);
    memory_seq word_seq = memory_seq::type_id::create("write_word");
    for (int word = 0; word < 4; word++) begin
      word_seq.write = 1;
      word_seq.addr = 10'(4 * index + word);
      word_seq.data = data[127 - 32 * word -: 32];
      word_seq.start(p_sequencer.mem_seqr, this);
    end
  endtask

  task read_block(int index, output logic [127:0] data);
    memory_seq word_seq = memory_seq::type_id::create("read_word");
    for (int word = 0; word < 4; word++) begin
      word_seq.write = 0;
      word_seq.addr = 10'(4 * index + word);
      word_seq.start(p_sequencer.mem_seqr, this);
      data[127 - 32 * word -: 32] = word_seq.read_data;
    end
  endtask

  task wait_pll_lock();
    logic [31:0] status;
    repeat (20) begin
      spi_read(SYSTEM_STATUS, status);
      if (status[0] === 1'b1)
        return;
    end
    `uvm_fatal("AES_PLL", "Timeout esperando PLL_LOCKED")
  endtask

  task wait_aes_done();
    logic [31:0] status;
    repeat (100) begin
      spi_read(AES_STATUS, status);
      if (status[2] !== 1'b0)
        `uvm_fatal("AES_STATUS", $sformatf("ERROR ou status invalido: %08h", status))
      if (status[1:0] === 2'b10) begin
        if (status[11:3] !== 9'(num_blocks))
          `uvm_fatal("AES_STATUS", $sformatf("Esperava %0d blocos, status=%08h",
                                            num_blocks, status))
        return;
      end
    end
    `uvm_fatal("AES_STATUS", "Timeout esperando DONE")
  endtask

  task run_aes(bit decrypt);
    bit [31:0] control = {27'b0, mode[2:0], decrypt, 1'b1};

    // PLL ligado em /8. A RAM volta para a interface externa apos DONE.
    spi_write(SYSTEM_CONTROL, 32'hf);
    spi_write(AES_CONTROL, control);
    wait_aes_done();
    spi_write(SYSTEM_CONTROL, 32'he);
  endtask

  task body();
    clock_seq clk = clock_seq::type_id::create("clk");
    reset_seq rst = reset_seq::type_id::create("rst");
    logic [127:0] cipher_blocks[256];
    logic [127:0] recovered;

    if (mode < 0 || mode > 5 || num_blocks < 1 || num_blocks > 256)
      `uvm_fatal("AES_ARGS", "Use AES_MODE=0..5 e AES_BLOCKS=1..256")

    clk.start(p_sequencer.clk_seqr, this);
    rst.start(p_sequencer.rst_seqr, this);

    for (int index = 0; index < num_blocks; index++)
      write_block(index, PLAIN0 ^ 128'(index));

    for (int word = 0; word < 4; word++) begin
      spi_write(KEY0 + 6'(word), KEY[127 - 32 * word -: 32]);
      spi_write(IV0 + 6'(word), IV[127 - 32 * word -: 32]);
    end
    spi_write(COUNTER_HI, 32'h01234567);
    spi_write(COUNTER_LO, 32'h89abcdef);
    spi_write(NUM_BLOCKS, 32'(num_blocks));

    spi_write(SYSTEM_CONTROL, 32'he);
    wait_pll_lock();
    run_aes(0);

    for (int index = 0; index < num_blocks; index++) begin
      logic [127:0] cipher;
      read_block(index, cipher);
      cipher_blocks[index] = cipher;
      `uvm_info("AES_ENCRYPT", $sformatf("mode=%0d blocks=%0d index=%0d pt=%032h ct=%032h",
        mode, num_blocks, index, PLAIN0 ^ 128'(index), cipher), UVM_LOW)
      if (mode == 0 && index == 0 && cipher !== ECB_CIPHER0)
        `uvm_error("AES_ECB", $sformatf("Esperado=%032h obtido=%032h", ECB_CIPHER0, cipher))
    end

    // Reenvia o ciphertext para o monitor de memoria observar a entrada.
    if (mode == 0)
      cipher_blocks[0] = ECB_CIPHER0;
    for (int index = 0; index < num_blocks; index++)
      write_block(index, cipher_blocks[index]);

    // START recarrega IV e contador dos registradores SPI para a nova operacao.
    run_aes(1);
    for (int index = 0; index < num_blocks; index++) begin
      read_block(index, recovered);
      `uvm_info("AES_DECRYPT", $sformatf("mode=%0d blocks=%0d index=%0d esperado=%032h obtido=%032h",
        mode, num_blocks, index, PLAIN0 ^ 128'(index), recovered), UVM_LOW)
      if (recovered !== (PLAIN0 ^ 128'(index)))
        `uvm_error("AES_DECRYPT", $sformatf("Plaintext incorreto no bloco %0d", index))
    end
    spi_write(SYSTEM_CONTROL, 32'h0);
  endtask
endclass