# 16×16 Router Final Verification Report (English)

## 1. Verification Conclusion

The 16×16 Router has completed the main functional verification. The regression covers reset recovery, single packet forwarding, 16-way one-to-one transfer, same-output contention, back-to-back packets, different packet lengths, and random packets. Results show that the router correctly decodes the 4-bit destination address and forwards payload data according to fixed-priority arbitration.

## 2. Verified Features

- 15-cycle reset recovery window;
- 4-bit MSB-first destination address decoding;
- 16-input × 16-output bit-serial packet forwarding;
- single packet forwarding;
- 16-way one-to-one parallel forwarding;
- two-input same-output contention;
- all-input same-output contention;
- fixed-priority arbitration order;
- output release after packet end;
- back-to-back packets;
- different payload lengths;
- random source/destination/length;
- manual functional coverage 16/16.

## 3. Key Regression Result

Expected terminal output:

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

## 4. Coverage Result

Reference Verilator coverage result from the verified final flow:

```text
line      : 93.7% (59/63)
toggle    : 91.4% (1190/1302)
branch    : 83.3% (50/60)
expr      : 88.9% (40/45)
fsm_state : 0.0% (0/0)
fsm_arc   : 0.0% (0/0)
```

`fsm_state/fsm_arc = 0/0` means Verilator did not automatically extract FSM coverage points for this design. It does not mean the FSM behavior was unverified; FSM behavior is covered by directed regression and the scoreboard.

## 5. Current Boundaries

The current version does not include input FIFO, round-robin fairness, CRC, malformed-packet recovery, virtual channels, or formal verification. These items are documented as waiver/future-work items.

## 6. Final Conclusion

The design is functionally closed within its specified scope and is ready for internship/course project delivery as a 16×16 bit-serial packet router prototype.

