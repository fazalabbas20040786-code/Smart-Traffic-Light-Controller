`timescale 1ns/1ps

// Self-checking testbench for traffic_controller.
// The design is Verilog-2001; this testbench uses SystemVerilog's $fatal task.
module tb_traffic_controller;

    localparam [2:0] ST_A_GREEN  = 3'd0;
    localparam [2:0] ST_A_YELLOW = 3'd1;
    localparam [2:0] ST_ALL_RED1 = 3'd2;
    localparam [2:0] ST_B_GREEN  = 3'd3;
    localparam [2:0] ST_B_YELLOW = 3'd4;
    localparam [2:0] ST_ALL_RED2 = 3'd5;

    localparam [2:0] RED    = 3'b100;
    localparam [2:0] YELLOW = 3'b010;
    localparam [2:0] GREEN  = 3'b001;

    reg clk;
    reg rst_n;

    wire [2:0] road_a;
    wire [2:0] road_b;
    wire [2:0] state;

    // Short durations make the complete sequence quick to simulate.
    traffic_controller #(
        .GREEN_TICKS   (4),
        .YELLOW_TICKS  (2),
        .ALL_RED_TICKS (1)
    ) dut (
        .clk    (clk),
        .rst_n  (rst_n),
        .road_a (road_a),
        .road_b (road_b),
        .state  (state)
    );

    // 10 ns clock period (100 MHz in simulation-time terms).
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    // Generate a waveform file for EPWave.
    initial begin
        $dumpfile("traffic_controller.vcd");
        $dumpvars(0, tb_traffic_controller);
    end

    // Compare the observed state and lights against the expected values.
    task check_state;
        input [2:0] expected_state;
        input [2:0] expected_a;
        input [2:0] expected_b;
        begin
            if ((state !== expected_state) ||
                (road_a !== expected_a) ||
                (road_b !== expected_b)) begin
                $display("FAIL at %0t ns: state=%0d A=%b B=%b; expected state=%0d A=%b B=%b",
                         $time, state, road_a, road_b,
                         expected_state, expected_a, expected_b);
                $fatal(1);
            end else begin
                $display("PASS at %0t ns: state=%0d A=%b B=%b",
                         $time, state, road_a, road_b);
            end
        end
    endtask

    // Continuously check the key safety rule at each falling clock edge.
    // A road showing green or yellow requires the other road to show red.
    always @(negedge clk) begin
        if (rst_n === 1'b1) begin
            if (((road_a == GREEN)  && (road_b != RED)) ||
                ((road_a == YELLOW) && (road_b != RED)) ||
                ((road_b == GREEN)  && (road_a != RED)) ||
                ((road_b == YELLOW) && (road_a != RED))) begin
                $display("SAFETY CHECK FAILED at %0t ns: A=%b B=%b",
                         $time, road_a, road_b);
                $fatal(1);
            end
        end
    end

    initial begin
        // Begin in reset. The controller must start with Road A green.
        rst_n = 1'b0;
        repeat (2) @(posedge clk);
        #1;
        check_state(ST_A_GREEN, GREEN, RED);

        // Release reset away from the active clock edge.
        @(negedge clk);
        rst_n = 1'b1;
        #1;
        check_state(ST_A_GREEN, GREEN, RED);

        // Road A green lasts 4 rising edges.
        repeat (3) begin
            @(posedge clk);
            #1;
            check_state(ST_A_GREEN, GREEN, RED);
        end
        @(posedge clk);
        #1;
        check_state(ST_A_YELLOW, YELLOW, RED);

        // Road A yellow lasts 2 rising edges.
        @(posedge clk);
        #1;
        check_state(ST_A_YELLOW, YELLOW, RED);
        @(posedge clk);
        #1;
        check_state(ST_ALL_RED1, RED, RED);

        // The first all-red interval lasts 1 rising edge.
        @(posedge clk);
        #1;
        check_state(ST_B_GREEN, RED, GREEN);

        // Road B green lasts 4 rising edges.
        repeat (3) begin
            @(posedge clk);
            #1;
            check_state(ST_B_GREEN, RED, GREEN);
        end
        @(posedge clk);
        #1;
        check_state(ST_B_YELLOW, RED, YELLOW);

        // Road B yellow lasts 2 rising edges.
        @(posedge clk);
        #1;
        check_state(ST_B_YELLOW, RED, YELLOW);
        @(posedge clk);
        #1;
        check_state(ST_ALL_RED2, RED, RED);

        // The second all-red interval lasts 1 rising edge, then the cycle repeats.
        @(posedge clk);
        #1;
        check_state(ST_A_GREEN, GREEN, RED);

        // Verify that asserting reset during operation returns to the reset state.
        @(posedge clk);
        #1;
        @(negedge clk);
        rst_n = 1'b0;
        #1;
        check_state(ST_A_GREEN, GREEN, RED);

        $display("\nALL TRAFFIC CONTROLLER TESTS PASSED.");
        $finish;
    end

endmodule
