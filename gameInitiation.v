// This is for a Legend of zelda like game on the:
// FPGA on the DE1-SOC: Cyclone V SoC 5CSEMA5F31C6



module gameInitiation	(
  	//////////// ADC //////////
	//output		          		ADC_CONVST,
	//output		          		ADC_DIN,
	//input 		          		ADC_DOUT,
	//output		          		ADC_SCLK,

	//////////// Audio //////////
	//input 		          		AUD_ADCDAT,
	//inout 		          		AUD_ADCLRCK,
	//inout 		          		AUD_BCLK,
	//output		          		AUD_DACDAT,
	//inout 		          		AUD_DACLRCK,
	//output		          		AUD_XCK,

	//////////// CLOCK //////////
	//input 		          		CLOCK2_50,
	//input 		          		CLOCK3_50,
	//input 		          		CLOCK4_50,
	input 		          		CLOCK_50,

	//////////// SDRAM //////////
	//output		    [12:0]		DRAM_ADDR,
	//output		     [1:0]		DRAM_BA,
	//output		          		DRAM_CAS_N,
	//output		          		DRAM_CKE,
	//output		          		DRAM_CLK,
	//output		          		DRAM_CS_N,
	//inout 		    [15:0]		DRAM_DQ,
	//output		          		DRAM_LDQM,
	//output		          		DRAM_RAS_N,
	//output		          		DRAM_UDQM,
	//output		          		DRAM_WE_N,

	//////////// I2C for Audio and Video-In //////////
	//output		          		FPGA_I2C_SCLK,
	//inout 		          		FPGA_I2C_SDAT,

	//////////// SEG7 //////////
	//output		     [6:0]		HEX0,
	//output		     [6:0]		HEX1,
	//output		     [6:0]		HEX2,
	//output		     [6:0]		HEX3,
	//output		     [6:0]		HEX4,
	//output		     [6:0]		HEX5,

	//////////// IR //////////
	//input 		          		IRDA_RXD,
	//output		          		IRDA_TXD,

	//////////// KEY //////////
	input 		     [3:0]		KEY,

	//////////// LED //////////
	//output		     [9:0]		LEDR,

	//////////// PS2 //////////
	//inout 		          		PS2_CLK,
	//inout 		          		PS2_CLK2,
	//inout 		          		PS2_DAT,
	//inout 		          		PS2_DAT2,

	//////////// SW //////////
	input 		     [9:0]		SW,

	//////////// Video-In //////////
	//input 		          		TD_CLK27,
	//input 		     [7:0]		TD_DATA,
	//input 		          		TD_HS,
	//output		          		TD_RESET_N,
	//input 		          		TD_VS,

	//////////// VGA //////////
	output		          		VGA_BLANK_N,
	output reg	     [7:0]		VGA_B,
	output		          		VGA_CLK,
	output reg	     [7:0]		VGA_G,
	output		          		VGA_HS,
	output reg	     [7:0]		VGA_R,
	output		          		VGA_SYNC_N,
	output		          		VGA_VS

	//////////// GPIO_0, GPIO_0 connect to GPIO Default //////////
	//inout 		    [35:0]		GPIO_0,

	//////////// GPIO_1, GPIO_1 connect to GPIO Default //////////
	//inout 		    [35:0]		GPIO_1

);


// The only conection between PROCESSING BLOCK and VGA BLOCK is the entiy list
// The PROCESSING BLOCK will read the entity list and up date based on player input and AI algorithm
// The VGA BLOCK will read the entity list and update the screen based on the entity list

// ------------------------------------------------------- Top level assignments/wire/reg declarations
// VGA driver signals
wire [9:0]x; // current x
wire [9:0]y; // current y - 10 bits = 1024 ... a little bit more than we need
always @(*)
begin
	{VGA_R, VGA_G, VGA_B} = vga_color;
end
reg [23:0] vga_color;
wire [23:0] hud_color; //TEMPORARY HUD impemetation
wire active_pixels; // is on when we're in the active draw space

