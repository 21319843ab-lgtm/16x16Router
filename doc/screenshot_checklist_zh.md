# 16×16 Router 截图清单（中文）

建议提交时至少准备以下截图。

## 1. 终端截图

1. `./run_iverilog_regression.sh` 运行结果，截到：

```text
FUNCTIONAL_COVERAGE: 16 / 16
FUNCTIONAL_COVERAGE_RESULT: PASS
ROUTER_16X16_REGRESSION_PASS
```

2. `./run_verilator_regression.sh` 运行结果，截到 PASS 结尾。
3. `./run_verilator_lint.sh` 运行结果，证明无关键 RTL warning。
4. `./run_verilator_coverage.sh` 运行结果，截取 coverage summary。

## 2. 波形文件

```text
sim/router_16x16_regression.vcd
```

推荐用 GTKWave 打开。

## 3. 推荐波形时间段

| 场景 | 参考时间段 | 截图重点 |
|---|---|---|
| reset recovery | `0 ~ 0.205 us` | `reset_n`、`busy_n`，15-cycle 后恢复 |
| single_packet | `0.205 ~ 0.745 us` | 单输入地址解析和输出转发 |
| all_one_to_one | `0.745 ~ 1.455 us` | 16 路输入到 16 路输出并行 |
| two_to_same_output | `1.455 ~ 2.635 us` | 两输入竞争同一输出，低编号优先 |
| all_to_same_output | `2.635 ~ 5.075 us` | 16 输入竞争同一输出，fixed-priority 顺序 |
| back_to_back_and_lengths | `5.075 ~ 6.465 us` | 连续 packet 和不同长度 |
| random_packets | `6.465 ~ 12.335 us` | random regression 覆盖 |

## 4. 建议信号

顶层信号：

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

如果内部信号可见，建议加入：

```text
init_cnt
init_done
state[*]
dest[*]
out_busy[*]
out_src[*]
```

## 5. 截图说明建议

每张图下方建议写一句：

- reset 图：复位释放后 15 个 clock 内 `busy_n` 保持低，随后恢复高。
- single packet 图：输入 packet 的 4-bit destination 被解析后，payload 被转发至目标输出。
- contention 图：多个输入请求同一输出时，Router 按 fixed-priority 仲裁，低编号输入先获得输出端口。
- random 图：随机源/目的/长度 packet 在 scoreboard 检查下全部通过。

