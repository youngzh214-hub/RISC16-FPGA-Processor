module RISC16(CLK, Rstn, InstAddr, Inst, DW, DAddr, WData, RData);

	input 			CLK, Rstn;
	output [31:0]	InstAddr, DAddr;//指令地址；数据地址
	input  [15:0]	Inst;
	output			DW;//数据存储器写使能（Store时为1）
	output [31:0]	WData;//写入数据存储器的数据
	input  [31:0]	RData;//从数据存储器读出的数据（Load用）
	
	parameter 		Rstn_Addr = 0;
	
	// IA stage
	reg				Rstn_flag;
	reg	[31:0]	PC_reg;													//PC register
	wire	[31:0]	PC_add2, PC_addoffset, PC;							//new data for PC
	wire	[1:0]		PC_Sel;													//select signal for PC
	reg				PC_W;														//write signal for PC register
	// DC stage
	reg	[15:0]	IFDC_reg;												//pipeline register for IFDC
	reg				IFDC_W;													//write signal for IFDC register
	wire				IFDC_Flush;												//clear signal for IFDC register
	reg	[31:0]	RegFile[31:0];											//register file
	wire	[31:0]	Reg0, Reg1;												//operand 0 and 1
	reg	[3:0]		DC_ALU_OP;												//ALU operation code from decoder
	reg				DC_WB, DC_DW, DC_LD;									//writeback,store,load sigal from decoder
	reg	[3:0]		DC_BJ;													//branch condition from decoder（Branch/Jump）
	wire [1:0]		DC_BP_Sel_0, DC_BP_Sel_1;
	
	// EX stage