// Clock and reset
wire clk;
wire rst;
assign clk = CLOCK_50;
assign rst = SW[0];
// Pause signal
wire pause;
assign pause = SW[1];


// ----------------------------------- Instantiation of the 60Hz clock tick generator
wire clock_60hz_tick;
frame_tick_60Hz frame_tick_60Hz_inst (
	.clk_in(clk),
	.rst_n(rst),
	.tick_60Hz(clock_60hz_tick)
);

// ----------------------------------- Instantiation of memory wire/reg declarations
// Entity data memory block signals
wire [35:0] entity_data_dout;
wire entity_data_we;
wire [3:0] entity_data_addr;
wire [35:0] entity_data_din;


// Entity sprite memory block signals
wire [23:0] entity_sprite_dout;
wire entity_sprite_we;
wire [7:0] entity_sprite_addr;
wire [23:0] entity_sprite_din;

// -------------------- Each room
// Room tile memory block signals
reg [23:0] room_tile_dout; // The output of the selected room tile memory block
wire [23:0] room_tile_set0_dout;
wire [23:0] room_tile_set1_dout;
wire [23:0] room_tile_set2_dout;




wire room_tile_we;
wire [7:0] room_tile_addr;
wire [23:0] room_tile_din;
// Map data memory block signals
wire [2:0] map_data_dout;
wire map_data_we;
wire [3:0] map_data_addr;
wire [2:0] map_data_din;

// Need 2 sets of room mem for collision detection, so we can read the room tile data without disturbing the VGA scanout.
// Room tile memory block signals
reg [5:0] room_data_dout;
wire [5:0] room_data_set0_dout;
wire [5:0] room_data_set1_dout;
// Collision detection room tile memory block signals
wire [5:0] collision_room_set0_dout;
wire [5:0] collision_room_set1_dout;



wire room_data_we;
wire [10:0] room_data_addr;
wire [5:0] room_data_din;
reg [10:0] collision_addr;
reg [5:0] collision_tile_dout; // Legacy tile ROM output (kept for compatibility)

// Original Level 1 whole-room integration:
// Full-color room graphics and lightweight collision IDs are separate.
wire [5:0] level1_collision_tile_id;
wire [23:0] level1_color;


// -------------------- All entity data
/* How the bits are laid out for the entity data memory block
    35:30 - Entity ID (6 bits)
    29:20 - X Position (10 bits)
    19:10 - Y Position (10 bits)
    9:8   - Direction (2 bits)
    7:4   - AI State (4 bits)
    3:0   - HP (4 bits)
*/

// Player

reg [9:0] playerX;
reg [9:0] playerY;

/*
always @(*)
begin
	{playerX, playerY} = playerData[29:10];
end
*/
reg [35:0] playerData;




// ------------------------------------------------------------------------------ MEMORY BLOCKS


// ---------------------------------------------------- Sprites
entitySprite #(
    .FILE_NAME("mem/link_still.mif")
) entitySprite_inst (
	.clk(clk),
	.we(entity_sprite_we),
	.addr(entity_sprite_addr),
	.din(entity_sprite_din),
	.dout(entity_sprite_dout)
);
assign entity_sprite_we = 1'b0; // No writing to the sprite memory in this design
assign entity_sprite_din = 24'h000000; // Default to black if no match



// ---------------------------------------------------- Tiles
// Tile ID 0 is black, ID 1 is a white wall, and ID 2 is a rainbow wall.

// ID 0 = default tile set
roomTiles #(
	.FILE_NAME("mem/zelda_floor_16x16.mif")
) roomTiles_set0_inst (
	.clk(clk),
	.we(room_tile_we),
	.addr(room_tile_addr),
	.din(room_tile_din),
	.dout(room_tile_set0_dout)
);

roomTiles #(
	.FILE_NAME("mem/zelda_wall_16x16.mif")
) roomTiles_set1_inst (
	.clk(clk),
	.we(room_tile_we),
	.addr(room_tile_addr),
	.din(room_tile_din),
	.dout(room_tile_set1_dout)
);

