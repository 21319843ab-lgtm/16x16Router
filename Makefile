.PHONY: regression lint verilator coverage clean all

regression:
	cd sim && ./run_iverilog_regression.sh

verilator:
	cd sim && ./run_verilator_regression.sh

lint:
	cd sim && ./run_verilator_lint.sh

coverage:
	cd sim && ./run_verilator_coverage.sh

clean:
	cd sim && ./clean.sh

all: regression lint
