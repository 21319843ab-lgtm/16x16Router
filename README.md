# 16×16 Bit-Serial Packet Router

本项目实现一个 **16输入 × 16输出** 的 bit-serial 数据包路由器，使用固定优先级仲裁，并提供SystemVerilog定向、随机和Scoreboard验证环境。

## Features

- 16 bit-serial input ports and 16 output ports
- Packet format: 4-bit destination address, 9-cycle pad, payload
- Destination address sampled MSB first
- Active-low `frame_n`, `valid_n`, `busy_n`, `frameo_n`, `valido_n`
- 15-cycle reset recovery window
- Per-output fixed-priority arbitration; lower source index wins
- Output held by one source until packet completion
- Busy/backpressure handling for ungranted sources
- Directed contention tests, random packets and manual functional coverage

## Structure

```text
router_16x16/
├── rtl/router_16x16.sv
├── tb/router_16x16_regression_tb.sv
├── sim/
└── doc/
```

Top module:

```text
router_16x16
```

## Run

```bash
cd sim
./clean.sh
./run_iverilog_regression.sh
./run_verilator_regression.sh
./run_verilator_lint.sh
./run_verilator_coverage.sh
```

Expected regression ending:

```text
FUNCTIONAL_COVERAGE: 16 / 16
FUNCTIONAL_COVERAGE_RESULT: PASS
ROUTER_16X16_REGRESSION_PASS
```

## Verification Scope

- reset recovery
- single packet forwarding
- 16-way one-to-one parallel traffic
- two-input and all-input same-output contention
- fixed-priority ordering and backpressure
- output release after packet completion
- back-to-back packets and different payload lengths
- random source, destination and payload length

## Current Boundaries

本版本不包含input FIFO、round-robin fairness、virtual channel、CRC或错误包恢复。输入源必须遵守 `busy_n`；固定优先级保证确定性，但不保证长期公平性。
