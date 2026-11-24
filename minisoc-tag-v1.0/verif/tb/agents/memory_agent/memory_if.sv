interface memory_if;
  timeunit 1ns; timeprecision 1ps;
  logic clk = 0;
  logic wr_en = 0;
  logic [9:0] addr = 0;
  logic [31:0] wdata = 0;
  logic [31:0] rdata;
endinterface