//=========================================================================
// parcv2-cmplx-pattern.S - Complex multiply pattern for superscalar debug
//=========================================================================

#include "parc-macros.h"

        TEST_PARC_BEGIN

        //------------------------------------------------------------------
        // Allocate data at address 0 (data section)
        // src0: {3,7,  2,5}  (two complex numbers)
        // src1: {4,6,  8,1}
        // ref:  {3*4-7*6, 3*6+7*4, 2*8-5*1, 2*1+5*8}
        //     = {12-42, 18+28, 16-5, 2+40}
        //     = {-30, 46, 11, 42}
        //------------------------------------------------------------------

        // Store src0
        addiu  $2, $0, 3
        sw     $2, 0($0)
        addiu  $2, $0, 7
        sw     $2, 4($0)
        addiu  $2, $0, 2
        sw     $2, 8($0)
        addiu  $2, $0, 5
        sw     $2, 12($0)

        // Store src1
        addiu  $2, $0, 4
        sw     $2, 16($0)
        addiu  $2, $0, 6
        sw     $2, 20($0)
        addiu  $2, $0, 8
        sw     $2, 24($0)
        addiu  $2, $0, 1
        sw     $2, 28($0)

        nop
        nop

        //------------------------------------------------------------------
        // Compute cmplx mult iteration 0:
        // dest[0] = src0[0]*src1[0] - src0[1]*src1[1] = 3*4 - 7*6 = -30
        // dest[1] = src0[0]*src1[1] + src0[1]*src1[0] = 3*6 + 7*4 = 46
        //------------------------------------------------------------------

        lw     $3, 0($0)       // src0[0] = 3
        lw     $4, 16($0)      // src1[0] = 4
        lw     $5, 4($0)       // src0[1] = 7
        lw     $6, 20($0)      // src1[1] = 6
        nop
        nop
        mul    $7, $3, $4      // 3*4 = 12
        mul    $8, $5, $6      // 7*6 = 42
        nop
        nop
        nop
        nop
        subu   $9, $7, $8      // 12-42 = -30
        sw     $9, 32($0)      // dest[0]

        mul    $10, $3, $6     // 3*6 = 18
        mul    $11, $5, $4     // 7*4 = 28
        nop
        nop
        nop
        nop
        addu   $12, $10, $11   // 18+28 = 46
        sw     $12, 36($0)     // dest[1]

        nop
        nop

        // Verify dest[0] = -30
        lw     $13, 32($0)
        nop
        nop
        li     $29, __LINE__
        li     $30, -30
        bne    $13, $30, _fail

        // Verify dest[1] = 46
        lw     $14, 36($0)
        nop
        nop
        li     $29, __LINE__
        li     $30, 46
        bne    $14, $30, _fail

        //------------------------------------------------------------------
        // Now do it WITHOUT nops (tighter schedule like compiler generates)
        //------------------------------------------------------------------

        lw     $3, 8($0)       // src0[2] = 2
        lw     $4, 24($0)      // src1[2] = 8
        lw     $5, 12($0)      // src0[3] = 5
        lw     $6, 28($0)      // src1[3] = 1
        mul    $7, $3, $4      // 2*8 = 16
        addiu  $15, $0, 99     // filler ALU instruction
        mul    $8, $5, $6      // 5*1 = 5
        subu   $9, $7, $8      // 16-5 = 11
        sw     $9, 40($0)      // dest[2]

        lw     $3, 8($0)       // reload src0[2] = 2
        lw     $6, 28($0)      // reload src1[3] = 1
        lw     $5, 12($0)      // reload src0[3] = 5
        lw     $4, 24($0)      // reload src1[2] = 8
        mul    $10, $3, $6     // 2*1 = 2
        mul    $11, $5, $4     // 5*8 = 40
        addu   $12, $10, $11   // 2+40 = 42
        sw     $12, 44($0)     // dest[3]

        nop
        nop

        // Verify dest[2] = 11
        lw     $13, 40($0)
        nop
        nop
        li     $29, __LINE__
        li     $30, 11
        bne    $13, $30, _fail

        // Verify dest[3] = 42
        lw     $14, 44($0)
        nop
        nop
        li     $29, __LINE__
        li     $30, 42
        bne    $14, $30, _fail

        TEST_PARC_END

