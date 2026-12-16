class aes_scoreboard extends uvm_scoreboard;
  `uvm_component_utils(aes_scoreboard)

  uvm_tlm_analysis_fifo #(aes_expected_block) expected_fifo;
  uvm_tlm_analysis_fifo #(memory_item) memory_fifo;
  int unsigned num_blocks;
  int unsigned mode;

  function new(string name, uvm_component parent);
    super.new(name, parent);
    expected_fifo = new("expected_fifo", this);
    memory_fifo = new("memory_fifo", this);
  endfunction

  function void check_phase(uvm_phase phase);
    aes_expected_block expected;
    memory_item observed;
    memory_item reads[$];
    int expected_count = 2 * num_blocks;
    int expected_received = expected_fifo.used();
    int matched_count = 0;

    super.check_phase(phase);
    while (memory_fifo.try_get(observed)) begin
      if (!observed.write)
        reads.push_back(observed);
    end

    if (num_blocks == 0 || expected_received != expected_count ||
        reads.size() != 4 * expected_count)
      `uvm_error("AES_SCOREBOARD_COUNT",
        $sformatf("Blocos esperados=%0d previstos=%0d leituras esperadas=%0d observadas=%0d",
                  expected_count, expected_received, 4 * expected_count, reads.size()))

    for (int pair_index = 0; pair_index < expected_count; pair_index++) begin
      bit decrypt = (pair_index >= num_blocks);
      int unsigned index = pair_index % num_blocks;
      logic [127:0] actual_data;
      bit address_ok = 1;

      if (reads.size() < 4 || !expected_fifo.try_get(expected))
        break;

      for (int word_index = 0; word_index < 4; word_index++) begin
        int unsigned expected_addr = 4 * index + word_index;
        observed = reads.pop_front();
        actual_data[127 - 32 * word_index -: 32] = observed.read_data;
        if (int'(observed.addr) != expected_addr) begin
          address_ok = 0;
          `uvm_error("AES_SCOREBOARD_ADDR",
            $sformatf("mode=%0d decrypt=%0b index=%0d palavra=%0d endereco esperado=%0d lido=%0d",
                      mode, decrypt, index, word_index, expected_addr, observed.addr))
        end
      end

      if (expected.operation != (decrypt ? 2 : 1) ||
          expected.decrypt != decrypt ||
          int'(expected.mode) != mode ||
          expected.index != index) begin
        `uvm_error("AES_SCOREBOARD_ORDER",
          $sformatf("Esperado mode=%0d decrypt=%0b index=%0d; modelo op=%0d mode=%0d decrypt=%0b index=%0d",
                    mode, decrypt, index, expected.operation, expected.mode,
                    expected.decrypt, expected.index))
      end else if (actual_data !== expected.data) begin
        `uvm_error("AES_SCOREBOARD_MISMATCH",
          $sformatf("mode=%0d decrypt=%0b index=%0d esperado=%032h obtido=%032h",
                    mode, decrypt, index, expected.data, actual_data))
      end else if (address_ok) begin
        matched_count++;
      end
    end

    `uvm_info("AES_SCOREBOARD", $sformatf("Coincidiram %0d de %0d blocos",
                                        matched_count, expected_count), UVM_LOW)
  endfunction
endclass