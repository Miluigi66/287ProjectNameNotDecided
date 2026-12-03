// Per-room collision lookup for the four imported Zelda Level 1 rooms.
// Room ID: 0 = entrance, 1 = west, 2 = east, 3 = north.
// Address is the SAME 40-stride tile_addr produced by the existing movement FSM.
// Tile ID 0 = walkable, 1 = solid; existing is_wall() can remain unchanged.
module zeldaLevel1Collision (
    input wire clk,
    input wire [1:0] room_select,
    input wire [10:0] tile_addr,
    output reg [5:0] tile_id
);
    wire [5:0] entrance_id, west_id, east_id, north_id;

    roomMem #(.FILE_NAME("mem/zelda_collision_entrance.mif")) entrance_map (
        .clk(clk), .we(1'b0), .addr(tile_addr), .din(6'd0), .dout(entrance_id)
    );
    roomMem #(.FILE_NAME("mem/zelda_collision_west.mif")) west_map (
        .clk(clk), .we(1'b0), .addr(tile_addr), .din(6'd0), .dout(west_id)
    );
    roomMem #(.FILE_NAME("mem/zelda_collision_east.mif")) east_map (
        .clk(clk), .we(1'b0), .addr(tile_addr), .din(6'd0), .dout(east_id)
    );
    roomMem #(.FILE_NAME("mem/zelda_collision_north.mif")) north_map (
        .clk(clk), .we(1'b0), .addr(tile_addr), .din(6'd0), .dout(north_id)
    );

    always @(*) begin
        case (room_select)
            2'd0: tile_id = entrance_id;
            2'd1: tile_id = west_id;
            2'd2: tile_id = east_id;
            2'd3: tile_id = north_id;
            default: tile_id = 6'd1;
        endcase
    end
endmodule
