import "DPI-C" function void c_aes_process(
  input bit [127:0] key, iv, block_in,
  output bit [127:0] block_out,
  input int mode, is_decrypt
);

`uvm_analysis_imp_decl(_aes_spi)
`uvm_analysis_imp_decl(_aes_memory)
`uvm_analysis_imp_decl(_aes_reset)

class aes_expected_block extends uvm_sequence_item;
  `uvm_object_utils(aes_expected_block)
  int unsigned operation;
  int unsigned index;
  bit [2:0] mode;
  bit decrypt;
  bit [127:0] data;

  function new(string name = "aes_expected_block");
    super.new(name);
  endfunction
endclass

class aes_refmod extends uvm_component;
  `uvm_component_utils(aes_refmod)

  uvm_analysis_imp_aes_spi #(spi_item, aes_refmod) spi_in;
  uvm_analysis_imp_aes_memory #(memory_item, aes_refmod) memory_in;
  uvm_analysis_imp_aes_reset #(reset_item, aes_refmod) reset_in;
  uvm_analysis_port #(aes_expected_block) expected_ap;

  bit [31:0] ram[1024];
  bit valid_word[1024];
  bit [127:0] key, iv;
  bit [63:0] counter;
  bit [8:0] num_blocks = 1;
  bit memory_owned_by_aes;
  bit system_ready;
  int unsigned operation;

  function new(string name, uvm_component parent);
    super.new(name, parent);
    spi_in = new("spi_in", this);
    memory_in = new("memory_in", this);
    reset_in = new("reset_in", this);
    expected_ap = new("expected_ap", this);
  endfunction

  function void write_aes_reset(reset_item item);
    system_ready = (item.pll_locked === 1'b1 && item.sys_rst_n === 1'b1);
    if (item.rst_n === 1'b0) begin
      key = '0;
      iv = '0;
      counter = '0;
      num_blocks = 1;
      memory_owned_by_aes = 0;
    end
  endfunction

  function void write_aes_memory(memory_item item);
    if (item.write && !memory_owned_by_aes) begin
      ram[item.addr] = item.data;
      valid_word[item.addr] = 1;
    end
  endfunction

  function void write_aes_spi(spi_item item);
    bit [5:0] addr = item.tx[38:33];
    bit [31:0] value = item.tx[31:0];

    if (item.tx[39])
      return;

    case (addr)
      6'h00, 6'h01, 6'h02, 6'h03:
        key[127 - 32 * int'(addr) -: 32] = value;
      6'h04, 6'h05, 6'h06, 6'h07:
        iv[127 - 32 * (int'(addr) - 4) -: 32] = value;
      6'h08: counter[63:32] = value;
      6'h09: counter[31:0] = value;
      6'h0a: num_blocks = value[8:0];
      6'h0b: if (value[0] && memory_owned_by_aes && system_ready)
        predict(value[4:2], value[1]);
      6'h0e: memory_owned_by_aes = value[0];
      default: begin end
    endcase
  endfunction

  function void predict(bit [2:0] mode, bit decrypt);
    bit [127:0] chain = iv;
    bit [63:0] block_counter = counter;

    if (mode > 5 || num_blocks < 1 || num_blocks > 256)
      return;

    for (int word_index = 0; word_index < 4 * num_blocks; word_index++) begin
      if (!valid_word[word_index]) begin
        `uvm_error("AES_REFMOD_INPUT", $sformatf("Escrita ausente no endereco %0d", word_index))
        return;
      end
    end

    operation++;
    for (int index = 0; index < num_blocks; index++) begin
      bit [127:0] input_block, output_block, feedback;
      aes_expected_block expected_block;

      input_block = {ram[4*index], ram[4*index+1], ram[4*index+2], ram[4*index+3]};
      feedback = chain;
      if (mode == 5)
        feedback = iv ^ {64'b0, block_counter};

      c_aes_process(key, feedback, input_block, output_block, int'(mode), int'(decrypt));

      case (mode)
        1, 3: chain = decrypt ? input_block : output_block;
        2, 4: chain = input_block ^ output_block;
        5: block_counter++;
        default: begin end
      endcase

      expected_block = aes_expected_block::type_id::create("expected_block");
      expected_block.operation = operation;
      expected_block.index = index;
      expected_block.mode = mode;
      expected_block.decrypt = decrypt;
      expected_block.data = output_block;
      expected_ap.write(expected_block);
      `uvm_info("AES_EXPECTED", $sformatf("op=%0d mode=%0d decrypt=%0b index=%0d data=%032h",
        operation, mode, decrypt, index, output_block), UVM_LOW)
    end

    // O AES escreve em RAM por uma porta interna. A proxima operacao
    // deve ter as entradas escritas pela interface externa monitorada.
    for (int word_index = 0; word_index < 4 * num_blocks; word_index++)
      valid_word[word_index] = 0;
  endfunction
endclass