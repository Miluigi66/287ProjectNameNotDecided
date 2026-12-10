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
	output		     [9:0]		LEDR,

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
	//inout 		    [35:0]		GPIO_0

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
assign rst = ~SW[0];
// Pause signal
wire pause;
assign pause = SW[1];


wire cheatsEnabled;
assign cheatsEnabled = SW[9]; // SW[9] is a debug switch to enable cheats
assign LEDR[0] = cheatsEnabled; // Display cheat status on LED 0

wire infHP;
assign infHP = SW[8]; // SW[8] is a debug switch to enable infinite HP

wire doLVLTP;
assign doLVLTP = SW[7]; // SW[7] is a debug switch to enable level teleportation

wire [1:0] lvlTP;
assign lvlTP = SW[6:5]; // SW[6:5] is a debug switch to select level teleportation (0-3)

wire tpToExit;
assign tpToExit = SW[4]; // SW[4] is a debug switch to teleport to exit

wire noCollision;
assign noCollision = SW[3]; // SW[3] is a debug switch to disable collision detection


// ----------------------------------- Instantiation of the 60Hz clock tick generator
wire clock_60hz_tick;
frame_tick_60Hz frame_tick_60Hz_inst (
	.clk_in(clk),
	.rst_n(rst),
	.tick_60Hz(clock_60hz_tick),
	.wait_for_pause(pause)
);
// ----------------------------------- Instantiation of the 30Hz clock tick generator
reg clock_30hz_tick;
reg clock_30hz_phase;
always @(posedge clk or negedge rst) begin
	if (!rst) begin
		clock_30hz_tick <= 1'b0;
		clock_30hz_phase <= 1'b0;
	end else begin
		clock_30hz_tick <= 1'b0;
		if (clock_60hz_tick) begin
			if (clock_30hz_phase) begin
				clock_30hz_phase <= 1'b0;
				clock_30hz_tick <= 1'b1;
			end else begin
				clock_30hz_phase <= 1'b1;
			end
		end
	end
end
// ----------------------------------- Instantiation of the 1S clock tick generator
reg clock_1sec_tick;
reg [5:0] clock_1sec_counter;
always @(posedge clk or negedge rst) begin
	if (!rst) begin
		clock_1sec_tick <= 1'b0;
		clock_1sec_counter <= 6'd0;
	end else begin
		clock_1sec_tick <= 1'b0;
		if (clock_60hz_tick) begin
			if (clock_1sec_counter == 6'd59) begin
				clock_1sec_counter <= 6'd0;
				clock_1sec_tick <= 1'b1;
			end else begin
				clock_1sec_counter <= clock_1sec_counter + 6'd1;
			end
		end
	end
end


// ----------------------------------- Instantiation of the random number generator
wire [7:0] random_number;
random_number_generator random_number_generator_inst (
	.clk(clk),
	.rst_n(rst),
	.random_number(random_number)
);





// ----------------------------------- Instantiation of memory wire/reg declarations
// Entity data memory block signals
wire [35:0] entity_data_dout;
wire entity_data_we;
wire [3:0] entity_data_addr;
wire [35:0] entity_data_din;


// Entity sprite memory block signals
wire entity_sprite_we;
wire [23:0] entity_sprite_din;

// Player
reg [23:0] player_sprite_dout;
wire [7:0] player_sprite_addr;
// Sword
wire [23:0] sword_sprite_dout;
wire [7:0] sword_sprite_addr;
// Exit
wire [23:0] exit_sprite_dout;
wire [7:0] exit_sprite_addr;


// Monsters
wire [23:0] monster_ONE_sprite_dout;
wire [7:0] monster_ONE_sprite_addr;
wire [23:0] monster_TWO_sprite_dout;
wire [7:0] monster_TWO_sprite_addr;
wire [23:0] monster_THREE_sprite_dout;
wire [7:0] monster_THREE_sprite_addr;
wire [23:0] monster_FOUR_sprite_dout;
wire [7:0] monster_FOUR_sprite_addr;


// New reusable room renderer and collision geometry.
wire [23:0] level1_color;
wire [5:0] level1_collision_tile_id;
wire [3:0] level1_sprite_id;
wire level1_room_valid;
wire [3:0] level1_door_mask;
reg  [10:0] collision_addr;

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

reg [7:0] player_invincibility_counter; // 8-bit counter for invincibility frames, 2 seconds at 60Hz so 120 ticks
reg [9:0] playerX;
reg [9:0] playerY;
assign LEDR[9:6] = playerHp; // Display player HP on the top 4 LEDs
reg [3:0] playerHp;
reg can_move; // Flag to indicate if the player can move

reg deadJumpScare; // Flag to trigger a jump scare when the player dies

// Sword data
reg [9:0] swordX;
reg [9:0] swordY;


// Exit 
reg [9:0] exitX;
reg [9:0] exitY;


// Monster data 1-5
reg [9:0] monster_ONE_X;
reg [9:0] monster_ONE_Y;
reg [2:0] monster_ONE_AI_STATE;

reg [9:0] monster_TWO_X;
reg [9:0] monster_TWO_Y;
reg [2:0] monster_TWO_AI_STATE;

reg [9:0] monster_THREE_X;
reg [9:0] monster_THREE_Y;
reg [2:0] monster_THREE_AI_STATE;

reg [9:0] monster_FOUR_X;
reg [9:0] monster_FOUR_Y;
reg [2:0] monster_FOUR_AI_STATE;

reg [9:0] monster_FIVE_X;
reg [9:0] monster_FIVE_Y;
reg [2:0] monster_FIVE_AI_STATE;






// ------------------------------------------------------------------------------ MEMORY BLOCKS


// ---------------------------------------------------- Sprites

assign entity_sprite_we = 1'b0; // No writing to the sprite memory in this design
assign entity_sprite_din = 24'h000000; // Default to black if no match

// Player sprite memory block instantiation
entitySprite #(
    .FILE_NAME("mem/link_still.mif")
) player_still (
	.clk(clk),
	.we(entity_sprite_we),
	.addr(player_sprite_addr),
	.din(entity_sprite_din),
	.dout(player_sprite_dout_still)
);