roomTiles #(
	.FILE_NAME("mem/zelda_statue_16x16.mif")
) roomTiles_set2_inst (
	.clk(clk),
	.we(room_tile_we),
	.addr(room_tile_addr),
	.din(room_tile_din),
	.dout(room_tile_set2_dout)
);


// The room tile output is selected based on the value read from the room memory.
always @(*) begin
	case (room_data_dout)
		6'd0: room_tile_dout = room_tile_set0_dout; // Empty tile
		6'd1: room_tile_dout = room_tile_set1_dout; // Wall
		6'd2: room_tile_dout = room_tile_set2_dout; // Wall
		default: room_tile_dout = 24'h000000; // Default to black if no match
	endcase
end


// ---------------------------------------------------- Rooms

// blank room of just 0s
roomMem #(
	.FILE_NAME("mem/defultRoom.mif")
) roomMem_inst (
	.clk(clk),
	.we(room_data_we),
	.addr(room_data_addr),
	.din(room_data_din),
	.dout(room_data_set0_dout)
);

roomMem #(
	.FILE_NAME("mem/rainbowRoom.mif")
) roomMem_set1_inst (
	.clk(clk),
	.we(room_data_we),
	.addr(room_data_addr),
	.din(room_data_din),
	.dout(room_data_set1_dout)
);


always @(*) begin
	case (map_data_dout)
		3'd0: room_data_dout = room_data_set0_dout;
		3'd1: room_data_dout = room_data_set1_dout;
		default: room_data_dout = room_data_set0_dout;
	endcase
end

