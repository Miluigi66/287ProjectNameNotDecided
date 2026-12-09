module random_number_generator(
    input wire clk,
    input wire rst_n,
    output reg [7:0] random_number
);
    reg [7:0] lfsr;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            lfsr <= 8'hFF; // Initialize LFSR with a non-zero value
        end else begin
            // LFSR feedback polynomial: x^8 + x^6 + x^5 + x^4 + 1
            lfsr <= {lfsr[6:0], lfsr[7] ^ lfsr[5] ^ lfsr[4] ^ lfsr[3]};
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            random_number <= 8'h00; // Reset random number to zero on reset
        end else begin
            random_number <= lfsr; // Output the current LFSR value as the random number
        end
    end
endmodule