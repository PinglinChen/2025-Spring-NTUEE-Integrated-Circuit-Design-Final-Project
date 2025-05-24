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

reg [3:0] state;
reg       substate;
reg [5:0] row;
reg [5:0] col;
reg [1:0] counter;
reg [31:0] mult_reg_3x3[11:0];
reg [31:0] mult_reg_5x5_0[8:0];
reg [31:0] mult_reg_5x5_1[8:0];
reg [31:0] mult_reg_5x5_2[8:0];
reg [31:0] mult_reg_5x5_3[8:0];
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
		substate <= 0;
		row <= 0;
		col <= 0;
		counter <= 0;
	end else begin
		case (state)
			0 : begin
				// control
				if (!in_valid) begin
					state <= 0;
				end else if (mode == 0) begin
					// 3x3 kernel
					state <= 1;
				end else begin
					// 5x5 kernel
					state <= 9;
				end
			end
			1 : begin
				// input
				// (0, 0)
				// read input[0]
				// ================
				// control
				state <= 2;
			end
			2 : begin
				// input
				case (counter)
					0 : begin
						// (row+1, 0)
						// read input[{row, col} + 64]
					end
					1 : begin
						// (row+2, 0)
						// read input[{row, col} + 128]
					end
					default: begin
						
					end
				endcase
				// ================
				// control
				if (row == 62) begin
					counter <= 0;
					state <= 4;
				end else if (counter == 0) begin
					counter <= 1;
					state <= 2;
				end else if (row == 0) begin
					counter <= 0;
					state <= 3;
				end else begin
					counter <= 0;
					state <= 4;
				end
			end
			3 : begin
				// input
				case (substate)
					0 : begin
						// (0, col+1)
						// read input[col + 1]
					end
					1 : begin
						// (0, col+2)
						// read input[col + 2]
					end
					default: begin
						
					end
				endcase
				// ================
				// control
				state <= 4;
			end
			4 : begin
				// input
				case (substate)
					0 : begin
						case (counter)
							0 : begin
								// (row+1, col+1)
								// read input[{row, col} + 65]
							end
							1 : begin
								// (row+2, col+1)
								// read input[{row, col} + 129]
							end
						endcase
					end
					1 : begin
						case (counter)
							0 : begin
								// (row+1, col+2)
								// read input[{row, col} + 66]
							end
							1 : begin
								// (row+2, col+2)
								// read input[{row, col} + 130]
							end
						endcase
					end
					default: begin
						
					end
				endcase
				// ================
				// control
				if (counter == 1) begin
					counter <= 0;
					state <= 5;
				end else if (row == 62) begin
					counter <= 0;
					state <= 5;
				end else begin
					counter <= 1;
					state <= 4;
				end
			end
			5 : begin
				// output
				case (substate)
					0 : begin
						case (counter)
							0 : begin
								// (row, col)
								// output L0 [{row, col}]
							end
							1 : begin
								// (row+1, col)
								// output L0 [{row, col} + 64]
							end
						endcase
					end
					1 : begin
						case (counter)
							0 : begin
								// (row, col+1)
								// output L0 [{row, col} + 1]
							end
							1 : begin
								// (row+1, col+1)
								// output L0 [{row, col} + 65]
							end
						endcase
					end
					default: begin
						
					end
				endcase
				// ================
				// control
				if (counter == 0) begin
					counter <= 1;
					state <= 5;
				end else if (substate == 1) begin
					counter <= 0;
					state <= 6;
				end else if (col == 62) begin
					counter <= 0;
					state <= 5;
				end else if (row == 0) begin
					counter <= 0;
					state <= 3;
				end else begin
					counter <= 0;
					state <= 4;
				end
				if (counter == 1) begin
					substate <= !substate;
				end
			end
			6 : begin
				// output
				// output L1 [{row[5:1], col[5:1]}]
				// ================
				// control
				col <= col + 2;
				if (col == 62 & row == 62) begin
					row <= row + 2;
					state <= 0;
				end else if (col == 62) begin
					row <= row + 2;
					state <= 2;
				end else if (row == 0) begin
					state <= 3;
				end else begin
					state <= 4;
				end
			end
			9 : begin
				// input
				case (counter)
					0 : begin
						// (0, 0)
						// read input[0]
					end
					1 : begin
						// (0, 1)
						// read input[1]
					end
					2 : begin
						// (1, 0)
						// read input[64]
					end
					3 : begin
						// (1, 1)
						// read input[65]
					end
					default: begin
						
					end
				endcase
				// ================
				// control
				counter <= counter + 1;
				if (counter == 3) begin
					state <= 10;
				end else begin
					state <= 9;
				end
			end
			10 : begin
				// input
				case (counter)
					0 : begin
						// (row+2, 0)
						// read input[{row, col} + 128]
					end
					1 : begin
						// (row+2, 1)
						// read input[{row, col} + 129]
					end
					2 : begin
						// (row+3, 0)
						// read input[{row, col} + 192]
					end
					3 : begin
						// (row+3, 1)
						// read input[{row, col} + 193]
					end
					default: begin
						
					end
				endcase
				// ================
				// control
				counter <= counter + 1;
				if (counter != 3) begin
					state <= 10;
				end else if (row == 0) begin
					state <= 11;
				end else begin
					state <= 12;
				end
			end
			11 : begin
				// input
				case (counter)
					0 : begin
						// (0, col+2)
						// read input[{row, col} + 2]
					end
					1 : begin
						// (0, col+3)
						// read input[{row, col} + 3]
					end
					2 : begin
						// (1, col+2)
						// read input[{row, col} + 66]
					end
					3 : begin
						// (1, col+3)
						// read input[{row, col} + 67]
					end
					default: begin
						
					end
				endcase
				// ================
				// control
				counter <= counter + 1;
				if (counter == 3) begin
					state <= 12;
				end else begin
					state <= 11;
				end
			end
			12 : begin
				// input
				case (counter)
					0 : begin
						// (row+2, col+2)
						// read input[{row, col} + 130]
					end
					1 : begin
						// (row+2, col+3)
						// read input[{row, col} + 131]
					end
					2 : begin
						// (row+3, col+2)
						// read input[{row, col} + 194]
					end
					3 : begin
						// (row+3, col+3)
						// read input[{row, col} + 195]
					end
					default: begin
						
					end
				endcase
				// ================
				// control
				counter <= counter + 1;
				if (counter == 3) begin
					state <= 13;
				end else begin
					state <= 12;
				end
			end
			13 : begin
				// output
				case (counter)
					0 : begin
						// (row, col)
						// output L0 [{row, col}]
					end
					1 : begin
						// (row, col+1)
						// output L0 [{row, col} + 1]
					end
					2 : begin
						// (row+1, col)
						// output L0 [{row, col} + 64]
					end
					3 : begin
						// (row+1, col+1)
						// output L0 [{row, col} + 65]
					end
					default: begin
						
					end
				endcase
				// ================
				// control
				counter <= counter + 1;
				if (counter == 3) begin
					state <= 14;
				end else begin
					state <= 13;
				end
			end
			14 : begin
				// output
				// output L1 [{row[5:1], col[5:1]}]
				// ================
				// control
				col <= col + 2;
				if (col == 62 && row == 62) begin
					row <= row + 2;
					state <= 0;
				end else if (col == 60 || row == 62) begin
					state <= 13;
				end else if (col == 62) begin
					row <= row + 2;
					state <= 10;
				end else if (row == 0) begin
					state <= 11;
				end else begin
					state <= 12;
				end
			end
			default: begin
				state <= 0;
			end
		endcase
	end
end

endmodule