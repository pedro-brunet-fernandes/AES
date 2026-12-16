package minisoc_test_pkg;
  timeunit 1ns; timeprecision 1ps;
  import uvm_pkg::*;
  import clock_pkg::*;
  import reset_pkg::*;
  import spi_pkg::*;
  import memory_pkg::*;
  import minisoc_env_pkg::*;
  `include "uvm_macros.svh"
  `include "spi_seq.sv"
  `include "reset_seq.sv"
  `include "clock_seq.sv"
  `include "minisoc_base_test.sv"
  `include "minisoc_smoke_test.sv"
  `include "memory_seq.sv"
  `include "minisoc_spi_test.sv"
  `include "minisoc_memory_test.sv"
  `include "aes_virtual_sequencer_sequence.sv"
  `include "aes_encrypt_decrypt_test.sv"
  `include "minisoc_clock_reset_test.sv"
endpackage