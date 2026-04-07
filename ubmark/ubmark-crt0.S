        .text
        .align  4
        .global _start
        .ent    _start
_start:
        # Set up stack pointer near top of 1MB memory
        lui     $sp, 0x000F
        ori     $sp, $sp, 0x0000

        # Call main
        jal     main
        nop

        # If main returns, write return value to cp0 status
        mtc0    $2, $21
1:      bne     $0, $0, 1b
        nop
        .end    _start
