// ECE 287: reusable 17-room dungeon renderer.
// Single base background + directional door atlas + 9 reusable overlay tiles.
// The geometry tilemap ROM adds one read cycle, and the sprite atlas adds one:
// base/door graphics and video coordinates are delayed to match two cycles.
module zeldaLevel1Background (
    input wire clk,
    input wire active_pixels,
    input wire [9:0] x,
    input wire [9:0] y,
    input wire [3:0] door_mask,
    input wire [3:0] sprite_id,
    output reg [23:0] room_color
);
    wire in_room = active_pixels &&
                   (x >= 10'd64) && (x < 10'd576) &&
                   (y >= 10'd128) && (y < 10'd480);
    wire [7:0] px = (x - 10'd64) >> 1;
    wire [7:0] py = (y - 10'd128) >> 1;

    wire [15:0] base_addr = in_room ? {py,px} : 16'd0;
    (* ram_init_file = "mem/zelda_base_room.mif" *)
    reg [2:0] base_rom [0:45055];
    reg [2:0] base_idx_first, base_idx_second;

    reg door_on;
    reg [1:0] door_id;
    reg [4:0] door_x,door_y;
    always @(*) begin
        door_on=1'b0; door_id=2'd0; door_x=5'd0; door_y=5'd0;
        if (in_room) begin
            if (door_mask[3] && px>=8'd112 && px<8'd144 && py<8'd32) begin
                door_on=1'b1;door_id=2'd0;door_x=px-8'd112;door_y=py[4:0];
            end else if (door_mask[2] && px>=8'd112 && px<8'd144 && py>=8'd144) begin
                door_on=1'b1;door_id=2'd1;door_x=px-8'd112;door_y=py-8'd144;
            end else if (door_mask[1] && px<8'd32 && py>=8'd72 && py<8'd104) begin
                door_on=1'b1;door_id=2'd2;door_x=px[4:0];door_y=py-8'd72;
            end else if (door_mask[0] && px>=8'd224 && py>=8'd72 && py<8'd104) begin
                door_on=1'b1;door_id=2'd3;door_x=px-8'd224;door_y=py-8'd72;
            end
        end
    end
    wire [11:0] door_addr = {door_id,door_y,door_x};
    (* ram_init_file = "mem/zelda_door_atlas.mif" *)
    reg [2:0] door_rom [0:4095];
    reg [2:0] door_idx_first,door_idx_second;

    // sprite_id comes from a one-clock synchronous ROM in room geometry.
    // Delay the local pixel coordinates one clock to keep the atlas aligned.
    reg [7:0] px_d, py_d;
    wire [11:0] sprite_addr = {sprite_id,py_d[3:0],px_d[3:0]};
    (* ram_init_file = "mem/zelda_level1_overlay_atlas.mif" *)
    reg [2:0] sprite_rom [0:2559]; // IDs 0..9, 256 pixels each
    reg [2:0] sprite_idx;
    reg door_on_first,door_on_second;
    always @(posedge clk) begin
        base_idx_first <= base_rom[base_addr];
        base_idx_second <= base_idx_first;
        door_idx_first <= door_rom[door_addr];
        door_idx_second <= door_idx_first;
        door_on_first <= door_on;
        door_on_second <= door_on_first;
        px_d <= px;py_d <= py;
        sprite_idx <= sprite_rom[sprite_addr];
    end
    wire [2:0] color_index = door_on_second ? door_idx_second :
                             (sprite_idx!=3'd7) ? sprite_idx : base_idx_second;
    always @(*) begin
        case (color_index)
            3'd0:room_color=24'h008088;
            3'd1:room_color=24'h183C5C;
            3'd2:room_color=24'h00E8D8;
            3'd3:room_color=24'h000000;
            3'd4:room_color=24'h2038EC;
            default:room_color=24'h000000;
        endcase
    end
endmodule
