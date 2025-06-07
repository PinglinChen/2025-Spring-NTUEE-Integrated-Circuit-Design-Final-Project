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

// output
reg        out_valid_reg;
reg [13:0] awaddr_reg;
reg [7:0]  awlen_reg;
reg        awvalid_reg;
reg [31:0] wdata_reg;
reg        wvalid_reg;
reg [13:0] araddr_reg;
reg [7:0]  arlen_reg;
reg        arvalid_reg;
reg        rready_reg;

assign out_valid = out_valid_reg;
assign AWADDR    = awaddr_reg;
assign AWLEN     = awlen_reg;
assign AWVALID   = awvalid_reg;
assign WDATA     = wdata_reg;
assign WVALID    = wvalid_reg;
assign ARADDR    = araddr_reg;
assign ARLEN     = arlen_reg;
assign ARVALID   = arvalid_reg;
assign RREADY    = rready_reg;

// control
reg [3:0] state;
reg       substate;
reg [5:0] row;
reg [5:0] col;
reg [1:0] counter;
integer   i;

// memory
reg [31:0] memory_3x3[127:0];
reg signed [31:0] temp;

// multiply
reg  signed [15:0] mult_reg_3x3[11:0];
wire signed [35:0] mult_res[8:0];
wire signed [31:0] result;
wire signed [19:0] kernel[8:0];
parameter signed [31:0] bias = 16'h1310;

assign kernel[0] = 20'hABC2E;
assign kernel[1] = 20'hB52E2;
assign kernel[2] = 20'hAF5C4;
assign kernel[3] = 20'hE5518;
assign kernel[4] = 20'h71650;
assign kernel[5] = 20'hA938B;
assign kernel[6] = 20'h5251F;
assign kernel[7] = 20'h7DFC0;
assign kernel[8] = 20'hEB885;

assign result = (counter == 0) ? kernel[0] * mult_reg_3x3[0] + kernel[1] * mult_reg_3x3[1]  + kernel[2] * mult_reg_3x3[2]
			                   + kernel[3] * mult_reg_3x3[3] + kernel[4] * mult_reg_3x3[4]  + kernel[5] * mult_reg_3x3[5]
			                   + kernel[6] * mult_reg_3x3[6] + kernel[7] * mult_reg_3x3[7]  + kernel[8] * mult_reg_3x3[8]  + bias:
			                     kernel[0] * mult_reg_3x3[3] + kernel[1] * mult_reg_3x3[4]  + kernel[2] * mult_reg_3x3[5]
			                   + kernel[3] * mult_reg_3x3[6] + kernel[4] * mult_reg_3x3[7]  + kernel[5] * mult_reg_3x3[8]
						       + kernel[6] * mult_reg_3x3[9] + kernel[7] * mult_reg_3x3[10] + kernel[8] * mult_reg_3x3[11] + bias;

always @(posedge clk or negedge rst_n) begin
	if (!rst_n) begin
		out_valid_reg <= 0;
		awaddr_reg    <= 0;
		awlen_reg     <= 0;
		awvalid_reg   <= 0;
		wdata_reg     <= 0;
		wvalid_reg    <= 0;
		araddr_reg    <= 0;
		arlen_reg     <= 0;
		arvalid_reg   <= 0;
		rready_reg    <= 0;
		state         <= 0;
		substate      <= 0;
		row           <= 0;
		col           <= 0;
		counter       <= 0;
		temp          <= 0;
		for (i = 0; i <= 11; i = i + 1) begin
			mult_reg_3x3[i] <= 0;
		end
		for (i = 0; i <= 128; i = i + 1) begin
			memory_3x3[i] <= 0;
		end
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
					$finish;
				end
			end
			1 : begin
				// input
				// (0, 0)
				if (!ARVALID && !RREADY) begin
        			arlen_reg   <= 8'd0;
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
    			end
			end
			2 : begin
				// input
				if (!ARVALID && !RREADY) begin
					arlen_reg <= 8'd0;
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
						memory_3x3[0]   <= RDATA[31:16];
					end
					else begin
						mult_reg_3x3[10] <= RDATA[31:16];
						memory_3x3[64]   <= RDATA[31:16];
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
				end
			end
			3 : begin
				// input
				if (!ARVALID && !RREADY) begin
					arlen_reg <= 8'd0;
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
				end
			end
			4 : begin
				// input
				if (!ARVALID && !RREADY) begin
					arlen_reg <= 8'd0;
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
							arlen_reg <= 0;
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
							memory_3x3[col + 1] <= RDATA[31:16];
						end else begin
							memory_3x3[col + 2] <= RDATA[31:16];
						end
					end
					else begin
						mult_reg_3x3[11] <= RDATA[31:16];
						if (!substate) begin
							memory_3x3[col + 65] <= RDATA[31:16];
						end else begin
							memory_3x3[col + 66] <= RDATA[31:16];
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
				end
			end
			5 : begin
				// output
				if (!AWVALID && !WVALID) begin
					awlen_reg <= 0;
					case (substate)
						0 : begin
							case (counter)
								0 : begin
									// (row, col)
									awaddr_reg <= {row, col} + 4096;
								end
								1 : begin
									// (row+1, col)
									awaddr_reg <= {row, col} + 64 + 4096;
								end
							endcase							
						end
						1 : begin
							case (counter)
								0 : begin
									// (row, col+1)
									awaddr_reg <= {row, col} + 1 + 4096;
								end
								1 : begin
									// (row+1, col+1)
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
					awvalid_reg <= 1;
					if (result > temp) temp <= result;
					wdata_reg <= (result > 0) ? result : 0;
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
				end
			end
			6 : begin
				// output
				if (!AWVALID && !WVALID) begin
					awlen_reg   <= 0;
					awaddr_reg  <= {row[5:1], col[5:1]} + 8192;
					wdata_reg   <= temp;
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
						state <= 0;
						out_valid_reg <= 1'b1;
					end else if (col == 62) begin
						row   <= row + 2;
						state <= 2;
						mult_reg_3x3[1] <= memory_3x3[0];
						mult_reg_3x3[2] <= memory_3x3[1];
						mult_reg_3x3[4] <= memory_3x3[64];
						mult_reg_3x3[5] <= memory_3x3[65];
						mult_reg_3x3[0] <= 0;
						mult_reg_3x3[3] <= 0;
						mult_reg_3x3[6] <= 0;
						mult_reg_3x3[9] <= 0;
					end else if (row == 0) begin
						state <= 3;
					end else begin
						state <= 4;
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