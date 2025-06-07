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

// control
reg [3:0] state;
reg       substate;
reg [5:0] row;
reg [5:0] col;
reg [1:0] counter;
integer   i;

// =============================================================================================================================
// memory
reg [15:0] memory_0[63:0];
reg [15:0] memory_1[63:0];
reg [15:0] memory_2[63:0];
reg [15:0] memory_3[63:0];
reg signed [31:0] temp;

// multiply
reg  signed [15:0] mult_reg_3x3[11:0];
reg  signed [15:0] mult_reg_5x5_0[8:0];
reg  signed [15:0] mult_reg_5x5_1[8:0];
reg  signed [15:0] mult_reg_5x5_2[8:0];
reg  signed [15:0] mult_reg_5x5_3[8:0];
wire signed [31:0] result;
wire signed [19:0] kernel[8:0];
parameter signed [15:0] bias = 16'h1310;

assign kernel[0] = 20'hABC2E;
assign kernel[1] = 20'hB52E2;
assign kernel[2] = 20'hAF5C4;
assign kernel[3] = 20'hE5518;
assign kernel[4] = 20'h71650;
assign kernel[5] = 20'hA938B;
assign kernel[6] = 20'h5251F;
assign kernel[7] = 20'h7DFC0;
assign kernel[8] = 20'hEB885;

assign result = (state <= 8) ? ((counter == 0) ? kernel[0] * mult_reg_3x3[0]   + kernel[1] * mult_reg_3x3[1]   + kernel[2] * mult_reg_3x3[2]
			                                   + kernel[3] * mult_reg_3x3[3]   + kernel[4] * mult_reg_3x3[4]   + kernel[5] * mult_reg_3x3[5]
			                                   + kernel[6] * mult_reg_3x3[6]   + kernel[7] * mult_reg_3x3[7]   + kernel[8] * mult_reg_3x3[8]  + bias :
			                                     kernel[0] * mult_reg_3x3[3]   + kernel[1] * mult_reg_3x3[4]   + kernel[2] * mult_reg_3x3[5]
			                                   + kernel[3] * mult_reg_3x3[6]   + kernel[4] * mult_reg_3x3[7]   + kernel[5] * mult_reg_3x3[8]
						                       + kernel[6] * mult_reg_3x3[9]   + kernel[7] * mult_reg_3x3[10]  + kernel[8] * mult_reg_3x3[11] + bias) :
							    (counter == 0) ? kernel[0] * mult_reg_5x5_0[0] + kernel[1] * mult_reg_5x5_0[1] + kernel[2] * mult_reg_5x5_0[2]
			                                   + kernel[3] * mult_reg_5x5_0[3] + kernel[4] * mult_reg_5x5_0[4] + kernel[5] * mult_reg_5x5_0[5]
			                                   + kernel[6] * mult_reg_5x5_0[6] + kernel[7] * mult_reg_5x5_0[7] + kernel[8] * mult_reg_5x5_0[8] + bias :
							    (counter == 1) ? kernel[0] * mult_reg_5x5_1[0] + kernel[1] * mult_reg_5x5_1[1] + kernel[2] * mult_reg_5x5_1[2]
			                                   + kernel[3] * mult_reg_5x5_1[3] + kernel[4] * mult_reg_5x5_1[4] + kernel[5] * mult_reg_5x5_1[5]
			                                   + kernel[6] * mult_reg_5x5_1[6] + kernel[7] * mult_reg_5x5_1[7] + kernel[8] * mult_reg_5x5_1[8] + bias :
							    (counter == 2) ? kernel[0] * mult_reg_5x5_2[0] + kernel[1] * mult_reg_5x5_2[1] + kernel[2] * mult_reg_5x5_2[2]
			                                   + kernel[3] * mult_reg_5x5_2[3] + kernel[4] * mult_reg_5x5_2[4] + kernel[5] * mult_reg_5x5_2[5]
			                                   + kernel[6] * mult_reg_5x5_2[6] + kernel[7] * mult_reg_5x5_2[7] + kernel[8] * mult_reg_5x5_2[8] + bias :
							                     kernel[0] * mult_reg_5x5_3[0] + kernel[1] * mult_reg_5x5_3[1] + kernel[2] * mult_reg_5x5_3[2]
			                                   + kernel[3] * mult_reg_5x5_3[3] + kernel[4] * mult_reg_5x5_3[4] + kernel[5] * mult_reg_5x5_3[5]
			                                   + kernel[6] * mult_reg_5x5_3[6] + kernel[7] * mult_reg_5x5_3[7] + kernel[8] * mult_reg_5x5_3[8] + bias;

