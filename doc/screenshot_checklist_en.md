# 16×16 Router Screenshot Checklist (English)

Prepare at least the following screenshots for delivery.

## 1. Terminal Screenshots

1. `./run_iverilog_regression.sh`, including:

```text
FUNCTIONAL_COVERAGE: 16 / 16
FUNCTIONAL_COVERAGE_RESULT: PASS
ROUTER_16X16_REGRESSION_PASS
```

2. `./run_verilator_regression.sh`, including the PASS ending.
3. `./run_verilator_lint.sh`, showing no critical RTL warnings.
4. `./run_verilator_coverage.sh`, including the coverage summary.

## 2. Waveform File

```text
sim/router_16x16_regression.vcd
```

GTKWave is recommended.

## 3. Recommended Waveform Windows

| Scenario | Time Window | Key Signals |
|---|---|---|
| reset recovery | `0 ~ 0.205 us` | `reset_n`, `busy_n`, 15-cycle recovery |
| single_packet | `0.205 ~ 0.745 us` | address decode and output forwarding |
| all_one_to_one | `0.745 ~ 1.455 us` | 16 parallel one-to-one transfers |
| two_to_same_output | `1.455 ~ 2.635 us` | two inputs contend, lower index wins |
| all_to_same_output | `2.635 ~ 5.075 us` | all inputs contend for one output |
| back_to_back_and_lengths | `5.075 ~ 6.465 us` | back-to-back packets and different lengths |
| random_packets | `6.465 ~ 12.335 us` | random regression coverage |

## 4. Recommended Signals

Top-level signals:

```text
clock
reset_n
din[15:0]
frame_n[15:0]
valid_n[15:0]
busy_n[15:0]
dout[15:0]
frameo_n[15:0]
valido_n[15:0]
```

Optional internal signals if available:

```text
init_cnt
init_done
state[*]
dest[*]
out_busy[*]
out_src[*]
```

## 5. Suggested Figure Captions

- Reset: `busy_n` remains low during the 15-cycle recovery window and then returns high.
- Single packet: the 4-bit destination is decoded and payload bits are forwarded to the target output.
- Contention: when multiple inputs request the same output, fixed-priority arbitration grants the lower-index input first.
- Random: random source/destination/length packets pass scoreboard checking.

