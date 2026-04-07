//=========================================================================
// parcv2-dual-nonalu.S - Two Non-ALU Instructions Decoded Simultaneously
//=========================================================================
// Tests that the processor correctly handles the case when two non-ALU
// instructions are decoded at the same time. The second non-ALU
// instruction must be stalled and issued in the next cycle since pipeline
// B can only execute simple ALU operations.

#include "parc-macros.h"

        TEST_PARC_BEGIN

        //------------------------------------------------------------------
        // Test 1: Load followed by branch (both non-ALU)
        // lw is non-ALU (memory), bne is non-ALU (branch)
        // When fetched together, bne must stall.
        //------------------------------------------------------------------

        addiu  $2, $0, 100
        sw     $2, 0($0)
        nop
        nop
        lw     $3, 0($0)
        nop
        nop
        li     $29, __LINE__
        li     $30, 100
        bne    $3, $30, _fail

        //------------------------------------------------------------------
        // Test 2: Store followed by jump (both non-ALU)
        // Set up a value and store it, then jump over a fail marker
        //------------------------------------------------------------------

        addiu  $4, $0, 55
        sw     $4, 4($0)
        j      test3
        nop
        // Should not reach here
        li     $29, __LINE__
        j      _fail
        nop

test3:
        //------------------------------------------------------------------
        // Test 3: Branch followed by load (both non-ALU, opposite order)
        // The branch is inst0, load is inst1. Branch not taken.
        // Both are non-ALU, so load must stall.
        //------------------------------------------------------------------

        addiu  $5, $0, 0
        addiu  $6, $0, 77
        sw     $6, 8($0)
        nop
        nop
        beq    $5, $0, test3_cont
        nop
test3_cont:
        lw     $7, 8($0)
        nop
        nop
        li     $29, __LINE__
        li     $30, 77
        bne    $7, $30, _fail

        //------------------------------------------------------------------
        // Test 4: Two loads (both non-ALU memory operations)
        // Only one memory op can issue at a time via pipeline A.
        //------------------------------------------------------------------

        addiu  $8, $0, 33
        addiu  $9, $0, 44
        sw     $8, 12($0)
        sw     $9, 16($0)
        nop
        nop
        lw     $10, 12($0)
        lw     $11, 16($0)
        nop
        nop
        li     $29, __LINE__
        li     $30, 33
        bne    $10, $30, _fail

        li     $29, __LINE__
        li     $30, 44
        bne    $11, $30, _fail

        //------------------------------------------------------------------
        // Test 5: mul followed by branch (both non-ALU)
        // mul uses muldiv unit (pipeline A only), branch is non-ALU
        //------------------------------------------------------------------

        addiu  $12, $0, 6
        addiu  $13, $0, 7
        mul    $14, $12, $13
        nop
        nop
        nop
        nop
        li     $29, __LINE__
        li     $30, 42
        bne    $14, $30, _fail

        TEST_PARC_END

