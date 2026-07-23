# Router Final Delivery Notes

## Delivery Scope

This folder contains the final 16×16 bit-serial packet router RTL, regression testbench, Icarus/Verilator scripts and bilingual delivery documents.

## Main Verified Behavior

- 4-bit MSB-first destination decoding
- fixed 9-cycle pad phase
- fixed-priority same-output arbitration
- busy/backpressure handling
- 15-cycle reset recovery
- single, parallel, contention, back-to-back and random packet tests
- manual functional coverage 16/16

## Expected Regression Marker

```text
ROUTER_16X16_REGRESSION_PASS
```
