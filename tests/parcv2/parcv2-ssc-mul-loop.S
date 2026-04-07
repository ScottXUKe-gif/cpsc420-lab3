//=========================================================================
// parcv2-ssc-mul-loop.S - Complex multiply pattern test for superscalar
//=========================================================================
// Tests mul followed by arithmetic and stores in a pattern similar
// to the complex multiply benchmark.

#include "parc-macros.h"

        TEST_PARC_BEGIN

        //------------------------------------------------------------------
        // Test 1: mul then sub (RAW on mul result)
        //------------------------------------------------------------------
        addiu  $2, $0, 3
        addiu  $3, $0, 7
        mul    $4, $2, $3
        nop
        nop
        nop
        nop
        addiu  $5, $4, 0
        li     $29, __LINE__
        li     $30, 21
        bne    $5, $30, _fail

        //------------------------------------------------------------------
        // Test 2: Two muls then sub
        //------------------------------------------------------------------
        addiu  $2, $0, 3
        addiu  $3, $0, 7
        addiu  $6, $0, 2
        addiu  $7, $0, 5
        mul    $4, $2, $3
        mul    $5, $6, $7
        nop
        nop
        nop
        nop
        subu   $8, $4, $5
        li     $29, __LINE__
        li     $30, 11
        bne    $8, $30, _fail

        //------------------------------------------------------------------
        // Test 3: mul with immediate result use (tight dependency)
        //------------------------------------------------------------------
        addiu  $2, $0, 4
        addiu  $3, $0, 6
        mul    $4, $2, $3
        nop
        nop
        nop
        nop
        sw     $4, 0($0)
        lw     $5, 0($0)
        nop
        nop
        li     $29, __LINE__
        li     $30, 24
        bne    $5, $30, _fail

        //------------------------------------------------------------------
        // Test 4: mul followed by store of result (like cmplx-mult)
        //------------------------------------------------------------------
        addiu  $2, $0, 5
        addiu  $3, $0, 8
        addiu  $6, $0, 3
        addiu  $7, $0, 4
        mul    $8, $2, $3       // 40
        mul    $9, $6, $7       // 12
        nop
        nop
        nop
        nop
        subu   $10, $8, $9     // 40-12=28
        sw     $10, 0($0)
        mul    $11, $2, $7      // 5*4=20
        mul    $12, $6, $3      // 3*8=24
        nop
        nop
        nop
        nop
        addu   $13, $11, $12   // 20+24=44
        sw     $13, 4($0)
        lw     $14, 0($0)
        lw     $15, 4($0)
        nop
        nop
        li     $29, __LINE__
        li     $30, 28
        bne    $14, $30, _fail
        li     $29, __LINE__
        li     $30, 44
        bne    $15, $30, _fail

        TEST_PARC_END

