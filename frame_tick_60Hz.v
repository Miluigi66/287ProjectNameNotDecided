module frame_tick_60Hz (
    input  wire clk_in,   // 50 MHz input clock
    input  wire rst_n,    // Active-low reset
    output reg  tick_60Hz, // 1-cycle pulse at 60 Hz
    input wire wait_for_pause // Input signal to pause the tick generation
);
    // 50,000,000 Hz / 60 Hz = 833,333 cycles per frame
    parameter MAX_COUNT = 20'd833_332;
    reg [19:0] counter;

    always @(posedge clk_in or negedge rst_n) begin
        if (!rst_n) begin
            counter   <= 20'd0;
            tick_60Hz <= 1'b0;
        end else begin
            if (wait_for_pause) begin
                // If wait_for_pause is high, hold the counter and tick low
                counter   <= counter;
                tick_60Hz <= 1'b0;
            end else begin
                if (counter == MAX_COUNT) begin
                    counter   <= 20'd0;
                    tick_60Hz <= 1'b1; // Generate a 1-cycle pulse
                end else begin
                    counter   <= counter + 20'd1;
                    tick_60Hz <= 1'b0; // Keep tick low until next pulse
                end
            end
        end
    end
endmodule
