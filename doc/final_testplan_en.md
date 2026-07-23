# 16×16 Router Final Test Plan (English)

## 1. Verification Objective

The goal is to verify that the 16×16 bit-serial router correctly performs packet parsing, destination address decoding, output arbitration, payload forwarding, backpressure, and reset recovery within the specified functional scope.

## 2. Verification Environment

| Item | Description |
|---|---|
| RTL | `rtl/router_16x16.sv` |
| Testbench | `tb/router_16x16_regression_tb.sv` |
| Simulators | Icarus Verilog / Verilator |
| Waveform | `router_16x16_regression.vcd` |
| Coverage | Manual functional coverage + Verilator code coverage |

## 3. Checking Methodology

The testbench uses directed stimulus and a scoreboard:

- drivers generate input packets;
- the scoreboard generates expected output order according to destination address and fixed-priority arbitration;
- monitors collect output payload bits;
- the compare phase checks actual output sequences against expected sequences.

## 4. Test Cases

| ID | Test Case | Goal | Expected Result |
|---:|---|---|---|
| 1 | `reset_recovery` | Check 15-cycle reset recovery | `busy_n` low then high |
| 2 | `single_packet` | Basic single input to output forwarding | Scoreboard match |
| 3 | `all_one_to_one` | 16 parallel one-to-one transfers | All outputs correct |
| 4 | `two_to_same_output` | Two inputs contend for one output | Fixed-priority order correct |
| 5 | `all_to_same_output` | All inputs contend for one output | Served by source index order |
| 6 | `back_to_back_and_lengths` | Back-to-back packets and different lengths | Output sequence correct |
| 7 | `random_packets` | Random source/destination/length | Scoreboard passes |
| 8 | `busy_backpressure` | Backpressure under contention | `busy_n` behaves correctly |
| 9 | `pad_phase` | Fixed pad phase after address | Pad is not treated as payload |
| 10 | `addr_decode` | 4-bit MSB-first address decoding | Correct destination output |
| 11 | `frame_boundary` | Packet start/end boundary | `frameo_n` follows packet |
| 12 | `valid_forwarding` | Valid signal forwarding | `valido_n` follows input valid |
| 13 | `contention_release` | Output release after packet end | Output can serve next packet |
| 14 | `longer_payload` | Longer payload forwarding | No data loss or reordering |
| 15 | `short_payload` | Short payload forwarding | No extra bits |
| 16 | `functional_coverage_done` | Manual coverage closure | `FUNCTIONAL_COVERAGE: 16 / 16` |

## 5. Pass Criteria

The regression should end with:

```text
FUNCTIONAL_COVERAGE: 16 / 16
FUNCTIONAL_COVERAGE_RESULT: PASS
ROUTER_16X16_REGRESSION_PASS
```

Verilator coverage should generate line/toggle/branch/expression coverage reports successfully.