entitySprite #(
    .FILE_NAME("mem/link_walk.mif")
) player_walk (
	.clk(clk),
	.we(entity_sprite_we),
	.addr(player_sprite_addr),
	.din(entity_sprite_din),
	.dout(player_sprite_dout_walk)
);
// Sword sprite memory block instantiation
entitySprite #(
	.FILE_NAME("mem/wooden_sword.mif")
) sword (
	.clk(clk),
	.we(entity_sprite_we),
	.addr(sword_sprite_addr),
	.din(entity_sprite_din),
	.dout(sword_sprite_dout)
);


// Exit sprite memory block instantiation
entitySprite #(
	.FILE_NAME("mem/whiteWall.mif")
) exit (
	.clk(clk),
	.we(entity_sprite_we),
	.addr(exit_sprite_addr),
	.din(entity_sprite_din),
	.dout(exit_sprite_dout)
);



// Monsters
entitySprite #(
    .FILE_NAME("mem/stalfos.mif")
) enemyONE (
	.clk(clk),
	.we(entity_sprite_we),
	.addr(monster_ONE_sprite_addr),
	.din(entity_sprite_din),
	.dout(monster_ONE_sprite_dout)
);
entitySprite #(
	.FILE_NAME("mem/keese.mif")
) enemyTWO (
	.clk(clk),
	.we(entity_sprite_we),
	.addr(monster_TWO_sprite_addr),
	.din(entity_sprite_din),
	.dout(monster_TWO_sprite_dout)
);
entitySprite #(
	.FILE_NAME("mem/goriya.mif")
) enemyTHREE (
	.clk(clk),
	.we(entity_sprite_we),
	.addr(monster_THREE_sprite_addr),
	.din(entity_sprite_din),
	.dout(monster_THREE_sprite_dout)
);
entitySprite #(
	.FILE_NAME("mem/gel.mif")
) enemyFOUR (
	.clk(clk),
	.we(entity_sprite_we),
	.addr(monster_FOUR_sprite_addr),
	.din(entity_sprite_din),
	.dout(monster_FOUR_sprite_dout)
);



