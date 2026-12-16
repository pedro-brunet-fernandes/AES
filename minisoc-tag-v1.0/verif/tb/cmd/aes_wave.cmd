set fsdb_file minisoc.fsdb
if {[info exists env(AES_WAVE_FSDB)] && $env(AES_WAVE_FSDB) ne ""} {
    set fsdb_file $env(AES_WAVE_FSDB)
}

set wave [wvCreateWindow]
wvOpenFile -win $wave $fsdb_file
wvAddSignal -win $wave \
    {/top_tb/dut/u_aes/clk} \
    {/top_tb/dut/u_aes/rst_n} \
    {/top_tb/dut/u_aes/cfg_start} \
    {/top_tb/dut/u_aes/cfg_decrypt} \
    {/top_tb/dut/u_aes/cfg_mode[2:0]} \
    {/top_tb/dut/u_aes/cfg_num_blocks[8:0]} \
    {/top_tb/dut/u_aes/busy} \
    {/top_tb/dut/u_aes/done} \
    {/top_tb/dut/u_aes/error} \
    {/top_tb/dut/u_aes/blocks_done[8:0]}
wvZoomAll -win $wave
