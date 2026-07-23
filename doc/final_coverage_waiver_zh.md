# 16×16 Router Coverage / Waiver 说明（中文）

## 1. 功能覆盖率

本工程采用 manual functional coverage，对关键功能点进行显式记录。最终目标：

```text
FUNCTIONAL_COVERAGE: 16 / 16
FUNCTIONAL_COVERAGE_RESULT: PASS
```

覆盖点包括 reset recovery、single packet、one-to-one 并行、same-output contention、all-to-one contention、back-to-back packet、random packet、busy/backpressure、地址解析和不同 payload 长度等。

## 2. Code Coverage 参考结果

最终版本的 Verilator coverage 参考结果：

```text
line      : 93.7% (59/63)
toggle    : 91.4% (1190/1302)
branch    : 83.3% (50/60)
expr      : 88.9% (40/45)
fsm_state : 0.0% (0/0)
fsm_arc   : 0.0% (0/0)
```

## 3. Waiver 项

| 类别 | Waiver 原因 |
|---|---|
| `fsm_state/fsm_arc = 0/0` | Verilator 未自动提取 FSM coverage；状态机行为已由 directed test 和 scoreboard 覆盖 |
| 未实现 input FIFO | 当前版本为 no-input-buffer prototype，输入端需遵守 `busy_n` |
| 未实现 round-robin fairness | 当前 SPEC 明确采用 fixed-priority arbitration |
| 未覆盖 malformed packet | 当前版本假设输入 packet 遵守协议格式 |
| 未做 formal verification | 项目定位为 RTL simulation verification 闭环 |
| 未实现 CRC/错误包丢弃 | 超出当前简化 Router 功能范围 |

## 4. 不建议 waiver 的问题

以下问题不建议 waiver，若出现应修复：

- RTL latch warning；
- multiple driver warning；
- width truncation 影响地址/端口选择；
- functional regression mismatch；
- reset 后输出或 busy 状态不确定。

当前最终版本不存在已知的 latch 问题或影响功能的端口位宽截断问题。

## 5. 结论

manual functional coverage 已达到 16/16，code coverage 结果满足当前实习/课程项目要求。未覆盖或未实现项均属于设计边界或工具统计限制，可作为 waiver/future work 说明。

