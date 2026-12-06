// ECE 287: four small room descriptions, shared between VGA and collisions.
// Room IDs: 0 entrance (1,1), 1 west (0,1), 2 east (2,1), 3 north (1,0).
// door_mask bits: [3] north [2] south [1] west [0] east.
// Tile IDs:
// 0 = floor / open passage
// 1 = wall
// 2 = statue        (solid)
// 3 = water         (solid)
// 4 = pillar        (solid)
// 5 = gravel A      (decorative only)
// 6 = gravel B      (decorative only)
// 7 = gravel C      (decorative only)
// The movement FSM now uses a 16-wide collision address (y_tile*16+x_tile).
module zeldaRoomGeometry (
    input  wire [1:0] room_select,
    input  wire [3:0] draw_tile_x,
    input  wire [3:0] draw_tile_y,
    input  wire [10:0] collision_addr,
    output reg  [3:0] door_mask,
    output wire [2:0] draw_tile_kind,
    output wire [5:0] collision_tile_id
);
    always @(*) begin
        case (room_select)
            2'd0: door_mask = 4'b1111; // entrance: show all four original doors; south is a visual entry only
            2'd1: door_mask = 4'b0001; // west: east
            2'd2: door_mask = 4'b0010; // east: west
            2'd3: door_mask = 4'b0100; // north: south
            default: door_mask = 4'b0000;
        endcase
    end

    // The same combinational function is used by graphics and the FSM.
    // Keep object positions aligned to 16x16 logical pixels.
    function [2:0] tile_kind;
        input [1:0] room;
        input [3:0] tx;
        input [3:0] ty;
        input [3:0] doors;
        begin
            tile_kind = 3'd0;

            // 2-tile-thick outside walls except at actual exits.
            if ((tx < 4'd2) || (tx > 4'd13) ||
                (ty < 4'd2) || (ty > 4'd8)) begin
                if ((doors[3] && (ty < 4'd2) &&
                     ((tx == 4'd7) || (tx == 4'd8))) ||
                    (doors[2] && (ty > 4'd8) &&
                     ((tx == 4'd7) || (tx == 4'd8))) ||
                    (doors[1] && (tx < 4'd2) &&
                     (ty >= 4'd4) && (ty <= 4'd6)) ||
                    (doors[0] && (tx > 4'd13) &&
                     (ty >= 4'd4) && (ty <= 4'd6)))
                    tile_kind = 3'd0; // walkable doorway
                else
                    tile_kind = 3'd1; // solid wall
            end else begin
                case (room)
                    2'd0: begin // entrance: reference-aligned statues and split water pools
                        // The original statue columns are 3, 6, 9 and 12,
                        // NOT 3, 6, 10, 13. Tile 13 stays clear between the
                        // east statue and the east doorway (tiles 14-15).
                        // Tile 2 similarly stays clear by the west door.
                        if (((tx == 4'd3) || (tx == 4'd6) ||
                             (tx == 4'd9) || (tx == 4'd12)) &&
                            ((ty == 4'd3) || (ty == 4'd5) || (ty == 4'd7)))
                            tile_kind = 3'd2;
                        // Lower water pools flank the central south-door
                        // path. Keeping columns 7-8 clear is necessary:
                        // water is solid in this game's collision model.
                        else if ((ty >= 4'd6) && (ty <= 4'd8) &&
                                 (((tx >= 4'd5) && (tx <= 4'd6)) ||
                                  ((tx >= 4'd9) && (tx <= 4'd10))))
                            tile_kind = 3'd3;
                    end
                    2'd2: begin // east: decorative gravel groups (no collision)
                        if ((((tx >= 4'd4) && (tx <= 4'd5)) ||
                              ((tx >= 4'd10) && (tx <= 4'd11))) &&
                            (ty >= 4'd4) && (ty <= 4'd6))
                            tile_kind = 3'd5;
                    end
                    2'd3: begin // north: decorative gravel strip (no collision)
                        if (((tx == 4'd7) || (tx == 4'd8)) &&
                            ((ty == 4'd4) || (ty == 4'd6)))
                            tile_kind = 3'd6;
                    end
                    
                    default: tile_kind = 3'd0; // west: empty
                endcase
            end
        end
    endfunction

    wire [2:0] room_tile_kind;
    assign room_tile_kind = tile_kind(room_select,
                                        draw_tile_x, draw_tile_y, door_mask);

    assign draw_tile_kind = room_tile_kind;

    wire [2:0] collision_kind;
    assign collision_kind = tile_kind(room_select,
                                        collision_addr[3:0],
                                        collision_addr[7:4], door_mask);

    // Decorative gravel should behave like floor for collision purposes
    assign collision_tile_id =
        (collision_kind == 3'd1) ? 6'd1 :   // wall
        (collision_kind == 3'd2) ? 6'd2 :   // statue
        (collision_kind == 3'd3) ? 6'd3 :   // water
        (collision_kind == 3'd4) ? 6'd4 :   // pillar
                                6'd0;     // floor / decorative gravel
endmodule
