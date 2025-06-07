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
reg signed [15:0] mult_reg_3x3[11:0];
wire signed [35:0] mult_res[8:0];
reg [31:0] mult_reg_5x5_0[8:0];
reg [31:0] mult_reg_5x5_1[8:0];
reg [31:0] mult_reg_5x5_2[8:0];
reg [31:0] mult_reg_5x5_3[8:0];
reg [31:0] memory_3x3[127:0];
reg [31:0] temp_mem_0, temp_mem_1;
reg [13:0] araddr_reg;
reg [7:0] arlen_reg;
reg arvalid_reg;
reg [31:0] read_data_reg;
reg rready_reg;
reg [13:0] awaddr_reg;
reg [7:0] awlen_reg;
reg awvalid_reg;
reg [31:0] wdata_reg;
reg wvalid_reg;
reg out_valid_reg;
reg signed [31:0] temp;
wire signed [31:0] result;

//wire [31:0] max_ab;
//wire [31:0] max_cd;
//wire [31:0] max_val;

wire signed [19:0] kernel[8:0];
assign kernel[0] = 20'hABC2E;
assign kernel[1] = 20'hB52E2;
assign kernel[2] = 20'hAF5C4;
assign kernel[3] = 20'hE5518;
assign kernel[4] = 20'h71650;
assign kernel[5] = 20'hA938B;
assign kernel[6] = 20'h5251F;
assign kernel[7] = 20'h7DFC0;
assign kernel[8] = 20'hEB885;

assign ARADDR  = araddr_reg;
assign ARLEN   = arlen_reg;
assign ARVALID = arvalid_reg;
assign RREADY  = rready_reg;
assign AWADDR  = awaddr_reg;
assign AWLEN   = awlen_reg;
assign AWVALID = awvalid_reg;
assign WDATA   = wdata_reg;
assign WVALID  = wvalid_reg;
assign out_valid = out_valid_reg;
integer i;

parameter signed [31:0] bias = 16'h1310;

assign result = (counter == 0) ? kernel[0] * mult_reg_3x3[0] + kernel[1] * mult_reg_3x3[1]  + kernel[2] * mult_reg_3x3[2]
			                   + kernel[3] * mult_reg_3x3[3] + kernel[4] * mult_reg_3x3[4]  + kernel[5] * mult_reg_3x3[5]
			                   + kernel[6] * mult_reg_3x3[6] + kernel[7] * mult_reg_3x3[7]  + kernel[8] * mult_reg_3x3[8]  + bias:
			                     kernel[0] * mult_reg_3x3[3] + kernel[1] * mult_reg_3x3[4]  + kernel[2] * mult_reg_3x3[5]
			                   + kernel[3] * mult_reg_3x3[6] + kernel[4] * mult_reg_3x3[7]  + kernel[5] * mult_reg_3x3[8]
						       + kernel[6] * mult_reg_3x3[9] + kernel[7] * mult_reg_3x3[10] + kernel[8] * mult_reg_3x3[11] + bias;

//assign max_ab = (temp[0] >= temp[1]) ? temp[0] : temp[1];
//assign max_cd = (temp[2] >= temp[3]) ? temp[2] : temp[3];
//assign max_val = (max_ab >= max_cd) ? max_ab : max_cd;

