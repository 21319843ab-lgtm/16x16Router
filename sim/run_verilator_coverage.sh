#!/usr/bin/env bash
set -e
mkdir -p build
verilator --binary --timing --coverage --trace -Wall -Wno-fatal \
  -f filelist.f --top-module router_16x16_regression_tb -Mdir build/obj_dir
./build/obj_dir/Vrouter_16x16_regression_tb +verilator+coverage+file+coverage.dat

COV_FILE="coverage.dat"
if [ ! -f "$COV_FILE" ] && [ -f "build/obj_dir/coverage.dat" ]; then
  COV_FILE="build/obj_dir/coverage.dat"
fi

if [ ! -f "$COV_FILE" ]; then
  echo "ERROR: coverage.dat was not generated."
  echo "       Regression may have passed, but coverage export failed."
  exit 1
fi

verilator_coverage --write-info build/coverage.info "$COV_FILE" 2>/dev/null || true
verilator_coverage "$COV_FILE" | tee build/coverage_summary.txt
