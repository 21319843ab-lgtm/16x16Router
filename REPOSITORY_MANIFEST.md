# Repository Manifest

This folder is a standalone Git repository for **router_16x16**.

Included:

- synthesizable SystemVerilog RTL under `rtl/`;
- testbench and reference models under `tb/`;
- simulation, lint, coverage and cleanup scripts under `sim/`;
- design specification, test plan, verification report and waiver notes under `doc/`;
- repository-level `.gitignore`, `.gitattributes`, `Makefile` and GitHub Actions regression workflow.

Excluded:

- generated build directories;
- waveforms, logs and coverage databases;
- historical repair versions and patch files;
- files from the other three projects.
