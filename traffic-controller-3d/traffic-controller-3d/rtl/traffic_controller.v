// -----------------------------------------------------------------------------
// Project : Two-road traffic light controller
// Language: Verilog-2001
// Purpose : Educational FSM-based traffic light controller
// -----------------------------------------------------------------------------

module traffic_controller #(
    // Durations are measured in rising clock edges, not seconds.
    parameter integer GREEN_TICKS    = 10,
    parameter integer YELLOW_TICKS   = 3,
    parameter integer ALL_RED_TICKS  = 2
)(
    input  wire       clk,
    input  wire       rst_n,       // Active-low asynchronous reset
    output reg  [2:0] road_a,      // {RED, YELLOW, GREEN}
    output reg  [2:0] road_b,      // {RED, YELLOW, GREEN}
    output reg  [2:0] state        // Exposed for waveform/debug visibility
);

    // State encoding
    localparam [2:0] S_A_GREEN  = 3'd0;
    localparam [2:0] S_A_YELLOW = 3'd1;
    localparam [2:0] S_ALL_RED1 = 3'd2;
    localparam [2:0] S_B_GREEN  = 3'd3;
    localparam [2:0] S_B_YELLOW = 3'd4;
    localparam [2:0] S_ALL_RED2 = 3'd5;

    // A 32-bit counter keeps the example simple and supports large durations.
    reg [31:0] timer_count;
    reg [2:0]  next_state;

    // Combinational next-state logic.
    // Each state lasts for its configured number of clock cycles.
    always @(*) begin
        next_state = state;

        case (state)
            S_A_GREEN: begin
                if (timer_count == GREEN_TICKS - 1)
                    next_state = S_A_YELLOW;
            end

            S_A_YELLOW: begin
                if (timer_count == YELLOW_TICKS - 1)
                    next_state = S_ALL_RED1;
            end

            S_ALL_RED1: begin
                if (timer_count == ALL_RED_TICKS - 1)
                    next_state = S_B_GREEN;
            end

            S_B_GREEN: begin
                if (timer_count == GREEN_TICKS - 1)
                    next_state = S_B_YELLOW;
            end

            S_B_YELLOW: begin
                if (timer_count == YELLOW_TICKS - 1)
                    next_state = S_ALL_RED2;
            end

            S_ALL_RED2: begin
                if (timer_count == ALL_RED_TICKS - 1)
                    next_state = S_A_GREEN;
            end

            default: begin
                // Recover to a known safe sequence if the state is invalid.
                next_state = S_A_GREEN;
            end
        endcase
    end

    // State and timer registers.
    // The timer restarts at zero whenever the FSM changes state.
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state       <= S_A_GREEN;
            timer_count <= 32'd0;
        end else begin
            state <= next_state;

            if (next_state != state)
                timer_count <= 32'd0;
            else
                timer_count <= timer_count + 1'b1;
        end
    end

    // Moore-style output logic: traffic lights depend only on the current state.
    // Bit order is {RED, YELLOW, GREEN}.
    always @(*) begin
        // Safe default: both roads red.
        road_a = 3'b100;
        road_b = 3'b100;

        case (state)
            S_A_GREEN: begin
                road_a = 3'b001;
                road_b = 3'b100;
            end

            S_A_YELLOW: begin
                road_a = 3'b010;
                road_b = 3'b100;
            end

            S_ALL_RED1: begin
                road_a = 3'b100;
                road_b = 3'b100;
            end

            S_B_GREEN: begin
                road_a = 3'b100;
                road_b = 3'b001;
            end

            S_B_YELLOW: begin
                road_a = 3'b100;
                road_b = 3'b010;
            end

            S_ALL_RED2: begin
                road_a = 3'b100;
                road_b = 3'b100;
            end

            default: begin
                road_a = 3'b100;
                road_b = 3'b100;
            end
        endcase
    end

endmodule
