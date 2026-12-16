package minisoc_env_pkg;
  timeunit 1ns; timeprecision 1ps;
  
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  import clock_pkg::*;
  import reset_pkg::*;
  import spi_pkg::*;
  import memory_pkg::*;

  `include "aes_virtual_sequencer.sv"
  `include "aes_refmod.sv"
  `include "aes_scoreboard.sv"
  `include "minisoc_env.sv"
  
endpackage