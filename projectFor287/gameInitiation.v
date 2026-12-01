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
wire [23:0] vga_color;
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
// Room tile memory block signals
reg [5:0] room_data_dout;
wire [5:0] room_data_set0_dout;
wire [5:0] room_data_set1_dout;



wire room_data_we;
wire [10:0] room_data_addr;
wire [5:0] room_data_din;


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
	.FILE_NAME("mem/default.mif")
) roomTiles_set0_inst (
	.clk(clk),
	.we(room_tile_we),
	.addr(room_tile_addr),
	.din(room_tile_din),
	.dout(room_tile_set0_dout)
);

roomTiles #(
	.FILE_NAME("mem/whiteWall.mif")
) roomTiles_set1_inst (
	.clk(clk),
	.we(room_tile_we),
	.addr(room_tile_addr),
	.din(room_tile_din),
	.dout(room_tile_set1_dout)
);

roomTiles #(
	.FILE_NAME("mem/rainbowWall.mif")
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
		6'd0: room_tile_dout = room_tile_set0_dout;
		6'd1: room_tile_dout = room_tile_set1_dout;
		6'd2: room_tile_dout = room_tile_set2_dout;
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
// VGA BLOCK
    // State Machine Cores
    wire [2:0] VGC;
	wire [2:0] VEC;
    // State helper signals
    wire entity_mem_done, room_mem_done, tile_mem_done, color_update_done, map_data_done;



// -------------------------------------------------------------------------------------- PROCESSING BLOCKS


// TODO:
/*
    1) Implement the main game loop
    2) Add collision detection
    3) Implement game state management based on the state machine defined in gameStates.vh and mainProcessingLoop.v
*/


/*

// ----------------------------------- Instantiation of the mainProcessingLoop
mainProcessingLoop mainProcessingLoop_inst (
    .clock_60hz_tick(clock_60hz_tick),
    .rst(rst),
    .load_map_done(load_map_done),
    .entity_list_done(entity_list_done),
    .current_entity_is_player(current_entity_is_player),
    .room_collision_done(room_collision_done),
    .enemy_collision_done(enemy_collision_done),
    .clk(clk),
    .pause(pause),

    .SMC(SMC),
    .SGC(SGC),
    .SCC(SCC)
);

*/

// --------------------------------------------------------------------- Temp player movement

// Active-High movement buttons from inverted active-low KEYs
wire btn_up    = ~KEY[0];
wire btn_down  = ~KEY[1];
wire btn_left  = ~KEY[2];
wire btn_right = ~KEY[3];
parameter [9:0] MOVESPEED = 10'd1;


always @(posedge clk or negedge rst) begin

    if (!rst) begin
        // Start Link near the center of the room
        playerX <= 10'd120;
        playerY <= 10'd80;
    end

    else if (clock_60hz_tick) begin

        // Horizontal movement
        if (btn_left && !btn_right &&
            playerX >= MOVESPEED)
            playerX <= playerX - MOVESPEED;

        else if (btn_right && !btn_left &&
                 playerX + MOVESPEED <= 10'd240)
            playerX <= playerX + MOVESPEED;

        // Vertical movement
        if (btn_up && !btn_down &&
            playerY >= MOVESPEED)
            playerY <= playerY - MOVESPEED;

        else if (btn_down && !btn_up &&
                 playerY + MOVESPEED <= 10'd160)
            playerY <= playerY + MOVESPEED;
    end
end







// -------------------------------------------------------------------------------------- VGA BLOCKS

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

// ----------------------------------- Instantiation of the mainVGALoop
mainVGALoop mainVGALoop_inst (
    .rst(rst),
    .clk(clk),
    .active_pixels(active_pixels),
	.map_view_addr(SW[5:2]), // ---------------------------------------------------Temporary map entry selector

	// VGA data to send/read (read from x and y and output vga_color)
	.x(x),
	.y(y),
	.vga_color(vga_color),

	// HUD color send/read
	.hud_color(hud_color),

	// Room and map memory read signals
	.map_data_dout(map_data_dout),
	.map_data_we(map_data_we),
	.map_data_addr(map_data_addr),
	.map_data_din(map_data_din),
	.room_data_dout(room_data_dout),
	.room_data_we(room_data_we),
	.room_data_addr(room_data_addr),
	.room_data_din(room_data_din),
	.room_tile_dout(room_tile_dout),
	.room_tile_we(room_tile_we),
	.room_tile_addr(room_tile_addr),
	.room_tile_din(room_tile_din),
	.entity_sprite_addr(entity_sprite_addr),


	.playerX(playerX),
	.playerY(playerY),
	.entity_sprite_dout(entity_sprite_dout),


    .VGC(VGC),
    .VEC(VEC)
);

// TODO:
/*    
    The state machines
    How it would look:
        VGA driver -> read entity list -> if entity list is done -> SEE 1
                                       -> if entity list is not done -> SEE 2



        1) If entity list is done:
            read room mem -> read tile mem -> update curent color at the x,y on VGA driver

        2) If entity list is not done:
            read entity mem -> update current color at the x,y on VGA driver
                IF THE ENTITY HAS A THE DESIGNATED BACKGROUND COLOR, THEN go to 1

*/




endmodule