always @(posedge clk or negedge rst_n) begin
	if (!rst_n) begin
		state <= 0;
		substate <= 0;
		row <= 0;
		col <= 0;
		counter <= 0;
		araddr_reg <= 0;
		arlen_reg <= 0;
		arvalid_reg <= 0;
		rready_reg <= 0;
		awaddr_reg <= 0;
		awlen_reg <= 0;
		awvalid_reg <= 0;
		wdata_reg <= 0;
		wvalid_reg <= 0;
		out_valid_reg <= 0;
		temp <= 0;
		for (i = 0; i <= 11; i = i + 1) begin
			mult_reg_3x3[i] <= 0;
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
					// rready_reg <= 0;
				end else begin
					// 5x5 kernel
					state <= 9;
					// rready_reg <= 0;
				end
			end
			1 : begin
				// input
				// (0, 0)
				// read input[0]
				if (!ARVALID && !RREADY) begin
					// $display("1-1");
        			arlen_reg   <= 8'd0;
        			araddr_reg  <= {row, col};
        			arvalid_reg <= 1'b1;
    			end
				// ================
				// control
    			if (ARREADY && ARVALID) begin
					// $display("1-2");
        			arvalid_reg <= 1'b0;
					rready_reg  <= 1'b1;
    			end

				if (RVALID && RREADY) begin
					// $display("1-x");
        			mult_reg_3x3[4] <= RDATA[31:16];
        			rready_reg  <= 1'b0;
        			state         <= 2;
    			end
			end
			2 : begin
				// input
				if (!ARVALID && !RREADY) begin
					// $display("2-1");
					arlen_reg <= 8'd0;
					case (counter)
						0 : begin
							// (row+1, 0)
							// read input[{row, col} + 64]
							araddr_reg <= {row, col} + 64;
						end
						1 : begin
							// (row+2, 0)
							// read input[{row, col} + 128]
							araddr_reg <= {row, col} + 128;
						end
						default: begin
							araddr_reg <= 0;
							arlen_reg <= 0;
							arvalid_reg <= 0;
						end
					endcase
					arvalid_reg <= 1'b1;
    			end
				// ================
				// control
				if (ARREADY && ARVALID) begin
					// $display("2-2");
        			arvalid_reg <= 0;
					rready_reg  <= 1;
    			end

				if (RVALID && RREADY) begin
					// $display("2-x");
					if (!counter) begin
						mult_reg_3x3[7] <= RDATA[31:16];
						memory_3x3[0] <= RDATA[31:16];
					end
					else begin
						mult_reg_3x3[10] <= RDATA[31:16];
						memory_3x3[64] <= RDATA[31:16];
					end
        			rready_reg    <= 0;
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
			end
			3 : begin
				// input
				if (!ARVALID && !RREADY) begin
					// $display("3-1");
					arlen_reg <= 8'd0;
					case (substate)
						0 : begin
							// (0, col+1)
							// read input[col + 1]
							araddr_reg <= {row, col} + 1;
						end
						1 : begin
							// (0, col+2)
							// read input[col + 2]
							araddr_reg <= {row, col} + 2;
						end
						default: begin
							araddr_reg <= 0;
							arlen_reg <= 0;
							arvalid_reg <= 0;
						end
					endcase
					arvalid_reg <= 1'b1;
				end
				// ================
				// control
				if (ARREADY && ARVALID) begin
					// $display("3-2");
        			arvalid_reg <= 0;
					rready_reg  <= 1;
    			end

				if (RVALID && RREADY) begin
					// $display("3-x");
					mult_reg_3x3[5] <= RDATA[31:16];
        			rready_reg    <= 0;
					state <= 4;
				end
			end
			4 : begin
				// input
				if (!ARVALID && !RREADY) begin
					// $display("4-1");
					arlen_reg <= 8'd0;
					case (substate)
						0 : begin
							case (counter)
								0 : begin
									// (row+1, col+1)
									// read input[{row, col} + 65]
									araddr_reg <= {row, col} + 65;
								end
								1 : begin
									// (row+2, col+1)
									// read input[{row, col} + 129]
									araddr_reg <= {row, col} + 129;
								end
							endcase
						end
						1 : begin
							case (counter)
								0 : begin
									// (row+1, col+2)
									// read input[{row, col} + 66]
									araddr_reg <= {row, col} + 66;
								end	
								1 : begin
									// (row+2, col+2)
									// read input[{row, col} + 130]
									araddr_reg <= {row, col} + 130;
								end
							endcase
						end
						default: begin
							araddr_reg <= 0;
							arlen_reg <= 0;
							arvalid_reg <= 0;
						end
					endcase
					arvalid_reg <= 1'b1;
				end
				// ================
				// control
				if (ARREADY && ARVALID) begin
					// $display("4-2");
        			arvalid_reg <= 0;
					rready_reg  <= 1;
    			end

				if (RVALID && RREADY) begin
					// $display("4-x");
					if (!counter) begin
						mult_reg_3x3[8] <= RDATA[31:16];
						if (!substate) begin
							memory_3x3[col + 1] <= RDATA[31:16];
							// $display("%d <- %h", col + 1, RDATA[31:16]);
							// temp_mem_0 <= memory_3x3[col + 1];
						end else begin
							memory_3x3[col + 2] <= RDATA[31:16];
							// $display("%d <- %h", col + 2, RDATA[31:16]);
							// temp_mem_1 <= memory_3x3[col + 2];
						end
					end
					else begin
						mult_reg_3x3[11] <= RDATA[31:16];
						if (!substate) begin
							memory_3x3[col + 65] <= RDATA[31:16];
							// $display("%d <- %h", col + 65, RDATA[31:16]);
							// temp_mem_0 <= memory_3x3[col + 65];
						end else begin
							memory_3x3[col + 66] <= RDATA[31:16];
							// $display("%d <- %h", col + 66, RDATA[31:16]);
							// temp_mem_1 <= memory_3x3[col + 66];
						end
					end
        			rready_reg    <= 0;
					if (counter == 1) begin
						counter <= 0;
						state <= 5;
						rready_reg <= 0;
						wvalid_reg <= 0;
					end else if (row == 62) begin
						counter <= 0;
						state <= 5;
						rready_reg <= 0;
						wvalid_reg <= 0;
					end else begin
						counter <= 1;
						state <= 4;
					end
				end
			end
			5 : begin
				// output
				if (!AWVALID && !WVALID) begin
					// $display("5-1");
					awlen_reg <= 0;
					case (substate)
						0 : begin
							case (counter)
								0 : begin
									// (row, col)
									// output L0 [{row, col}]
									awaddr_reg <= {row, col} + 4096;
								end
								1 : begin
									// (row+1, col)
									// output L0 [{row, col} + 64]
									awaddr_reg <= {row, col} + 64 + 4096;
								end
							endcase							
						end
						1 : begin
							case (counter)
								0 : begin
									// (row, col+1)
									// output L0 [{row, col} + 1]
									awaddr_reg <= {row, col} + 1 + 4096;
								end
								1 : begin
									// (row+1, col+1)
									// output L0 [{row, col} + 65]
									awaddr_reg <= {row, col} + 65 + 4096;
								end
							endcase
						end
						default: begin
							awaddr_reg <= 0;
							awlen_reg <= 0;
							awvalid_reg <= 0;
						end
					endcase
					// result <= (!counter) ? mult_reg_3x3[0] * kernel[0] + mult_reg_3x3[1] * kernel[1] + mult_reg_3x3[2] * kernel[2] + 
					// 		   			  mult_reg_3x3[3] * kernel[3] + mult_reg_3x3[4] * kernel[4] + mult_reg_3x3[5] * kernel[5] + 
					// 		   			  mult_reg_3x3[6] * kernel[6] + mult_reg_3x3[7] * kernel[7] + mult_reg_3x3[8] * kernel[8] + bias :
					// 					  mult_reg_3x3[3] * kernel[0] + mult_reg_3x3[4] * kernel[1] + mult_reg_3x3[5] * kernel[2] + 
					// 		   			  mult_reg_3x3[6] * kernel[3] + mult_reg_3x3[7] * kernel[4] + mult_reg_3x3[8] * kernel[5] + 
					// 		   			  mult_reg_3x3[9] * kernel[6] + mult_reg_3x3[10] * kernel[7] + mult_reg_3x3[11] * kernel[8] + bias;
					awvalid_reg <= 1;
					if (result > temp) temp <= result;
					//temp[2 * count + substate] <= ((result + bias) > 0) ? result + bias : 0;
					wdata_reg <= (result > 0) ? result : 0;
				end
				// ================
				// control
				if (AWREADY && AWVALID) begin
					// $display("5-2");
        			awvalid_reg <= 0;
					wvalid_reg  <= 1;
    			end

				if (WREADY && WVALID) begin
					// $display("5-x");
        			wvalid_reg <= 1'b0;
					// out_valid_reg <= 1'b1;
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
								mult_reg_3x3[2] <= memory_3x3[col + 2];
								mult_reg_3x3[5] <= memory_3x3[col + 66];
							end else begin
								mult_reg_3x3[2] <= memory_3x3[col + 3];
								mult_reg_3x3[5] <= memory_3x3[col + 67];
							end
						end
					end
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
						// rready_reg <= 0;
					end else begin
						counter <= 0;
						state <= 4;
						// rready_reg <= 0;
					end
					if (counter == 1) begin
						substate <= !substate;
					end
					// $display("%h,%h,%h,%h,%h,%h,%h,%h,%h,%h,%h,%h", mult_reg_3x3[0], mult_reg_3x3[1], mult_reg_3x3[2], mult_reg_3x3[3], mult_reg_3x3[4], mult_reg_3x3[5], mult_reg_3x3[6], mult_reg_3x3[7], mult_reg_3x3[8], mult_reg_3x3[9], mult_reg_3x3[10], mult_reg_3x3[11]);
				end
			end
			6 : begin
				// output
				// output L1 [{row[5:1], col[5:1]}]
				if (!AWVALID && !WVALID) begin
					// $display("6-1");
					awlen_reg <= 0;
					awaddr_reg <= {row[5:1], col[5:1]} + 8192;
					wdata_reg <= temp;
					awvalid_reg <= 1;
				end
				// ================
				// control
				if (AWREADY && AWVALID) begin
					// $display("6-2");
        			awvalid_reg <= 0;
					wvalid_reg  <= 1;
    			end

				if (WREADY && WVALID) begin
					// $display("6-x, col %0d, row %0d", col, row);
					// if (row > 3) begin
					// 	$finish;
					// end
					// rready_reg <= 1;
        			wvalid_reg <= 0;
					// out_valid_reg <= 1;
					temp <= 0;

					col <= col + 2;
					if (col == 62 && row == 62) begin
						row <= row + 2;
						state <= 0;
						out_valid_reg <= 1'b1;
					end else if (col == 62) begin
						row <= row + 2;
						state <= 2;
						mult_reg_3x3[1] <= memory_3x3[0];
						mult_reg_3x3[2] <= memory_3x3[1];
						mult_reg_3x3[4] <= memory_3x3[64];
						mult_reg_3x3[5] <= memory_3x3[65];
						mult_reg_3x3[0] <= 0;
						mult_reg_3x3[3] <= 0;
						mult_reg_3x3[6] <= 0;
						mult_reg_3x3[9] <= 0;
						// $display("row %d", row);
					end else if (row == 0) begin
						state <= 3;
					end else begin
						state <= 4;
					end
				end
			end
			9 : begin
				// input
				if (!arvalid_reg) begin
					arlen_reg <= 8'd0;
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
							arlen_reg <= 0;
							arvalid_reg <= 0;
						end
					endcase
					arvalid_reg <= 1;
				end
				// ================
				// control
				if (ARREADY && arvalid_reg) begin
        			arvalid_reg <= 0;
					//rready_reg  <= 1;
    			end

				if (RVALID && rready_reg) begin
					read_data_reg <= RDATA[31:16];
        			//rready_reg    <= 0;

					counter <= counter + 1;
					if (counter == 3) begin
						state <= 10;
					end else begin
						state <= 9;
					end
				end
			end
			10 : begin
				// input
				if (!arvalid_reg) begin
					arlen_reg <= 8'd0;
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
							arlen_reg <= 0;
							arvalid_reg <= 0;
						end
					endcase
					arvalid_reg <= 1'b1;
				end
				// ================
				// control
				if (ARREADY && arvalid_reg) begin
        			arvalid_reg <= 0;
					//rready_reg  <= 1;
    			end

				if (RVALID && rready_reg) begin
					read_data_reg <= RDATA[31:16];
        			//rready_reg    <= 0;

					counter <= counter + 1;
					if (counter != 3) begin
						state <= 10;
					end else if (row == 0) begin
						state <= 11;
					end else begin
						state <= 12;
					end
				end
			end
			11 : begin
				// input
				if (!arvalid_reg) begin
					arlen_reg <= 0;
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
							arlen_reg <= 8'd0;
							arvalid_reg <= 0;
						end
					endcase
					arvalid_reg <= 1'b1;
				end
				// ================
				// control
				if (ARREADY && arvalid_reg) begin
        			arvalid_reg <= 0;
					//rready_reg  <= 1;
    			end

				if (RVALID && rready_reg) begin
					read_data_reg <= RDATA[31:16];
        			//rready_reg    <= 0;

					counter <= counter + 1;
					if (counter == 3) begin
						state <= 12;
					end else begin
						state <= 11;
					end
				end
			end
			12 : begin
				// input
				if (!arvalid_reg) begin
					arlen_reg <= 0;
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
							arlen_reg <= 8'd0;
							arvalid_reg <= 0;
						end
					endcase
					arvalid_reg <= 1'b1;
				end
				// ================
				// control
				if (ARREADY && arvalid_reg) begin
        			arvalid_reg <= 0;
					//rready_reg  <= 1;
    			end

				if (RVALID && rready_reg) begin
					read_data_reg <= RDATA[31:16];
        			//rready_reg    <= 0;

					counter <= counter + 1;
					if (counter == 3) begin
						state <= 13;
						rready_reg  <= 0;
						wvalid_reg <= 1;
					end else begin
						state <= 12;
					end
				end
			end
			13 : begin
				// output
				if (!awvalid_reg) begin
					awlen_reg <= 0;
					case (counter)
						0 : begin
							// (row, col)
							// output L0 [{row, col}]
							awaddr_reg <= {row, col};
						end
						1 : begin
							// (row, col+1)
							// output L0 [{row, col} + 1]
							awaddr_reg <= {row, col} + 1;
						end
						2 : begin
							// (row+1, col)
							// output L0 [{row, col} + 64]
							awaddr_reg <= {row, col} + 64;
						end
						3 : begin
							// (row+1, col+1)
							// output L0 [{row, col} + 65]
							awaddr_reg <= {row, col} + 65;
						end
						default: begin
							awaddr_reg <= 0;
							awlen_reg <= 8'd0;
							awvalid_reg <= 0;
						end
					endcase
					//result <= ;
					awvalid_reg <= 1;
				end
				// ================
				// control
				if (AWREADY && awvalid_reg) begin
        			awvalid_reg <= 1'b0;
					//wvalid_reg  <= 1'b1;
					//wdata_reg <= ((result + bias) > 0) ? result + bias : 0;
    			end

				if (WREADY && wvalid_reg) begin
        			//wvalid_reg <= 1'b0;
					out_valid_reg <= 1'b1;

					counter <= counter + 1;
					if (counter == 3) begin
						state <= 14;
					end else begin
						state <= 13;
					end
				end
			end
			14 : begin
				// output
				// output L1 [{row[5:1], col[5:1]}]
				if (!awvalid_reg) begin
					awlen_reg <= 8'd0;
					awaddr_reg <= {row[5:1], col[5:1]};
					//wdata_reg <= result;
					awvalid_reg <= 1'b1;
				end 
				// ================
				// control
				if (AWREADY && awvalid_reg) begin
        			awvalid_reg <= 1'b0;
					//wvalid_reg  <= 1'b1;
    			end

				if (WREADY && wvalid_reg) begin
					rready_reg <= 1;
        			wvalid_reg <= 0;
					out_valid_reg <= 1;

					col <= col + 2;
					if (col == 62 && row == 62) begin
						row <= row + 2;
						state <= 0;
					end else if (col == 60 || row == 62) begin
						state <= 13;
						rready_reg <= 0;
						wvalid_reg <= 1;
					end else if (col == 62) begin
						row <= row + 2;
						state <= 10;
					end else if (row == 0) begin
						state <= 11;
					end else begin
						state <= 12;
					end
				end
			end
			default: begin
				state <= 0;
			end
		endcase
	end
end

endmodule