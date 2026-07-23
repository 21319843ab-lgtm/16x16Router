# 16×16 Router 最终设计说明（中文）

## 1. 设计目标

本设计实现一个 16 输入、16 输出的 bit-serial packet router。每个输入端口以 1 bit 串行方式输入 packet，Router 读取 packet 开头的 4-bit 目的地址，并将后续数据 bit 转发到对应输出端口。设计重点是完成多输入多输出路由、固定优先级仲裁、反压控制、复位恢复和可验证的回归环境。

当前版本定位为教学/实习级 16×16 串行 packet router 原型，而不是高性能商用 NoC router。

## 2. 顶层接口

| 信号 | 方向 | 位宽 | 说明 |
|---|---:|---:|---|
| `clock` | input | 1 | 系统时钟 |
| `reset_n` | input | 1 | 低有效复位 |
| `din[15:0]` | input | 16 | 16 个输入端口的 bit-serial 数据 |
| `frame_n[15:0]` | input | 16 | 输入 packet 边界，低有效 |
| `valid_n[15:0]` | input | 16 | 输入数据有效，低有效 |
| `busy_n[15:0]` | output | 16 | 输入端口反压信号，低有效 |
| `dout[15:0]` | output | 16 | 16 个输出端口的 bit-serial 数据 |
| `valido_n[15:0]` | output | 16 | 输出数据有效，低有效 |
| `frameo_n[15:0]` | output | 16 | 输出 packet 边界，低有效 |

注意：`din[15:0]` 不是一个 16-bit 并行数据字，而是 16 个独立输入端口在当前 clock 的串行 bit。

## 3. Packet 格式

输入 packet 分为三段：

```text
address phase + pad phase + data phase
```

- address phase：4 个有效 bit，表示目的输出端口号，采用 MSB-first。
- pad phase：固定 9 个 clock cycle，用于匹配题目给定的 packet 时序。
- data phase：payload bit 流，`valid_n=0` 时数据有效。

两个 packet 之间要求 `frame_n` 至少拉高一个 clock cycle。

## 4. 复位与初始化

`reset_n` 拉低时，所有输入端口状态机、地址寄存器、输出占用表和转发路径清零。复位释放后，设计进入 15-cycle reset recovery / self-refresh 窗口。在该阶段：

```text
busy_n = 16'h0000
```

表示所有输入端口暂时忙，不接收 packet。15 个 clock 后，Router 进入正常工作状态：

```text
busy_n = 16'hFFFF
```

## 5. 输入状态机

每个输入端口具有独立状态机，主要状态如下：

| 状态 | 说明 |
|---|---|
| `ST_IDLE` | 等待 `frame_n` 拉低，表示 packet 开始 |
| `ST_ADDR` | 接收 4-bit destination address |
| `ST_PAD` | 跳过固定 pad cycle |
| `ST_REQUEST` | 向目标输出端口申请 grant |
| `ST_DATA` | 转发 payload data bit |

## 6. 仲裁策略

每个输出端口同一时刻最多连接一个输入端口。当多个输入端口同时请求同一个输出端口时，采用 fixed-priority arbitration：

```text
input 0 优先级最高，input 15 优先级最低
```

例如 input 2、input 5、input 10 同时请求 output 7，则先 grant input 2，其余输入端通过 `busy_n=0` 被反压。

## 7. 数据转发

当 input `sa` 被 grant 到 output `da` 后，建立临时连接：

```text
dout[da]     = din[sa]
valido_n[da] = valid_n[sa]
frameo_n[da] = frame_n[sa]
```

该连接持续到源输入端口的 `frame_n[sa]` 拉高，即 packet 结束。随后输出端口释放，可服务下一 packet。

## 8. 反压机制

`busy_n` 为低有效：

```text
busy_n[i] = 1：input i 可以继续发送
busy_n[i] = 0：input i 需要暂停发送
```

当前版本不包含输入 FIFO，因此输入源需要遵守 `busy_n`，避免在 busy 时继续推进 packet 数据。

## 9. 当前版本限制

- 不实现 input FIFO / output FIFO。
- 不实现 round-robin arbitration 或公平性保证。
- 不实现 virtual channel、QoS、CRC 或 malformed-packet recovery。
- 不支持一个 `frame_n` 低电平周期内连续塞入多个独立 packet。
- 当前验证为 directed/random simulation regression，未包含 formal verification。