// ---------------------------------------------------- Collision detection Rooms
// Separate synchronous ROM reads let movement check tiles without disturbing VGA scanout.
roomMem #(
	.FILE_NAME("mem/defultRoom.mif")
) collisionRoom_set0_inst (
	.clk(clk),
	.we(1'b0),
	.addr(collision_addr),
	.din(6'd0),
	.dout(collision_room_set0_dout)
);

roomMem #(
	.FILE_NAME("mem/rainbowRoom.mif")
) collisionRoom_set1_inst (
	.clk(clk),
	.we(1'b0),
	.addr(collision_addr),
	.din(6'd0),
	.dout(collision_room_set1_dout)
);

// Collision detection tile output is selected based on the value read from the room memory.
always @(*) begin
	case (map_data_dout)
		3'd0: collision_tile_dout = collision_room_set0_dout;
		3'd1: collision_tile_dout = collision_room_set1_dout;
		default: collision_tile_dout = collision_room_set0_dout;
	endcase
end
// ---------------------------------------------------------------------------------------------------- Add more tile types here as needed for walls
// function to return true if the tile is a wall, false otherwise
function is_wall;
	input [5:0] tile_id;
	begin
		// Just keep adding to this list as "walls" are added
		is_wall = (tile_id == 6'd1) ||  // wall
          (tile_id == 6'd2) ||  // statue
          (tile_id == 6'd3) ||  // water
          (tile_id == 6'd4);    // pillar
	end
endfunction
// Check the matching collision ROM for the displayed dungeon room.
wire collision_is_wall = is_wall(level1_collision_tile_id);

// ---------------------------------------------------- Maps

// The room tile output is selected based on the tile ID stored in room memory.
// blank map of just 0s
mapMem #(
	.FILE_NAME("mem/defultMap.mif")
) mapMem_inst (
	.clk(clk),
	.we(map_data_we),
	.addr(map_data_addr),
	.din(map_data_din),
	.dout(map_data_dout)
);

// ----------------------------------- Parameters for global state machine PROCESSING BLOCK
`include "gameStates.vh"


// ----------------------------------- Instantiation of State Machine Cores
// PROCESSING BLOCK
    // State Machine Cores
	wire [2:0] SGC;
	wire [2:0] SCC;
    // State helper signals
    wire load_map_done, entity_list_done, current_entity_is_player, room_collision_done, enemy_collision_done;




// -------------------------------------------------------------------------------------- PROCESSING BLOCKS



// --------------------------------------------------------------------- Player movement

// Active-High movement buttons from inverted active-low KEYs
wire btn_up    = ~KEY[0];
wire btn_down  = ~KEY[1];
wire btn_left  = ~KEY[2];
wire btn_right = ~KEY[3];
parameter [9:0] MOVESPEED = 10'd1;


// Player current room coordinates (0-3 for a 4x4 grid of rooms)
reg [1:0] currentRoomX;
reg [1:0] currentRoomY;


/* How this works:
	- The player can move in four directions (up, down, left, right) using the KEY inputs.
	- The player's position is updated based on the movement buttons.
	- The player can exit the current room by moving to the edge of the room.

	So the fsm will have states for:
	- Waiting for player input
	- Checking for horizontal movement and collisions
*/
// ------------------------------------------------------------------------ NOTE MOVE TO gaveStates.vh LATER
localparam [3:0]
	MOVE_IDLE = 4'd0, // Waiting for player input
	MOVE_H_WAIT_FIRST = 4'd1, // Waiting for first horizontal collision check
	MOVE_H_CHECK_FIRST = 4'd2, // Checking first horizontal collision
	MOVE_H_WAIT_SECOND = 4'd3, // Waiting for second horizontal collision check
	MOVE_H_CHECK_SECOND = 4'd4, // Checking second horizontal collision
	MOVE_H_DONE = 4'd5, // Horizontal movement done, check if vertical movement is pending
	MOVE_V_WAIT_FIRST = 4'd6, // Waiting for first vertical collision check
	MOVE_V_CHECK_FIRST = 4'd7, // Checking first vertical collision
	MOVE_V_WAIT_SECOND = 4'd8, // Waiting for second vertical collision check
	MOVE_V_CHECK_SECOND = 4'd9, // Checking second vertical collision
	MOVE_APPLY = 4'd10, // Apply the movement to the player's position
	MOVE_EXIT_WAIT_FIRST = 4'd11, // Waiting for first exit collision check
	MOVE_EXIT_CHECK_FIRST = 4'd12, // Checking first exit collision
	MOVE_EXIT_WAIT_SECOND = 4'd13, // Waiting for second exit collision check
	MOVE_EXIT_CHECK_SECOND = 4'd14; // Checking second exit collision

localparam [1:0]
	EXIT_LEFT = 2'd0, // Player is trying to exit the room to the left
	EXIT_RIGHT = 2'd1, // Player is trying to exit the room to the right
	EXIT_UP = 2'd2, // Player is trying to exit the room upwards
	EXIT_DOWN = 2'd3; // Player is trying to exit the room downwards

reg [3:0] move_state;
reg [9:0] candidateX;
reg [9:0] candidateY;
reg pending_vertical;
reg horizontal_right;
reg vertical_down;
reg [1:0] pending_exit;

// Function to calculate the room tile address based on pixel coordinates
function [10:0] room_tile_address;
	input [9:0] pixel_x;
	input [9:0] pixel_y;
	begin
		room_tile_address = (pixel_y[9:4] * 11'd40) + pixel_x[9:4];
	end
endfunction


// Calculate the requested player position based on button inputs and current position
wire [9:0] requested_player_x =
	(btn_left && !btn_right && playerX >= MOVESPEED)
		? playerX - MOVESPEED
		: (btn_right && !btn_left && playerX + MOVESPEED <= 10'd240)
			? playerX + MOVESPEED
			: playerX;

wire [9:0] requested_player_y =
	(btn_up && !btn_down && playerY >= MOVESPEED)
		? playerY - MOVESPEED
		: (btn_down && !btn_up && playerY + MOVESPEED <= 10'd160)
			? playerY + MOVESPEED
			: playerY;

// Check if the player is at the edge of the room and wants to exit
wire exit_left =
    btn_left && !btn_right && (playerX == 10'd0) && (currentRoomX > 2'd0);
wire exit_right =
    btn_right && !btn_left && (playerX == 10'd240) && (currentRoomX < 2'd3);
wire exit_up =
    btn_up && !btn_down && (playerY == 10'd0) && (currentRoomY > 2'd0);
wire exit_down =
    btn_down && !btn_up && (playerY == 10'd160) && (currentRoomY < 2'd3);

always @(posedge clk or negedge rst) begin
    if (!rst) begin
        playerX <= 10'd120;
        playerY <= 10'd80;
        currentRoomX <= 2'd1; // Entrance room (1,1)
        currentRoomY <= 2'd1; // Entrance room (1,1)
		candidateX <= 10'd120;
		candidateY <= 10'd80;
		pending_vertical <= 1'b0;
		horizontal_right <= 1'b0;
		vertical_down <= 1'b0;
		pending_exit <= EXIT_LEFT;
		collision_addr <= 11'd0;
		move_state <= MOVE_IDLE;
    end

	else begin
		case (move_state)
			// Waiting for player input and checking for room exits
			MOVE_IDLE: begin
				if (clock_60hz_tick) begin
					if (exit_left) begin
						pending_exit <= EXIT_LEFT;
						collision_addr <= room_tile_address(10'd0, playerY);
						move_state <= MOVE_EXIT_WAIT_FIRST;
					end else if (exit_right) begin
						pending_exit <= EXIT_RIGHT;
						collision_addr <= room_tile_address(10'd255, playerY);
						move_state <= MOVE_EXIT_WAIT_FIRST;
					end else if (exit_up) begin
						pending_exit <= EXIT_UP;
						collision_addr <= room_tile_address(playerX, 10'd0);
						move_state <= MOVE_EXIT_WAIT_FIRST;
					end else if (exit_down) begin
						pending_exit <= EXIT_DOWN;
						collision_addr <= room_tile_address(playerX, 10'd175);
						move_state <= MOVE_EXIT_WAIT_FIRST;
					end else begin
						candidateX <= requested_player_x;
						candidateY <= requested_player_y;
						pending_vertical <= (requested_player_y != playerY);
						horizontal_right <= (btn_right && !btn_left);
						vertical_down <= (btn_down && !btn_up);

						if (requested_player_x != playerX) begin
							collision_addr <= room_tile_address(
								(btn_right && !btn_left)
									? requested_player_x + PLAYERSIZE
									: requested_player_x,
								playerY
							);
							move_state <= MOVE_H_WAIT_FIRST;
						end else if (requested_player_y != playerY) begin
							collision_addr <= room_tile_address(
								playerX,
								(btn_down && !btn_up)
									? requested_player_y + PLAYERSIZE
									: requested_player_y
							);
							move_state <= MOVE_V_WAIT_FIRST;
						end
					end
				end
			end

			// Wait a clock cycle for the collision detection to complete before checking the result
			MOVE_H_WAIT_FIRST: begin
				move_state <= MOVE_H_CHECK_FIRST;
			end

			// Check the result of the first horizontal collision detection
			MOVE_H_CHECK_FIRST: begin
				if (collision_is_wall) begin
					candidateX <= playerX;
					move_state <= MOVE_H_DONE;
				end else begin
					collision_addr <= room_tile_address(
						horizontal_right ? candidateX + PLAYERSIZE : candidateX,
						playerY + PLAYERSIZE
					);
					move_state <= MOVE_H_WAIT_SECOND;
				end
			end

			// Wait a clock cycle for the collision detection to complete before checking the result
			MOVE_H_WAIT_SECOND: begin
				move_state <= MOVE_H_CHECK_SECOND;
			end

			// Check the result of the second horizontal collision detection
			MOVE_H_CHECK_SECOND: begin
				if (collision_is_wall)
					candidateX <= playerX;
				move_state <= MOVE_H_DONE;
			end

			// After horizontal movement is done, check if vertical movement is pending
			MOVE_H_DONE: begin
				if (pending_vertical) begin
					collision_addr <= room_tile_address(
						candidateX,
						vertical_down ? candidateY + PLAYERSIZE : candidateY
					);
					move_state <= MOVE_V_WAIT_FIRST;
				end else begin
					move_state <= MOVE_APPLY;
				end
			end

			// Wait a clock cycle for the collision detection to complete before checking the result
			MOVE_V_WAIT_FIRST: begin
				move_state <= MOVE_V_CHECK_FIRST;
			end

			// Check the result of the first vertical collision detection
			MOVE_V_CHECK_FIRST: begin
				if (collision_is_wall) begin
					candidateY <= playerY;
					move_state <= MOVE_APPLY;
				end else begin
					collision_addr <= room_tile_address(
						candidateX + PLAYERSIZE,
						vertical_down ? candidateY + PLAYERSIZE : candidateY
					);
					move_state <= MOVE_V_WAIT_SECOND;
				end
			end

			// Wait a clock cycle for the collision detection to complete before checking the result
			MOVE_V_WAIT_SECOND: begin
				move_state <= MOVE_V_CHECK_SECOND;
			end

			// Check the result of the second vertical collision detection
			MOVE_V_CHECK_SECOND: begin
				if (collision_is_wall)
					candidateY <= playerY;
				move_state <= MOVE_APPLY;
			end

			// Wait a clock cycle for the collision detection to complete before checking the result
			MOVE_EXIT_WAIT_FIRST: begin
				move_state <= MOVE_EXIT_CHECK_FIRST;
			end

			// Check the result of the first exit collision detection
			MOVE_EXIT_CHECK_FIRST: begin
				if (collision_is_wall) begin
					move_state <= MOVE_IDLE;
				end else begin
					if (pending_exit == EXIT_LEFT ||
						pending_exit == EXIT_RIGHT)
						collision_addr <= room_tile_address(
							(pending_exit == EXIT_LEFT) ? 10'd0 : 10'd255,
							playerY + PLAYERSIZE
						);
					else
						collision_addr <= room_tile_address(
							playerX + PLAYERSIZE,
							(pending_exit == EXIT_UP) ? 10'd0 : 10'd175
						);
					move_state <= MOVE_EXIT_WAIT_SECOND;
				end
			end

			// Wait a clock cycle for the collision detection to complete before checking the result
			MOVE_EXIT_WAIT_SECOND: begin
				move_state <= MOVE_EXIT_CHECK_SECOND;
			end

			// Check the result of the second exit collision detection
			MOVE_EXIT_CHECK_SECOND: begin
				if (collision_is_wall) begin
					move_state <= MOVE_IDLE;
				end else begin
					case (pending_exit)
						EXIT_LEFT: begin
							currentRoomX <= currentRoomX - 2'd1;
							playerX <= 10'd240;
						end
						EXIT_RIGHT: begin
							currentRoomX <= currentRoomX + 2'd1;
							playerX <= 10'd0;
						end
						EXIT_UP: begin
							currentRoomY <= currentRoomY - 2'd1;
							playerY <= 10'd160;
						end
						EXIT_DOWN: begin
							currentRoomY <= currentRoomY + 2'd1;
							playerY <= 10'd0;
						end
					endcase
					move_state <= MOVE_IDLE;
				end
			end

			// I wonder... (Apply the movement to the player's position)
			MOVE_APPLY: begin
				playerX <= candidateX;
				playerY <= candidateY;
				move_state <= MOVE_IDLE;
			end

			default: begin
				move_state <= MOVE_IDLE;
			end
		endcase
    end
end





// -------------------------------------------------------------------------------------- VGA STUFF BLOCKS

// ----------------------------------- Instantiation of the VGA driver
vga_driver the_vga(
    .clk(clk),
    .rst(rst),
    .vga_clk(VGA_CLK),
    .hsync(VGA_HS),
    .vsync(VGA_VS),
    .active_pixels(active_pixels),
    .xPixel(x),
    .yPixel(y),
    .VGA_BLANK_N(VGA_BLANK_N),
    .VGA_SYNC_N(VGA_SYNC_N)
);
	
// ----------------------------------- Instantiation of the HUD
zeldaHUD hud_inst (
    .clk(clk),
    .active_pixels(active_pixels),
    .x(x),
    .y(y),
    .hud_color(hud_color)
);

// ----------------------------------------------------------------- Original Zelda Level 1: full-room graphics
// Room layout:           North (1,0)
//             West (0,1) Entrance (1,1) East (2,1)
// Use the SAME room selection for graphics and collision reads.
// No change to the existing movement FSM or KEY inputs is necessary.
wire [1:0] level1_room_select =
    ((currentRoomX == 2'd0) && (currentRoomY == 2'd1)) ? 2'd1 : // West
    ((currentRoomX == 2'd2) && (currentRoomY == 2'd1)) ? 2'd2 : // East
    ((currentRoomX == 2'd1) && (currentRoomY == 2'd0)) ? 2'd3 : // North
    2'd0; // Entrance, also fallback for unimplemented rooms

zeldaLevel1Background level1_bg (
    .clk(clk),
    .active_pixels(active_pixels),
    .x(x),
    .y(y),
    .room_select(level1_room_select),
    .room_color(level1_color)
);

zeldaLevel1Collision level1_collision (
    .clk(clk),
    .room_select(level1_room_select),
    .tile_addr(collision_addr),
    .tile_id(level1_collision_tile_id)
);

// ----------------------------------------------------------------- Draw the game world and entities
	// ----------------------------------------
 	// NES-style 2x scaling
	// ----------------------------------------

 	wire [9:0] game_x;
	wire [9:0] game_y;

 	// Convert VGA coordinates to game coordinates
 	assign game_x = (x - 10'd64) >> 1;
 	assign game_y = (y - 10'd128) >> 1;

	// NES-style display boundaries
	wire in_game_window;
	wire in_hud;
	wire in_room;

	assign in_game_window =
    	active_pixels &&
		(x >= 10'd64) &&
		(x < 10'd576);

	assign in_hud =
    	in_game_window &&
		(y < 10'd128);

	assign in_room =
    	in_game_window &&
		(y >= 10'd128);



	// Read the room type at the player's current 4x4 map position.
	assign map_data_we = 1'b0;
	assign map_data_addr = {currentRoomY, currentRoomX};
	assign map_data_din = 3'd0;

	// Room memory address using NES-style coordinates
 	assign room_data_we = 1'b0;

 	assign room_data_addr = in_room
     	? ((game_y[9:4] * 11'd40) + game_x[9:4])
     	: 11'd0;

 	assign room_data_din = 6'd0;
	
	// Each room entry selects which separately initialized tile memory
	 // Tile pixel address with 2x scaling
 	assign room_tile_we = 1'b0;

 	assign room_tile_addr = in_room
     	? {game_y[3:0], game_x[3:0]}
     	: 8'd0;

 	assign room_tile_din = 24'd0;

	// Calculate Link's position using NES-style coordinates
	wire [9:0] player_pixel_x = game_x - playerX;
	wire [9:0] player_pixel_y = game_y - playerY;

	// Read the correct pixel from Link's sprite memory
	assign entity_sprite_addr = 
		{player_pixel_y[3:0], player_pixel_x[3:0]};

	
always @(*) begin

    // Black borders and blanking area
    if (!in_game_window)
		vga_color = 24'h000000;

    
 	// Display Zelda HUD graphics
 	else if (in_hud)
     	vga_color = hud_color;




	// ------------------------------------------ NOTE ALSO DO FOR ENEMIES
    // Draw Link inside the dungeon
    else if (
        in_room &&
        (game_x >= playerX) &&
        (player_pixel_x < PLAYERSIZE) &&
        (game_y >= playerY) &&
        (player_pixel_y < PLAYERSIZE) &&
        (entity_sprite_dout != 24'hFF00FF)
    )
        vga_color = entity_sprite_dout;

    // Draw dungeon background
    else if (in_room)
        vga_color = level1_color;

    // Default background
    else
        vga_color = 24'h000000;

end



endmodule
