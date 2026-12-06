// Zelda Level 1: lossless 4-room background from user-provided reference map.
// 640x480 VGA: x=64..575, y=128..479 -> 256x176 logical pixels at 2x.
// ROOM SELECT: 0 entrance, 1 west, 2 east, 3 north.
// Memory ROM: 4 * 256 * 176 = 180224 words of 3-bit palette indices.
// Collision maps are stored separately; room_select comes from currentRoomX/Y.
// Link and HUD continue to be composited by gameInitiation.v.
module zeldaLevel1Background (
    input wire clk,
    input wire active_pixels,
    input wire [9:0] x,
    input wire [9:0] y,
    input wire [1:0] room_select,
    output reg [23:0] room_color
);
    wire object_on = in_room && (object_kind >= 3'd2) &&
                              (object_kind <= 3'd7);

    wire [2:0] object_slot = object_on ? (object_kind - 3'd2) : 3'd6;

    // 7 slots total:
    // 0 statue
    // 1 water
    // 2 pillar
    // 3 gravel A
    // 4 gravel B
    // 5 gravel C
    // 6 transparent/unused
    wire [10:0] object_addr = {object_slot, py[3:0], px[3:0]};

    reg [17:0] base_addr;
    always @(*) begin
        case (room_select)
            2'd0: base_addr = 18'd0;       // entrance
            2'd1: base_addr = 18'd45056;   // west
            2'd2: base_addr = 18'd90112;   // east
            2'd3: base_addr = 18'd135168;  // north
            default: base_addr = 18'd0;
        endcase
    end

    // Each stored room is row-major (176 rows x 256 columns).
    // game_y[7:0] * 256 + game_x[7:0] is a simple bit concatenation.
    wire [17:0] addr = in_room
        ? (base_addr + {2'b00, game_y[7:0], game_x[7:0]})
        : 18'd0;

    (* ram_init_file = "mem/zelda_level1_four_rooms.mif" *)
    reg [2:0] graphics_mem [0:180223];
    reg [2:0] color_index;
    always @(posedge clk)
        color_index <= graphics_mem[addr];

    always @(*) begin
        case (color_index)
            3'd0: room_color = 24'h008088; // stone teal
            3'd1: room_color = 24'h183C5C; // shadowed blue
            3'd2: room_color = 24'h00E8D8; // cyan highlight
            3'd3: room_color = 24'h000000; // dark opening / outline
            3'd4: room_color = 24'h2038EC; // statue / accent blue
            default: room_color = 24'h000000;
        endcase
    end
endmodule