//	reg				DCEX_Flush;												//clear signal for DCEX register
	reg [3:0]		DCEX_ALU_OP;											//ALU operation code in DCEX register
	reg				DCEX_DW, DCEX_LD, DCEX_WB;							//store,load,writeback signal in DCEX register
	reg [31:0]		DCEX_Reg0, DCEX_Reg1;								//operand 0, 1 in DCEX register
	reg [4:0]		DCEX_imm, DCEX_RegAddr0, DCEX_RegAddr1; 		//immediate data, register address 0 and 1 in DCEX register
	
	wire signed [ 32:0]		ALU_OP0, ALU_OP1;										//operand 0 , 1 for ALU
	reg signed [32:0]		ALU_Result;												// result from ALU
	reg				ALU_Z, ALU_N;											// flag Z, N from ALU
	reg				ALU_Z_reg, ALU_N_reg;								// flag registers for Z and N
	
	wire	[1:0]		EX_BP_Sel_0,EX_BP_Sel_1;							// bypass select siganls
	wire [31:0]		EX_WData;												// witeback data in EX stage
	
	// WB stage
	reg				EXWB_LD;
	reg				EXWB_WB;													// writeback signal in EXWB register
	reg	[4:0]		EXWB_WAddr;												// writeback address in EXWB register
	reg	[31:0]		EXWB_WData;												// writeback data in EXWB register
									
	
	// XX stage
	reg				WBXX_WB;													// writeback signal in WBXX register
	reg	[4:0]		WBXX_WAddr;												// writeback address in WBXX register
	reg	[31:0]		WBXX_WData;												// writeback data in WBXX regsiter
	
	
    // =========================
	// IA stage
    // =========================
	
	// reset flag
	always@(posedge CLK or negedge Rstn)
	begin
		if (!Rstn)
			Rstn_flag <= 1'b1;
		else
			Rstn_flag <= 1'b0;
	end

	assign PC_add2 = PC_reg + 2'b10;
	assign PC_addoffset = PC_reg + {{21{IFDC_reg[9]}},IFDC_reg[9:0],1'b0};
	assign PC = (Rstn_flag == 1'b1)? Rstn_Addr : (PC_Sel == 2'b00)? PC_add2 : (PC_Sel == 2'b01) ? PC_addoffset : {21'h000000,IFDC_reg[9:0],1'b0};		// normal case; branch; jump
	
    // =========================
	// IF stage
    // =========================
	
	// PC register
	always@(posedge CLK or negedge Rstn)
	begin
		if (!Rstn)
			PC_reg <= 32'h00000000;
		else if (PC_W)
			PC_reg <= PC;
	end

	// instruction address for InstRAM
	assign InstAddr = PC;

    // =========================
	// DC stage
    // =========================
	
	// IFDC register
	always@(posedge CLK or negedge Rstn)
	begin
		if (!Rstn)
			IFDC_reg <= 16'h0000;
		else if (IFDC_Flush)
			IFDC_reg <= 16'h0000;
		else if (IFDC_W)
			IFDC_reg <= Inst;
	end
	
	// RegFile
	always@(posedge CLK)
	begin
		if (EXWB_WB)
			RegFile[EXWB_WAddr] <= EXWB_WData;
	end

	// operand 0 and 1 from register file
	assign Reg0 = RegFile[IFDC_reg[9:5]];
	assign Reg1 = RegFile[IFDC_reg[4:0]];

	// decoder
	always@(IFDC_reg[15:10])
	begin
		case(IFDC_reg[15:10])
		6'b010000: begin
			DC_ALU_OP	= 4'b0000;	//ADD
			DC_WB	   	= 1'b1;
			DC_DW	  	= 1'b0;
			DC_LD	   	= 1'b0;
			DC_BJ	   	= 4'b0000;	// no Branch, no JUMP
			PC_W	   	= 1'b1;
			IFDC_W   	= 1'b1;
//			DCEX_Flush 	= 1'b0;
		end
        6'b010001: begin           //SUB
            DC_ALU_OP	= 4'b0001;	  
			DC_WB	   	= 1'b1;     //写回
			DC_DW  		= 1'b0;   
			DC_LD	   	= 1'b0;    
			DC_BJ	   	= 4'b0000;	
			PC_W	   	= 1'b1;    
			IFDC_W   	= 1'b1;    
		end
		6'b010010: begin           //CMP
			DC_ALU_OP	= 4'b0001;	//SUB/CMP的ALU模块对应的操作码相同，区别在于是否写回
			DC_WB	   	= 1'b0;     //不写回
			DC_DW  		= 1'b0;     
			DC_LD	   	= 1'b0;     
			DC_BJ	   	= 4'b0000;	
			PC_W	   	= 1'b1;    
			IFDC_W   	= 1'b1;     
		end
		6'b010100: begin           //AND
			DC_ALU_OP	= 4'b0010;	
			DC_WB	   	= 1'b1;    
			DC_DW  		= 1'b0;    
			DC_LD	   	= 1'b0;     
			DC_BJ	   	= 4'b0000;	
			PC_W	   	= 1'b1;    
			IFDC_W   	= 1'b1;  
		end
		6'b010101: begin           //OR
			DC_ALU_OP	= 4'b0011;	
			DC_WB	   	= 1'b1;    
			DC_DW  		= 1'b0;     
			DC_LD	   	= 1'b0;     
			DC_BJ	   	= 4'b0000;	
			PC_W	   	= 1'b1;    
			IFDC_W   	= 1'b1;    
		end
		6'b010110: begin           //XOR
			DC_ALU_OP	= 4'b0100;	
			DC_WB	   	= 1'b1;    
			DC_DW  		= 1'b0;    
			DC_LD	   	= 1'b0;  
			DC_BJ	   	= 4'b0000;	
			PC_W	   	= 1'b1;     
			IFDC_W   	= 1'b1; 
		end
		6'b100000: begin           //LSL
			DC_ALU_OP	= 4'b0101;
			DC_WB	   	= 1'b1;   
			DC_DW  		= 1'b0;     
			DC_LD	   	= 1'b0;     
			DC_BJ	   	= 4'b0000;
			PC_W	   	= 1'b1; 
			IFDC_W   	= 1'b1;    
		end
		6'b100001: begin           //LSR
			DC_ALU_OP	= 4'b0110;	
			DC_WB	   	= 1'b1;     
			DC_DW  		= 1'b0;    
			DC_LD	   	= 1'b0;     
			DC_BJ	   	= 4'b0000;	
			PC_W	   	= 1'b1;    
			IFDC_W   	= 1'b1;   
		end
		6'b100010: begin            //ASR
			DC_ALU_OP	= 4'b0111;	
			DC_WB	   	= 1'b1;     
			DC_DW  		= 1'b0;    
			DC_LD	   	= 1'b0;     
			DC_BJ	   	= 4'b0000;	
			PC_W	   	= 1'b1;   
			IFDC_W   	= 1'b1;    
		end
		6'b100111: begin            //MOV
			DC_ALU_OP	= 4'b1000;	
			DC_WB	   	= 1'b1;    
			DC_DW  		= 1'b0;    
			DC_LD	   	= 1'b0;    
			DC_BJ	   	= 4'b0000;	
			PC_W	   	= 1'b1;    
			IFDC_W   	= 1'b1;    
		end
		6'b011000: begin           //LD
			DC_ALU_OP	= 4'b1001;	//ALU模块对应的操作码，对应LD/ST/BZ/BNZ/BLE/BLT/BGE/BGT/JUMP/NOP/WAIT
			DC_WB	   	= 1'b1;    
			DC_DW  		= 1'b0;     
			DC_LD	   	= 1'b1;  //加载信号
			DC_BJ	   	= 4'b0000;	
			PC_W	   	= 1'b1;  
			IFDC_W   	= 1'b1;    
		end
		6'b011001: begin           //ST
			DC_ALU_OP	= 4'b1001;	
			DC_WB	   	= 1'b0;     
			DC_DW  		= 1'b1;     //存储信号
			DC_LD	   	= 1'b0;   
			DC_BJ	   	= 4'b0000;	
			PC_W	   	= 1'b1;     
			IFDC_W   	= 1'b1;   
		end
		6'b110000: begin           //BZ
			DC_ALU_OP	= 4'b1001;	
			DC_WB	   	= 1'b0;    
			DC_DW  		= 1'b0;    
			DC_LD	   	= 1'b0;   
			DC_BJ	   	= 4'b0001;	//0001（第一种分支）
			PC_W	   	= 1'b1;    
			IFDC_W   	= 1'b1;   
		end
		6'b110001: begin           //BNZ
			DC_ALU_OP	= 4'b1001;	
			DC_WB	   	= 1'b0;     
			DC_DW  		= 1'b0;     
			DC_LD	   	= 1'b0;    
			DC_BJ	   	= 4'b0010;	//0010（第二种分支）
			PC_W	   	= 1'b1;    
			IFDC_W   	= 1'b1;    
		end
		6'b110010: begin           //BLE
			DC_ALU_OP	= 4'b1001;	
			DC_WB	   	= 1'b0;
			DC_DW  		= 1'b0; 
			DC_LD	   	= 1'b0;  
			DC_BJ	   	= 4'b0011;	//0011（第三种分支）
			PC_W	   	= 1'b1;  
			IFDC_W   	= 1'b1;   
		end
		6'b110011: begin           //BLT
			DC_ALU_OP	= 4'b1001;	
			DC_WB	   	= 1'b0;   
			DC_DW  		= 1'b0;  
			DC_LD	   	= 1'b0;  
			DC_BJ	   	= 4'b0100;	//0100（第四种分支）
			PC_W	   	= 1'b1;    
			IFDC_W   	= 1'b1;   
		end
		6'b110100: begin           //BGE
			DC_ALU_OP	= 4'b1001;
			DC_WB	   	= 1'b0;     
			DC_DW  		= 1'b0;    
			DC_LD	   	= 1'b0;    
			DC_BJ	   	= 4'b0101;	//0101（第五种分支）
			PC_W	   	= 1'b1;    
			IFDC_W   	= 1'b1;    
		end
		6'b110101: begin           //BGT
			DC_ALU_OP	= 4'b1001;	
			DC_WB	   	= 1'b0;     
			DC_DW  		= 1'b0;   
			DC_LD	   	= 1'b0;    
			DC_BJ	   	= 4'b0110;	//0110（第六种分支）
			PC_W	   	= 1'b1;   
			IFDC_W   	= 1'b1;   
		end
		6'b110110: begin           //B
			DC_ALU_OP	= 4'b1001;	
			DC_WB	   	= 1'b0;     
			DC_DW  		= 1'b0;   
			DC_LD	   	= 1'b0;    
			DC_BJ	   	= 4'b0111;	//0111（即第七种分支）
			PC_W	   	= 1'b1;   
			IFDC_W   	= 1'b1;  
		end
		6'b111000: begin           //JUMP
			DC_ALU_OP	= 4'b1001;	
			DC_WB	   	= 1'b0;   
			DC_DW  		= 1'b0;   
			DC_LD	   	= 1'b0;    
			DC_BJ	   	= 4'b1000;	//0111（跳转）
			PC_W	   	= 1'b1;    
			IFDC_W   	= 1'b1;   
		end
		6'b000000: begin           //NOP
			DC_ALU_OP	= 4'b1001;	
			DC_WB	   	= 1'b0;    
			DC_DW  		= 1'b0;    
			DC_LD	   	= 1'b0;   
			DC_BJ	   	= 4'b0000;	
			PC_W	   	= 1'b1;     
			IFDC_W   	= 1'b1;  
		end
		6'b000001: begin           //WAIT
			DC_ALU_OP	= 4'b1001;	
			DC_WB	   	= 1'b0;    
			DC_DW  		= 1'b0;    
			DC_LD	   	= 1'b0;     
			DC_BJ	   	= 4'b0000;	
			PC_W	   	= 1'b0;     //PC写信号无效
			IFDC_W   	= 1'b0;     //IFDC写信号无效
		end
		default: begin            
			DC_ALU_OP	= 4'bxxxx;	
			DC_WB	   	= 1'bx;
			DC_DW  		= 1'bx;
			DC_LD	   	= 1'bx;
			DC_BJ	   	= 4'bxxxx;	
			PC_W	   	= 1'bx;
			IFDC_W   	= 1'bx;
		end
		endcase
	end

	// =========================
	// Branch
    // =========================

	// select signal for PC
	assign PC_Sel = 	(DC_BJ == 4'b0001 && ALU_Z == 1'b1) ? 2'b01 :	//BZ					
						(DC_BJ == 4'b0010 && ALU_Z == 1'b0) ? 2'b01 :	//BNZ
						(DC_BJ == 4'b0011 && (ALU_Z == 1'b1 || ALU_N == 1'b1)) ? 2'b01 :	//BLE
						(DC_BJ == 4'b0100 && (ALU_Z == 1'b0 && ALU_N == 1'b1)) ? 2'b01 :	//BLT
						(DC_BJ == 4'b0101 && (ALU_Z == 1'b1 || ALU_N == 1'b0)) ? 2'b01 :	//BGE
						(DC_BJ == 4'b0110 && (ALU_Z == 1'b0 && ALU_N == 1'b0)) ? 2'b01 :	//BGT
						(DC_BJ == 4'b0111 ) ? 2'b01 :	//B
						(DC_BJ == 4'b1000 ) ? 2'b10 : 2'b00;	//JUMP
	
	// clear signal for IFDC register
	assign IFDC_Flush = (PC_Sel != 2'b00) ? 1'b1 : 1'b0;
	
	// bypass controller 0
    //DATA选择信号
	assign DC_BP_Sel_0 = ((IFDC_reg[9:5] == DCEX_RegAddr0) && DCEX_WB)?2'b01://如果当前指令的目标寄存器地址等于执行阶段计算结果的寄存器地址，并且执行阶段要写回，则选择 2'b01。
								((IFDC_reg[9:5] == EXWB_WAddr) && EXWB_WB)?2'b10:2'b00;//如果当前指令的目标寄存器地址等于写回阶段计算结果的寄存器地址并且写回阶段要写回，则选择 2'b10。
                                                                             //否则，选择 2'b00，表示不进行数据旁路。	
	 //ADDR选择信号	
	assign DC_BP_Sel_1= ((IFDC_reg[4:0] == DCEX_RegAddr0) && DCEX_WB)?2'b01://如果当前指令的源寄存器地址等于执行阶段计算结果的寄存器地址并且执行阶段要写回，则选择 2'b01。
	                     ((IFDC_reg[4:0] == EXWB_WAddr) && EXWB_WB)?2'b10:2'b00;//如果当前指令的源寄存器地址等于写回阶段计算结果的寄存器地址并且写回阶段要写回，则选择 2'b10
                                                                            //否则，选择 2'b00，表示不进行地址旁路。				 
						 
	// DataRAM interface				 
	assign DW 		= DC_DW;
    assign DAddr 	= (DC_BP_Sel_1 == 2'b00) ? Reg1 :     //不进行数据旁路，直接使用 Reg1
					  (DC_BP_Sel_1 == 2'b01) ? EX_WData ://选择来自执行阶段（EX）的数据旁路，使用 EX_WData。
					   EXWB_WData;                        //选择来自写回阶段（WBXX）的数据旁路，使用 EXWB_WData
	                                                    
	assign WData 	= (DC_BP_Sel_0 == 2'b00) ? Reg0 :     //不进行数据旁路，直接使用 Reg0。
							(DC_BP_Sel_0 == 2'b01) ? EX_WData ://选择来自执行阶段（EX）的数据旁路，使用 EX_WData。
							EXWB_WData;                        //选择来自写回阶段（WBXX）的数据旁路，使用 EXWB_WData。
							
	// =========================
	// EX stage
	// =========================

	// DCEX registers
	always@(posedge CLK or negedge Rstn)
	begin
		if (!Rstn) begin
			DCEX_ALU_OP 	<= 4'b0000;
			DCEX_DW			<= 1'b0;
			DCEX_LD			<= 1'b0;
			DCEX_WB			<= 1'b0;
			DCEX_Reg0 		<= 32'h00000000;
			DCEX_Reg1		<= 32'h00000000;
			DCEX_imm			<= 5'h00;
			DCEX_RegAddr0 	<= 5'h00;
			DCEX_RegAddr1 	<= 5'h00;
		end
/* 		else if (DCEX_Flush) begin
			DCEX_ALU_OP 	<= 4'b0000;
			DCEX_DW			<= 1'b0;
			DCEX_LD			<= 1'b0;
			DCEX_WB			<= 1'b0;
			DCEX_Reg0 		<= 32'h00000000;
			DCEX_Reg1		<= 32'h00000000;
			DCEX_imm			<= 5'h00;
			DCEX_RegAddr0 	<= 5'h00;
			DCEX_RegAddr1 	<= 5'h00;
		end */
		else begin
			DCEX_ALU_OP 	<= DC_ALU_OP;
			DCEX_DW			<= DC_DW;
			DCEX_LD			<= DC_LD;
			DCEX_WB			<= DC_WB;
			DCEX_Reg0 		<= Reg0;
			DCEX_Reg1		<= Reg1;
			DCEX_imm			<= IFDC_reg[4:0];
			DCEX_RegAddr0 	<= IFDC_reg[9:5];
			DCEX_RegAddr1 	<= IFDC_reg[4:0];
		end
	end


	// bypass controller 1
	assign EX_BP_Sel_0 = ((DCEX_RegAddr0 == EXWB_WAddr) && EXWB_WB)?2'b01:
	                     ((DCEX_RegAddr0 == WBXX_WAddr) && WBXX_WB)?2'b10:2'b00;					 
						 
	assign EX_BP_Sel_1 = ((DCEX_RegAddr1 == EXWB_WAddr) && EXWB_WB)?2'b01:
	                     ((DCEX_RegAddr1 == WBXX_WAddr) && WBXX_WB)?2'b10:2'b00;
					 
	// ALU
	
	// operands
	assign  ALU_OP0 = (EX_BP_Sel_0 == 2'b00) ? {DCEX_Reg0[31], DCEX_Reg0} :
					  (EX_BP_Sel_0 == 2'b01) ? {EXWB_WData[31], EXWB_WData}:
					  {WBXX_WData[31], WBXX_WData};			
	assign  ALU_OP1 = (EX_BP_Sel_1 == 2'b00) ? {DCEX_Reg1[31], DCEX_Reg1} :
					  (EX_BP_Sel_1 == 2'b01) ? {EXWB_WData[31], EXWB_WData}:
					  {WBXX_WData[31], WBXX_WData};	 
	
	// ALU operations
	// ALU operations (combinational)
always @(*) begin
    // default: preserve flags, harmless result
    ALU_Result = 33'sd0;
    ALU_Z      = ALU_Z_reg;
    ALU_N      = ALU_N_reg;

    case (DCEX_ALU_OP)
        4'b0000: begin // ADD
            ALU_Result = ALU_OP0 + ALU_OP1;
            ALU_Z      = (ALU_Result[31:0] == 32'd0);
            ALU_N      =  ALU_Result[31];           // N from 32-bit sign
        end

        4'b0001: begin // SUB / CMP
            ALU_Result = ALU_OP0 - ALU_OP1;
            ALU_Z      = (ALU_Result[31:0] == 32'd0);
            ALU_N      =  ALU_Result[31];
        end

        4'b0010: begin // AND
            ALU_Result = ALU_OP0 & ALU_OP1;
            ALU_Z      = (ALU_Result[31:0] == 32'd0);
            ALU_N      =  ALU_Result[31];
        end

        4'b0011: begin // OR
            ALU_Result = ALU_OP0 | ALU_OP1;
            ALU_Z      = (ALU_Result[31:0] == 32'd0);
            ALU_N      =  ALU_Result[31];
        end

        4'b0100: begin // XOR
            ALU_Result = ALU_OP0 ^ ALU_OP1;
            ALU_Z      = (ALU_Result[31:0] == 32'd0);
            ALU_N      =  ALU_Result[31];
        end

        4'b0101: begin // LSL (logical left)
            ALU_Result = DCEX_Reg0 << DCEX_imm;
            ALU_Z      = (ALU_Result[31:0] == 32'd0);
            ALU_N      =  ALU_Result[31];
        end

        4'b0110: begin // LSR (logical right)
            ALU_Result =DCEX_Reg0 >> DCEX_imm;
            ALU_Z      = (ALU_Result[31:0] == 32'd0);
            ALU_N      =  ALU_Result[31];
        end

        4'b0111: begin // ASR (arithmetic right)
            ALU_Result = DCEX_Reg0 >>> DCEX_imm;
            ALU_Z      = (ALU_Result[31:0] == 32'd0);
            ALU_N      =  ALU_Result[31];
        end

        4'b1000: begin // MOV (imm5 -> low bits), do NOT touch flags
            ALU_Result = {1'b0, 27'd0, DCEX_imm};
            ALU_Z      = ALU_Z_reg;
            ALU_N      = ALU_N_reg;
        end

        4'b1001: begin
            // LD / ST / Branch / Jump / NOP / WAIT:
            // this ALU op is only a placeholder in your design.
            // Keep flags unchanged; result doesn't matter (writeback is off except LD path uses RData).
            ALU_Result = {DCEX_Reg1[31], DCEX_Reg1}; // or 33'sd0, either is fine
            ALU_Z      = ALU_Z_reg;
            ALU_N      = ALU_N_reg;
        end

        default: begin
            ALU_Result = {DCEX_Reg1[31], DCEX_Reg1};
            ALU_Z      = ALU_Z_reg;
            ALU_N      = ALU_N_reg;
        end
    endcase
end

	// flag registers
	always@(posedge CLK or negedge Rstn)
	begin
		if (!Rstn) begin
			ALU_Z_reg <= 1'b0;
			ALU_N_reg <= 1'b0;
		end 
		else begin
			ALU_Z_reg <= ALU_Z;
			ALU_N_reg <= ALU_N;
		end
	end
	
	// writeback data in EX stage
	assign EX_WData = (DCEX_LD) ? RData : ALU_Result[31:0];
	
	// =========================
	// EXWB
	// =========================
		
	// EXWB registers
	always@(posedge CLK or negedge Rstn)
	begin
		if (!Rstn) begin
			EXWB_LD		<= 1'b0;
			EXWB_WB 		<= 1'b0;
			EXWB_WAddr 	<= 5'h00;
			EXWB_WData 	<= 32'h00000000;
		end
		else begin
			EXWB_LD		<= DCEX_LD;
			EXWB_WB 		<= DCEX_WB;
			EXWB_WAddr 	<= DCEX_RegAddr0;
			EXWB_WData 	<= EX_WData;
		end
	end
	
	
	// =========================
	// WBXX
	// =========================
	
	// WBXX registers
	always@(posedge CLK or negedge Rstn)
	begin
		if (!Rstn) begin
			WBXX_WB 		<= 1'b0;
			WBXX_WAddr 	<= 5'h00;
			WBXX_WData 	<= 32'h00000000;
		end
		else begin
			WBXX_WB 		<= EXWB_WB;
			WBXX_WAddr 	<= EXWB_WAddr;
			WBXX_WData 	<= EXWB_WData;
		end
	end	


endmodule








