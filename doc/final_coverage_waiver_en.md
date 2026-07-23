# 16×16 Router Coverage / Waiver Notes (English)

## 1. Functional Coverage

Manual functional coverage is used to explicitly track key router scenarios. The final target is:

```text
FUNCTIONAL_COVERAGE: 16 / 16
FUNCTIONAL_COVERAGE_RESULT: PASS
```

Coverage points include reset recovery, single packet, one-to-one parallel forwarding, same-output contention, all-to-one contention, back-to-back packets, random packets, busy/backpressure, address decoding, and different payload lengths.

## 2. Reference Code Coverage

Reference Verilator coverage result from the verified final flow:

```text
line      : 93.7% (59/63)
toggle    : 91.4% (1190/1302)
branch    : 83.3% (50/60)
expr      : 88.9% (40/45)
fsm_state : 0.0% (0/0)
fsm_arc   : 0.0% (0/0)
```

## 3. Waiver Items

| Item | Waiver Reason |
|---|---|
| `fsm_state/fsm_arc = 0/0` | Verilator did not auto-extract FSM coverage; FSM behavior is covered by directed tests and the scoreboard |
| No input FIFO | The current design is a no-input-buffer prototype; sources must obey `busy_n` |
| No round-robin fairness | The specification intentionally uses fixed-priority arbitration |
| Malformed packet not covered | Inputs are assumed to follow the packet format |
| No formal verification | Project scope is RTL simulation verification closure |
| No CRC/error-packet dropping | Out of scope for the simplified router prototype |

## 4. Issues Not Recommended for Waiver

The following issues should be fixed if observed:

- RTL latch warnings;
- multiple-driver warnings;
- width truncation affecting address or port selection;
- functional regression mismatches;
- unknown output or busy state after reset.

The final version has no known latch issue or functional port-width truncation issue.

## 5. Conclusion

Manual functional coverage reaches 16/16. Code coverage is sufficient for the current internship/course project scope. Uncovered or unimplemented items are either design boundaries or tool-reporting limitations and can be documented as waiver/future-work items.