// output
reg [13:0] awaddr_reg;
reg        awvalid_reg;
reg        wvalid_reg;
reg [13:0] araddr_reg;
reg        arvalid_reg;
reg        rready_reg;

assign out_valid = (state == 15) ? 1 : 0;
assign AWADDR    = awaddr_reg;
assign AWLEN     = 0;
assign AWVALID   = awvalid_reg;
assign WDATA     = (state == 5 || state == 13) ? ((result > 0) ? result : 0) : temp;
assign WVALID    = wvalid_reg;
assign ARADDR    = araddr_reg;
assign ARLEN     = 0;
assign ARVALID   = arvalid_reg;
assign RREADY    = rready_reg;

always @(posedge clk or negedge rst_n) begin
	if (!rst_n) begin
		awaddr_reg    <= 0;
		awvalid_reg   <= 0;
		wvalid_reg    <= 0;
		araddr_reg    <= 0;
		arvalid_reg   <= 0;
		rready_reg    <= 0;
		state         <= 0;
		substate      <= 0;
		row           <= 0;
		col           <= 0;
		counter       <= 0;
		temp          <= 0;
		for (i = 0; i < 12; i = i + 1) begin
			mult_reg_3x3[i] <= 0;
		end
		// for (i = 0; i < 128; i = i + 1) begin
		// 	memory_3x3[i] <= 0;
		// end
		for (i = 0; i <= 8; i = i + 1) begin
			mult_reg_5x5_0[i] <= 0;
			mult_reg_5x5_1[i] <= 0;
			mult_reg_5x5_2[i] <= 0;
			mult_reg_5x5_3[i] <= 0;
		end
		for (i = 0; i < 64; i = i + 1) begin
			memory_0[i] <= 0;
			memory_1[i] <= 0;
			memory_2[i] <= 0;
			memory_3[i] <= 0;
		end
	end else begin
		case (state)
			0 : begin
				// control
				// $display("0");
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
				if (!ARVALID && !RREADY) begin
        			araddr_reg  <= {row, col};
        			arvalid_reg <= 1'b1;
    			end
				// ================
				// control
    			if (ARREADY && ARVALID) begin
        			arvalid_reg <= 1'b0;
					rready_reg  <= 1'b1;
    			end

				if (RVALID && RREADY) begin
        			mult_reg_3x3[4] <= RDATA[31:16];
        			rready_reg      <= 1'b0;
        			state           <= 2;
				end else begin
					state <= 1;
				end
			end
			2 : begin
				// input
				if (!ARVALID && !RREADY) begin
					case (counter)
						0 : begin
							// (row+1, 0)
							araddr_reg <= {row, col} + 64;
						end
						1 : begin
							// (row+2, 0)
							araddr_reg <= {row, col} + 128;
						end
						default: begin
							araddr_reg <= 0;
						end
					endcase
					arvalid_reg <= 1'b1;
    			end
				// ================
				// control
				if (ARREADY && ARVALID) begin
        			arvalid_reg <= 1'b0;
					rready_reg  <= 1'b1;
    			end

				if (RVALID && RREADY) begin
					if (!counter) begin
						mult_reg_3x3[7] <= RDATA[31:16];
						memory_0[0]     <= RDATA[31:16];
					end
					else begin
						mult_reg_3x3[10] <= RDATA[31:16];
						memory_1[0]      <= RDATA[31:16];
					end
        			rready_reg <= 0;
					if (row == 62) begin
						counter <= 0;
						state   <= 4;
					end else if (counter == 0) begin
						counter <= 1;
						state   <= 2;
					end else if (row == 0) begin
						counter <= 0;
						state   <= 3;
					end else begin
						counter <= 0;
						state   <= 4;
					end
				end else begin
					state <= 2;
				end
			end
			3 : begin
				// input
				if (!ARVALID && !RREADY) begin
					case (substate)
						0 : begin
							// (0, col+1)
							araddr_reg <= {row, col} + 1;
						end
						1 : begin
							// (0, col+2)
							araddr_reg <= {row, col} + 2;
						end
						default: begin
							araddr_reg <= 0;
						end
					endcase
					arvalid_reg <= 1'b1;
				end
				// ================
				// control
				if (ARREADY && ARVALID) begin
        			arvalid_reg <= 1'b0;
					rready_reg  <= 1'b1;
    			end

				if (RVALID && RREADY) begin
					mult_reg_3x3[5] <= RDATA[31:16];
        			rready_reg      <= 0;
					state           <= 4;
				end else begin
					state <= 3;
				end
			end
			4 : begin
				// input
				if (!ARVALID && !RREADY) begin
					case (substate)
						0 : begin
							case (counter)
								0 : begin
									// (row+1, col+1)
									araddr_reg <= {row, col} + 65;
								end
								1 : begin
									// (row+2, col+1)
									araddr_reg <= {row, col} + 129;
								end
							endcase
						end
						1 : begin
							case (counter)
								0 : begin
									// (row+1, col+2)
									araddr_reg <= {row, col} + 66;
								end	
								1 : begin
									// (row+2, col+2)
									araddr_reg <= {row, col} + 130;
								end
							endcase
						end
						default: begin
							araddr_reg <= 0;
							arvalid_reg <= 0;
						end
					endcase
					arvalid_reg <= 1'b1;
				end
				// ================
				// control
				if (ARREADY && ARVALID) begin
        			arvalid_reg <= 1'b0;
					rready_reg  <= 1'b1;
    			end

				if (RVALID && RREADY) begin
					if (!counter) begin
						mult_reg_3x3[8] <= RDATA[31:16];
						if (!substate) begin
							memory_0[col + 1] <= RDATA[31:16];
						end else begin
							memory_0[col + 2] <= RDATA[31:16];
						end
					end
					else begin
						mult_reg_3x3[11] <= RDATA[31:16];
						if (!substate) begin
							memory_1[col + 1] <= RDATA[31:16];
						end else begin
							memory_1[col + 2] <= RDATA[31:16];
						end
					end
        			rready_reg <= 0;
					if (counter == 1) begin
						counter <= 0;
						state   <= 5;
					end else if (row == 62) begin
						counter <= 0;
						state   <= 5;
					end else begin
						counter <= 1;
						state   <= 4;
					end
				end else begin
					state <= 4;
				end
			end
			5 : begin
				// output
				if (!AWVALID && !WVALID) begin
					case (substate)
						0 : begin
							case (counter)
								0 : begin
									// (row, col)
									awaddr_reg <= {row, col} + 4096;
								end
								1 : begin
									// (row+1, col)
									awaddr_reg <= {row, col} + 4160;
								end
							endcase							
						end
						1 : begin
							case (counter)
								0 : begin
									// (row, col+1)
									awaddr_reg <= {row, col} + 4097;
								end
								1 : begin
									// (row+1, col+1)
									awaddr_reg <= {row, col} + 4161;
								end
							endcase
						end
						default: begin
							awaddr_reg <= 0;
							awvalid_reg <= 0;
						end
					endcase
					awvalid_reg <= 1;
					if (result > temp) temp <= result;
				end
				// ================
				// control
				if (AWREADY && AWVALID) begin
        			awvalid_reg <= 0;
					wvalid_reg  <= 1;
    			end

				if (WREADY && WVALID) begin
        			wvalid_reg <= 1'b0;
					if (counter == 1) begin
						for (i = 0; i < 10; i = i + 3) begin
							mult_reg_3x3[i] <= mult_reg_3x3[i + 1];
							mult_reg_3x3[i + 1] <= mult_reg_3x3[i + 2];
							mult_reg_3x3[i + 2] <= 0;
						end
						if (row != 0) begin
							if (col == 62) begin
								mult_reg_3x3[2] <= 0;
								mult_reg_3x3[5] <= 0;
							end else if (substate == 0) begin
								mult_reg_3x3[2] <= memory_0[col + 2];
								mult_reg_3x3[5] <= memory_1[col + 2];
							end else begin
								mult_reg_3x3[2] <= memory_0[col + 3];
								mult_reg_3x3[5] <= memory_1[col + 3];
							end
						end
					end
					if (counter == 0) begin
						counter <= 1;
						state   <= 5;
					end else if (substate == 1) begin
						counter <= 0;
						state   <= 6;
					end else if (col == 62) begin
						counter <= 0;
						state   <= 5;
					end else if (row == 0) begin
						counter <= 0;
						state   <= 3;
					end else begin
						counter <= 0;
						state   <= 4;
					end
					if (counter == 1) begin
						substate <= !substate;
					end
				end else begin
					state <= 5;
				end
			end
			6 : begin
				// output
				if (!AWVALID && !WVALID) begin
					awaddr_reg  <= {row[5:1], col[5:1]} + 8192;
					awvalid_reg <= 1;
				end
				// ================
				// control
				if (AWREADY && AWVALID) begin
        			awvalid_reg <= 0;
					wvalid_reg  <= 1;
    			end

				if (WREADY && WVALID) begin
        			wvalid_reg <= 0;
					temp       <= 0;
					col        <= col + 2;
					if (col == 62 && row == 62) begin
						row   <= row + 2;
						state <= 15;
					end else if (col == 62) begin
						row   <= row + 2;
						state <= 2;
						mult_reg_3x3[1] <= memory_0[0];
						mult_reg_3x3[2] <= memory_0[1];
						mult_reg_3x3[4] <= memory_1[0];
						mult_reg_3x3[5] <= memory_1[1];
						mult_reg_3x3[0] <= 0;
						mult_reg_3x3[3] <= 0;
						mult_reg_3x3[6] <= 0;
						mult_reg_3x3[9] <= 0;
					end else if (row == 0) begin
						state <= 3;
					end else begin
						state <= 4;
					end
				end else begin
					state <= 6;
				end
			end
			9 : begin
				// input
				if (!ARVALID  && !RREADY) begin
					case (counter)
						0 : begin
							// (0, 0)
							// read input[0]
							araddr_reg <= 0;
						end
						1 : begin
							// (0, 1)
							// read input[1]
							araddr_reg <= 1;
						end
						2 : begin
							// (1, 0)
							// read input[64]
							araddr_reg <= 64;
						end
						3 : begin
							// (1, 1)
							// read input[65]
							araddr_reg <= 65;
						end
						default: begin
							araddr_reg <= 0;
							arvalid_reg <= 0;
						end
					endcase
					arvalid_reg <= 1;
				end
				// ================
				// control
				if (ARREADY && arvalid_reg) begin
        			arvalid_reg <= 0;
					rready_reg  <= 1;
    			end

				if (RVALID && RREADY) begin
					case (counter)
						0: begin 
							mult_reg_5x5_0[4] <= RDATA[31:16];
							memory_0[0] <= RDATA[31:16];
						end
						1: begin 
							mult_reg_5x5_1[4] <= RDATA[31:16];
							memory_1[0] <= RDATA[31:16];
						end
						2: begin
							mult_reg_5x5_2[4] <= RDATA[31:16];
							memory_2[0] <= RDATA[31:16];
						end
						3: begin
							mult_reg_5x5_3[4] <= RDATA[31:16];
							memory_3[0] <= RDATA[31:16];
						end
						default: mult_reg_5x5_0[7] <= 0;
					endcase
        			rready_reg <= 0;
					counter <= counter + 1;
					if (counter == 3) begin
						state <= 10;
					end else begin
						state <= 9;
					end
				end else begin
					state <= 9;
				end
			end
			10 : begin
				// input
				if (!ARVALID && !RREADY) begin
					case (counter)
						0 : begin
							// (row+2, 0)
							// read input[{row, col} + 128]
							araddr_reg <= {row, col} + 128;
						end
						1 : begin
							// (row+2, 1)
							// read input[{row, col} + 129]
							araddr_reg <= {row, col} + 129;
						end
						2 : begin
							// (row+3, 0)
							// read input[{row, col} + 192]
							araddr_reg <= {row, col} + 192;
						end
						3 : begin
							// (row+3, 1)
							// read input[{row, col} + 193]
							araddr_reg <= {row, col} + 193;
						end
						default: begin
							araddr_reg <= 0;
							arvalid_reg <= 0;
						end
					endcase
					arvalid_reg <= 1;
				end
				// ================
				// control
				if (ARREADY && arvalid_reg) begin
        			arvalid_reg <= 0;
					rready_reg  <= 1;
    			end

				if (RVALID && RREADY) begin
					case (counter)
						0: begin 
							mult_reg_5x5_0[7] <= RDATA[31:16];
							memory_0[32] <= RDATA[31:16];
						end
						1: begin 
							mult_reg_5x5_1[7] <= RDATA[31:16];
							memory_1[32] <= RDATA[31:16];
						end
						2: begin
							mult_reg_5x5_2[7] <= RDATA[31:16];
							memory_2[32] <= RDATA[31:16];
						end
						3: begin
							mult_reg_5x5_3[7] <= RDATA[31:16];
							memory_3[32] <= RDATA[31:16];
						end
						default: mult_reg_5x5_0[7] <= 0;
					endcase
					if (row != 0) begin
						case (counter)
							0: begin 
								memory_0[0] <= memory_0[32];
							end
							1: begin
								memory_1[0] <= memory_1[32];
							end
							2: begin
								memory_2[0] <= memory_2[32];
							end
							3: begin
								memory_3[0] <= memory_3[32];
							end
							default: mult_reg_5x5_0[8] <= 0;
						endcase
					end
        			rready_reg  <= 0;
					counter <= counter + 1;
					if (counter != 3) begin
						state <= 10;
					end else if (row == 0) begin
						state <= 11;
					end else begin
						state <= 12;
					end
				end else begin
					state <= 10;
				end
			end
			11 : begin
				// input
				if (!ARVALID && !RREADY) begin
					case (counter)
						0 : begin
							// (0, col+2)
							// read input[{row, col} + 2]
							araddr_reg <= {row, col} + 2;
						end
						1 : begin
							// (0, col+3)
							// read input[{row, col} + 3]
							araddr_reg <= {row, col} + 3;
						end
						2 : begin
							// (1, col+2)
							// read input[{row, col} + 66]
							araddr_reg <= {row, col} + 66;
						end
						3 : begin
							// (1, col+3)
							// read input[{row, col} + 67]
							araddr_reg <= {row, col} + 67;
						end
						default: begin
							araddr_reg <= 0;
							arvalid_reg <= 0;
						end
					endcase
					arvalid_reg <= 1'b1;
				end
				// ================
				// control
				if (ARREADY && arvalid_reg) begin
        			arvalid_reg <= 0;
					rready_reg  <= 1;
    			end

				if (RVALID && RREADY) begin
					case (counter)
						0: begin 
							mult_reg_5x5_0[5] <= RDATA[31:16];
							memory_0[col[5:1] + 1] <= RDATA[31:16];
						end
						1: begin 
							mult_reg_5x5_1[5] <= RDATA[31:16];
							memory_1[col[5:1] + 1] <= RDATA[31:16];
						end
						2: begin
							mult_reg_5x5_2[5] <= RDATA[31:16];
							memory_2[col[5:1] + 1] <= RDATA[31:16];
						end
						3: begin
							mult_reg_5x5_3[5] <= RDATA[31:16];
							memory_3[col[5:1] + 1] <= RDATA[31:16];
						end
						default: mult_reg_5x5_0[7] <= 0;
					endcase
        			rready_reg <= 0;
					counter <= counter + 1;
					if (counter == 3) begin
						state <= 12;
					end else begin
						state <= 11;
					end
				end else begin
					state <= 11;
				end
			end
			12 : begin
				// input
				if (!ARVALID && !RREADY) begin
					case (counter)
						0 : begin
							// (row+2, col+2)
							// read input[{row, col} + 130]
							araddr_reg <= {row, col} + 130;
						end
						1 : begin
							// (row+2, col+3)
							// read input[{row, col} + 131]
							araddr_reg <= {row, col} + 131;
						end
						2 : begin
							// (row+3, col+2)
							// read input[{row, col} + 194]
							araddr_reg <= {row, col} + 194;
						end
						3 : begin
							// (row+3, col+3)
							// read input[{row, col} + 195]
							araddr_reg <= {row, col} + 195;
						end
						default: begin
							araddr_reg <= 0;
							arvalid_reg <= 0;
						end
					endcase
					arvalid_reg <= 1;
				end
				// ================
				// control
				if (ARREADY && arvalid_reg) begin
        			arvalid_reg <= 0;
					rready_reg  <= 1;
    			end

				if (RVALID && RREADY) begin
					case (counter)
						0: begin 
							mult_reg_5x5_0[8] <= RDATA[31:16];
							memory_0[col[5:1] + 33] <= RDATA[31:16];
						end
						1: begin
							mult_reg_5x5_1[8] <= RDATA[31:16];
							memory_1[col[5:1] + 33] <= RDATA[31:16];
						end
						2: begin
							mult_reg_5x5_2[8] <= RDATA[31:16];
							memory_2[col[5:1] + 33] <= RDATA[31:16];
						end
						3: begin
							mult_reg_5x5_3[8] <= RDATA[31:16];
							memory_3[col[5:1] + 33] <= RDATA[31:16];
						end
						default: mult_reg_5x5_0[8] <= 0;
					endcase
					if (row != 0) begin
						case (counter)
							0: begin 
								memory_0[col[5:1] + 1] <= memory_0[col[5:1] + 33];
							end
							1: begin
								memory_1[col[5:1] + 1] <= memory_1[col[5:1] + 33];
							end
							2: begin
								memory_2[col[5:1] + 1] <= memory_2[col[5:1] + 33];
							end
							3: begin
								memory_3[col[5:1] + 1] <= memory_3[col[5:1] + 33];
							end
							default: mult_reg_5x5_0[8] <= 0;
						endcase
					end
        			rready_reg <= 0;
					counter <= counter + 1;
					if (counter == 3) begin
						state <= 13;
					end else begin
						state <= 12;
					end
				end else begin
					state <= 12;
				end
			end
			13 : begin
				// output
				if (!AWVALID && !WVALID) begin
					case (counter)
						0 : begin
							// (row, col)
							// output L0 [{row, col}]
							awaddr_reg <= {row, col} + 4096;
						end
						1 : begin
							// (row, col+1)
							// output L0 [{row, col} + 1]
							awaddr_reg <= {row, col} + 4097;
						end
						2 : begin
							// (row+1, col)
							// output L0 [{row, col} + 64]
							awaddr_reg <= {row, col} + 4160;
						end
						3 : begin
							// (row+1, col+1)
							// output L0 [{row, col} + 65]
							awaddr_reg <= {row, col} + 4161;
						end
						default: begin
							awaddr_reg <= 0;
							awvalid_reg <= 0;
						end
					endcase
					awvalid_reg <= 1;
					if (result > temp) temp <= result;
				end
				// ================
				// control
				if (AWREADY && AWVALID) begin
        			awvalid_reg <= 0;
					wvalid_reg  <= 1;
    			end

				if (WREADY && WVALID) begin
        			wvalid_reg <= 0;
					if (counter == 3) begin
						for (i = 0; i < 7; i = i + 3) begin
							mult_reg_5x5_0[i] <= mult_reg_5x5_0[i + 1];
							mult_reg_5x5_0[i + 1] <= mult_reg_5x5_0[i + 2];
							mult_reg_5x5_0[i + 2] <= 0;
							mult_reg_5x5_1[i] <= mult_reg_5x5_1[i + 1];
							mult_reg_5x5_1[i + 1] <= mult_reg_5x5_1[i + 2];
							mult_reg_5x5_1[i + 2] <= 0;
							mult_reg_5x5_2[i] <= mult_reg_5x5_2[i + 1];
							mult_reg_5x5_2[i + 1] <= mult_reg_5x5_2[i + 2];
							mult_reg_5x5_2[i + 2] <= 0;
							mult_reg_5x5_3[i] <= mult_reg_5x5_3[i + 1];
							mult_reg_5x5_3[i + 1] <= mult_reg_5x5_3[i + 2];
							mult_reg_5x5_3[i + 2] <= 0;
						end
						if (row != 0 && col != 60) begin
							mult_reg_5x5_0[2] <= memory_0[col[5:1] + 2];
							mult_reg_5x5_0[5] <= memory_0[col[5:1] + 34];
							mult_reg_5x5_1[2] <= memory_1[col[5:1] + 2];
							mult_reg_5x5_1[5] <= memory_1[col[5:1] + 34];
							mult_reg_5x5_2[2] <= memory_2[col[5:1] + 2];
							mult_reg_5x5_2[5] <= memory_2[col[5:1] + 34];
							mult_reg_5x5_3[2] <= memory_3[col[5:1] + 2];
							mult_reg_5x5_3[5] <= memory_3[col[5:1] + 34];
						end
					end

					counter <= counter + 1;
					if (counter == 3) begin
						state <= 14;
					end else begin
						state <= 13;
					end
				end else begin
					state <= 13;
				end
			end
			14 : begin
				// output
				// output L1 [{row[5:1], col[5:1]}]
				if (!AWVALID && !WVALID) begin
					awaddr_reg <= {row[5:1], col[5:1]} + 8192;
					awvalid_reg <= 1;
				end 
				// ================
				// control
				if (AWREADY && AWVALID) begin
        			awvalid_reg <= 0;
					wvalid_reg  <= 1;
    			end

				if (WREADY && WVALID) begin
        			wvalid_reg <= 0;
					temp <= 0;

					col <= col + 2;
					if (col == 62 && row == 62) begin
						row <= row + 2;
						state <= 15;
					end else if (col == 62) begin
						row <= row + 2;
						if (row == 60) begin
							state <= 13;
						end else begin
							state <= 10;
						end
						mult_reg_5x5_0[1] <= memory_0[0];
						mult_reg_5x5_0[2] <= memory_0[1];
						mult_reg_5x5_0[4] <= memory_0[32];
						mult_reg_5x5_0[5] <= memory_0[33];
						mult_reg_5x5_0[0] <= 0;
						mult_reg_5x5_0[3] <= 0;
						mult_reg_5x5_0[6] <= 0;
						mult_reg_5x5_1[1] <= memory_1[0];
						mult_reg_5x5_1[2] <= memory_1[1];
						mult_reg_5x5_1[4] <= memory_1[32];
						mult_reg_5x5_1[5] <= memory_1[33];
						mult_reg_5x5_1[0] <= 0;
						mult_reg_5x5_1[3] <= 0;
						mult_reg_5x5_1[6] <= 0;
						mult_reg_5x5_2[1] <= memory_2[0];
						mult_reg_5x5_2[2] <= memory_2[1];
						mult_reg_5x5_2[4] <= memory_2[32];
						mult_reg_5x5_2[5] <= memory_2[33];
						mult_reg_5x5_2[0] <= 0;
						mult_reg_5x5_2[3] <= 0;
						mult_reg_5x5_2[6] <= 0;
						mult_reg_5x5_3[1] <= memory_3[0];
						mult_reg_5x5_3[2] <= memory_3[1];
						mult_reg_5x5_3[4] <= memory_3[32];
						mult_reg_5x5_3[5] <= memory_3[33];
						mult_reg_5x5_3[0] <= 0;
						mult_reg_5x5_3[3] <= 0;
						mult_reg_5x5_3[6] <= 0;
					end else if (col == 60 || row == 62) begin
						state <= 13;
					end else if (row == 0) begin
						state <= 11;
					end else begin
						state <= 12;
					end
				end else begin
					state <= 14;
				end
			end
			15 : begin
				state <= 15;
			end
			default: begin
				state <= 0;
			end
		endcase

	end
end

endmodule