// ------------------------------------------------------------------------------
// Shared collision IDs (no collision MIFs and no unused tile ROMs).
function is_wall;
    input [5:0] tile_id;
    begin
        // Decorative gravel kinds 5/6 are mapped to 0 by geometry.
        is_wall = (tile_id == 6'd1) || // solid wall
                  (tile_id == 6'd2) || // statue
                  (tile_id == 6'd3) || // water
                  (tile_id == 6'd4);   // pillar
    end
endfunction
wire collision_is_wall = is_wall(level1_collision_tile_id);

// ----------------------------------- Parameters for global state machine PROCESSING BLOCK
`include "gameStates.vh"



// -------------------------------------------------------------------------------------- PROCESSING BLOCKS

// ----------------------------------------------------------- Player Stuff

// ----------------------------------- Player walk cycle
wire [23:0] player_sprite_dout_still;
wire [23:0] player_sprite_dout_walk;

reg [1:0] walk_state; // 0 = still, 1 = walk1, 2 = walk2

// ----------------------------------- Player sprite walking animation state machine
// additonal conter to only do it once every half second
reg [23:0] walk_counter;
always @(posedge clk or negedge rst) begin
    if (!rst) begin
		walk_state <= 2'd0;
		walk_counter <= 24'd0;
	end 
	else if (clock_60hz_tick) begin
		
		if (walk_counter == 24'd30) begin // 30 ticks at 60Hz = 0.5 seconds
			walk_counter <= 24'd0;
			// Toggle between walk1 and walk2 when moving, otherwise stay in still state
			if ((btn_left || btn_right || btn_up || btn_down) && can_move) begin
				walk_state <= (walk_state == 2'd1) ? 2'd2 : 2'd1;
			end else begin
				walk_state <= 2'd0; // Still state
			end
		end else begin
			walk_counter <= walk_counter + 24'd1;
		end
	end
end

always @(*) begin
	case(walk_state)
		2'd0: begin
			player_sprite_dout = player_sprite_dout_still;
		end
		2'd1: begin
			player_sprite_dout = player_sprite_dout_walk;
		end
		default: begin
			player_sprite_dout = player_sprite_dout_still;
		end
	endcase
end


// ------------------------------------------------------------- Room cordinates and data 
// Player current room coordinates (0-3 for a 4x4 grid of rooms)
reg [2:0] currentRoomX;
reg [2:0] currentRoomY;


wire [5:0] playerSpawn; // 6-bit value for what the spawn is (x, y) in the room (0-7 for x, 0-7 for y)
assign playerSpawn = lvlSpawns[whatLVL][11:6]; // 6 bits for player spawn (x, y) in the room

assign LEDR[3:1] = whatLVL; // Display current level on LEDs 1-3

reg [1:0] whatLVL; // 2-bit value for what level the player is on
wire [11:0] lvlSpawns [3:0]; // 4 spawn points for 4 levels, each with 6 bits for (x, y) in the room one for player and one for exit,
// encoded as player_spawn{room X, room Y} exit_spawn{room X, room Y}
assign lvlSpawns[0] = 12'b010101001000; // Level 0 spawn (2, 5), (1, 0)
assign lvlSpawns[1] = 12'b101001000010; // Level 1 spawn (5, 1), (0, 2)
assign lvlSpawns[2] = 12'b001000011011; // Level 2 spawn (1, 0), (3, 3)
assign lvlSpawns[3] = 12'b010010010101; // Level 3 spawn (2, 2), (1, 5)

wire [1:0] nextLevel = whatLVL + 2'd1;
wire in_exit_room =
	(currentRoomX == lvlSpawns[whatLVL][5:3]) &&
	(currentRoomY == lvlSpawns[whatLVL][2:0]);
wire exit_collision =
	in_exit_room &&
	((playerX >= exitX ? playerX - exitX : exitX - playerX) <= PLAYERSIZE) &&
	((playerY >= exitY ? playerY - exitY : exitY - playerY) <= PLAYERSIZE);



// ----------------------------------- Player invincibility timer
assign LEDR[5] = !player_invincibility; // Display invincibility status on LED 5
reg player_invincibility;
// See the player invincibility counter logic in the main always block below, which is updated every 60Hz tick
// --------------------------------------------------------------------- Player movement

// Active-High movement buttons from inverted active-low KEYs

wire btn_up    = ~KEY[0];
wire btn_down  = ~KEY[1];
wire btn_left  = ~KEY[3];
wire btn_right = ~KEY[2];
parameter [9:0] MOVESPEED = 10'd1;

wire sword_attack = SW[2];

/* How this works:
	- The player can move in four directions (up, down, left, right) using the KEY inputs.
	- The player's position is updated based on the movement buttons.
	- The player can exit the current room by moving to the edge of the room.

	So the fsm will have states for:
	- Waiting for player input
	- Checking for horizontal movement and collisions
	- Checking for vertical movement and collisions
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
		room_tile_address = {3'b000, pixel_y[7:4], pixel_x[7:4]};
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
// Exit only through an open door to one of the mapped adjacent rooms.
// Entrance south doorway is decorative: Y=5 is the last row of the map.
wire exit_left = btn_left && !btn_right && (playerX == 10'd0) &&
                 level1_door_mask[1] && (currentRoomX > 3'd0);
wire exit_right = btn_right && !btn_left && (playerX == 10'd240) &&
                  level1_door_mask[0] && (currentRoomX < 3'd5);
wire exit_up = btn_up && !btn_down && (playerY == 10'd0) &&
               level1_door_mask[3] && (currentRoomY > 3'd0);
wire exit_down = btn_down && !btn_up && (playerY == 10'd160) &&
                 level1_door_mask[2] && (currentRoomY < 3'd5);

// The main always block for player movement and collision detection
always @(posedge clk or negedge rst) begin
    if (!rst) begin
        playerX <= 10'd120;
        playerY <= 10'd80;
		playerHp <= 4'd3; // Start with 3 HP
		player_invincibility_counter <= 8'd0; // Reset invincibility counter
		player_invincibility <= 1'b0;
		can_move <= 1'b1; // Allow movement on reset

		deadJumpScare <= 1'b0; // Reset jump scare flag

		swordX <= 10'd1023; // Off-screen position
		swordY <= 10'd1023; // Off-screen position

		whatLVL <= 2'd0; // Start at level 0
        currentRoomX <= 3'd2; // Reference-map entrance at (2,5)
        currentRoomY <= 3'd5; // Reference-map entrance at (2,5)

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
		// Update the player invincibility counter if the player is currently invincible
    	if (clock_60hz_tick && player_invincibility) begin
    		if (player_invincibility_counter >= 8'd119) begin
    			player_invincibility_counter <= 8'd0;
    			player_invincibility <= 1'b0;
    		end else begin
    			player_invincibility_counter <= player_invincibility_counter + 8'd1;
    		end
    	end

		if (deadJumpScare && clock_1sec_tick) begin
			deadJumpScare <= 1'b0; // Reset jump scare flag after 1 second
		end

		// IF STATEMENT FOR ROOM CHANGE 

		case (move_state)
			// Waiting for player input and checking for room exits
			MOVE_IDLE: begin
				if (clock_60hz_tick) begin
					// Player collision with monsters and HP reduction
					if (playerHp == 0) begin
						deadJumpScare <= 1'b1; // Trigger jump scare when player dies
						
						// Player is dead, reset position and HP
						playerX <= 10'd120;
						playerY <= 10'd80;

						currentRoomX <= playerSpawn[5:3]; // Reset to spawn room X
						currentRoomY <= playerSpawn[2:0]; // Reset to spawn room Y

						playerHp <= 4'd3; // Reset HP to 3
						player_invincibility_counter <= 8'd0; // Reset invincibility counter
						player_invincibility <= 1'b0;
					end


					// Sword attack logic
					if (sword_attack) begin
						can_move <= 1'b0; // Disable movement when attacking
						// Set sword position based on player direction
						if (btn_up) begin
							swordX <= playerX;
							swordY <= playerY - 10'd16; // Sword above player
						end else if (btn_down) begin
							swordX <= playerX;
							swordY <= playerY + 10'd16; // Sword below player
						end else if (btn_left) begin
							swordX <= playerX - 10'd16; // Sword to the left of player
							swordY <= playerY;
						end else if (btn_right) begin
							swordX <= playerX + 10'd16; // Sword to the right of player
							swordY <= playerY;
						end else begin
							// Default sword position if no direction is pressed
							swordX <= 10'd1023; // Off-screen position
							swordY <= 10'd1023; // Off-screen position
						end
					end else begin
						// Reset sword position when not attacking
						swordX <= 10'd1023; // Off-screen position
						swordY <= 10'd1023; // Off-screen position
						can_move <= 1'b1; // Allow movement when not attacking
					end




					if (!player_invincibility) begin
						// Check for Monster collisions with player
						// If the player collides with a monster, reduce player HP
						if (
							(playerX >= monster_ONE_X ? playerX - monster_ONE_X : monster_ONE_X - playerX) < PLAYERSIZE &&
							(playerY >= monster_ONE_Y ? playerY - monster_ONE_Y : monster_ONE_Y - playerY) < PLAYERSIZE
							||
							(playerX >= monster_TWO_X ? playerX - monster_TWO_X : monster_TWO_X - playerX) < PLAYERSIZE &&
							(playerY >= monster_TWO_Y ? playerY - monster_TWO_Y : monster_TWO_Y - playerY) < PLAYERSIZE
							||
							(playerX >= monster_THREE_X ? playerX - monster_THREE_X : monster_THREE_X - playerX) < PLAYERSIZE &&
							(playerY >= monster_THREE_Y ? playerY - monster_THREE_Y : monster_THREE_Y - playerY) < PLAYERSIZE
							||
							(playerX >= monster_FOUR_X ? playerX - monster_FOUR_X : monster_FOUR_X - playerX) < PLAYERSIZE &&
							(playerY >= monster_FOUR_Y ? playerY - monster_FOUR_Y : monster_FOUR_Y - playerY) < PLAYERSIZE
							||
							(playerX >= monster_FIVE_X ? playerX - monster_FIVE_X : monster_FIVE_X - playerX) < PLAYERSIZE &&
							(playerY >= monster_FIVE_Y ? playerY - monster_FIVE_Y : monster_FIVE_Y - playerY) < PLAYERSIZE
						) begin
							// ------------------------------------- LOSING CASE TO UPDATE
							// Set invincibility frames to 2 seconds (120 ticks at 60Hz)
							player_invincibility_counter <= 8'd0;
							player_invincibility <= 1'b1;
							// Reduce player HP by 1
							playerHp <= playerHp - 4'd1;
							end
					end


					if (exit_collision) begin
						whatLVL <= nextLevel;
						currentRoomX <= lvlSpawns[nextLevel][11:9];
						currentRoomY <= lvlSpawns[nextLevel][8:6];
						if (nextLevel == 2'd0) begin
							playerX <= 10'd120;
							playerY <= 10'd80;
						end else if (nextLevel == 2'd1) begin
							playerX <= 10'd120;
							playerY <= 10'd80;
						end else if (nextLevel == 2'd2) begin
							playerX <= 10'd64;
							playerY <= 10'd80;
						end else if (nextLevel == 2'd3) begin
							// Player has reached the final level, reset to level 0
							whatLVL <= 2'd0;
							currentRoomX <= lvlSpawns[0][11:9];
							currentRoomY <= lvlSpawns[0][8:6];
							playerX <= 10'd120;
							playerY <= 10'd80;
						end
					end
					// CHEATS!!!!
					if (cheatsEnabled) begin
						if (infHP) begin
							// Cheat: Increase player HP by 1, max 3
							if (playerHp < 4'd3) begin
								playerHp <= playerHp + 4'd1;
							end
						end
						if (doLVLTP) begin
							// Cheat: Teleport to selected level
							whatLVL <= lvlTP;
							currentRoomX <= playerSpawn[5:3]; // Reset to spawn room X
							currentRoomY <= playerSpawn[2:0]; // Reset to spawn room Y
						end
						if (tpToExit) begin
							currentRoomX <= lvlSpawns[whatLVL][5:3]; // Teleport to exit room X
							currentRoomY <= lvlSpawns[whatLVL][2:0]; // Teleport to exit room Y
						end
						// Cheat: No collision detection
						// it is in the if statement below, so no need to do anything here:
						//"if ((requested_player_x != playerX) && !noCollision) begin"
						//"end else if ((requested_player_y != playerY) && !noCollision) begin"
						if (noCollision) begin
							// Cheat: No collision detection, so we can move freely
							playerX <= requested_player_x;
							playerY <= requested_player_y;
						end

						// Cheat: Jump scare
						// it is the VGA stuff
					end

					// Check for room exits based on player position and button inputs

					if (exit_collision) begin
						move_state <= MOVE_IDLE;
					end else if (exit_left) begin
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

						if ((requested_player_x != playerX) && !noCollision && can_move) begin
							collision_addr <= room_tile_address(
								(btn_right && !btn_left)
									? requested_player_x + PLAYERSIZE
									: requested_player_x,
								playerY
							);
							move_state <= MOVE_H_WAIT_FIRST;
						end else if ((requested_player_y != playerY) && !noCollision && can_move) begin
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
							currentRoomX <= currentRoomX - 3'd1;
							playerX <= 10'd240;
						end
						EXIT_RIGHT: begin
							currentRoomX <= currentRoomX + 3'd1;
							playerX <= 10'd0;
						end
						EXIT_UP: begin
							currentRoomY <= currentRoomY - 3'd1;
							playerY <= 10'd160;
						end
						EXIT_DOWN: begin
							currentRoomY <= currentRoomY + 3'd1;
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


// ----------------------------------------------------------------------------- Exit logic

always @(posedge clk or negedge rst) begin
	if (!rst) begin
		exitX <= 10'd200;
		exitY <= 10'd200;
	end else if (clock_60hz_tick) begin
		if (currentRoomX == lvlSpawns[whatLVL][5:3] && currentRoomY == lvlSpawns[whatLVL][2:0]) begin
			case (whatLVL)
				2'd0: begin
					exitX <= 10'd128; // Exit position for level 0
					exitY <= 10'd128;
				end
				2'd1: begin
					exitX <= 10'd64; // Exit position for level 1
					exitY <= 10'd96;
				end
				2'd2: begin
					exitX <= 10'd136; // Exit position for level 2
					exitY <= 10'd96;
				end
				2'd3: begin
					exitX <= 10'd136; // Exit position for level 3
					exitY <= 10'd96;
				end
				default: begin
					exitX <= 10'd200; // Default exit position if level is out of range
					exitY <= 10'd200;
				end
			endcase
		end
	end
end


// ----------------------------------------------------------------------------- Monster movement and AI

// Monsters spawn randomly in the room, and once the player gets so close they will hunt the player
// They cant spwan in the spawn room

monsterAIAndMove monster_ONE (
	.clk(clk),
	.rst(rst),
	.clock_30hz_tick(clock_30hz_tick),
	.playerX(playerX),
	.playerY(playerY),
	.playerSpawn(playerSpawn),
	.swordX(swordX),
	.swordY(swordY),
	.random_number(random_number),
	.currentRoomX(currentRoomX),
	.currentRoomY(currentRoomY),
	.inX(monster_ONE_X),
	.inY(monster_ONE_Y),
	.monsterAIState(monster_ONE_AI_STATE)
);

monsterAIAndMove monster_TWO (
	.clk(clk),
	.rst(rst),
	.clock_30hz_tick(clock_30hz_tick),
	.playerX(playerX),
	.playerY(playerY),
	.playerSpawn(playerSpawn),
	.swordX(swordX),
	.swordY(swordY),
	.random_number(random_number ^ 8'h02),
	.currentRoomX(currentRoomX),
	.currentRoomY(currentRoomY),
	.inX(monster_TWO_X),
	.inY(monster_TWO_Y),
	.monsterAIState(monster_TWO_AI_STATE)
);

monsterAIAndMove monster_THREE (
	.clk(clk),
	.rst(rst),
	.clock_30hz_tick(clock_30hz_tick),
	.playerX(playerX),
	.playerY(playerY),
	.playerSpawn(playerSpawn),
	.swordX(swordX),
	.swordY(swordY),
	.random_number(random_number ^ 8'h14),
	.currentRoomX(currentRoomX),
	.currentRoomY(currentRoomY),
	.inX(monster_THREE_X),
	.inY(monster_THREE_Y),
	.monsterAIState(monster_THREE_AI_STATE)
);

monsterAIAndMove monster_FOUR (
	.clk(clk),
	.rst(rst),
	.clock_30hz_tick(clock_30hz_tick),
	.playerX(playerX),
	.playerY(playerY),
	.playerSpawn(playerSpawn),
	.swordX(swordX),
	.swordY(swordY),
	.random_number(random_number ^ 8'h30),
	.currentRoomX(currentRoomX),
	.currentRoomY(currentRoomY),
	.inX(monster_FOUR_X),
	.inY(monster_FOUR_Y),
	.monsterAIState(monster_FOUR_AI_STATE)
);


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

// -----------------------------------------------------------------------------
// 17 mapped rooms: one shared background, one door atlas and one overlay atlas.
// Full source-map positions: room X/Y are 0..5, entrance = (2,5).
// The gray detached top-left room has no ordinary door path and is reserved.
zeldaRoomGeometry level1_geometry (
    .clk(clk),
    .room_x(currentRoomX),
    .room_y(currentRoomY),
    .draw_tile_x(game_x[7:4]),
    .draw_tile_y(game_y[7:4]),
    .collision_addr(collision_addr),
    .door_mask(level1_door_mask),
    .room_valid(level1_room_valid),
    .draw_sprite_id(level1_sprite_id),
    .collision_tile_id(level1_collision_tile_id)
);

zeldaLevel1Background level1_bg (
    .clk(clk),
    .active_pixels(active_pixels),
    .x(x),
    .y(y),
    .door_mask(level1_door_mask),
    .sprite_id(level1_sprite_id),
    .room_color(level1_color)
);

	// Calculate Link's position using NES-style coordinates
	wire [9:0] player_pixel_x = game_x - playerX;
	wire [9:0] player_pixel_y = game_y - playerY;

	// Read the correct pixel from Link's sprite memory
	assign player_sprite_addr = 
		{player_pixel_y[3:0], player_pixel_x[3:0]};



	// Also for monsters:
	// Calculate the monster's pixel position and read its sprite pixel
	wire [9:0] monster_pixel_x = game_x - monster_ONE_X;
	wire [9:0] monster_pixel_y = game_y - monster_ONE_Y;
	assign monster_ONE_sprite_addr =
		{monster_pixel_y[3:0], monster_pixel_x[3:0]};

	wire [9:0] monster_pixel_x_TWO = game_x - monster_TWO_X;
	wire [9:0] monster_pixel_y_TWO = game_y - monster_TWO_Y;
	assign monster_TWO_sprite_addr =
		{monster_pixel_y_TWO[3:0], monster_pixel_x_TWO[3:0]};

	wire [9:0] monster_pixel_x_THREE = game_x - monster_THREE_X;
	wire [9:0] monster_pixel_y_THREE = game_y - monster_THREE_Y;
	assign monster_THREE_sprite_addr =
		{monster_pixel_y_THREE[3:0], monster_pixel_x_THREE[3:0]};
	
	wire [9:0] monster_pixel_x_FOUR = game_x - monster_FOUR_X;
	wire [9:0] monster_pixel_y_FOUR = game_y - monster_FOUR_Y;
	assign monster_FOUR_sprite_addr =
		{monster_pixel_y_FOUR[3:0], monster_pixel_x_FOUR[3:0]};

	
	// Sword sprite pixel position and address
	wire [9:0] sword_pixel_x = game_x - swordX;
	wire [9:0] sword_pixel_y = game_y - swordY;
	assign sword_sprite_addr =
		{(sword_pixel_y[3:0] + 4'd8), sword_pixel_x[3:0]}; // Sword is offset by 8 pixels vertically

	// Exit sprite pixel position and address
	wire [9:0] exit_pixel_x = game_x - exitX;
	wire [9:0] exit_pixel_y = game_y - exitY;
	assign exit_sprite_addr =
		{exit_pixel_y[3:0], exit_pixel_x[3:0]};

	
always @(*) begin

	/* ORDER:
	1. Black borders and blanking area
	1.5. A secret jump scare if player dies
	2. Display Zelda HUD graphics (So i can hide monster not in the room)
	3. Draw Link inside the dungeon
	4. Draw sword if attacking
	5. Draw exit if in the room
	6. Draw monsters inside the dungeon
	7. Draw dungeon background
	8. Default background (Black)

	*/

    // Black borders and blanking area
    if (!in_game_window)
		vga_color = 24'h000000;

	// A secret jump scare if player dies and cheats are enabled
	else if (deadJumpScare)
		vga_color = 24'hFF0000;

	// Display Zelda HUD graphics
 	else if (in_hud)
     	vga_color = hud_color;


    // Draw Link inside the dungeon
    else if (
        in_room &&
        (game_x >= playerX) &&
        (player_pixel_x <= PLAYERSIZE) &&
        (game_y >= playerY) &&
        (player_pixel_y <= PLAYERSIZE) &&
        (player_sprite_dout != 24'hFF00FF)
    )
        if (player_invincibility)
		// Just shifts it red
			vga_color = {player_sprite_dout[23:16], 8'h00, 8'h00};

		else
			vga_color = player_sprite_dout;


	// Draw sword if attacking
	else if (
		in_room &&
		(game_x >= swordX) &&
		(sword_pixel_x <= PLAYERSIZE) &&
		(game_y >= swordY) &&
		(sword_pixel_y <= PLAYERSIZE) &&
		(sword_sprite_dout != 24'hFF00FF) &&
		(sword_attack)
	)
		vga_color = sword_sprite_dout;

	// Draw exit if in the room
	else if (
		in_room &&
		in_exit_room &&
		(game_x >= exitX) &&
		(exit_pixel_x <= PLAYERSIZE) &&
		(game_y >= exitY) &&
		(exit_pixel_y <= PLAYERSIZE) &&
		(exit_sprite_dout != 24'hFF00FF)
	)
		vga_color = exit_sprite_dout;

	// EACH MONSTER WILL HAVE ITS OWN IF STATEMENT
	else if (
		in_room &&
		(game_x >= monster_ONE_X) &&
		(monster_pixel_x <= PLAYERSIZE) &&
		(game_y >= monster_ONE_Y) &&
		(monster_pixel_y <= PLAYERSIZE) &&
		(monster_ONE_sprite_dout != 24'hFF00FF)
	)
		if (!(random_number[2:0] == 3'b000)) // Randomly decide whether to draw the monster or not for flickering effect
			vga_color = monster_ONE_sprite_dout;
		else 
			vga_color = {random_number[7:0], random_number[7:0], random_number[7:0]}; // Draw a random color for flickering effect

	else if (
		in_room &&
		(game_x >= monster_TWO_X) &&
		(monster_pixel_x_TWO <= PLAYERSIZE) &&
		(game_y >= monster_TWO_Y) &&
		(monster_pixel_y_TWO <= PLAYERSIZE) &&
		(monster_TWO_sprite_dout != 24'hFF00FF)
	)
		if (!(random_number[2:0] == 3'b001)) // Randomly decide whether to draw the monster or not for flickering effect
			vga_color = monster_TWO_sprite_dout;
		else 
			vga_color = {random_number[7:0], random_number[7:0], random_number[7:0]}; // Draw a random color for flickering effect

	else if (
		in_room &&
		(game_x >= monster_THREE_X) &&
		(monster_pixel_x_THREE <= PLAYERSIZE) &&
		(game_y >= monster_THREE_Y) &&
		(monster_pixel_y_THREE <= PLAYERSIZE) &&
		(monster_THREE_sprite_dout != 24'hFF00FF)
	)
		if (!(random_number[2:0] == 3'b010)) // Randomly decide whether to draw the monster or not for flickering effect
			vga_color = monster_THREE_sprite_dout;
		else 
			vga_color = {random_number[7:0], random_number[7:0], random_number[7:0]}; // Draw a random color for flickering effect

	else if (
		in_room &&
		(game_x >= monster_FOUR_X) &&
		(monster_pixel_x_FOUR <= PLAYERSIZE) &&
		(game_y >= monster_FOUR_Y) &&
		(monster_pixel_y_FOUR <= PLAYERSIZE) &&
		(monster_FOUR_sprite_dout != 24'hFF00FF)
    )
        if (!(random_number[2:0] == 3'b011)) // Randomly decide whether to draw the monster or not for flickering effect
			vga_color = monster_FOUR_sprite_dout;
		else 
			vga_color = {random_number[7:0], random_number[7:0], random_number[7:0]}; // Draw a random color for flickering effect

    // Draw dungeon background
    else if (in_room)
		if (random_number == 8'b00000000) // Randomly decide whether to draw the background or not for flickering effect
			vga_color = {random_number[2:0], random_number[3:1], random_number[4:2], random_number[5:3], random_number[6:4], random_number[7:5], random_number[6:4], random_number[7:5]}; // Draw a random color for flickering effect
		else
        	vga_color = level1_color;

    // Default background
    else
        vga_color = 24'h000000;

end



endmodule
