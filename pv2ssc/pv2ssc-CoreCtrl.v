//=========================================================================
// 5-Stage PARCv2 Control Unit (Part 2: Two-Wide Superscalar)
//=========================================================================

`ifndef PARC_CORE_CTRL_V
`define PARC_CORE_CTRL_V

`include "pv2ssc-InstMsg.v"

module parc_CoreCtrl
(
  input clk,
  input reset,

  // Instruction Memory Port
  output        imemreq0_val,
  input         imemreq0_rdy,
  input  [31:0] imemresp0_msg_data,
  input         imemresp0_val,

  // Instruction Memory Port
  output        imemreq1_val,
  input         imemreq1_rdy,
  input  [31:0] imemresp1_msg_data,
  input         imemresp1_val,

  // Data Memory Port

  output        dmemreq_msg_rw,
  output  [1:0] dmemreq_msg_len,
  output        dmemreq_val,
  input         dmemreq_rdy,
  input         dmemresp_val,

  // Controls Signals (ctrl->dpath)

  output  [1:0] pc_mux_sel_Phl,
  output        pc_offset_mux_sel_Dhl,
  output  [3:0] opA0_byp_mux_sel_Dhl,
  output  [1:0] opA0_mux_sel_Dhl,
  output  [3:0] opA1_byp_mux_sel_Dhl,
  output  [2:0] opA1_mux_sel_Dhl,
  output  [3:0] opB0_byp_mux_sel_Dhl,
  output  [1:0] opB0_mux_sel_Dhl,
  output  [3:0] opB1_byp_mux_sel_Dhl,
  output  [2:0] opB1_mux_sel_Dhl,
  output [31:0] instA_Dhl,
  output [31:0] instB_Dhl,
  output  [3:0] aluA_fn_X0hl,
  output  [3:0] aluB_fn_X0hl,
  output  [2:0] muldivreq_msg_fn_Dhl,
  output        muldivreq_val,
  input         muldivreq_rdy,
  input         muldivresp_val,
  output        muldivresp_rdy,
  output        muldiv_stall_mult1,
  output reg [2:0] dmemresp_mux_sel_X1hl,
  output        dmemresp_queue_en_X1hl,
  output reg    dmemresp_queue_val_X1hl,
  output reg    muldiv_mux_sel_X3hl,
  output reg    execute_mux_sel_X3hl,
  output reg    memex_mux_sel_X1hl,
  output        rfA_wen_out_Whl,
  output  [4:0] rfA_waddr_Whl,
  output        rfB_wen_out_Whl,
  output  [4:0] rfB_waddr_Whl,
  output        stall_Fhl,
  output        stall_Dhl,
  output        stall_X0hl,
  output        stall_X1hl,
  output        stall_X2hl,
  output        stall_X3hl,
  output        stall_Whl,

  // Control Signals (dpath->ctrl)

  input         branch_cond_eq_X0hl,
  input         branch_cond_zero_X0hl,
  input         branch_cond_neg_X0hl,
  input  [31:0] proc2cop_data_Whl,

  // CP0 Status

  output reg [31:0] cp0_status
);

  //----------------------------------------------------------------------
  // PC Stage: Instruction Memory Request
  //----------------------------------------------------------------------

  assign pc_mux_sel_Phl
    = brj_taken_X0hl    ? pm_b
    : brj_taken_Dhl     ? pc_mux_sel_Dhl
    :                      pm_p;

  wire   imemreq_val_Phl = reset || !stall_Phl;
  assign imemreq0_val     = imemreq_val_Phl;
  assign imemreq1_val     = imemreq_val_Phl;

  wire squash_Phl = 1'b0;
  wire stall_Phl = stall_Fhl;
  wire bubble_next_Phl = ( squash_Phl || stall_Phl );

  //----------------------------------------------------------------------
  // F <- P
  //----------------------------------------------------------------------

  reg imemreq_val_Fhl;
  reg bubble_Fhl;

  always @ ( posedge clk ) begin
    if ( reset ) begin
      imemreq_val_Fhl <= 1'b0;
      bubble_Fhl <= 1'b0;
    end
    else if( !stall_Fhl ) begin
      imemreq_val_Fhl <= imemreq_val_Phl;
      bubble_Fhl <= bubble_next_Phl;
    end
    else begin
      imemreq_val_Fhl <= imemreq_val_Phl;
    end
  end

  //----------------------------------------------------------------------
  // Fetch Stage: Instruction Memory Response
  //----------------------------------------------------------------------

  wire inst_val_Fhl = ( !bubble_Fhl && !squash_Fhl );

  wire squash_Fhl
    = ( inst_val_Dhl && brj_taken_Dhl )
   || ( inst_val_X0hl && brj_taken_X0hl );

  assign stall_Fhl = stall_Dhl;

  wire bubble_sel_Fhl  = ( squash_Fhl || stall_Fhl );
  wire bubble_next_Fhl = ( !bubble_sel_Fhl ) ? bubble_Fhl
                       : ( bubble_sel_Fhl )  ? 1'b1
                       :                       1'bx;

  //----------------------------------------------------------------------
  // Queue for instruction memory response
  //----------------------------------------------------------------------

  wire imemresp0_queue_en_Fhl = ( stall_Dhl && imemresp0_val );
  wire imemresp0_queue_val_next_Fhl
    = stall_Dhl && ( imemresp0_val || imemresp0_queue_val_Fhl );

  wire imemresp1_queue_en_Fhl = ( stall_Dhl && imemresp1_val );
  wire imemresp1_queue_val_next_Fhl
    = stall_Dhl && ( imemresp1_val || imemresp1_queue_val_Fhl );

  reg [31:0] imemresp0_queue_reg_Fhl;
  reg        imemresp0_queue_val_Fhl;

  reg [31:0] imemresp1_queue_reg_Fhl;
  reg        imemresp1_queue_val_Fhl;

  always @ ( posedge clk ) begin
    if ( imemresp0_queue_en_Fhl ) begin
      imemresp0_queue_reg_Fhl <= imemresp0_msg_data;
    end
    if ( imemresp1_queue_en_Fhl ) begin
      imemresp1_queue_reg_Fhl <= imemresp1_msg_data;
    end
    imemresp0_queue_val_Fhl <= imemresp0_queue_val_next_Fhl;
    imemresp1_queue_val_Fhl <= imemresp1_queue_val_next_Fhl;
  end

  //----------------------------------------------------------------------
  // Instruction memory queue mux
  //----------------------------------------------------------------------

  wire [31:0] imemresp0_queue_mux_out_Fhl
    = ( !imemresp0_queue_val_Fhl ) ? imemresp0_msg_data
    : ( imemresp0_queue_val_Fhl )  ? imemresp0_queue_reg_Fhl
    :                               32'bx;

  wire [31:0] imemresp1_queue_mux_out_Fhl
    = ( !imemresp1_queue_val_Fhl ) ? imemresp1_msg_data
    : ( imemresp1_queue_val_Fhl )  ? imemresp1_queue_reg_Fhl
    :                               32'bx;

  //----------------------------------------------------------------------
  // D <- F
  //----------------------------------------------------------------------

  reg [31:0] ir0_Dhl;
  reg [31:0] ir1_Dhl;
  reg        bubble_Dhl;

  always @ ( posedge clk ) begin
    if ( reset ) begin
      bubble_Dhl <= 1'b1;
    end
    else if( !stall_Dhl ) begin
      ir0_Dhl    <= imemresp0_queue_mux_out_Fhl;
      ir1_Dhl    <= imemresp1_queue_mux_out_Fhl;
      bubble_Dhl <= bubble_next_Fhl;
    end
  end

  //----------------------------------------------------------------------
  // inst0_squashed register: tracks whether inst0 has already been
  // issued when inst1 had to stall. When set, inst0 is treated as NOP.
  //----------------------------------------------------------------------

  reg inst0_squashed_Dhl;

  always @ ( posedge clk ) begin
    if ( reset || squash_Dhl ) begin
      inst0_squashed_Dhl <= 1'b0;
    end
    else if ( !stall_Dhl ) begin
      // D is advancing, reset squash flag
      inst0_squashed_Dhl <= 1'b0;
    end
    else if ( inst1_stall_only ) begin
      // inst0 just issued, mark it as squashed for next cycle
      inst0_squashed_Dhl <= 1'b1;
    end
  end

  //----------------------------------------------------------------------
  // Decode Stage: Constants
  //----------------------------------------------------------------------

  localparam n = 1'd0;
  localparam y = 1'd1;

  localparam rx = 5'bx;
  localparam r0 = 5'd0;
  localparam rL = 5'd31;

  localparam br_x    = 3'bx;
  localparam br_none = 3'd0;
  localparam br_beq  = 3'd1;
  localparam br_bne  = 3'd2;
  localparam br_blez = 3'd3;
  localparam br_bgtz = 3'd4;
  localparam br_bltz = 3'd5;
  localparam br_bgez = 3'd6;

  localparam pm_x   = 2'bx;
  localparam pm_p   = 2'd0;
  localparam pm_b   = 2'd1;
  localparam pm_j   = 2'd2;
  localparam pm_r   = 2'd3;

  localparam am_r0    = 4'd0;
  localparam am_AX0_byp = 4'd1;
  localparam am_AX1_byp = 4'd2;
  localparam am_AX2_byp = 4'd3;
  localparam am_AX3_byp = 4'd4;
  localparam am_AW_byp = 4'd5;
  localparam am_BX0_byp = 4'd6;
  localparam am_BX1_byp = 4'd7;
  localparam am_BX2_byp = 4'd8;
  localparam am_BX3_byp = 4'd9;
  localparam am_BW_byp = 4'd10;

  localparam am_x     = 2'bx;
  localparam am_rdat  = 2'd0;
  localparam am_sh    = 2'd1;
  localparam am_16    = 2'd2;
  localparam am_0     = 2'd3;

  localparam bm_r1    = 4'd0;
  localparam bm_AX0_byp = 4'd1;
  localparam bm_AX1_byp = 4'd2;
  localparam bm_AX2_byp = 4'd3;
  localparam bm_AX3_byp = 4'd4;
  localparam bm_AW_byp = 4'd5;
  localparam bm_BX0_byp = 4'd6;
  localparam bm_BX1_byp = 4'd7;
  localparam bm_BX2_byp = 4'd8;
  localparam bm_BX3_byp = 4'd9;
  localparam bm_BW_byp = 4'd10;

  localparam bm_x     = 3'bx;
  localparam bm_rdat  = 3'd0;
  localparam bm_zi    = 3'd1;
  localparam bm_si    = 3'd2;
  localparam bm_pc    = 3'd3;
  localparam bm_0     = 3'd4;

  localparam alu_x    = 4'bx;
  localparam alu_add  = 4'd0;
  localparam alu_sub  = 4'd1;
  localparam alu_sll  = 4'd2;
  localparam alu_or   = 4'd3;
  localparam alu_lt   = 4'd4;
  localparam alu_ltu  = 4'd5;
  localparam alu_and  = 4'd6;
  localparam alu_xor  = 4'd7;
  localparam alu_nor  = 4'd8;
  localparam alu_srl  = 4'd9;
  localparam alu_sra  = 4'd10;

  localparam md_x    = 3'bx;
  localparam md_mul  = 3'd0;
  localparam md_div  = 3'd1;
  localparam md_divu = 3'd2;
  localparam md_rem  = 3'd3;
  localparam md_remu = 3'd4;

  localparam mdm_x = 1'bx;
  localparam mdm_l = 1'd0;
  localparam mdm_u = 1'd1;

  localparam em_x   = 1'bx;
  localparam em_alu = 1'd0;
  localparam em_md  = 1'd1;

  localparam nr = 2'b0;
  localparam ld = 2'd1;
  localparam st = 2'd2;

  localparam ml_x  = 2'bx;
  localparam ml_w  = 2'd0;
  localparam ml_b  = 2'd1;
  localparam ml_h  = 2'd2;

  localparam dmm_x  = 3'bx;
  localparam dmm_w  = 3'd0;
  localparam dmm_b  = 3'd1;
  localparam dmm_bu = 3'd2;
  localparam dmm_h  = 3'd3;
  localparam dmm_hu = 3'd4;

  localparam wm_x   = 1'bx;
  localparam wm_alu = 1'd0;
  localparam wm_mem = 1'd1;

  //----------------------------------------------------------------------
  // Decode Stage: Logic
  //----------------------------------------------------------------------

  wire inst_val_Dhl = ( !bubble_Dhl && !squash_Dhl );

  // Parse instruction fields

  wire   [4:0] inst0_rs_Dhl;
  wire   [4:0] inst0_rt_Dhl;
  wire   [4:0] inst0_rd_Dhl;

  parc_InstMsgFromBits inst0_msg_from_bits
  (
    .msg      (ir0_Dhl),
    .opcode   (),
    .rs       (inst0_rs_Dhl),
    .rt       (inst0_rt_Dhl),
    .rd       (inst0_rd_Dhl),
    .shamt    (),
    .func     (),
    .imm      (),
    .imm_sign (),
    .target   ()
  );

  wire   [4:0] inst1_rs_Dhl;
  wire   [4:0] inst1_rt_Dhl;
  wire   [4:0] inst1_rd_Dhl;

  parc_InstMsgFromBits inst1_msg_from_bits
  (
    .msg      (ir1_Dhl),
    .opcode   (),
    .rs       (inst1_rs_Dhl),
    .rt       (inst1_rt_Dhl),
    .rd       (inst1_rd_Dhl),
    .shamt    (),
    .func     (),
    .imm      (),
    .imm_sign (),
    .target   ()
  );

  wire [4:0] rs0 = inst0_rs_Dhl;
  wire [4:0] rt0 = inst0_rt_Dhl;
  wire [4:0] rd0 = inst0_rd_Dhl;

  wire [4:0] rs1 = inst1_rs_Dhl;
  wire [4:0] rt1 = inst1_rt_Dhl;
  wire [4:0] rd1 = inst1_rd_Dhl;

  // Instruction Decode

  localparam cs_sz = 39;
  reg [cs_sz-1:0] cs0_raw;
  reg [cs_sz-1:0] cs1;

  localparam [cs_sz-1:0] cs_nop = { y, n, br_none, pm_p, am_0, n, bm_0, n, alu_add, md_x, n, mdm_x, em_alu, nr, ml_x, dmm_x, wm_alu, n, r0, n };

  always @ (*) begin

    cs0_raw = {cs_sz{1'bx}};

    casez ( ir0_Dhl )

      //                                    j     br       pc      op0      rs op1      rt alu       md       md md     ex      mem  mem   memresp wb      rf       cp0
      //                                val taken type     muxsel  muxsel   en muxsel   en fn        fn       en muxsel muxsel  rq   len   muxsel  muxsel  wen wa   wen
      `PARC_INST_MSG_NOP :    cs0_raw={ y,  n,    br_none, pm_p,   am_x,    n, bm_x,    n, alu_x,    md_x,    n, mdm_x, em_x,   nr,  ml_x, dmm_x,  wm_x,   n,  rx , n   };

      `PARC_INST_MSG_ADDIU   :cs0_raw={ y,  n,    br_none, pm_p,   am_rdat, y, bm_si,   n, alu_add,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rt0, n   };
      `PARC_INST_MSG_SLTI    :cs0_raw={ y,  n,    br_none, pm_p,   am_rdat, y, bm_si,   n, alu_lt,   md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rt0, n   };
      `PARC_INST_MSG_SLTIU   :cs0_raw={ y,  n,    br_none, pm_p,   am_rdat, y, bm_si,   n, alu_ltu,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rt0, n   };
      `PARC_INST_MSG_ANDI    :cs0_raw={ y,  n,    br_none, pm_p,   am_rdat, y, bm_zi,   n, alu_and,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rt0, n   };
      `PARC_INST_MSG_ORI     :cs0_raw={ y,  n,    br_none, pm_p,   am_rdat, y, bm_zi,   n, alu_or,   md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rt0, n   };
      `PARC_INST_MSG_XORI    :cs0_raw={ y,  n,    br_none, pm_p,   am_rdat, y, bm_zi,   n, alu_xor,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rt0, n   };
      `PARC_INST_MSG_LUI     :cs0_raw={ y,  n,    br_none, pm_p,   am_16,   n, bm_zi,   n, alu_sll,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rt0, n   };

      `PARC_INST_MSG_ADDU    :cs0_raw={ y,  n,    br_none, pm_p,   am_rdat, y, bm_rdat, y, alu_add,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rd0, n   };
      `PARC_INST_MSG_SUBU    :cs0_raw={ y,  n,    br_none, pm_p,   am_rdat, y, bm_rdat, y, alu_sub,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rd0, n   };
      `PARC_INST_MSG_AND     :cs0_raw={ y,  n,    br_none, pm_p,   am_rdat, y, bm_rdat, y, alu_and,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rd0, n   };
      `PARC_INST_MSG_OR      :cs0_raw={ y,  n,    br_none, pm_p,   am_rdat, y, bm_rdat, y, alu_or,   md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rd0, n   };
      `PARC_INST_MSG_XOR     :cs0_raw={ y,  n,    br_none, pm_p,   am_rdat, y, bm_rdat, y, alu_xor,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rd0, n   };
      `PARC_INST_MSG_NOR     :cs0_raw={ y,  n,    br_none, pm_p,   am_rdat, y, bm_rdat, y, alu_nor,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rd0, n   };

      `PARC_INST_MSG_SLL     :cs0_raw={ y,  n,    br_none, pm_p,   am_sh,   n, bm_rdat, y, alu_sll,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rd0, n   };
      `PARC_INST_MSG_SRL     :cs0_raw={ y,  n,    br_none, pm_p,   am_sh,   n, bm_rdat, y, alu_srl,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rd0, n   };
      `PARC_INST_MSG_SRA     :cs0_raw={ y,  n,    br_none, pm_p,   am_sh,   n, bm_rdat, y, alu_sra,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rd0, n   };
      `PARC_INST_MSG_SLLV    :cs0_raw={ y,  n,    br_none, pm_p,   am_rdat, y, bm_rdat, y, alu_sll,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rd0, n   };
      `PARC_INST_MSG_SRLV    :cs0_raw={ y,  n,    br_none, pm_p,   am_rdat, y, bm_rdat, y, alu_srl,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rd0, n   };
      `PARC_INST_MSG_SRAV    :cs0_raw={ y,  n,    br_none, pm_p,   am_rdat, y, bm_rdat, y, alu_sra,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rd0, n   };

      `PARC_INST_MSG_SLT     :cs0_raw={ y,  n,    br_none, pm_p,   am_rdat, y, bm_rdat, y, alu_lt,   md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rd0, n   };
      `PARC_INST_MSG_SLTU    :cs0_raw={ y,  n,    br_none, pm_p,   am_rdat, y, bm_rdat, y, alu_ltu,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rd0, n   };

      `PARC_INST_MSG_MUL     :cs0_raw={ y,  n,    br_none, pm_p,   am_rdat, y, bm_rdat, y, alu_x,    md_mul,  y, mdm_l, em_md,  nr,  ml_x, dmm_x,  wm_alu, y,  rd0, n   };
      `PARC_INST_MSG_DIV     :cs0_raw={ y,  n,    br_none, pm_p,   am_rdat, y, bm_rdat, y, alu_x,    md_div,  y, mdm_l, em_md,  nr,  ml_x, dmm_x,  wm_alu, y,  rd0, n   };
      `PARC_INST_MSG_DIVU    :cs0_raw={ y,  n,    br_none, pm_p,   am_rdat, y, bm_rdat, y, alu_x,    md_divu, y, mdm_l, em_md,  nr,  ml_x, dmm_x,  wm_alu, y,  rd0, n   };
      `PARC_INST_MSG_REM     :cs0_raw={ y,  n,    br_none, pm_p,   am_rdat, y, bm_rdat, y, alu_x,    md_rem,  y, mdm_u, em_md,  nr,  ml_x, dmm_x,  wm_alu, y,  rd0, n   };
      `PARC_INST_MSG_REMU    :cs0_raw={ y,  n,    br_none, pm_p,   am_rdat, y, bm_rdat, y, alu_x,    md_remu, y, mdm_u, em_md,  nr,  ml_x, dmm_x,  wm_alu, y,  rd0, n   };

      `PARC_INST_MSG_LW      :cs0_raw={ y,  n,    br_none, pm_p,   am_rdat, y, bm_si,   n, alu_add,  md_x,    n, mdm_x, em_x,   ld,  ml_w, dmm_w,  wm_mem, y,  rt0, n   };
      `PARC_INST_MSG_LB      :cs0_raw={ y,  n,    br_none, pm_p,   am_rdat, y, bm_si,   n, alu_add,  md_x,    n, mdm_x, em_x,   ld,  ml_b, dmm_b,  wm_mem, y,  rt0, n   };
      `PARC_INST_MSG_LBU     :cs0_raw={ y,  n,    br_none, pm_p,   am_rdat, y, bm_si,   n, alu_add,  md_x,    n, mdm_x, em_x,   ld,  ml_b, dmm_bu, wm_mem, y,  rt0, n   };
      `PARC_INST_MSG_LH      :cs0_raw={ y,  n,    br_none, pm_p,   am_rdat, y, bm_si,   n, alu_add,  md_x,    n, mdm_x, em_x,   ld,  ml_h, dmm_h,  wm_mem, y,  rt0, n   };
      `PARC_INST_MSG_LHU     :cs0_raw={ y,  n,    br_none, pm_p,   am_rdat, y, bm_si,   n, alu_add,  md_x,    n, mdm_x, em_x,   ld,  ml_h, dmm_hu, wm_mem, y,  rt0, n   };
      `PARC_INST_MSG_SW      :cs0_raw={ y,  n,    br_none, pm_p,   am_rdat, y, bm_si,   y, alu_add,  md_x,    n, mdm_x, em_x,   st,  ml_w, dmm_w,  wm_mem, n,  rx,  n   };
      `PARC_INST_MSG_SB      :cs0_raw={ y,  n,    br_none, pm_p,   am_rdat, y, bm_si,   y, alu_add,  md_x,    n, mdm_x, em_x,   st,  ml_b, dmm_x,  wm_mem, n,  rx,  n   };
      `PARC_INST_MSG_SH      :cs0_raw={ y,  n,    br_none, pm_p,   am_rdat, y, bm_si,   y, alu_add,  md_x,    n, mdm_x, em_x,   st,  ml_h, dmm_x,  wm_mem, n,  rx,  n   };

      `PARC_INST_MSG_J       :cs0_raw={ y,  y,    br_none, pm_j,   am_x,    n, bm_x,    n, alu_x,    md_x,    n, mdm_x, em_x,   nr,  ml_x, dmm_x,  wm_x,   n,  rx,  n   };
      `PARC_INST_MSG_JAL     :cs0_raw={ y,  y,    br_none, pm_j,   am_0,    n, bm_pc,   n, alu_add,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rL,  n   };
      `PARC_INST_MSG_JALR    :cs0_raw={ y,  y,    br_none, pm_r,   am_0,    y, bm_pc,   n, alu_add,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rd0, n   };
      `PARC_INST_MSG_JR      :cs0_raw={ y,  y,    br_none, pm_r,   am_x,    y, bm_x,    n, alu_x,    md_x,    n, mdm_x, em_x,   nr,  ml_x, dmm_x,  wm_x,   n,  rx , n   };
      `PARC_INST_MSG_BEQ     :cs0_raw={ y,  n,    br_beq,  pm_b,   am_rdat, y, bm_rdat, y, alu_xor,  md_x,    n, mdm_x, em_x,   nr,  ml_x, dmm_x,  wm_x,   n,  rx , n   };
      `PARC_INST_MSG_BNE     :cs0_raw={ y,  n,    br_bne,  pm_b,   am_rdat, y, bm_rdat, y, alu_xor,  md_x,    n, mdm_x, em_x,   nr,  ml_x, dmm_x,  wm_x,   n,  rx , n   };
      `PARC_INST_MSG_BLEZ    :cs0_raw={ y,  n,    br_blez, pm_b,   am_rdat, y, bm_rdat, y, alu_sub,  md_x,    n, mdm_x, em_x,   nr,  ml_x, dmm_x,  wm_x,   n,  rx , n   };
      `PARC_INST_MSG_BGTZ    :cs0_raw={ y,  n,    br_bgtz, pm_b,   am_rdat, y, bm_rdat, y, alu_sub,  md_x,    n, mdm_x, em_x,   nr,  ml_x, dmm_x,  wm_x,   n,  rx , n   };
      `PARC_INST_MSG_BLTZ    :cs0_raw={ y,  n,    br_bltz, pm_b,   am_rdat, y, bm_rdat, y, alu_sub,  md_x,    n, mdm_x, em_x,   nr,  ml_x, dmm_x,  wm_x,   n,  rx , n   };
      `PARC_INST_MSG_BGEZ    :cs0_raw={ y,  n,    br_bgez, pm_b,   am_rdat, y, bm_rdat, y, alu_sub,  md_x,    n, mdm_x, em_x,   nr,  ml_x, dmm_x,  wm_x,   n,  rx , n   };

      `PARC_INST_MSG_MTC0    :cs0_raw={ y,  n,    br_none, pm_p,   am_0,    n, bm_rdat, y, alu_add,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, n,  rx , y   };

    endcase

  end

  // When inst0 has already been issued (squashed), treat it as NOP
  wire [cs_sz-1:0] cs0 = inst0_squashed_Dhl ? cs_nop : cs0_raw;

  always @ (*) begin

    cs1 = {cs_sz{1'bx}};

    casez ( ir1_Dhl )

      //                                j     br       pc      op0      rs op1      rt alu       md       md md     ex      mem  mem   memresp wb      rf       cp0
      //                            val taken type     muxsel  muxsel   en muxsel   en fn        fn       en muxsel muxsel  rq   len   muxsel  muxsel  wen wa   wen
      `PARC_INST_MSG_NOP :    cs1={ y,  n,    br_none, pm_p,   am_x,    n, bm_x,    n, alu_x,    md_x,    n, mdm_x, em_x,   nr,  ml_x, dmm_x,  wm_x,   n,  rx,  n   };

      `PARC_INST_MSG_ADDIU   :cs1={ y,  n,    br_none, pm_p,   am_rdat, y, bm_si,   n, alu_add,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rt1, n   };
      `PARC_INST_MSG_SLTI    :cs1={ y,  n,    br_none, pm_p,   am_rdat, y, bm_si,   n, alu_lt,   md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rt1, n   };
      `PARC_INST_MSG_SLTIU   :cs1={ y,  n,    br_none, pm_p,   am_rdat, y, bm_si,   n, alu_ltu,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rt1, n   };
      `PARC_INST_MSG_ANDI    :cs1={ y,  n,    br_none, pm_p,   am_rdat, y, bm_zi,   n, alu_and,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rt1, n   };
      `PARC_INST_MSG_ORI     :cs1={ y,  n,    br_none, pm_p,   am_rdat, y, bm_zi,   n, alu_or,   md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rt1, n   };
      `PARC_INST_MSG_XORI    :cs1={ y,  n,    br_none, pm_p,   am_rdat, y, bm_zi,   n, alu_xor,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rt1, n   };
      `PARC_INST_MSG_LUI     :cs1={ y,  n,    br_none, pm_p,   am_16,   n, bm_zi,   n, alu_sll,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rt1, n   };

      `PARC_INST_MSG_ADDU    :cs1={ y,  n,    br_none, pm_p,   am_rdat, y, bm_rdat, y, alu_add,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rd1, n   };
      `PARC_INST_MSG_SUBU    :cs1={ y,  n,    br_none, pm_p,   am_rdat, y, bm_rdat, y, alu_sub,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rd1, n   };
      `PARC_INST_MSG_AND     :cs1={ y,  n,    br_none, pm_p,   am_rdat, y, bm_rdat, y, alu_and,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rd1, n   };
      `PARC_INST_MSG_OR      :cs1={ y,  n,    br_none, pm_p,   am_rdat, y, bm_rdat, y, alu_or,   md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rd1, n   };
      `PARC_INST_MSG_XOR     :cs1={ y,  n,    br_none, pm_p,   am_rdat, y, bm_rdat, y, alu_xor,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rd1, n   };
      `PARC_INST_MSG_NOR     :cs1={ y,  n,    br_none, pm_p,   am_rdat, y, bm_rdat, y, alu_nor,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rd1, n   };

      `PARC_INST_MSG_SLL     :cs1={ y,  n,    br_none, pm_p,   am_sh,   n, bm_rdat, y, alu_sll,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rd1, n   };
      `PARC_INST_MSG_SRL     :cs1={ y,  n,    br_none, pm_p,   am_sh,   n, bm_rdat, y, alu_srl,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rd1, n   };
      `PARC_INST_MSG_SRA     :cs1={ y,  n,    br_none, pm_p,   am_sh,   n, bm_rdat, y, alu_sra,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rd1, n   };
      `PARC_INST_MSG_SLLV    :cs1={ y,  n,    br_none, pm_p,   am_rdat, y, bm_rdat, y, alu_sll,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rd1, n   };
      `PARC_INST_MSG_SRLV    :cs1={ y,  n,    br_none, pm_p,   am_rdat, y, bm_rdat, y, alu_srl,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rd1, n   };
      `PARC_INST_MSG_SRAV    :cs1={ y,  n,    br_none, pm_p,   am_rdat, y, bm_rdat, y, alu_sra,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rd1, n   };

      `PARC_INST_MSG_SLT     :cs1={ y,  n,    br_none, pm_p,   am_rdat, y, bm_rdat, y, alu_lt,   md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rd1, n   };
      `PARC_INST_MSG_SLTU    :cs1={ y,  n,    br_none, pm_p,   am_rdat, y, bm_rdat, y, alu_ltu,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rd1, n   };

      `PARC_INST_MSG_MUL     :cs1={ y,  n,    br_none, pm_p,   am_rdat, y, bm_rdat, y, alu_x,    md_mul,  y, mdm_l, em_md,  nr,  ml_x, dmm_x,  wm_alu, y,  rd1, n   };
      `PARC_INST_MSG_DIV     :cs1={ y,  n,    br_none, pm_p,   am_rdat, y, bm_rdat, y, alu_x,    md_div,  y, mdm_l, em_md,  nr,  ml_x, dmm_x,  wm_alu, y,  rd1, n   };
      `PARC_INST_MSG_DIVU    :cs1={ y,  n,    br_none, pm_p,   am_rdat, y, bm_rdat, y, alu_x,    md_divu, y, mdm_l, em_md,  nr,  ml_x, dmm_x,  wm_alu, y,  rd1, n   };
      `PARC_INST_MSG_REM     :cs1={ y,  n,    br_none, pm_p,   am_rdat, y, bm_rdat, y, alu_x,    md_rem,  y, mdm_u, em_md,  nr,  ml_x, dmm_x,  wm_alu, y,  rd1, n   };
      `PARC_INST_MSG_REMU    :cs1={ y,  n,    br_none, pm_p,   am_rdat, y, bm_rdat, y, alu_x,    md_remu, y, mdm_u, em_md,  nr,  ml_x, dmm_x,  wm_alu, y,  rd1, n   };

      `PARC_INST_MSG_LW      :cs1={ y,  n,    br_none, pm_p,   am_rdat, y, bm_si,   n, alu_add,  md_x,    n, mdm_x, em_x,   ld,  ml_w, dmm_w,  wm_mem, y,  rt1, n   };
      `PARC_INST_MSG_LB      :cs1={ y,  n,    br_none, pm_p,   am_rdat, y, bm_si,   n, alu_add,  md_x,    n, mdm_x, em_x,   ld,  ml_b, dmm_b,  wm_mem, y,  rt1, n   };
      `PARC_INST_MSG_LBU     :cs1={ y,  n,    br_none, pm_p,   am_rdat, y, bm_si,   n, alu_add,  md_x,    n, mdm_x, em_x,   ld,  ml_b, dmm_bu, wm_mem, y,  rt1, n   };
      `PARC_INST_MSG_LH      :cs1={ y,  n,    br_none, pm_p,   am_rdat, y, bm_si,   n, alu_add,  md_x,    n, mdm_x, em_x,   ld,  ml_h, dmm_h,  wm_mem, y,  rt1, n   };
      `PARC_INST_MSG_LHU     :cs1={ y,  n,    br_none, pm_p,   am_rdat, y, bm_si,   n, alu_add,  md_x,    n, mdm_x, em_x,   ld,  ml_h, dmm_hu, wm_mem, y,  rt1, n   };
      `PARC_INST_MSG_SW      :cs1={ y,  n,    br_none, pm_p,   am_rdat, y, bm_si,   y, alu_add,  md_x,    n, mdm_x, em_x,   st,  ml_w, dmm_w,  wm_mem, n,  rx,  n   };
      `PARC_INST_MSG_SB      :cs1={ y,  n,    br_none, pm_p,   am_rdat, y, bm_si,   y, alu_add,  md_x,    n, mdm_x, em_x,   st,  ml_b, dmm_x,  wm_mem, n,  rx,  n   };
      `PARC_INST_MSG_SH      :cs1={ y,  n,    br_none, pm_p,   am_rdat, y, bm_si,   y, alu_add,  md_x,    n, mdm_x, em_x,   st,  ml_h, dmm_x,  wm_mem, n,  rx,  n   };

      `PARC_INST_MSG_J       :cs1={ y,  y,    br_none, pm_j,   am_x,    n, bm_x,    n, alu_x,    md_x,    n, mdm_x, em_x,   nr,  ml_x, dmm_x,  wm_x,   n,  rx,  n   };
      `PARC_INST_MSG_JAL     :cs1={ y,  y,    br_none, pm_j,   am_0,    n, bm_pc,   n, alu_add,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rL,  n   };
      `PARC_INST_MSG_JALR    :cs1={ y,  y,    br_none, pm_r,   am_0,    y, bm_pc,   n, alu_add,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, y,  rd1, n   };
      `PARC_INST_MSG_JR      :cs1={ y,  y,    br_none, pm_r,   am_x,    y, bm_x,    n, alu_x,    md_x,    n, mdm_x, em_x,   nr,  ml_x, dmm_x,  wm_x,   n,  rx,  n   };
      `PARC_INST_MSG_BEQ     :cs1={ y,  n,    br_beq,  pm_b,   am_rdat, y, bm_rdat, y, alu_xor,  md_x,    n, mdm_x, em_x,   nr,  ml_x, dmm_x,  wm_x,   n,  rx,  n   };
      `PARC_INST_MSG_BNE     :cs1={ y,  n,    br_bne,  pm_b,   am_rdat, y, bm_rdat, y, alu_xor,  md_x,    n, mdm_x, em_x,   nr,  ml_x, dmm_x,  wm_x,   n,  rx,  n   };
      `PARC_INST_MSG_BLEZ    :cs1={ y,  n,    br_blez, pm_b,   am_rdat, y, bm_rdat, y, alu_sub,  md_x,    n, mdm_x, em_x,   nr,  ml_x, dmm_x,  wm_x,   n,  rx,  n   };
      `PARC_INST_MSG_BGTZ    :cs1={ y,  n,    br_bgtz, pm_b,   am_rdat, y, bm_rdat, y, alu_sub,  md_x,    n, mdm_x, em_x,   nr,  ml_x, dmm_x,  wm_x,   n,  rx,  n   };
      `PARC_INST_MSG_BLTZ    :cs1={ y,  n,    br_bltz, pm_b,   am_rdat, y, bm_rdat, y, alu_sub,  md_x,    n, mdm_x, em_x,   nr,  ml_x, dmm_x,  wm_x,   n,  rx,  n   };
      `PARC_INST_MSG_BGEZ    :cs1={ y,  n,    br_bgez, pm_b,   am_rdat, y, bm_rdat, y, alu_sub,  md_x,    n, mdm_x, em_x,   nr,  ml_x, dmm_x,  wm_x,   n,  rx,  n   };

      `PARC_INST_MSG_MTC0    :cs1={ y,  n,    br_none, pm_p,   am_0,    n, bm_rdat, y, alu_add,  md_x,    n, mdm_x, em_alu, nr,  ml_x, dmm_x,  wm_alu, n,  rx,  y   };

    endcase

  end

  //----------------------------------------------------------------------
  // Steering Logic
  //----------------------------------------------------------------------

  // An instruction is "ALU-only" if it does NOT use memory, muldiv,
  // branches/jumps, or cp0
  wire inst0_is_alu = cs0[`PARC_INST_MSG_INST_VAL]
                    && ( cs0[`PARC_INST_MSG_MEM_REQ] == nr )
                    && ( cs0[`PARC_INST_MSG_MULDIV_EN] == n )
                    && ( cs0[`PARC_INST_MSG_J_EN] == n )
                    && ( cs0[`PARC_INST_MSG_BR_SEL] == br_none )
                    && ( cs0[`PARC_INST_MSG_CP0_WEN] == n );

  wire inst1_is_alu = cs1[`PARC_INST_MSG_INST_VAL]
                    && ( cs1[`PARC_INST_MSG_MEM_REQ] == nr )
                    && ( cs1[`PARC_INST_MSG_MULDIV_EN] == n )
                    && ( cs1[`PARC_INST_MSG_J_EN] == n )
                    && ( cs1[`PARC_INST_MSG_BR_SEL] == br_none )
                    && ( cs1[`PARC_INST_MSG_CP0_WEN] == n );

  // Dest register info
  wire [4:0] inst0_waddr_Dhl = cs0[`PARC_INST_MSG_RF_WADDR];
  wire       inst0_wen_Dhl   = cs0[`PARC_INST_MSG_RF_WEN];
  wire [4:0] inst1_waddr_Dhl = cs1[`PARC_INST_MSG_RF_WADDR];
  wire       inst1_wen_Dhl   = cs1[`PARC_INST_MSG_RF_WEN];

  wire       inst0_rs_en_Dhl = cs0[`PARC_INST_MSG_RS_EN];
  wire       inst0_rt_en_Dhl = cs0[`PARC_INST_MSG_RT_EN];
  wire       inst1_rs_en_Dhl = cs1[`PARC_INST_MSG_RS_EN];
  wire       inst1_rt_en_Dhl = cs1[`PARC_INST_MSG_RT_EN];

  // RAW: inst1 reads a register that inst0 writes (only when inst0 is real, not squashed)
  wire raw_hazard_01 = !inst0_squashed_Dhl && inst_val_Dhl && inst0_wen_Dhl && (inst0_waddr_Dhl != 5'd0) && (
      ( inst1_rs_en_Dhl && (inst1_rs_Dhl == inst0_waddr_Dhl) )
   || ( inst1_rt_en_Dhl && (inst1_rt_Dhl == inst0_waddr_Dhl) )
  );

  // WAW: both write same register
  wire waw_hazard = !inst0_squashed_Dhl && inst_val_Dhl && inst0_wen_Dhl && inst1_wen_Dhl
                  && (inst0_waddr_Dhl != 5'd0)
                  && (inst0_waddr_Dhl == inst1_waddr_Dhl);

  // Both non-ALU
  wire both_non_alu = !inst0_is_alu && !inst1_is_alu;

  // inst1 stalls when both non-ALU, RAW hazard, or WAW hazard
  wire inst1_stall = inst_val_Dhl && (both_non_alu || raw_hazard_01 || waw_hazard);

  // If inst0 is a taken branch/jump in D, inst1 is squashed
  wire inst0_brj_taken_Dhl = inst_val_Dhl && !inst0_squashed_Dhl && cs0[`PARC_INST_MSG_J_EN];
  wire squash_inst1_Dhl = inst0_brj_taken_Dhl;

  // Steering: 0 = inst0->A, inst1->B; 1 = inst0->B, inst1->A
  wire steer_sel = inst0_is_alu && !inst1_is_alu;

  // Is inst1 effectively not issuing?
  wire inst1_squashed_or_stalled = inst1_stall || squash_inst1_Dhl;

  // When inst1 is stalled/squashed, disable steering so inst0 always goes
  // to pipeline A. This prevents the bug where inst1 (stalled) would go
  // to A and inst0 (should issue) would get NOP'd in B.
  wire effective_steer_sel = steer_sel && !inst1_squashed_or_stalled;

  // Control signals for pipelines A and B
  wire [cs_sz-1:0] csA = effective_steer_sel ? cs1 : cs0;
  wire [cs_sz-1:0] csB_raw = effective_steer_sel ? cs0 : cs1;
  wire [cs_sz-1:0] csB = inst1_squashed_or_stalled ? cs_nop : csB_raw;

  // Instruction word outputs
  assign instA_Dhl = effective_steer_sel ? ir1_Dhl : ir0_Dhl;
  assign instB_Dhl = inst1_squashed_or_stalled ? 32'h00000000 : (effective_steer_sel ? ir0_Dhl : ir1_Dhl);

  // pc_offset_mux_sel: 0 = inst0 at PC, 1 = inst1 at PC+4
  assign pc_offset_mux_sel_Dhl = effective_steer_sel ? 1'b1 : 1'b0;

  // Jump and Branch Controls (from pipeline A instruction)
  wire       brj_taken_Dhl = ( inst_val_Dhl && csA[`PARC_INST_MSG_J_EN] );
  wire [2:0] br_sel_Dhl    = csA[`PARC_INST_MSG_BR_SEL];
  wire [1:0] pc_mux_sel_Dhl = csA[`PARC_INST_MSG_PC_SEL];

  //----------------------------------------------------------------------
  // Operand Bypassing Logic
  //----------------------------------------------------------------------

  wire [4:0] rs0_addr_Dhl  = inst0_rs_Dhl;
  wire [4:0] rt0_addr_Dhl  = inst0_rt_Dhl;
  wire [4:0] rs1_addr_Dhl  = inst1_rs_Dhl;
  wire [4:0] rt1_addr_Dhl  = inst1_rt_Dhl;

  wire       rs0_en_Dhl    = cs0[`PARC_INST_MSG_RS_EN];
  wire       rt0_en_Dhl    = cs0[`PARC_INST_MSG_RT_EN];
  wire       rs1_en_Dhl    = cs1[`PARC_INST_MSG_RS_EN];
  wire       rt1_en_Dhl    = cs1[`PARC_INST_MSG_RT_EN];

  //----------------------------------------------------------------------
  // Scoreboard: Pipeline A and B register tracking through stages
  //----------------------------------------------------------------------

  // Pipeline A stage signals (declared as wires, assigned from regs below)
  wire rfA_wen_X0hl   = rfA_wen_X0hl_reg;
  wire [4:0] rfA_waddr_X0hl = rfA_waddr_X0hl_reg;
  wire rfA_wen_X1hl   = rfA_wen_X1hl_reg;
  wire [4:0] rfA_waddr_X1hl = rfA_waddr_X1hl_reg;
  wire rfA_wen_X2hl   = rfA_wen_X2hl_reg;
  wire [4:0] rfA_waddr_X2hl = rfA_waddr_X2hl_reg;
  wire rfA_wen_X3hl   = rfA_wen_X3hl_reg;
  wire [4:0] rfA_waddr_X3hl = rfA_waddr_X3hl_reg;
  wire rfA_wen_Whl    = rfA_wen_Whl_reg;

  // Pipeline B stage signals
  wire rfB_wen_X0hl   = rfB_wen_X0hl_reg;
  wire [4:0] rfB_waddr_X0hl = rfB_waddr_X0hl_reg;
  wire rfB_wen_X1hl   = rfB_wen_X1hl_reg;
  wire [4:0] rfB_waddr_X1hl = rfB_waddr_X1hl_reg;
  wire rfB_wen_X2hl   = rfB_wen_X2hl_reg;
  wire [4:0] rfB_waddr_X2hl = rfB_waddr_X2hl_reg;
  wire rfB_wen_X3hl   = rfB_wen_X3hl_reg;
  wire [4:0] rfB_waddr_X3hl = rfB_waddr_X3hl_reg;
  wire rfB_wen_Whl    = rfB_wen_Whl_reg;

  //----------------------------------------------------------------------
  // Bypass for inst0: check both A and B pipelines
  //----------------------------------------------------------------------

  wire rs0_AX0_byp = rs0_en_Dhl && rfA_wen_X0hl && (rs0_addr_Dhl == rfA_waddr_X0hl) && (rfA_waddr_X0hl != 5'd0) && inst_val_X0hl;
  wire rs0_BX0_byp = rs0_en_Dhl && rfB_wen_X0hl && (rs0_addr_Dhl == rfB_waddr_X0hl) && (rfB_waddr_X0hl != 5'd0) && instB_val_X0hl;
  wire rs0_AX1_byp = rs0_en_Dhl && rfA_wen_X1hl && (rs0_addr_Dhl == rfA_waddr_X1hl) && (rfA_waddr_X1hl != 5'd0) && inst_val_X1hl;
  wire rs0_BX1_byp = rs0_en_Dhl && rfB_wen_X1hl && (rs0_addr_Dhl == rfB_waddr_X1hl) && (rfB_waddr_X1hl != 5'd0) && instB_val_X1hl;
  wire rs0_AX2_byp = rs0_en_Dhl && rfA_wen_X2hl && (rs0_addr_Dhl == rfA_waddr_X2hl) && (rfA_waddr_X2hl != 5'd0) && inst_val_X2hl;
  wire rs0_BX2_byp = rs0_en_Dhl && rfB_wen_X2hl && (rs0_addr_Dhl == rfB_waddr_X2hl) && (rfB_waddr_X2hl != 5'd0) && instB_val_X2hl;
  wire rs0_AX3_byp = rs0_en_Dhl && rfA_wen_X3hl && (rs0_addr_Dhl == rfA_waddr_X3hl) && (rfA_waddr_X3hl != 5'd0) && inst_val_X3hl;
  wire rs0_BX3_byp = rs0_en_Dhl && rfB_wen_X3hl && (rs0_addr_Dhl == rfB_waddr_X3hl) && (rfB_waddr_X3hl != 5'd0) && instB_val_X3hl;
  wire rs0_AW_byp  = rs0_en_Dhl && rfA_wen_Whl  && (rs0_addr_Dhl == rfA_waddr_Whl)  && (rfA_waddr_Whl  != 5'd0) && inst_val_Whl;
  wire rs0_BW_byp  = rs0_en_Dhl && rfB_wen_Whl  && (rs0_addr_Dhl == rfB_waddr_Whl)  && (rfB_waddr_Whl  != 5'd0) && instB_val_Whl;

  wire rt0_AX0_byp = rt0_en_Dhl && rfA_wen_X0hl && (rt0_addr_Dhl == rfA_waddr_X0hl) && (rfA_waddr_X0hl != 5'd0) && inst_val_X0hl;
  wire rt0_BX0_byp = rt0_en_Dhl && rfB_wen_X0hl && (rt0_addr_Dhl == rfB_waddr_X0hl) && (rfB_waddr_X0hl != 5'd0) && instB_val_X0hl;
  wire rt0_AX1_byp = rt0_en_Dhl && rfA_wen_X1hl && (rt0_addr_Dhl == rfA_waddr_X1hl) && (rfA_waddr_X1hl != 5'd0) && inst_val_X1hl;
  wire rt0_BX1_byp = rt0_en_Dhl && rfB_wen_X1hl && (rt0_addr_Dhl == rfB_waddr_X1hl) && (rfB_waddr_X1hl != 5'd0) && instB_val_X1hl;
  wire rt0_AX2_byp = rt0_en_Dhl && rfA_wen_X2hl && (rt0_addr_Dhl == rfA_waddr_X2hl) && (rfA_waddr_X2hl != 5'd0) && inst_val_X2hl;
  wire rt0_BX2_byp = rt0_en_Dhl && rfB_wen_X2hl && (rt0_addr_Dhl == rfB_waddr_X2hl) && (rfB_waddr_X2hl != 5'd0) && instB_val_X2hl;
  wire rt0_AX3_byp = rt0_en_Dhl && rfA_wen_X3hl && (rt0_addr_Dhl == rfA_waddr_X3hl) && (rfA_waddr_X3hl != 5'd0) && inst_val_X3hl;
  wire rt0_BX3_byp = rt0_en_Dhl && rfB_wen_X3hl && (rt0_addr_Dhl == rfB_waddr_X3hl) && (rfB_waddr_X3hl != 5'd0) && instB_val_X3hl;
  wire rt0_AW_byp  = rt0_en_Dhl && rfA_wen_Whl  && (rt0_addr_Dhl == rfA_waddr_Whl)  && (rfA_waddr_Whl  != 5'd0) && inst_val_Whl;
  wire rt0_BW_byp  = rt0_en_Dhl && rfB_wen_Whl  && (rt0_addr_Dhl == rfB_waddr_Whl)  && (rfB_waddr_Whl  != 5'd0) && instB_val_Whl;

  //----------------------------------------------------------------------
  // Bypass for inst1
  //----------------------------------------------------------------------

  wire rs1_AX0_byp = rs1_en_Dhl && rfA_wen_X0hl && (rs1_addr_Dhl == rfA_waddr_X0hl) && (rfA_waddr_X0hl != 5'd0) && inst_val_X0hl;
  wire rs1_BX0_byp = rs1_en_Dhl && rfB_wen_X0hl && (rs1_addr_Dhl == rfB_waddr_X0hl) && (rfB_waddr_X0hl != 5'd0) && instB_val_X0hl;
  wire rs1_AX1_byp = rs1_en_Dhl && rfA_wen_X1hl && (rs1_addr_Dhl == rfA_waddr_X1hl) && (rfA_waddr_X1hl != 5'd0) && inst_val_X1hl;
  wire rs1_BX1_byp = rs1_en_Dhl && rfB_wen_X1hl && (rs1_addr_Dhl == rfB_waddr_X1hl) && (rfB_waddr_X1hl != 5'd0) && instB_val_X1hl;
  wire rs1_AX2_byp = rs1_en_Dhl && rfA_wen_X2hl && (rs1_addr_Dhl == rfA_waddr_X2hl) && (rfA_waddr_X2hl != 5'd0) && inst_val_X2hl;
  wire rs1_BX2_byp = rs1_en_Dhl && rfB_wen_X2hl && (rs1_addr_Dhl == rfB_waddr_X2hl) && (rfB_waddr_X2hl != 5'd0) && instB_val_X2hl;
  wire rs1_AX3_byp = rs1_en_Dhl && rfA_wen_X3hl && (rs1_addr_Dhl == rfA_waddr_X3hl) && (rfA_waddr_X3hl != 5'd0) && inst_val_X3hl;
  wire rs1_BX3_byp = rs1_en_Dhl && rfB_wen_X3hl && (rs1_addr_Dhl == rfB_waddr_X3hl) && (rfB_waddr_X3hl != 5'd0) && instB_val_X3hl;
  wire rs1_AW_byp  = rs1_en_Dhl && rfA_wen_Whl  && (rs1_addr_Dhl == rfA_waddr_Whl)  && (rfA_waddr_Whl  != 5'd0) && inst_val_Whl;
  wire rs1_BW_byp  = rs1_en_Dhl && rfB_wen_Whl  && (rs1_addr_Dhl == rfB_waddr_Whl)  && (rfB_waddr_Whl  != 5'd0) && instB_val_Whl;

  wire rt1_AX0_byp = rt1_en_Dhl && rfA_wen_X0hl && (rt1_addr_Dhl == rfA_waddr_X0hl) && (rfA_waddr_X0hl != 5'd0) && inst_val_X0hl;
  wire rt1_BX0_byp = rt1_en_Dhl && rfB_wen_X0hl && (rt1_addr_Dhl == rfB_waddr_X0hl) && (rfB_waddr_X0hl != 5'd0) && instB_val_X0hl;
  wire rt1_AX1_byp = rt1_en_Dhl && rfA_wen_X1hl && (rt1_addr_Dhl == rfA_waddr_X1hl) && (rfA_waddr_X1hl != 5'd0) && inst_val_X1hl;
  wire rt1_BX1_byp = rt1_en_Dhl && rfB_wen_X1hl && (rt1_addr_Dhl == rfB_waddr_X1hl) && (rfB_waddr_X1hl != 5'd0) && instB_val_X1hl;
  wire rt1_AX2_byp = rt1_en_Dhl && rfA_wen_X2hl && (rt1_addr_Dhl == rfA_waddr_X2hl) && (rfA_waddr_X2hl != 5'd0) && inst_val_X2hl;
  wire rt1_BX2_byp = rt1_en_Dhl && rfB_wen_X2hl && (rt1_addr_Dhl == rfB_waddr_X2hl) && (rfB_waddr_X2hl != 5'd0) && instB_val_X2hl;
  wire rt1_AX3_byp = rt1_en_Dhl && rfA_wen_X3hl && (rt1_addr_Dhl == rfA_waddr_X3hl) && (rfA_waddr_X3hl != 5'd0) && inst_val_X3hl;
  wire rt1_BX3_byp = rt1_en_Dhl && rfB_wen_X3hl && (rt1_addr_Dhl == rfB_waddr_X3hl) && (rfB_waddr_X3hl != 5'd0) && instB_val_X3hl;
  wire rt1_AW_byp  = rt1_en_Dhl && rfA_wen_Whl  && (rt1_addr_Dhl == rfA_waddr_Whl)  && (rfA_waddr_Whl  != 5'd0) && inst_val_Whl;
  wire rt1_BW_byp  = rt1_en_Dhl && rfB_wen_Whl  && (rt1_addr_Dhl == rfB_waddr_Whl)  && (rfB_waddr_Whl  != 5'd0) && instB_val_Whl;

  //----------------------------------------------------------------------
  // Bypass mux select: priority newest first, A before B at same stage
  //----------------------------------------------------------------------

  wire [3:0] op00_byp_mux_sel_Dhl
    = rs0_AX0_byp ? am_AX0_byp : rs0_BX0_byp ? am_BX0_byp
    : rs0_AX1_byp ? am_AX1_byp : rs0_BX1_byp ? am_BX1_byp
    : rs0_AX2_byp ? am_AX2_byp : rs0_BX2_byp ? am_BX2_byp
    : rs0_AX3_byp ? am_AX3_byp : rs0_BX3_byp ? am_BX3_byp
    : rs0_AW_byp  ? am_AW_byp  : rs0_BW_byp  ? am_BW_byp
    :                             am_r0;

  wire [3:0] op01_byp_mux_sel_Dhl
    = rt0_AX0_byp ? bm_AX0_byp : rt0_BX0_byp ? bm_BX0_byp
    : rt0_AX1_byp ? bm_AX1_byp : rt0_BX1_byp ? bm_BX1_byp
    : rt0_AX2_byp ? bm_AX2_byp : rt0_BX2_byp ? bm_BX2_byp
    : rt0_AX3_byp ? bm_AX3_byp : rt0_BX3_byp ? bm_BX3_byp
    : rt0_AW_byp  ? bm_AW_byp  : rt0_BW_byp  ? bm_BW_byp
    :                             bm_r1;

  wire [3:0] op10_byp_mux_sel_Dhl
    = rs1_AX0_byp ? am_AX0_byp : rs1_BX0_byp ? am_BX0_byp
    : rs1_AX1_byp ? am_AX1_byp : rs1_BX1_byp ? am_BX1_byp
    : rs1_AX2_byp ? am_AX2_byp : rs1_BX2_byp ? am_BX2_byp
    : rs1_AX3_byp ? am_AX3_byp : rs1_BX3_byp ? am_BX3_byp
    : rs1_AW_byp  ? am_AW_byp  : rs1_BW_byp  ? am_BW_byp
    :                             am_r0;

  wire [3:0] op11_byp_mux_sel_Dhl
    = rt1_AX0_byp ? bm_AX0_byp : rt1_BX0_byp ? bm_BX0_byp
    : rt1_AX1_byp ? bm_AX1_byp : rt1_BX1_byp ? bm_BX1_byp
    : rt1_AX2_byp ? bm_AX2_byp : rt1_BX2_byp ? bm_BX2_byp
    : rt1_AX3_byp ? bm_AX3_byp : rt1_BX3_byp ? bm_BX3_byp
    : rt1_AW_byp  ? bm_AW_byp  : rt1_BW_byp  ? bm_BW_byp
    :                             bm_r1;

  // Steered bypass and operand mux outputs
  assign opA0_byp_mux_sel_Dhl = effective_steer_sel ? op10_byp_mux_sel_Dhl : op00_byp_mux_sel_Dhl;
  assign opA1_byp_mux_sel_Dhl = effective_steer_sel ? op11_byp_mux_sel_Dhl : op01_byp_mux_sel_Dhl;
  assign opB0_byp_mux_sel_Dhl = effective_steer_sel ? op00_byp_mux_sel_Dhl : op10_byp_mux_sel_Dhl;
  assign opB1_byp_mux_sel_Dhl = effective_steer_sel ? op01_byp_mux_sel_Dhl : op11_byp_mux_sel_Dhl;

  assign opA0_mux_sel_Dhl = csA[`PARC_INST_MSG_OP0_SEL];
  assign opA1_mux_sel_Dhl = csA[`PARC_INST_MSG_OP1_SEL];
  assign opB0_mux_sel_Dhl = csB[`PARC_INST_MSG_OP0_SEL];
  assign opB1_mux_sel_Dhl = csB[`PARC_INST_MSG_OP1_SEL];

  // ALU Functions
  wire [3:0] aluA_fn_Dhl = csA[`PARC_INST_MSG_ALU_FN];
  wire [3:0] aluB_fn_Dhl = csB[`PARC_INST_MSG_ALU_FN];

  // Muldiv (always from pipeline A)
  assign muldivreq_msg_fn_Dhl = csA[`PARC_INST_MSG_MULDIV_FN];
  wire muldivreq_val_Dhl = csA[`PARC_INST_MSG_MULDIV_EN];
  wire muldiv_mux_sel_Dhl = csA[`PARC_INST_MSG_MULDIV_SEL];
  wire execute_mux_sel_Dhl = csA[`PARC_INST_MSG_MULDIV_EN];

  wire       is_load_Dhl         = ( csA[`PARC_INST_MSG_MEM_REQ] == ld );
  wire       dmemreq_msg_rw_Dhl  = ( csA[`PARC_INST_MSG_MEM_REQ] == st );
  wire [1:0] dmemreq_msg_len_Dhl = csA[`PARC_INST_MSG_MEM_LEN];
  wire       dmemreq_val_Dhl     = ( csA[`PARC_INST_MSG_MEM_REQ] != nr );
  wire [2:0] dmemresp_mux_sel_Dhl = csA[`PARC_INST_MSG_MEM_SEL];
  wire memex_mux_sel_Dhl = csA[`PARC_INST_MSG_WB_SEL];

  // Register Writeback Controls
  wire rfA_wen_Dhl         = csA[`PARC_INST_MSG_RF_WEN];
  wire [4:0] rfA_waddr_Dhl = csA[`PARC_INST_MSG_RF_WADDR];
  wire rfB_wen_Dhl         = csB[`PARC_INST_MSG_RF_WEN];
  wire [4:0] rfB_waddr_Dhl = csB[`PARC_INST_MSG_RF_WADDR];

  // CP0 (only from pipeline A)
  wire cp0_wen_Dhl = csA[`PARC_INST_MSG_CP0_WEN];
  wire [4:0] cp0_addr_Dhl = effective_steer_sel ? inst1_rd_Dhl : inst0_rd_Dhl;

  //----------------------------------------------------------------------
  // Squash and Stall Logic
  //----------------------------------------------------------------------

  wire squash_Dhl = ( inst_val_X0hl && brj_taken_X0hl );

  // Source registers for pipeline A instruction (after steering)
  wire [4:0] rsA_addr_Dhl = effective_steer_sel ? rs1_addr_Dhl : rs0_addr_Dhl;
  wire [4:0] rtA_addr_Dhl = effective_steer_sel ? rt1_addr_Dhl : rt0_addr_Dhl;
  wire       rsA_en_Dhl   = effective_steer_sel ? rs1_en_Dhl   : rs0_en_Dhl;
  wire       rtA_en_Dhl   = effective_steer_sel ? rt1_en_Dhl   : rt0_en_Dhl;

  wire [4:0] rsB_addr_Dhl = effective_steer_sel ? rs0_addr_Dhl : rs1_addr_Dhl;
  wire [4:0] rtB_addr_Dhl = effective_steer_sel ? rt0_addr_Dhl : rt1_addr_Dhl;
  wire       rsB_en_Dhl   = effective_steer_sel ? rs0_en_Dhl   : rs1_en_Dhl;
  wire       rtB_en_Dhl   = effective_steer_sel ? rt0_en_Dhl   : rt1_en_Dhl;

  // Muldiv-use stall for pipeline A
  wire stall_A_muldiv_Dhl = inst_val_Dhl && (
      ( inst_val_X0hl && rsA_en_Dhl && rfA_wen_X0hl && (rsA_addr_Dhl == rfA_waddr_X0hl) && (rfA_waddr_X0hl != 5'd0) && is_muldiv_X0hl )
   || ( inst_val_X1hl && rsA_en_Dhl && rfA_wen_X1hl && (rsA_addr_Dhl == rfA_waddr_X1hl) && (rfA_waddr_X1hl != 5'd0) && is_muldiv_X1hl )
   || ( inst_val_X2hl && rsA_en_Dhl && rfA_wen_X2hl && (rsA_addr_Dhl == rfA_waddr_X2hl) && (rfA_waddr_X2hl != 5'd0) && is_muldiv_X2hl )
   || ( inst_val_X3hl && rsA_en_Dhl && rfA_wen_X3hl && (rsA_addr_Dhl == rfA_waddr_X3hl) && (rfA_waddr_X3hl != 5'd0) && is_muldiv_X3hl )
   || ( inst_val_X0hl && rtA_en_Dhl && rfA_wen_X0hl && (rtA_addr_Dhl == rfA_waddr_X0hl) && (rfA_waddr_X0hl != 5'd0) && is_muldiv_X0hl )
   || ( inst_val_X1hl && rtA_en_Dhl && rfA_wen_X1hl && (rtA_addr_Dhl == rfA_waddr_X1hl) && (rfA_waddr_X1hl != 5'd0) && is_muldiv_X1hl )
   || ( inst_val_X2hl && rtA_en_Dhl && rfA_wen_X2hl && (rtA_addr_Dhl == rfA_waddr_X2hl) && (rfA_waddr_X2hl != 5'd0) && is_muldiv_X2hl )
   || ( inst_val_X3hl && rtA_en_Dhl && rfA_wen_X3hl && (rtA_addr_Dhl == rfA_waddr_X3hl) && (rfA_waddr_X3hl != 5'd0) && is_muldiv_X3hl )
  );

  // Muldiv-use stall for pipeline B (only if B is issuing)
  wire stall_B_muldiv_Dhl = inst_val_Dhl && !inst1_squashed_or_stalled && (
      ( inst_val_X0hl && rsB_en_Dhl && rfA_wen_X0hl && (rsB_addr_Dhl == rfA_waddr_X0hl) && (rfA_waddr_X0hl != 5'd0) && is_muldiv_X0hl )
   || ( inst_val_X1hl && rsB_en_Dhl && rfA_wen_X1hl && (rsB_addr_Dhl == rfA_waddr_X1hl) && (rfA_waddr_X1hl != 5'd0) && is_muldiv_X1hl )
   || ( inst_val_X2hl && rsB_en_Dhl && rfA_wen_X2hl && (rsB_addr_Dhl == rfA_waddr_X2hl) && (rfA_waddr_X2hl != 5'd0) && is_muldiv_X2hl )
   || ( inst_val_X3hl && rsB_en_Dhl && rfA_wen_X3hl && (rsB_addr_Dhl == rfA_waddr_X3hl) && (rfA_waddr_X3hl != 5'd0) && is_muldiv_X3hl )
   || ( inst_val_X0hl && rtB_en_Dhl && rfA_wen_X0hl && (rtB_addr_Dhl == rfA_waddr_X0hl) && (rfA_waddr_X0hl != 5'd0) && is_muldiv_X0hl )
   || ( inst_val_X1hl && rtB_en_Dhl && rfA_wen_X1hl && (rtB_addr_Dhl == rfA_waddr_X1hl) && (rfA_waddr_X1hl != 5'd0) && is_muldiv_X1hl )
   || ( inst_val_X2hl && rtB_en_Dhl && rfA_wen_X2hl && (rtB_addr_Dhl == rfA_waddr_X2hl) && (rfA_waddr_X2hl != 5'd0) && is_muldiv_X2hl )
   || ( inst_val_X3hl && rtB_en_Dhl && rfA_wen_X3hl && (rtB_addr_Dhl == rfA_waddr_X3hl) && (rfA_waddr_X3hl != 5'd0) && is_muldiv_X3hl )
  );

  // Load-use stall for pipeline A
  wire stall_A_load_Dhl = inst_val_Dhl && (
      ( inst_val_X0hl && rsA_en_Dhl && rfA_wen_X0hl && (rsA_addr_Dhl == rfA_waddr_X0hl) && (rfA_waddr_X0hl != 5'd0) && is_load_X0hl )
   || ( inst_val_X1hl && rsA_en_Dhl && rfA_wen_X1hl && (rsA_addr_Dhl == rfA_waddr_X1hl) && (rfA_waddr_X1hl != 5'd0) && is_load_X1hl )
   || ( inst_val_X0hl && rtA_en_Dhl && rfA_wen_X0hl && (rtA_addr_Dhl == rfA_waddr_X0hl) && (rfA_waddr_X0hl != 5'd0) && is_load_X0hl )
   || ( inst_val_X1hl && rtA_en_Dhl && rfA_wen_X1hl && (rtA_addr_Dhl == rfA_waddr_X1hl) && (rfA_waddr_X1hl != 5'd0) && is_load_X1hl )
  );

  // Load-use stall for pipeline B
  wire stall_B_load_Dhl = inst_val_Dhl && !inst1_squashed_or_stalled && (
      ( inst_val_X0hl && rsB_en_Dhl && rfA_wen_X0hl && (rsB_addr_Dhl == rfA_waddr_X0hl) && (rfA_waddr_X0hl != 5'd0) && is_load_X0hl )
   || ( inst_val_X1hl && rsB_en_Dhl && rfA_wen_X1hl && (rsB_addr_Dhl == rfA_waddr_X1hl) && (rfA_waddr_X1hl != 5'd0) && is_load_X1hl )
   || ( inst_val_X0hl && rtB_en_Dhl && rfA_wen_X0hl && (rtB_addr_Dhl == rfA_waddr_X0hl) && (rfA_waddr_X0hl != 5'd0) && is_load_X0hl )
   || ( inst_val_X1hl && rtB_en_Dhl && rfA_wen_X1hl && (rtB_addr_Dhl == rfA_waddr_X1hl) && (rfA_waddr_X1hl != 5'd0) && is_load_X1hl )
  );

  wire stall_hazard_Dhl = stall_A_muldiv_Dhl || stall_B_muldiv_Dhl
                        || stall_A_load_Dhl   || stall_B_load_Dhl;

  // inst1_stall_only: inst1 must stall but inst0 can proceed
  // This is used to set inst0_squashed_Dhl for next cycle
  wire inst1_stall_only = inst1_stall && !inst0_squashed_Dhl && !stall_hazard_Dhl && !stall_X0hl;

  // Aggregate Stall Signal
  assign stall_Dhl = stall_X0hl || stall_hazard_Dhl || inst1_stall_only;

  // Next bubble bit
  // When inst1_stall_only, we still issue valid inst0, so bubble_next should be 0
  wire bubble_sel_Dhl  = ( squash_Dhl || (stall_Dhl && !inst1_stall_only) );
  wire bubble_next_Dhl = ( !bubble_sel_Dhl ) ? bubble_Dhl
                       : ( bubble_sel_Dhl )  ? 1'b1
                       :                       1'bx;

  // Pipeline B bubble: B gets a bubble when inst1 is stalled/squashed
  wire bubbleB_next_Dhl = inst1_squashed_or_stalled || bubble_Dhl || squash_Dhl
                        || (stall_Dhl && !inst1_stall_only);

  //----------------------------------------------------------------------
  // X0 <- D
  //----------------------------------------------------------------------

  reg [31:0] irA_X0hl;
  reg  [2:0] br_sel_X0hl;
  reg  [3:0] aluA_fn_X0hl_reg;
  reg        muldivreq_val_X0hl;
  reg        muldiv_mux_sel_X0hl;
  reg        execute_mux_sel_X0hl;
  reg        is_load_X0hl;
  reg        is_muldiv_X0hl;
  reg        dmemreq_msg_rw_X0hl;
  reg  [1:0] dmemreq_msg_len_X0hl;
  reg        dmemreq_val_X0hl;
  reg  [2:0] dmemresp_mux_sel_X0hl;
  reg        memex_mux_sel_X0hl;
  reg        rfA_wen_X0hl_reg;
  reg  [4:0] rfA_waddr_X0hl_reg;
  reg        cp0_wen_X0hl;
  reg  [4:0] cp0_addr_X0hl;

  reg [31:0] irB_X0hl;
  reg  [3:0] aluB_fn_X0hl_reg;
  reg        rfB_wen_X0hl_reg;
  reg  [4:0] rfB_waddr_X0hl_reg;

  reg        bubble_X0hl;
  reg        bubbleB_X0hl;

  // Track if B pipeline instruction is inst1 (after branch in program order)
  // If true and branch taken, B should be squashed.
  // If false (B has inst0, branch was steered from inst1), B should NOT be squashed.
  reg        instB_is_after_branch_X0hl;

  always @ ( posedge clk ) begin
    if ( reset ) begin
      bubble_X0hl  <= 1'b1;
      bubbleB_X0hl <= 1'b1;
    end
    else if( !stall_X0hl ) begin
      irA_X0hl              <= effective_steer_sel ? ir1_Dhl : ir0_Dhl;
      br_sel_X0hl           <= br_sel_Dhl;
      aluA_fn_X0hl_reg      <= aluA_fn_Dhl;
      muldivreq_val_X0hl    <= muldivreq_val_Dhl;
      muldiv_mux_sel_X0hl   <= muldiv_mux_sel_Dhl;
      execute_mux_sel_X0hl  <= execute_mux_sel_Dhl;
      is_load_X0hl          <= is_load_Dhl;
      is_muldiv_X0hl        <= muldivreq_val_Dhl;
      dmemreq_msg_rw_X0hl   <= dmemreq_msg_rw_Dhl;
      dmemreq_msg_len_X0hl  <= dmemreq_msg_len_Dhl;
      dmemreq_val_X0hl      <= dmemreq_val_Dhl;
      dmemresp_mux_sel_X0hl <= dmemresp_mux_sel_Dhl;
      memex_mux_sel_X0hl    <= memex_mux_sel_Dhl;
      rfA_wen_X0hl_reg      <= rfA_wen_Dhl;
      rfA_waddr_X0hl_reg    <= rfA_waddr_Dhl;
      cp0_wen_X0hl          <= cp0_wen_Dhl;
      cp0_addr_X0hl         <= cp0_addr_Dhl;

      irB_X0hl              <= inst1_squashed_or_stalled ? 32'h00000000 : (effective_steer_sel ? ir0_Dhl : ir1_Dhl);
      aluB_fn_X0hl_reg      <= aluB_fn_Dhl;
      rfB_wen_X0hl_reg      <= rfB_wen_Dhl;
      rfB_waddr_X0hl_reg    <= rfB_waddr_Dhl;

      // B has inst1 when not steered (effective_steer_sel=0, branch was inst0)
      // B has inst0 when steered (effective_steer_sel=1, branch was inst1)
      instB_is_after_branch_X0hl <= !effective_steer_sel;

      bubble_X0hl           <= bubble_next_Dhl;
      bubbleB_X0hl          <= bubbleB_next_Dhl;
    end
  end

  //----------------------------------------------------------------------
  // Execute Stage (X0)
  //----------------------------------------------------------------------

  wire inst_val_X0hl  = ( !bubble_X0hl  && !squash_X0hl );
  wire instB_val_X0hl = ( !bubbleB_X0hl && !squash_X0hl );

  assign muldivreq_val = muldivreq_val_Dhl && inst_val_Dhl;
  assign muldivresp_rdy = 1'b1;
  assign muldiv_stall_mult1 = stall_X1hl;

  assign dmemreq_msg_rw  = dmemreq_msg_rw_X0hl;
  assign dmemreq_msg_len = dmemreq_msg_len_X0hl;
  assign dmemreq_val     = ( inst_val_X0hl && !stall_X0hl && dmemreq_val_X0hl );

  assign aluA_fn_X0hl = aluA_fn_X0hl_reg;
  assign aluB_fn_X0hl = aluB_fn_X0hl_reg;

  // Branch conditions
  wire beq_resolve_X0hl  = branch_cond_eq_X0hl;
  wire bne_resolve_X0hl  = ~branch_cond_eq_X0hl;
  wire blez_resolve_X0hl = branch_cond_zero_X0hl | branch_cond_neg_X0hl;
  wire bgtz_resolve_X0hl = ~( branch_cond_zero_X0hl | branch_cond_neg_X0hl );
  wire bltz_resolve_X0hl = branch_cond_neg_X0hl;
  wire bgez_resolve_X0hl = branch_cond_zero_X0hl | ~branch_cond_neg_X0hl;

  wire beq_taken_X0hl  = ( ( br_sel_X0hl == br_beq ) && beq_resolve_X0hl );
  wire bne_taken_X0hl  = ( ( br_sel_X0hl == br_bne ) && bne_resolve_X0hl );
  wire blez_taken_X0hl = ( ( br_sel_X0hl == br_blez ) && blez_resolve_X0hl );
  wire bgtz_taken_X0hl = ( ( br_sel_X0hl == br_bgtz ) && bgtz_resolve_X0hl );
  wire bltz_taken_X0hl = ( ( br_sel_X0hl == br_bltz ) && bltz_resolve_X0hl );
  wire bgez_taken_X0hl = ( ( br_sel_X0hl == br_bgez ) && bgez_resolve_X0hl );

  wire any_br_taken_X0hl
    = beq_taken_X0hl || bne_taken_X0hl || blez_taken_X0hl
   || bgtz_taken_X0hl || bltz_taken_X0hl || bgez_taken_X0hl;

  wire brj_taken_X0hl = ( inst_val_X0hl && any_br_taken_X0hl );

  wire squash_X0hl = 1'b0;
  wire stall_imem_X0hl = !imemreq0_rdy || !imemreq1_rdy;
  wire stall_dmem_X0hl = ( dmemreq_val_X0hl && inst_val_X0hl && !dmemreq_rdy );
  assign stall_X0hl = ( stall_X1hl || stall_imem_X0hl || stall_dmem_X0hl );

  wire bubble_sel_X0hl  = ( squash_X0hl || stall_X0hl );
  wire bubble_next_X0hl = ( !bubble_sel_X0hl ) ? bubble_X0hl
                        : ( bubble_sel_X0hl )  ? 1'b1 : 1'bx;
  // When a branch in pipeline A is taken, squash the B pipeline instruction
  // ONLY if B has inst1 (the instruction after the branch in program order).
  // If B has inst0 (branch was steered from inst1), B should still execute.
  wire squash_B_on_branch = brj_taken_X0hl && instB_is_after_branch_X0hl;
  wire bubbleB_next_X0hl = ( squash_B_on_branch ) ? 1'b1
                         : ( !bubble_sel_X0hl )    ? bubbleB_X0hl
                         : ( bubble_sel_X0hl )     ? 1'b1 : 1'bx;

  //----------------------------------------------------------------------
  // X1 <- X0
  //----------------------------------------------------------------------

  reg [31:0] irA_X1hl;
  reg        is_load_X1hl;
  reg        is_muldiv_X1hl;
  reg        dmemreq_val_X1hl;
  reg        execute_mux_sel_X1hl;
  reg        muldiv_mux_sel_X1hl;
  reg        rfA_wen_X1hl_reg;
  reg  [4:0] rfA_waddr_X1hl_reg;
  reg        cp0_wen_X1hl;
  reg  [4:0] cp0_addr_X1hl;

  reg [31:0] irB_X1hl;
  reg        rfB_wen_X1hl_reg;
  reg  [4:0] rfB_waddr_X1hl_reg;

  reg        bubble_X1hl;
  reg        bubbleB_X1hl;

  always @ ( posedge clk ) begin
    if ( reset ) begin
      dmemreq_val_X1hl <= 1'b0;
      bubble_X1hl  <= 1'b1;
      bubbleB_X1hl <= 1'b1;
    end
    else if( !stall_X1hl ) begin
      irA_X1hl              <= irA_X0hl;
      is_load_X1hl          <= is_load_X0hl;
      is_muldiv_X1hl        <= is_muldiv_X0hl;
      dmemreq_val_X1hl      <= dmemreq_val;
      dmemresp_mux_sel_X1hl <= dmemresp_mux_sel_X0hl;
      memex_mux_sel_X1hl    <= memex_mux_sel_X0hl;
      execute_mux_sel_X1hl  <= execute_mux_sel_X0hl;
      muldiv_mux_sel_X1hl   <= muldiv_mux_sel_X0hl;
      rfA_wen_X1hl_reg      <= rfA_wen_X0hl_reg;
      rfA_waddr_X1hl_reg    <= rfA_waddr_X0hl_reg;
      cp0_wen_X1hl          <= cp0_wen_X0hl;
      cp0_addr_X1hl         <= cp0_addr_X0hl;

      irB_X1hl              <= irB_X0hl;
      rfB_wen_X1hl_reg      <= rfB_wen_X0hl_reg;
      rfB_waddr_X1hl_reg    <= rfB_waddr_X0hl_reg;

      bubble_X1hl           <= bubble_next_X0hl;
      bubbleB_X1hl          <= bubbleB_next_X0hl;
    end
  end

  //----------------------------------------------------------------------
  // X1 Stage
  //----------------------------------------------------------------------

  wire inst_val_X1hl  = ( !bubble_X1hl  && !squash_X1hl );
  wire instB_val_X1hl = ( !bubbleB_X1hl && !squash_X1hl );

  assign dmemresp_queue_en_X1hl = ( stall_X1hl && dmemresp_val );
  wire   dmemresp_queue_val_next_X1hl
    = stall_X1hl && ( dmemresp_val || dmemresp_queue_val_X1hl );

  wire squash_X1hl = 1'b0;

  wire stall_dmem_X1hl
    = ( !reset && dmemreq_val_X1hl && inst_val_X1hl && !dmemresp_val && !dmemresp_queue_val_X1hl );
  wire stall_imem_X1hl
    = ( !reset && imemreq_val_Fhl && inst_val_Fhl && !imemresp0_val && !imemresp0_queue_val_Fhl )
   || ( !reset && imemreq_val_Fhl && inst_val_Fhl && !imemresp1_val && !imemresp1_queue_val_Fhl );

  assign stall_X1hl = ( stall_imem_X1hl || stall_dmem_X1hl );

  wire bubble_sel_X1hl  = ( squash_X1hl || stall_X1hl );
  wire bubble_next_X1hl = ( !bubble_sel_X1hl ) ? bubble_X1hl
                        : ( bubble_sel_X1hl )  ? 1'b1 : 1'bx;
  wire bubbleB_next_X1hl = ( !bubble_sel_X1hl ) ? bubbleB_X1hl
                         : ( bubble_sel_X1hl )  ? 1'b1 : 1'bx;

  //----------------------------------------------------------------------
  // X2 <- X1
  //----------------------------------------------------------------------

  reg [31:0] irA_X2hl;
  reg        is_muldiv_X2hl;
  reg        rfA_wen_X2hl_reg;
  reg  [4:0] rfA_waddr_X2hl_reg;
  reg        cp0_wen_X2hl;
  reg  [4:0] cp0_addr_X2hl;
  reg        execute_mux_sel_X2hl;
  reg        muldiv_mux_sel_X2hl;

  reg [31:0] irB_X2hl;
  reg        rfB_wen_X2hl_reg;
  reg  [4:0] rfB_waddr_X2hl_reg;

  reg        bubble_X2hl;
  reg        bubbleB_X2hl;

  always @ ( posedge clk ) begin
    if ( reset ) begin
      bubble_X2hl  <= 1'b1;
      bubbleB_X2hl <= 1'b1;
    end
    else if( !stall_X2hl ) begin
      irA_X2hl              <= irA_X1hl;
      is_muldiv_X2hl        <= is_muldiv_X1hl;
      muldiv_mux_sel_X2hl   <= muldiv_mux_sel_X1hl;
      rfA_wen_X2hl_reg      <= rfA_wen_X1hl_reg;
      rfA_waddr_X2hl_reg    <= rfA_waddr_X1hl_reg;
      cp0_wen_X2hl          <= cp0_wen_X1hl;
      cp0_addr_X2hl         <= cp0_addr_X1hl;
      execute_mux_sel_X2hl  <= execute_mux_sel_X1hl;

      irB_X2hl              <= irB_X1hl;
      rfB_wen_X2hl_reg      <= rfB_wen_X1hl_reg;
      rfB_waddr_X2hl_reg    <= rfB_waddr_X1hl_reg;

      bubble_X2hl           <= bubble_next_X1hl;
      bubbleB_X2hl          <= bubbleB_next_X1hl;
    end
    dmemresp_queue_val_X1hl <= dmemresp_queue_val_next_X1hl;
  end

  //----------------------------------------------------------------------
  // X2 Stage
  //----------------------------------------------------------------------

  wire inst_val_X2hl  = ( !bubble_X2hl  && !squash_X2hl );
  wire instB_val_X2hl = ( !bubbleB_X2hl && !squash_X2hl );
  wire squash_X2hl = 1'b0;
  assign stall_X2hl = 1'b0;

  wire bubble_sel_X2hl  = ( squash_X2hl || stall_X2hl );
  wire bubble_next_X2hl = ( !bubble_sel_X2hl ) ? bubble_X2hl
                        : ( bubble_sel_X2hl )  ? 1'b1 : 1'bx;
  wire bubbleB_next_X2hl = ( !bubble_sel_X2hl ) ? bubbleB_X2hl
                         : ( bubble_sel_X2hl )  ? 1'b1 : 1'bx;

  //----------------------------------------------------------------------
  // X3 <- X2
  //----------------------------------------------------------------------

  reg [31:0] irA_X3hl;
  reg        is_muldiv_X3hl;
  reg        rfA_wen_X3hl_reg;
  reg  [4:0] rfA_waddr_X3hl_reg;
  reg        cp0_wen_X3hl;
  reg  [4:0] cp0_addr_X3hl;

  reg [31:0] irB_X3hl;
  reg        rfB_wen_X3hl_reg;
  reg  [4:0] rfB_waddr_X3hl_reg;

  reg        bubble_X3hl;
  reg        bubbleB_X3hl;

  always @ ( posedge clk ) begin
    if ( reset ) begin
      bubble_X3hl  <= 1'b1;
      bubbleB_X3hl <= 1'b1;
    end
    else if( !stall_X3hl ) begin
      irA_X3hl              <= irA_X2hl;
      is_muldiv_X3hl        <= is_muldiv_X2hl;
      muldiv_mux_sel_X3hl   <= muldiv_mux_sel_X2hl;
      rfA_wen_X3hl_reg      <= rfA_wen_X2hl_reg;
      rfA_waddr_X3hl_reg    <= rfA_waddr_X2hl_reg;
      cp0_wen_X3hl          <= cp0_wen_X2hl;
      cp0_addr_X3hl         <= cp0_addr_X2hl;
      execute_mux_sel_X3hl  <= execute_mux_sel_X2hl;

      irB_X3hl              <= irB_X2hl;
      rfB_wen_X3hl_reg      <= rfB_wen_X2hl_reg;
      rfB_waddr_X3hl_reg    <= rfB_waddr_X2hl_reg;

      bubble_X3hl           <= bubble_next_X2hl;
      bubbleB_X3hl          <= bubbleB_next_X2hl;
    end
  end

  //----------------------------------------------------------------------
  // X3 Stage
  //----------------------------------------------------------------------

  wire inst_val_X3hl  = ( !bubble_X3hl  && !squash_X3hl );
  wire instB_val_X3hl = ( !bubbleB_X3hl && !squash_X3hl );
  wire squash_X3hl = 1'b0;
  assign stall_X3hl = 1'b0;

  wire bubble_sel_X3hl  = ( squash_X3hl || stall_X3hl );
  wire bubble_next_X3hl = ( !bubble_sel_X3hl ) ? bubble_X3hl
                        : ( bubble_sel_X3hl )  ? 1'b1 : 1'bx;
  wire bubbleB_next_X3hl = ( !bubble_sel_X3hl ) ? bubbleB_X3hl
                         : ( bubble_sel_X3hl )  ? 1'b1 : 1'bx;

  //----------------------------------------------------------------------
  // W <- X3
  //----------------------------------------------------------------------

  reg [31:0] irA_Whl;
  reg        rfA_wen_Whl_reg;
  reg  [4:0] rfA_waddr_Whl_reg;
  reg        cp0_wen_Whl;
  reg  [4:0] cp0_addr_Whl;

  reg [31:0] irB_Whl;
  reg        rfB_wen_Whl_reg;
  reg  [4:0] rfB_waddr_Whl_reg;

  reg        bubble_Whl;
  reg        bubbleB_Whl;

  always @ ( posedge clk ) begin
    if ( reset ) begin
      bubble_Whl  <= 1'b1;
      bubbleB_Whl <= 1'b1;
    end
    else if( !stall_Whl ) begin
      irA_Whl          <= irA_X3hl;
      rfA_wen_Whl_reg  <= rfA_wen_X3hl_reg;
      rfA_waddr_Whl_reg<= rfA_waddr_X3hl_reg;
      cp0_wen_Whl      <= cp0_wen_X3hl;
      cp0_addr_Whl     <= cp0_addr_X3hl;

      irB_Whl          <= irB_X3hl;
      rfB_wen_Whl_reg  <= rfB_wen_X3hl_reg;
      rfB_waddr_Whl_reg<= rfB_waddr_X3hl_reg;

      bubble_Whl       <= bubble_next_X3hl;
      bubbleB_Whl      <= bubbleB_next_X3hl;
    end
  end

  //----------------------------------------------------------------------
  // Writeback Stage
  //----------------------------------------------------------------------

  wire inst_val_Whl  = ( !bubble_Whl  && !squash_Whl );
  wire instB_val_Whl = ( !bubbleB_Whl && !squash_Whl );

  assign rfA_wen_out_Whl = ( inst_val_Whl  && !stall_Whl && rfA_wen_Whl_reg );
  assign rfA_waddr_Whl   = rfA_waddr_Whl_reg;

  assign rfB_wen_out_Whl = ( instB_val_Whl && !stall_Whl && rfB_wen_Whl_reg );
  assign rfB_waddr_Whl   = rfB_waddr_Whl_reg;

  wire squash_Whl = 1'b0;
  assign stall_Whl  = 1'b0;

  //----------------------------------------------------------------------
  // Debug registers for instruction disassembly
  //----------------------------------------------------------------------

  reg [31:0] irA_debug;
  reg [31:0] irB_debug;
  reg        inst_val_debug;

  always @ ( posedge clk ) begin
    irA_debug       <= irA_Whl;
    inst_val_debug  <= inst_val_Whl;
    irB_debug       <= irB_Whl;
  end

  //----------------------------------------------------------------------
  // Coprocessor 0
  //----------------------------------------------------------------------

  reg         cp0_stats;

  always @ ( posedge clk ) begin
    if ( cp0_wen_Whl && inst_val_Whl ) begin
      case ( cp0_addr_Whl )
        5'd10 : cp0_stats  <= proc2cop_data_Whl[0];
        5'd21 : cp0_status <= proc2cop_data_Whl;
      endcase
    end
  end

//========================================================================
// Disassemble instructions
//========================================================================

  `ifndef SYNTHESIS

  parc_InstMsgDisasm inst0_msg_disasm_D
  (
    .msg ( ir0_Dhl )
  );

  parc_InstMsgDisasm instA_msg_disasm_X0
  (
    .msg ( irA_X0hl )
  );

  parc_InstMsgDisasm instA_msg_disasm_X1
  (
    .msg ( irA_X1hl )
  );

  parc_InstMsgDisasm instA_msg_disasm_X2
  (
    .msg ( irA_X2hl )
  );

  parc_InstMsgDisasm instA_msg_disasm_X3
  (
    .msg ( irA_X3hl )
  );

  parc_InstMsgDisasm instA_msg_disasm_W
  (
    .msg ( irA_Whl )
  );

  parc_InstMsgDisasm instA_msg_disasm_debug
  (
    .msg ( irA_debug )
  );

  parc_InstMsgDisasm inst1_msg_disasm_D
  (
    .msg ( ir1_Dhl )
  );

  parc_InstMsgDisasm instB_msg_disasm_X0
  (
    .msg ( irB_X0hl )
  );

  parc_InstMsgDisasm instB_msg_disasm_X1
  (
    .msg ( irB_X1hl )
  );

  parc_InstMsgDisasm instB_msg_disasm_X2
  (
    .msg ( irB_X2hl )
  );

  parc_InstMsgDisasm instB_msg_disasm_X3
  (
    .msg ( irB_X3hl )
  );

  parc_InstMsgDisasm instB_msg_disasm_W
  (
    .msg ( irB_Whl )
  );

  parc_InstMsgDisasm instB_msg_disasm_debug
  (
    .msg ( irB_debug )
  );

  `endif

//========================================================================
// Assertions
//========================================================================

  `ifndef SYNTHESIS

  reg overload = 1'b0;

  always @ ( posedge clk ) begin
    if (( !cs0_raw[`PARC_INST_MSG_INST_VAL] && !reset )
     || ( !cs1[`PARC_INST_MSG_INST_VAL] && !reset )) begin
      $display(" RTL-ERROR : %m : Illegal instruction!");

      if ( overload == 1'b1 ) begin
        $finish;
      end

      overload = 1'b1;
    end
    else begin
      overload = 1'b0;
    end
  end

  `endif

//========================================================================
// Stats
//========================================================================

  `ifndef SYNTHESIS

  reg [31:0] num_inst    = 32'b0;
  reg [31:0] num_cycles  = 32'b0;
  reg        stats_en    = 1'b0;

  always @( posedge clk ) begin
    if ( !reset ) begin

      if ( stats_en || cp0_stats ) begin
        num_cycles = num_cycles + 1;

        // Pipeline A instruction count
        if ( inst_val_Dhl && !stall_Dhl ) begin
          num_inst = num_inst + 1;
        end
        else if ( inst_val_Dhl && inst1_stall_only ) begin
          // inst0 still issues when inst1_stall_only
          num_inst = num_inst + 1;
        end

        // Pipeline B instruction count (second instruction)
        if ( inst_val_Dhl && !stall_Dhl && !inst1_squashed_or_stalled ) begin
          num_inst = num_inst + 1;
        end

      end

    end
  end

  `endif

endmodule

`endif
