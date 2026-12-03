// Static 256x64 logical-pixel Zelda-style HUD for the current 640x480 VGA mode.
// Displayed at 2x scale in the center 512 pixels (physical x=64..575, y=0..127).
// The MIF contains 16384 24-bit RGB words, addressed as {hud_y, hud_x}.
// Output is synchronous (registered); allow for ROM read latency when compositing.
module zeldaHUD #(
    parameter FILE_NAME = "mem/zelda_hud_demo.mif"
)(
    input  wire        clk,
    input  wire        active_pixels,
    input  wire [9:0]  x,
    input  wire [9:0]  y,
    output reg  [23:0] hud_color
);

    wire in_hud = active_pixels &&
                  (x >= 10'd64) && (x < 10'd576) &&
                  (y < 10'd128);

    wire [9:0] local_x = x - 10'd64;
    wire [7:0] hud_x = local_x[8:1]; // physical 512 -> logical 256
    wire [5:0] hud_y = y[6:1];       // physical 128 -> logical 64
    wire [13:0] hud_addr = in_hud ? {hud_y, hud_x} : 14'd0;

    (* ram_init_file = FILE_NAME *)
    reg [23:0] hud_rom [0:16383];

    always @(posedge clk) begin
        hud_color <= hud_rom[hud_addr];
    end

endmodule
