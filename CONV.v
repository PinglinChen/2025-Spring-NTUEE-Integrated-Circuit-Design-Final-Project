module  CONV(
	input			clk,
	input			rst_n,
	input 			mode,
	input       	in_valid,
	output  		out_valid,
	output 	[13:0] 	AWADDR,
	output	[7:0] 	AWLEN,
	output 			AWVALID,
	input 			AWREADY,
	output 	[31:0] 	WDATA,
	output 			WVALID,
	input 			WREADY,
	output 	[13:0] 	ARADDR,
	output 	[7:0] 	ARLEN,
	output 			ARVALID,
	input 			ARREADY,
	input	[31:0] 	RDATA,
	input 			RVALID,
	output 			RREADY
);

reg [2:0] state;
reg [5:0] row;
reg [5:0] col;
reg [1:0] counter;
wire [19:0] kernel[8:0];

assign kernel[0] = 20'hABC2E
assign kernel[1] = 20'hB52E2
assign kernel[2] = 20'hAF5C4
assign kernel[3] = 20'hE5518
assign kernel[4] = 20'h71650
assign kernel[5] = 20'hA938B
assign kernel[6] = 20'h5251F
assign kernel[7] = 20'h7DFC0
assign kernel[8] = 20'hEB885

always @(posedge clk or negedge rst_n) begin
	if (!rst_n) begin
		state <= 0;
		row <= 0;
		col <= 0;
		counter <= 0;
	end else begin
		case (state)
			0 : begin
				if (in_valid) begin
					state <= 1;
					if (mode == 0) begin
						// 3x3 kernel
					end else begin
						// 5x5 kernel
					end
				end
			end
			1 : begin
				// read input[0]
				state <= 2;
			end
			2 : begin
				case (counter)
					0 : begin
						// read input[{row, col} + 64]
					end
					1 : begin
						// read input[{row, col} + 128]
					end
					default: begin
						
					end
				endcase

				if (row == 0) begin
					state <= 3;
				end else begin
					state <= 4;
				end
			end
			3 : begin
				case (counter)
					0 : begin
						// read input[col + 1]
					end
					1 : begin
						// read input[col + 2]
					end
					default: begin
						
					end
				endcase
				if (counter == 1) begin
					counter <= 0;
					state <= 4;
				end
			end
			4 : begin
				case (counter)
					0 : begin
						// read input[{row, col} + 65]
					end
					1 : begin
						// read input[{row, col} + 66]
					end
					2 : begin
						// read input[{row, col} + 129]
					end
					3 : begin
						// read input[{row, col} + 130]
					end
					default: begin
						
					end
				endcase
				if (counter == 3) begin
					counter <= 0;
					state <= 5;
				end
			end
			5 : begin
				case (counter)
					0 : begin
						// output L0 [{row, col}]
					end
					1 : begin
						// output L0 [{row, col} + 1]
					end
					2 : begin
						// output L0 [{row, col} + 64]
					end
					3 : begin
						// output L0 [{row, col} + 65]
					end
					default: begin
						
					end
				endcase
				if (counter == 3) begin
					counter <= 0;
					state <= 6;
				end
			end
			6 : begin
				// output L1 [{row[5:1], col[5:1]}]
				col <= col + 2;
				if (col == 62) begin
					row <= row + 2;
					state <= 2;
				end else if (row == 0) begin
					state <= 3;
				end else begin
					state <= 4;
				end
			end
			default: begin
				
			end
		endcase
	end
end

endmodule