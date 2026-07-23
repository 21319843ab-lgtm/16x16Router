# 16×16 Router 最终验证报告（中文）

## 1. 验证结论

16×16 Router 已完成主要功能验证。回归测试覆盖 reset recovery、single packet、16 路 one-to-one 并行转发、同输出竞争、back-to-back packet、不同 packet length 和 random packet 等场景。测试结果显示，Router 能够正确解析 4-bit 目的地址，并按 fixed-priority arbitration 完成数据转发。

## 2. 已验证功能

- reset 后 15-cycle 初始化窗口；
- 4-bit MSB-first 目的地址解析；
- 16 输入、16 输出 bit-serial packet forwarding；
- 单 packet 转发；
- 16 路 one-to-one 并行转发；
- 两输入竞争同一输出；
- 16 输入竞争同一输出；
- fixed-priority 仲裁顺序；
- packet 结束后输出释放；
- back-to-back packet；
- 不同 payload 长度；
- random source/destination/length；
- manual functional coverage 16/16。

## 3. 关键回归结果

期望终端输出：

```text
[35000] PASS : busy_n low during reset recovery
[205000] PASS : busy_n high after 15-cycle init

==== TEST single_packet ====
PASS : single_packet scoreboard data match

==== TEST all_one_to_one ====
PASS : all_one_to_one scoreboard data match

==== TEST two_to_same_output ====
PASS : two_to_same_output scoreboard data match

==== TEST all_to_same_output ====
PASS : all_to_same_output scoreboard data match

==== TEST back_to_back_and_lengths ====
PASS : back_to_back_and_lengths scoreboard data match

==== TEST random_packets ====
PASS : random_packets scoreboard data match

FUNCTIONAL_COVERAGE: 16 / 16
FUNCTIONAL_COVERAGE_RESULT: PASS
ROUTER_16X16_REGRESSION_PASS
```

## 4. 覆盖率结果

最终版本的 Verilator coverage 参考结果：

```text
line      : 93.7% (59/63)
toggle    : 91.4% (1190/1302)
branch    : 83.3% (50/60)
expr      : 88.9% (40/45)
fsm_state : 0.0% (0/0)
fsm_arc   : 0.0% (0/0)
```

其中 `fsm_state/fsm_arc = 0/0` 是因为 Verilator 未自动识别该设计中的 FSM coverage points，不表示状态机未被验证。状态机行为已由 directed regression 和 scoreboard 间接覆盖。

## 5. 当前边界

当前版本不包含 input FIFO、round-robin fairness、CRC、malformed packet recovery、virtual channel 或 formal verification。这些未实现项已在 coverage/waiver 文档中说明。

## 6. 最终结论

本设计在定义范围内完成了功能闭环，满足 16×16 bit-serial packet router 的实习/课程项目交付要求。

