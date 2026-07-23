# 16×16 Router 最终 Test Plan（中文）

## 1. 验证目标

验证 16×16 bit-serial router 在定义功能范围内可以正确完成 packet 解析、目的地址识别、输出仲裁、数据转发、反压处理和复位恢复。

## 2. 验证环境

| 项目 | 说明 |
|---|---|
| RTL | `rtl/router_16x16.sv` |
| Testbench | `tb/router_16x16_regression_tb.sv` |
| 仿真工具 | Icarus Verilog / Verilator |
| 波形 | `router_16x16_regression.vcd` |
| 覆盖率 | manual functional coverage + Verilator code coverage |

## 3. 检查机制

Testbench 采用 directed stimulus + scoreboard：

- driver 产生输入 packet；
- scoreboard 根据目的地址和 fixed-priority 仲裁规则生成期望输出；
- monitor 采集输出端口 payload；
- compare 阶段检查每个输出端口收到的数据序列是否与期望一致。

## 4. 测试用例

| ID | Test Case | 验证目标 | 期望结果 |
|---:|---|---|---|
| 1 | `reset_recovery` | 验证 reset 后 15-cycle 初始化窗口 | `busy_n` 先低后高 |
| 2 | `single_packet` | 单输入到单输出基本转发 | scoreboard data match |
| 3 | `all_one_to_one` | 16 路输入到 16 路输出并行转发 | 所有输出数据正确 |
| 4 | `two_to_same_output` | 两个输入竞争同一输出 | fixed-priority 顺序正确 |
| 5 | `all_to_same_output` | 16 个输入竞争同一输出 | 按 input 编号顺序服务 |
| 6 | `back_to_back_and_lengths` | 连续 packet 和不同 payload 长度 | 输出序列正确 |
| 7 | `random_packets` | 随机源端口、目的端口和长度 | scoreboard 全部通过 |
| 8 | `busy_backpressure` | 竞争时输入端口被反压 | `busy_n` 行为正确 |
| 9 | `pad_phase` | address 后固定 pad phase | pad 不被当作 payload |
| 10 | `addr_decode` | 4-bit MSB-first 地址解析 | 目的输出端口正确 |
| 11 | `frame_boundary` | packet 起止边界 | `frameo_n` 跟随输出 packet |
| 12 | `valid_forwarding` | 有效位转发 | `valido_n` 跟随输入有效位 |
| 13 | `contention_release` | packet 结束后释放输出 | 后续 packet 可继续使用输出 |
| 14 | `longer_payload` | 较长 payload 转发 | 数据无丢失/错序 |
| 15 | `short_payload` | 短 payload 转发 | 数据无额外 bit |
| 16 | `functional_coverage_done` | manual coverage 收敛 | `FUNCTIONAL_COVERAGE: 16 / 16` |

## 5. 通过标准

Regression 末尾应出现：

```text
FUNCTIONAL_COVERAGE: 16 / 16
FUNCTIONAL_COVERAGE_RESULT: PASS
ROUTER_16X16_REGRESSION_PASS
```

Verilator coverage 应正常生成 line/toggle/branch/expr 覆盖率报告。

