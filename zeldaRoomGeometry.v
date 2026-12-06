// ECE 287 Zelda Eagle Level 1: room layouts from the supplied 6x6 map.
// 17 reachable rooms (16 teal rooms and one dark room), each 16 x 11 tiles.
// No locked doors or enemy/damage logic. Only open exits are implemented.
// Graphics ID 0=plain floor, 1=solid bright-cyan rock/block, 2=dark floor,
// 3=solid blue water, 4=walkable speckled GRAVEL in entrance,
// 5/6=blue statues, 7/8=dark statues, 9=stairs (decorative).
// Collision IDs: 0=walkable (includes all entrance gravel),
// 1=wall/solid rock, 2=statue, 3=water.
// Door mask [3:0] = north/south/west/east. Entrance south door is visual only.
module zeldaRoomGeometry (
    input  wire clk,
    input  wire [2:0] room_x,
    input  wire [2:0] room_y,
    input  wire [3:0] draw_tile_x,
    input  wire [3:0] draw_tile_y,
    input  wire [10:0] collision_addr,
    output reg  [3:0] door_mask,
    output reg        room_valid,
    output reg  [3:0] draw_sprite_id,
    output wire [5:0] collision_tile_id
);
    reg [4:0] room_index;
    always @(*) begin
        room_index = 5'd0;
        door_mask  = 4'b0000;
        room_valid = 1'b0;
        case ({room_y, room_x})
            6'd1: begin room_index = 5'd0; door_mask = 4'b0001; room_valid=1'b1; end // (1,0)
            6'd2: begin room_index = 5'd1; door_mask = 4'b0110; room_valid=1'b1; end // (2,0)
            6'd10: begin room_index = 5'd2; door_mask = 4'b1100; room_valid=1'b1; end // (2,1)
            6'd12: begin room_index = 5'd3; door_mask = 4'b0101; room_valid=1'b1; end // (4,1)
            6'd13: begin room_index = 5'd4; door_mask = 4'b0010; room_valid=1'b1; end // (5,1)
            6'd16: begin room_index = 5'd5; door_mask = 4'b0001; room_valid=1'b1; end // (0,2)
            6'd17: begin room_index = 5'd6; door_mask = 4'b0111; room_valid=1'b1; end // (1,2)
            6'd18: begin room_index = 5'd7; door_mask = 4'b1111; room_valid=1'b1; end // (2,2)
            6'd19: begin room_index = 5'd8; door_mask = 4'b0111; room_valid=1'b1; end // (3,2)
            6'd20: begin room_index = 5'd9; door_mask = 4'b1010; room_valid=1'b1; end // (4,2)
            6'd25: begin room_index = 5'd10; door_mask = 4'b1001; room_valid=1'b1; end // (1,3)
            6'd26: begin room_index = 5'd11; door_mask = 4'b1111; room_valid=1'b1; end // (2,3)
            6'd27: begin room_index = 5'd12; door_mask = 4'b1010; room_valid=1'b1; end // (3,3)
            6'd34: begin room_index = 5'd13; door_mask = 4'b1100; room_valid=1'b1; end // (2,4)
            6'd41: begin room_index = 5'd14; door_mask = 4'b0001; room_valid=1'b1; end // (1,5)
            6'd42: begin room_index = 5'd15; door_mask = 4'b1111; room_valid=1'b1; end // (2,5)
            6'd43: begin room_index = 5'd16; door_mask = 4'b0010; room_valid=1'b1; end // (3,5)
            default: begin room_index=5'd0; door_mask=4'b0000; room_valid=1'b0; end
        endcase
    end

    // A single compact ROM stores ALL room layouts, not one ROM per room.
    // Address = room_index*176 + tile_y*16 + tile_x.
    wire [12:0] room_start = ( {8'b0,room_index} << 7 ) +
                             ( {8'b0,room_index} << 5 ) +
                             ( {8'b0,room_index} << 4 );
    wire [12:0] draw_addr = (draw_tile_y <= 4'd10) ?
                           room_start + {5'b0, draw_tile_y, draw_tile_x} : 13'd0;
    wire [12:0] check_addr = room_start + {5'b0, collision_addr[7:0]};
    (* ram_init_file = "mem/zelda_level1_room_layout.mif" *)
    reg [3:0] tilemap [0:2991]; // 17 rooms * 176 tiles
    reg [3:0] check_sprite_id;
    always @(posedge clk) begin
        draw_sprite_id <= tilemap[draw_addr];
        check_sprite_id <= tilemap[check_addr];
    end

    // Convert collision address to current tile coordinates (16-wide stride).
    wire [3:0] tx = collision_addr[3:0];
    wire [3:0] ty = collision_addr[7:4];
    wire outside_floor = (tx < 4'd2) || (tx > 4'd13) ||
                         (ty < 4'd2) || (ty > 4'd8);
    wire in_doorway =
          (door_mask[3] && (ty < 4'd2) && ((tx == 4'd7)||(tx == 4'd8))) ||
          (door_mask[2] && (ty > 4'd8) && ((tx == 4'd7)||(tx == 4'd8))) ||
          (door_mask[1] && (tx < 4'd2) && (ty >= 4'd4)&&(ty <= 4'd6)) ||
          (door_mask[0] && (tx > 4'd13)&& (ty >= 4'd4)&&(ty <= 4'd6));

    // Sprite 1 is a SOLID cyan rock/block (not gravel).
    // Sprite 3 is solid water. Sprite 4 is the speckled GRAVEL PATCH
    // in the entrance and is WALKABLE. IDs 0/2/4/9 are walkable.
    // These IDs match the image atlas and the shared room-layout MIF.
    wire statue = (check_sprite_id == 4'd5) || (check_sprite_id == 4'd6) ||
                  (check_sprite_id == 4'd7) || (check_sprite_id == 4'd8);
    wire solid_rock = (check_sprite_id == 4'd1);
    wire water      = (check_sprite_id == 4'd3);
    assign collision_tile_id = (!room_valid || (outside_floor && !in_doorway)) ? 6'd1 :
                               solid_rock ? 6'd1 :  // cyan diamond block: SOLID
                               statue     ? 6'd2 :  // all statue variants: SOLID
                               water      ? 6'd3 :  // blue water: SOLID
                                             6'd0; // floor, gravel (ID4), stairs: WALKABLE
endmodule
