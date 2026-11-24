package minisoc_env_pkg;
  timeunit 1ns; timeprecision 1ps;
  
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  import clock_pkg::*;
  import reset_pkg::*;
  import spi_pkg::*;
  import memory_pkg::*;

  `include "minisoc_clock_reset_checker.sv"
  `include "minisoc_env.sv"
endpackage
