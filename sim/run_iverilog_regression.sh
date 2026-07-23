#!/usr/bin/env bash
set -e
mkdir -p build
iverilog -g2012 -o build/router_16x16_regression.vvp -f filelist.f
vvp build/router_16x16_regression.vvp
