#!/usr/bin/env bash
set -e
mkdir -p build
verilator --binary --timing --trace -Wall -Wno-fatal \
  -f filelist.f --top-module router_16x16_regression_tb -Mdir build/obj_dir
./build/obj_dir/Vrouter_16x16_regression_tb
