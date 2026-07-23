#!/usr/bin/env bash
set -e
verilator --lint-only --timing -Wall -Wno-fatal -f filelist.f
