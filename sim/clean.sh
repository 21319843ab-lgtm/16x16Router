#!/usr/bin/env bash
set -e

echo "[CLEAN] removing simulation generated files..."
rm -rf build obj_dir annotated reports
rm -f *.vcd *.fst *.vvp *.log *.jou *.wdb *.pb coverage.dat coverage.info coverage_summary.txt transcript
find .. -name "*.vcd" -o -name "*.fst" -o -name "*.vvp" | xargs -r rm -f
echo "[CLEAN] done."
