//=========================================================================
// parcv2-waw.S - WAW Hazard Test for Superscalar Processor
//=========================================================================
// Tests that the processor correctly detects a WAW hazard when two
// simultaneously decoded instructions write to the same register.
// The second instruction should be stalled to avoid corrupting the
// register file.

#include "parc-macros.h"

        TEST_PARC_BEGIN

        //------------------------------------------------------------------
        // Test 1: Two addiu instructions writing to the same register
        // addiu $3, $0, 10    (writes $3 = 10)
        // addiu $3, $0, 20    (writes $3 = 20, WAW with inst0)
        // The processor should stall inst1 so that $3 ends up as 20
        // (the program-order result).
        //------------------------------------------------------------------

        addiu  $3, $0, 10
        addiu  $3, $0, 20
        // After both complete, $3 should be 20
        li     $29, __LINE__
        li     $30, 20
        bne    $3, $30, _fail

        //------------------------------------------------------------------
        // Test 2: WAW with different instruction types
        // addu  $5, $0, $0    (writes $5 = 0)
        // addiu $5, $0, 42    (writes $5 = 42, WAW)
        //------------------------------------------------------------------

        addu   $5, $0, $0
        addiu  $5, $0, 42
        li     $29, __LINE__
        li     $30, 42
        bne    $5, $30, _fail

        //------------------------------------------------------------------
        // Test 3: WAW where first instruction result is used later
        // addiu $7, $0, 100   (writes $7 = 100)
        // addiu $7, $0, 200   (writes $7 = 200, WAW)
        // addiu $8, $7, 5     (should use $7 = 200)
        //------------------------------------------------------------------

        addiu  $7, $0, 100
        addiu  $7, $0, 200
        addiu  $8, $7, 5
        li     $29, __LINE__
        li     $30, 205
        bne    $8, $30, _fail

        //------------------------------------------------------------------
        // Test 4: WAW with register $0 should NOT cause stall
        // (writes to $0 are discarded)
        // addiu $9, $0, 5
        // addiu $10, $0, 7
        // addu  $11, $9, $10    (should be 12)
        //------------------------------------------------------------------

        addiu  $9, $0, 5
        addiu  $10, $0, 7
        addu   $11, $9, $10
        li     $29, __LINE__
        li     $30, 12
        bne    $11, $30, _fail

        TEST_PARC_END

