module aes_dpi_test;
  import "DPI-C" function void c_aes_process(
    input bit [127:0] key, iv, block_in,
    output bit [127:0] block_out,
    input int mode, is_decrypt
  );

  localparam bit [127:0] KEY = 128'h000102030405060708090a0b0c0d0e0f;
  localparam bit [127:0] PLAIN = 128'h00112233445566778899aabbccddeeff;
  localparam bit [127:0] CIPHER = 128'h69c4e0d86a7b0430d8cdb78070b4c55a;
  bit [127:0] result;

  initial begin
    c_aes_process(KEY, 128'b0, PLAIN, result, 0, 0);
    if (result !== CIPHER)
      $fatal(1, "ECB encrypt: esperado=%032h obtido=%032h", CIPHER, result);
    $display("ECB ciphertext = %032h", result);

    c_aes_process(KEY, 128'b0, CIPHER, result, 0, 1);
    if (result !== PLAIN)
      $fatal(1, "ECB decrypt: esperado=%032h obtido=%032h", PLAIN, result);
    $display("ECB plaintext  = %032h", result);
    $display("DPI_ECB_PASS");
    $finish;
  end
endmodule