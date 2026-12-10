module monsterAIAndMove(
	input clk,
	input rst,
	input clock_30hz_tick,
	input [9:0] playerX,
	input [9:0] playerY,
	input [5:0] playerSpawn,
    input [9:0] swordX,
    input [9:0] swordY,
	input [2:0] currentRoomX,
	input [2:0] currentRoomY,
	input [7:0] random_number,
	output reg [9:0] inX,
	output reg [9:0] inY,
	output reg [2:0] monsterAIState
);
	localparam [2:0]
		AI_IDLE = 3'd0,
		AI_CHASE = 3'd1,
		AI_PATROL = 3'd2;

	reg [5:0] currentRoom;
	wire [9:0] distanceX = (playerX >= inX) ? playerX - inX : inX - playerX;
	wire [9:0] distanceY = (playerY >= inY) ? playerY - inY : inY - playerY;

    reg [6:0] monsterStunCounter;

	always @(posedge clk or negedge rst) begin
		if (!rst) begin
			inX <= 10'd1023;
			inY <= 10'd1023;
			monsterAIState <= AI_IDLE;
			currentRoom <= 6'd0;
            monsterStunCounter <= 7'd0;
		end else if (clock_30hz_tick) begin
            if ((swordX >= inX - 10'd8) && (swordX <= inX + 10'd8) && (swordY >= inY - 10'd8) && (swordY <= inY + 10'd8)) begin
                monsterStunCounter <= 7'd120; // Stun for 2 seconds at 60Hz
            end else if (monsterStunCounter > 0) begin
                monsterStunCounter <= monsterStunCounter - 7'd1;
            end
            // If the monster is in the same room as the player, No just no
            else if ({currentRoomX, currentRoomY} == playerSpawn) begin
				inX <= 10'd1023;
				inY <= 10'd1023;
				monsterAIState <= AI_IDLE;
				currentRoom <= {currentRoomX, currentRoomY};
            // Check if the monster is in a different room than the player, and if so, reset its position to a random location in the new room
			end else if (currentRoom != {currentRoomX, currentRoomY}) begin
				inX <= 10'd16 + {2'd0, random_number[3:1], 5'd0};
				inY <= 10'd16 + {3'd0, random_number[7:5], 4'd0};
                monsterStunCounter <= 7'd0; // Reset stun counter when changing rooms
				monsterAIState <= AI_IDLE;
				currentRoom <= {currentRoomX, currentRoomY};
			end else begin
				case (monsterAIState)
					AI_IDLE: begin
						if (random_number < 8'd128) begin
							if ((distanceX < 10'd48) && (distanceY < 10'd48)) begin
								monsterAIState <= AI_CHASE;
							end else begin
								if (random_number[0] && (inX < 10'd240))
									inX <= inX + 10'd1;
								else if (!random_number[0] && (inX > 10'd0))
									inX <= inX - 10'd1;

								if (random_number[1] && (inY < 10'd160))
									inY <= inY + 10'd1;
								else if (!random_number[1] && (inY > 10'd0))
									inY <= inY - 10'd1;
							end
						end
					end
					AI_CHASE: begin
						if ((playerX > inX) && (inX < 10'd240))
							inX <= inX + 10'd1;
						else if ((playerX < inX) && (inX > 10'd0))
							inX <= inX - 10'd1;

						if ((playerY > inY) && (inY < 10'd160))
							inY <= inY + 10'd1;
						else if ((playerY < inY) && (inY > 10'd0))
							inY <= inY - 10'd1;

						if ((distanceX > 10'd64) || (distanceY > 10'd64))
							monsterAIState <= AI_IDLE;
					end
					default: begin
						monsterAIState <= AI_IDLE;
					end
				endcase
			end
		end
	end
endmodule
