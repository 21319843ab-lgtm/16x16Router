# 16×16 Router Final Design Specification (English)

## 1. Design Objective

This project implements a 16-input × 16-output bit-serial packet router. Each input port sends a packet as a serial bit stream. The router samples the first 4 valid bits as the destination output port address and forwards the payload bits to the selected output port.

The design targets a compact educational/internship-level router prototype rather than a production NoC router.

## 2. Top-Level Interface

| Signal | Direction | Width | Description |
|---|---:|---:|---|
| `clock` | input | 1 | System clock |
| `reset_n` | input | 1 | Active-low reset |
| `din[15:0]` | input | 16 | Bit-serial input data from 16 input ports |
| `frame_n[15:0]` | input | 16 | Input packet frame, active low |
| `valid_n[15:0]` | input | 16 | Input data valid, active low |
| `busy_n[15:0]` | output | 16 | Input backpressure/busy, active low |
| `dout[15:0]` | output | 16 | Bit-serial output data to 16 output ports |
| `valido_n[15:0]` | output | 16 | Output data valid, active low |
| `frameo_n[15:0]` | output | 16 | Output packet frame, active low |

`din[15:0]` represents 16 independent one-bit serial input ports, not a single 16-bit parallel data word.

## 3. Packet Format

Each input packet consists of:

```text
address phase + pad phase + data phase
```

- Address phase: 4 valid bits, MSB first, selecting one of 16 output ports.
- Pad phase: fixed 9 clock cycles.
- Data phase: payload bit stream; data is valid when `valid_n=0`.

At least one clock cycle with `frame_n=1` is required between two packets.

## 4. Reset and Initialization

When `reset_n` is asserted low, all input FSMs, destination registers, output ownership information, and forwarding paths are cleared. After reset is released, the design enters a 15-cycle reset recovery/self-refresh window. During this period:

```text
busy_n = 16'h0000
```

After 15 clocks, the router enters normal operation:

```text
busy_n = 16'hFFFF
```

## 5. Input FSM

Each input port has an independent FSM:

| State | Description |
|---|---|
| `ST_IDLE` | Waits for `frame_n` to go low |
| `ST_ADDR` | Samples the 4-bit destination address |
| `ST_PAD` | Skips the fixed pad cycles |
| `ST_REQUEST` | Requests the target output port |
| `ST_DATA` | Forwards payload bits |

## 6. Arbitration

Each output port can be connected to at most one input port at a time. When multiple inputs request the same output, fixed-priority arbitration is used:

```text
input 0 has the highest priority; input 15 has the lowest priority
```

For example, if inputs 2, 5, and 10 request output 7 at the same time, input 2 is granted first and the other inputs are backpressured through `busy_n`.

## 7. Data Forwarding

After input `sa` is granted to output `da`, the router establishes the following temporary forwarding path:

```text
dout[da]     = din[sa]
valido_n[da] = valid_n[sa]
frameo_n[da] = frame_n[sa]
```

The connection remains active until `frame_n[sa]` returns high, indicating the end of the packet. The output port is then released.

## 8. Backpressure

`busy_n` is active low:

```text
busy_n[i] = 1: input i may continue sending
busy_n[i] = 0: input i must pause
```

The current version has no input FIFO, so the source side is expected to obey `busy_n`.

## 9. Current Limitations

- No input or output buffering.
- No round-robin arbitration or fairness guarantee.
- No virtual channels, QoS, CRC, or malformed-packet recovery.
- No multiple independent packets packed inside one low `frame_n` interval.
- Verification is simulation-based; no formal verification is included.

