`timescale 1ns/1ps

// -----------------------------------------------------------------------------
// 16 x 16 bit-serial packet router
// -----------------------------------------------------------------------------
// Protocol summary:
// - Each input port is 1-bit serial. din[i], frame_n[i], valid_n[i] belong to
//   input port i.
// - Each packet format is: 4-bit destination address, 9-cycle pad, data bits.
// - Address bits are sampled MSB first when frame_n=0 and valid_n=0.
// - Data bits are forwarded after the pad phase.
// - frame_n and valid_n are active-low.
// - reset release requires INIT_CYCLES clock cycles before accepting packets.
// - Arbitration is fixed priority: smaller input index wins when multiple inputs
//   request the same output.
// -----------------------------------------------------------------------------

module router_16x16 #(
    parameter int PORTS       = 16,
    parameter int ADDR_WIDTH  = 4,
    parameter int PAD_CYCLES  = 9,
    parameter int INIT_CYCLES = 15
) (
    input  logic              clock,
    input  logic              reset_n,

    input  logic [PORTS-1:0]  din,
    input  logic [PORTS-1:0]  frame_n,
    input  logic [PORTS-1:0]  valid_n,

    output logic [PORTS-1:0]  busy_n,
    output logic [PORTS-1:0]  dout,
    output logic [PORTS-1:0]  valido_n,
    output logic [PORTS-1:0]  frameo_n
);

    localparam logic [4:0] INIT_LAST = 5'(INIT_CYCLES);
    localparam logic [2:0] ADDR_LAST = 3'(ADDR_WIDTH - 1);
    localparam logic [3:0] PAD_LAST  = 4'(PAD_CYCLES - 1);

    typedef enum logic [2:0] {
        ST_IDLE    = 3'd0,
        ST_ADDR    = 3'd1,
        ST_PAD     = 3'd2,
        ST_REQUEST = 3'd3,
        ST_DATA    = 3'd4,
        ST_GAP     = 3'd5
    } in_state_e;

    in_state_e in_state [PORTS];

    logic [ADDR_WIDTH-1:0] dest       [PORTS];
    logic [ADDR_WIDTH-1:0] addr_shift [PORTS];
    logic [2:0]            addr_cnt   [PORTS];
    logic [3:0]            pad_cnt    [PORTS];

    logic [PORTS-1:0]      out_busy;
    logic [ADDR_WIDTH-1:0] out_src    [PORTS];

    logic                  init_done;
    logic [4:0]            init_cnt;

    logic [PORTS-1:0]      grant;

    // Reset recovery / self-refresh window.
    always_ff @(posedge clock or negedge reset_n) begin
        if (!reset_n) begin
            init_cnt  <= '0;
            init_done <= 1'b0;
        end else begin
            if (!init_done) begin
                if (init_cnt == INIT_LAST) begin
                    init_done <= 1'b1;
                end else begin
                    init_cnt <= init_cnt + 5'd1;
                end
            end
        end
    end

    // Fixed-priority arbitration.
    //
    // A request is granted when:
    //   1) the router has finished reset recovery,
    //   2) the input FSM is waiting in ST_REQUEST,
    //   3) the selected output is currently free, and
    //   4) no lower-numbered input is requesting the same output.
    //
    // This formulation avoids block-local temporary variables inside the
    // always_comb loop. Some lint tools may otherwise report unintended latch
    // inference for loop-local variables such as found/dst_id.
    always_comb begin
        grant = '0;
        if (init_done) begin
            for (int ii = 0; ii < PORTS; ii++) begin
                if ((in_state[ii] == ST_REQUEST) && !out_busy[dest[ii]]) begin
                    grant[ii] = 1'b1;
                    for (int kk = 0; kk < PORTS; kk++) begin
                        if ((kk < ii) &&
                            (in_state[kk] == ST_REQUEST) &&
                            (dest[kk] == dest[ii])) begin
                            grant[ii] = 1'b0;
                        end
                    end
                end
            end
        end
    end

    // Per-input packet parser and output allocation.
    always_ff @(posedge clock or negedge reset_n) begin
        if (!reset_n) begin
            out_busy <= '0;
            for (int ii = 0; ii < PORTS; ii++) begin
                in_state[ii]   <= ST_IDLE;
                dest[ii]       <= '0;
                addr_shift[ii] <= '0;
                addr_cnt[ii]   <= '0;
                pad_cnt[ii]    <= '0;
                out_src[ii]    <= '0;
            end
        end else if (!init_done) begin
            out_busy <= '0;
            for (int ii = 0; ii < PORTS; ii++) begin
                in_state[ii]   <= ST_IDLE;
                dest[ii]       <= '0;
                addr_shift[ii] <= '0;
                addr_cnt[ii]   <= '0;
                pad_cnt[ii]    <= '0;
                out_src[ii]    <= '0;
            end
        end else begin
            // Release outputs whose source packet has ended.
            for (int jj = 0; jj < PORTS; jj++) begin
                if (out_busy[jj] && frame_n[out_src[jj]]) begin
                    out_busy[jj] <= 1'b0;
                end
            end

            for (int ii = 0; ii < PORTS; ii++) begin
                case (in_state[ii])
                    ST_IDLE: begin
                        addr_cnt[ii]   <= '0;
                        pad_cnt[ii]    <= '0;
                        addr_shift[ii] <= '0;
                        if (!frame_n[ii] && !valid_n[ii]) begin
                            addr_shift[ii] <= {{(ADDR_WIDTH-1){1'b0}}, din[ii]};
                            addr_cnt[ii]   <= 3'd1;
                            in_state[ii]   <= ST_ADDR;
                        end
                    end

                    ST_ADDR: begin
                        if (frame_n[ii]) begin
                            in_state[ii] <= ST_GAP;
                        end else if (!valid_n[ii]) begin
                            addr_shift[ii] <= (addr_shift[ii] << 1) | ADDR_WIDTH'(din[ii]);
                            addr_cnt[ii]   <= addr_cnt[ii] + 3'd1;
                            if (addr_cnt[ii] == ADDR_LAST) begin
                                dest[ii]     <= (addr_shift[ii] << 1) | ADDR_WIDTH'(din[ii]);
                                pad_cnt[ii]  <= '0;
                                in_state[ii] <= ST_PAD;
                            end
                        end
                    end

                    ST_PAD: begin
                        if (frame_n[ii]) begin
                            in_state[ii] <= ST_GAP;
                        end else begin
                            if (pad_cnt[ii] == PAD_LAST) begin
                                in_state[ii] <= ST_REQUEST;
                            end else begin
                                pad_cnt[ii] <= pad_cnt[ii] + 4'd1;
                            end
                        end
                    end

                    ST_REQUEST: begin
                        if (frame_n[ii]) begin
                            in_state[ii] <= ST_GAP;
                        end else if (grant[ii]) begin
                            out_busy[dest[ii]] <= 1'b1;
                            out_src[dest[ii]]  <= ADDR_WIDTH'(ii);
                            in_state[ii]       <= ST_DATA;
                        end
                    end

                    ST_DATA: begin
                        if (frame_n[ii]) begin
                            in_state[ii] <= ST_GAP;
                        end
                    end

                    ST_GAP: begin
                        // Require at least one frame_n-high cycle between packets.
                        if (frame_n[ii]) begin
                            in_state[ii] <= ST_IDLE;
                        end
                    end

                    default: begin
                        in_state[ii] <= ST_IDLE;
                    end
                endcase
            end
        end
    end

    // Input backpressure. Low means busy / do not drive valid data.
    always_comb begin
        busy_n = '0;
        if (init_done) begin
            for (int ii = 0; ii < PORTS; ii++) begin
                busy_n[ii] = 1'b1;
                if ((in_state[ii] == ST_REQUEST) && !grant[ii]) begin
                    busy_n[ii] = 1'b0;
                end
            end
        end
    end

    // Output crossbar. Only data phase is forwarded.
    always_comb begin
        dout     = '0;
        valido_n = {PORTS{1'b1}};
        frameo_n = {PORTS{1'b1}};

        for (int jj = 0; jj < PORTS; jj++) begin
            logic [ADDR_WIDTH-1:0] src_id;
            src_id = out_src[jj];
            if (out_busy[jj] && (in_state[src_id] == ST_DATA)) begin
                dout[jj]     = din[src_id];
                valido_n[jj] = valid_n[src_id];
                frameo_n[jj] = frame_n[src_id];
            end
        end
    end

endmodule
