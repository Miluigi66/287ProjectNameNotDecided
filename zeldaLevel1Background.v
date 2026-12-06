// ECE 287 - Optimized Zelda Level 1 room renderer.
// One 256x176 background is reused by every dungeon room.
// A 4-door atlas overlays openings and one object atlas overlays statues,
// water, pillars and the ORIGINAL 32x48 gravel pattern (non-colliding).
// Exact graphics MIF depth:
//   zelda_base_room.mif   45056 x 3 bits
//   zelda_door_atlas.mif   4096 x 3 bits
//   zelda_object_atlas.mif 2560 x 3 bits
// All ROMs are synchronous, so layer enable bits are delayed by one clock.
module zeldaLevel1Background (
    input  wire        clk,
    input  wire        active_pixels,
    input  wire [9:0]  x,
    input  wire [9:0]  y,
    input  wire [3:0]  door_mask,
    input  wire [2:0]  object_kind,
    output reg  [23:0] room_color
);
    // NES 256x176 dungeon portion of a centered 640x480 VGA display, x2.
    wire in_room = active_pixels &&
                   (x >= 10'd64) && (x < 10'd576) &&
                   (y >= 10'd128) && (y < 10'd480);
    wire [7:0] px = (x - 10'd64) >> 1;
    wire [7:0] py = (y - 10'd128) >> 1;

    // One shared background image, no per-room duplication.
    wire [15:0] base_addr = in_room ? {py, px} : 16'd0;
    (* ram_init_file = "mem/zelda_base_room.mif" *)
    reg [2:0] base_rom [0:45055];
    reg [2:0] base_idx;

    // Door atlas: 0=north, 1=south, 2=west, 3=east, each 32x32.
    reg door_on;
    reg [1:0] door_id;
    reg [4:0] door_x, door_y;
    always @(*) begin
        door_on = 1'b0;
        door_id = 2'd0;
        door_x  = 5'd0;
        door_y  = 5'd0;
        if (in_room) begin
            if (door_mask[3] && px >= 8'd112 && px < 8'd144 && py < 8'd32) begin
                door_on = 1'b1;
                door_id = 2'd0;
                door_x = px - 8'd112;
                door_y = py[4:0];
            end else if (door_mask[2] && px >= 8'd112 && px < 8'd144 && py >= 8'd144) begin
                door_on = 1'b1;
                door_id = 2'd1;
                door_x = px - 8'd112;
                door_y = py - 8'd144;
            end else if (door_mask[1] && px < 8'd32 && py >= 8'd72 && py < 8'd104) begin
                door_on = 1'b1;
                door_id = 2'd2;
                door_x = px[4:0];
                door_y = py - 8'd72;
            end else if (door_mask[0] && px >= 8'd224 && py >= 8'd72 && py < 8'd104) begin
                door_on = 1'b1;
                door_id = 2'd3;
                door_x = px - 8'd224;
                door_y = py - 8'd72;
            end
        end
    end
    wire [11:0] door_addr = {door_id, door_y, door_x};
    (* ram_init_file = "mem/zelda_door_atlas.mif" *)
    reg [2:0] door_rom [0:4095];
    reg [2:0] door_idx;

    // Object atlas:
    //   [0..255]     statue 16x16
    //   [256..511]   water 16x16
    //   [512..767]   pillar 16x16
    //   [768..1023]  transparent/unused
    //   [1024..2559] EXACT original gravel, 32x48 (reused in 3 locations)
    // Index 7 in the MIF is transparent and shows the base below.
    wire solid_on  = in_room && (object_kind >= 3'd2) && (object_kind <= 3'd4);
    wire gravel_on = in_room && ((object_kind == 3'd5) || (object_kind == 3'd6));
    wire object_on = solid_on || gravel_on;

    wire [1:0] solid_slot = object_kind - 3'd2;
    wire [11:0] solid_addr = {2'b00, solid_slot, py[3:0], px[3:0]};

    // East patterns start at x=64 or x=160 (both aligned to 32).
    // North pattern starts at x=112, which needs a different origin.
    wire [4:0] gravel_x_east  = px[4:0];
    wire [4:0] gravel_x_north = px - 8'd112;
    wire [4:0] gravel_x = (object_kind == 3'd6) ? gravel_x_north : gravel_x_east;
    wire [5:0] gravel_y = py - 8'd64;
    wire [11:0] gravel_addr = 12'd1024 + {1'b0, gravel_y, gravel_x};
    wire [11:0] object_addr = gravel_on ? gravel_addr : solid_addr;

    (* ram_init_file = "mem/zelda_object_atlas.mif" *)
    reg [2:0] object_rom [0:2559];
    reg [2:0] object_idx;

    // Synchronous reads: enable bits must be delayed by the same one cycle.
    reg door_on_d, object_on_d;
    always @(posedge clk) begin
        base_idx    <= base_rom[base_addr];
        door_idx    <= door_rom[door_addr];
        object_idx  <= object_rom[object_addr];
        door_on_d   <= door_on;
        object_on_d <= object_on;
    end

    wire [2:0] selected_idx = door_on_d ? door_idx :
                              (object_on_d && object_idx != 3'd7) ? object_idx :
                              base_idx;
    always @(*) begin
        case (selected_idx)
            3'd0: room_color = 24'h008088; // teal stone
            3'd1: room_color = 24'h183C5C; // dark blue
            3'd2: room_color = 24'h00E8D8; // cyan
            3'd3: room_color = 24'h000000; // shadow
            3'd4: room_color = 24'h2038EC; // blue accent
            default: room_color = 24'h000000;
        endcase
    end
endmodule
