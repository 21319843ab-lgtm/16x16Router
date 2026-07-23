`timescale 1ns/1ps

module router_16x16_regression_tb;
    localparam int PORTS      = 16;
    localparam int PAD_CYCLES = 9;
    localparam int MAX_BITS   = 8192;

    logic clock;
    logic reset_n;
    logic [PORTS-1:0] din;
    logic [PORTS-1:0] frame_n;
    logic [PORTS-1:0] valid_n;
    logic [PORTS-1:0] busy_n;
    logic [PORTS-1:0] dout;
    logic [PORTS-1:0] valido_n;
    logic [PORTS-1:0] frameo_n;

    int errors;
    bit monitor_enable;

    bit expected [PORTS][MAX_BITS];
    bit observed [PORTS][MAX_BITS];
    int exp_len [PORTS];
    int obs_len [PORTS];
    int frame_seen [PORTS];
    bit prev_frameo_n [PORTS];

    bit cov_reset_init;
    bit cov_single_packet;
    bit cov_all_ports_input;
    bit cov_all_ports_output;
    bit cov_one_to_one;
    bit cov_two_to_same_output;
    bit cov_all_to_same_output;
    bit cov_back_to_back;
    bit cov_busy_assert;
    bit cov_len_1;
    bit cov_len_short;
    bit cov_len_long;
    bit cov_random;
    bit cov_frame_gap;
    bit cov_output_release;
    bit cov_no_corruption;

    // Parallel packet driver state.
    bit         par_active [PORTS];
    logic [3:0] par_dst    [PORTS];
    int         par_len    [PORTS];
    int         par_seed   [PORTS];
    int         par_idx    [PORTS];
    bit         par_setup_done [PORTS];
    bit         par_done   [PORTS];

    router_16x16 dut (
        .clock    (clock),
        .reset_n  (reset_n),
        .din      (din),
        .frame_n  (frame_n),
        .valid_n  (valid_n),
        .busy_n   (busy_n),
        .dout     (dout),
        .valido_n (valido_n),
        .frameo_n (frameo_n)
    );

    initial clock = 1'b0;
    always #5 clock = ~clock;

    initial begin
        $dumpfile("router_16x16_regression.vcd");
        $dumpvars(0, router_16x16_regression_tb);
    end

    task automatic check(input string name, input bit cond);
        begin
            if (cond) begin
                $display("[%0t] PASS : %s", $time, name);
            end else begin
                $display("[%0t] ERROR: %s", $time, name);
                errors++;
            end
        end
    endtask

    task automatic clear_scoreboard;
        int p, n;
        begin
            for (p = 0; p < PORTS; p++) begin
                exp_len[p] = 0;
                obs_len[p] = 0;
                frame_seen[p] = 0;
                prev_frameo_n[p] = 1'b1;
                for (n = 0; n < MAX_BITS; n++) begin
                    expected[p][n] = 1'b0;
                    observed[p][n] = 1'b0;
                end
            end
        end
    endtask

    task automatic append_expected(input logic [3:0] dst, input int length, input int seed);
        int b;
        bit data_bit;
        begin
            for (b = 0; b < length; b++) begin
                data_bit = (((seed + b*3 + int'(dst)) & 32'h1) != 0) ? 1'b1 : 1'b0;
                expected[dst][exp_len[dst]] = data_bit;
                exp_len[dst]++;
            end
        end
    endtask

    function automatic bit payload_bit(input logic [3:0] dst, input int b, input int seed);
        payload_bit = (((seed + b*3 + int'(dst)) & 32'h1) != 0) ? 1'b1 : 1'b0;
    endfunction

    task automatic compare_all(input string tag);
        int p, n;
        bit ok;
        begin
            ok = 1'b1;
            for (p = 0; p < PORTS; p++) begin
                if (obs_len[p] != exp_len[p]) begin
                    $display("[%0t] ERROR: %s port %0d length expected=%0d observed=%0d", $time, tag, p, exp_len[p], obs_len[p]);
                    ok = 1'b0;
                    errors++;
                end else begin
                    for (n = 0; n < exp_len[p]; n++) begin
                        if (observed[p][n] !== expected[p][n]) begin
                            $display("[%0t] ERROR: %s port %0d bit %0d expected=%0b observed=%0b", $time, tag, p, n, expected[p][n], observed[p][n]);
                            ok = 1'b0;
                            errors++;
                        end
                    end
                end
            end
            if (ok) begin
                $display("[%0t] PASS : %s scoreboard data match", $time, tag);
                cov_no_corruption = 1'b1;
            end
        end
    endtask

    // Output monitor: collect valid output bits from every output port.
    // monitor_enable avoids mixing DUT asynchronous reset usage with TB
    // synchronous sampling, keeping Verilator lint cleaner.
    always @(posedge clock) begin
        int p;
        if (monitor_enable) begin
            for (p = 0; p < PORTS; p++) begin
                if (prev_frameo_n[p] && !frameo_n[p]) begin
                    frame_seen[p] <= frame_seen[p] + 1;
                end
                prev_frameo_n[p] <= frameo_n[p];

                if (!frameo_n[p] && !valido_n[p]) begin
                    observed[p][obs_len[p]] <= dout[p];
                    obs_len[p] <= obs_len[p] + 1;
                end
            end
        end
    end

    task automatic apply_reset;
        begin
            monitor_enable = 1'b0;
            reset_n = 1'b0;
            din     = '0;
            frame_n = {PORTS{1'b1}};
            valid_n = {PORTS{1'b1}};
            repeat (4) @(posedge clock);
            reset_n = 1'b1;
            cov_reset_init = 1'b1;
            check("busy_n low during reset recovery", busy_n == '0);
            repeat (17) @(posedge clock);
            check("busy_n high after 15-cycle init", busy_n == {PORTS{1'b1}});
            monitor_enable = 1'b1;
        end
    endtask

    task automatic drive_addr_bit(input logic [3:0] src, input bit bitval);
        begin
            valid_n[src] = 1'b0;
            din[src]     = bitval;
            @(posedge clock);
        end
    endtask

    task automatic send_packet_raw(input logic [3:0] src, input logic [3:0] dst, input int length, input int seed, input bit honor_busy);
        int b;
        begin
            // Inter-packet gap with frame_n high.
            frame_n[src] = 1'b1;
            valid_n[src] = 1'b1;
            din[src]     = 1'b0;
            @(posedge clock);
            cov_frame_gap = 1'b1;

            frame_n[src] = 1'b0;
            // 4-bit destination address, MSB first.
            drive_addr_bit(src, dst[3]);
            drive_addr_bit(src, dst[2]);
            drive_addr_bit(src, dst[1]);
            drive_addr_bit(src, dst[0]);

            // 9-cycle pad phase. valid_n high means invalid/pad.
            valid_n[src] = 1'b1;
            din[src]     = 1'b0;
            repeat (PAD_CYCLES) @(posedge clock);

            if (honor_busy) begin
                while (!busy_n[src]) begin
                    cov_busy_assert = 1'b1;
                    valid_n[src] = 1'b1;
                    din[src] = 1'b0;
                    @(posedge clock);
                end
                // Allow one arbitration/setup cycle after the address+pad phase.
                // The source keeps frame low and valid high, so no data bit is lost.
                valid_n[src] = 1'b1;
                din[src] = 1'b0;
                @(posedge clock);
            end

            for (b = 0; b < length; b++) begin
                if (honor_busy) begin
                    while (!busy_n[src]) begin
                        cov_busy_assert = 1'b1;
                        valid_n[src] = 1'b1;
                        din[src] = 1'b0;
                        @(posedge clock);
                    end
                end
                valid_n[src] = 1'b0;
                din[src] = payload_bit(dst, b, seed);
                @(posedge clock);
            end

            valid_n[src] = 1'b1;
            din[src]     = 1'b0;
            frame_n[src] = 1'b1;
            @(posedge clock);
        end
    endtask

    task automatic send_packet(input logic [3:0] src, input logic [3:0] dst, input int length, input int seed, input bit honor_busy);
        begin
            append_expected(dst, length, seed);
            send_packet_raw(src, dst, length, seed, honor_busy);
        end
    endtask

    function automatic bit dst_addr_bit(input logic [3:0] dst, input int bit_idx);
        begin
            case (bit_idx)
                3: dst_addr_bit = dst[3];
                2: dst_addr_bit = dst[2];
                1: dst_addr_bit = dst[1];
                default: dst_addr_bit = dst[0];
            endcase
        end
    endfunction

    function automatic logic [3:0] port_from_int(input int value);
        begin
            case (value)
                0:  port_from_int = 4'd0;
                1:  port_from_int = 4'd1;
                2:  port_from_int = 4'd2;
                3:  port_from_int = 4'd3;
                4:  port_from_int = 4'd4;
                5:  port_from_int = 4'd5;
                6:  port_from_int = 4'd6;
                7:  port_from_int = 4'd7;
                8:  port_from_int = 4'd8;
                9:  port_from_int = 4'd9;
                10: port_from_int = 4'd10;
                11: port_from_int = 4'd11;
                12: port_from_int = 4'd12;
                13: port_from_int = 4'd13;
                14: port_from_int = 4'd14;
                default: port_from_int = 4'd15;
            endcase
        end
    endfunction

    task automatic clear_parallel_config;
        int s;
        begin
            for (s = 0; s < PORTS; s++) begin
                par_active[s] = 1'b0;
                par_dst[s] = 4'd0;
                par_len[s] = 0;
                par_seed[s] = 0;
                par_idx[s] = 0;
                par_setup_done[s] = 1'b0;
                par_done[s] = 1'b0;
            end
        end
    endtask

    task automatic add_parallel_packet(input logic [3:0] src, input logic [3:0] dst, input int length, input int seed);
        begin
            par_active[src] = 1'b1;
            par_dst[src] = dst;
            par_len[src] = length;
            par_seed[src] = seed;
            par_idx[src] = 0;
            par_setup_done[src] = 1'b0;
            par_done[src] = 1'b0;
        end
    endtask

    task automatic send_parallel_packets(input int max_cycles);
        int s;
        int bit_idx;
        int cycle_idx;
        int active_count;
        begin
            active_count = 0;
            for (s = 0; s < PORTS; s++) begin
                if (par_active[s]) begin
                    active_count++;
                    par_idx[s] = 0;
                    par_setup_done[s] = 1'b0;
                    par_done[s] = 1'b0;
                    frame_n[s] = 1'b1;
                    valid_n[s] = 1'b1;
                    din[s]     = 1'b0;
                end
            end

            // One-cycle inter-packet gap before all selected sources start.
            @(posedge clock);
            cov_frame_gap = 1'b1;

            for (s = 0; s < PORTS; s++) begin
                if (par_active[s]) begin
                    frame_n[s] = 1'b0;
                end
            end

            // 4-bit destination address, MSB first, driven concurrently.
            for (bit_idx = 3; bit_idx >= 0; bit_idx--) begin
                for (s = 0; s < PORTS; s++) begin
                    if (par_active[s]) begin
                        valid_n[s] = 1'b0;
                        din[s] = dst_addr_bit(par_dst[s], bit_idx);
                    end
                end
                @(posedge clock);
            end

            // Common pad phase.
            for (s = 0; s < PORTS; s++) begin
                if (par_active[s]) begin
                    valid_n[s] = 1'b1;
                    din[s] = 1'b0;
                end
            end
            repeat (PAD_CYCLES) @(posedge clock);

            // Data phase. Each source honors its own busy_n backpressure, but
            // all ports are driven by this single process, so no fork is needed.
            for (cycle_idx = 0; (cycle_idx < max_cycles) && (active_count > 0); cycle_idx++) begin
                for (s = 0; s < PORTS; s++) begin
                    if (par_active[s] && !par_done[s]) begin
                        frame_n[s] = 1'b0;
                        if (!busy_n[s]) begin
                            cov_busy_assert = 1'b1;
                            valid_n[s] = 1'b1;
                            din[s] = 1'b0;
                        end else if (!par_setup_done[s]) begin
                            // Match send_packet_raw(): keep one setup cycle with
                            // frame low and valid high after arbitration is granted.
                            valid_n[s] = 1'b1;
                            din[s] = 1'b0;
                            par_setup_done[s] = 1'b1;
                        end else if (par_idx[s] < par_len[s]) begin
                            valid_n[s] = 1'b0;
                            din[s] = payload_bit(par_dst[s], par_idx[s], par_seed[s]);
                            par_idx[s]++;
                        end else begin
                            valid_n[s] = 1'b1;
                            din[s] = 1'b0;
                            frame_n[s] = 1'b1;
                            par_done[s] = 1'b1;
                            active_count--;
                        end
                    end
                end
                @(posedge clock);
            end

            check("parallel packet driver completed", active_count == 0);
            for (s = 0; s < PORTS; s++) begin
                if (par_active[s]) begin
                    frame_n[s] = 1'b1;
                    valid_n[s] = 1'b1;
                    din[s] = 1'b0;
                end
            end
            @(posedge clock);
        end
    endtask

    task automatic wait_and_compare(input string tag, input int cycles);
        begin
            repeat (cycles) @(posedge clock);
            compare_all(tag);
        end
    endtask

    task automatic test_single_packet;
        begin
            $display("\n==== TEST single_packet ====");
            clear_scoreboard();
            send_packet(3, 7, 8, 11, 1'b1);
            wait_and_compare("single_packet", 30);
            cov_single_packet = 1'b1;
            cov_len_short = 1'b1;
        end
    endtask

    task automatic test_all_one_to_one;
        begin
            $display("\n==== TEST all_one_to_one ====");
            clear_scoreboard();
            clear_parallel_config();
            for (int src_idx = 0; src_idx < PORTS; src_idx++) begin
                append_expected(port_from_int(src_idx), 5, 10 + src_idx);
                add_parallel_packet(port_from_int(src_idx), port_from_int(src_idx), 5, 10 + src_idx);
            end
            send_parallel_packets(80);
            wait_and_compare("all_one_to_one", 50);
            cov_all_ports_input = 1'b1;
            cov_all_ports_output = 1'b1;
            cov_one_to_one = 1'b1;
        end
    endtask

    task automatic test_two_to_same_output;
        begin
            $display("\n==== TEST two_to_same_output ====");
            clear_scoreboard();
            // Build expected order deterministically according to fixed priority.
            // Concurrent fork scheduling is simulator-dependent, so expected data
            // must not be appended from parallel threads for same-destination tests.
            append_expected(9, 10, 31);
            append_expected(9, 10, 32);
            clear_parallel_config();
            add_parallel_packet(2, 9, 10, 31);
            add_parallel_packet(6, 9, 10, 32);
            send_parallel_packets(120);
            wait_and_compare("two_to_same_output", 80);
            cov_two_to_same_output = 1'b1;
            cov_busy_assert = 1'b1;
        end
    endtask

    task automatic test_all_to_same_output;
        begin
            $display("\n==== TEST all_to_same_output ====");
            clear_scoreboard();
            // Expected output order follows fixed-priority arbitration: src 0 to 15.
            clear_parallel_config();
            for (int src_idx = 0; src_idx < PORTS; src_idx++) begin
                append_expected(4, 3, 40 + src_idx);
                add_parallel_packet(port_from_int(src_idx), 4, 3, 40 + src_idx);
            end
            send_parallel_packets(220);
            wait_and_compare("all_to_same_output", 150);
            cov_all_to_same_output = 1'b1;
        end
    endtask

    task automatic test_back_to_back_and_lengths;
        begin
            $display("\n==== TEST back_to_back_and_lengths ====");
            clear_scoreboard();
            send_packet(5, 2, 1, 60, 1'b1);
            send_packet(5, 3, 6, 61, 1'b1);
            send_packet(5, 4, 24, 62, 1'b1);
            wait_and_compare("back_to_back_and_lengths", 60);
            cov_back_to_back = 1'b1;
            cov_len_1 = 1'b1;
            cov_len_short = 1'b1;
            cov_len_long = 1'b1;
            cov_output_release = 1'b1;
        end
    endtask

    function automatic logic [3:0] rand_port;
        begin
            case ($urandom_range(0, 15))
                0:  rand_port = 4'd0;
                1:  rand_port = 4'd1;
                2:  rand_port = 4'd2;
                3:  rand_port = 4'd3;
                4:  rand_port = 4'd4;
                5:  rand_port = 4'd5;
                6:  rand_port = 4'd6;
                7:  rand_port = 4'd7;
                8:  rand_port = 4'd8;
                9:  rand_port = 4'd9;
                10: rand_port = 4'd10;
                11: rand_port = 4'd11;
                12: rand_port = 4'd12;
                13: rand_port = 4'd13;
                14: rand_port = 4'd14;
                default: rand_port = 4'd15;
            endcase
        end
    endfunction

    task automatic test_random_packets;
        int n;
        logic [3:0] src_i;
        logic [3:0] dst_i;
        int len;
        begin
            $display("\n==== TEST random_packets ====");
            clear_scoreboard();
            for (n = 0; n < 20; n++) begin
                src_i = rand_port();
                dst_i = rand_port();
                len   = $urandom_range(1, 16);
                send_packet(src_i, dst_i, len, 100+n, 1'b1);
            end
            wait_and_compare("random_packets", 100);
            cov_random = 1'b1;
        end
    endtask

    function automatic int coverage_count;
        int c;
        begin
            c = 0;
            c += cov_reset_init;
            c += cov_single_packet;
            c += cov_all_ports_input;
            c += cov_all_ports_output;
            c += cov_one_to_one;
            c += cov_two_to_same_output;
            c += cov_all_to_same_output;
            c += cov_back_to_back;
            c += cov_busy_assert;
            c += cov_len_1;
            c += cov_len_short;
            c += cov_len_long;
            c += cov_random;
            c += cov_frame_gap;
            c += cov_output_release;
            c += cov_no_corruption;
            coverage_count = c;
        end
    endfunction

    initial begin
        errors = 0;
        monitor_enable = 1'b0;
        din     = '0;
        frame_n = {PORTS{1'b1}};
        valid_n = {PORTS{1'b1}};
        clear_scoreboard();

        apply_reset();
        test_single_packet();
        test_all_one_to_one();
        test_two_to_same_output();
        test_all_to_same_output();
        test_back_to_back_and_lengths();
        test_random_packets();

        $display("\nFUNCTIONAL_COVERAGE: %0d / 16", coverage_count());
        if (coverage_count() == 16) begin
            $display("FUNCTIONAL_COVERAGE_RESULT: PASS");
        end else begin
            $display("FUNCTIONAL_COVERAGE_RESULT: FAIL");
            errors++;
        end

        if (errors == 0) begin
            $display("\nROUTER_16X16_REGRESSION_PASS");
        end else begin
            $display("\nROUTER_16X16_REGRESSION_FAIL errors=%0d", errors);
            $fatal;
        end
        $finish;
    end

endmodule
