.DEFAULT_GOAL := all

CXX ?= g++
VCS ?= vcs
VCS_HOME ?= /Tools/synopsys/vcs/X-2025.06-SP2

CRYPTOPP_PREFIX ?= $(HOME)/cryptopp_local
CRYPTOPP_LIB := $(CRYPTOPP_PREFIX)/lib/libcryptopp.a
MODEL_SOURCES := refmod.cpp aux_aes.cpp aux_aes.h

.PHONY: all test dpi_test clean

all: prog

prog: main.cpp $(MODEL_SOURCES) $(CRYPTOPP_LIB) Makefile
	$(CXX) -std=c++11 -I"$(CRYPTOPP_PREFIX)/include" main.cpp "$(CRYPTOPP_LIB)" -pthread -o $@

test: prog
	./prog

libaes_dpi.so: aes_dpi_wrapper.cpp $(MODEL_SOURCES) $(CRYPTOPP_LIB) Makefile
	@test -f "$(VCS_HOME)/include/svdpi.h" || { echo "Confira o valor de VCS_HOME"; exit 1; }
	$(CXX) -std=c++11 -fPIC -shared -Wl,-z,defs -I"$(VCS_HOME)/include" -I"$(CRYPTOPP_PREFIX)/include" aes_dpi_wrapper.cpp aux_aes.cpp "$(CRYPTOPP_LIB)" -pthread -o $@

dpi_test: libaes_dpi.so
	$(VCS) -full64 -sverilog -top aes_dpi_test aes_dpi_test.sv -o simv_dpi
	./simv_dpi -sv_lib ./libaes_dpi

clean:
	rm -f -- prog simv_dpi libaes_dpi.so ucli.key vc_hdrs.h
	rm -rf -- csrc simv_dpi.daidir