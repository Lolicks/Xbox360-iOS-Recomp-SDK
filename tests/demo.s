# GNU as, big-endian. Entry receives a 32-byte aligned buffer in r4.
.section .guest,"ax"
.globl demo
demo:
    mflr 12
    li 3, 0
    li 5, 6
again:
    add 3, 3, 5
    addi 5, 5, -1
    cmpwi 5, 0
    bne again
    bl twice
    stw 3, 0(4)
    lwz 3, 0(4)
    cmpwi 3, 42
    beq good
    li 3, -1
good:
    lis 6, vector_fn@ha
    addi 6, 6, vector_fn@l
    mtctr 6
    bctrl
    mtlr 12
    blr
twice:
    add 3, 3, 3
    blr
vector_fn:
    vspltisb 1, -3
    vspltisb 2, 10
    vaddubm 3, 1, 2
    li 7, 16
    stvx 3, 4, 7
    blr

# Linux reference wrapper, not part of the translated region.
.text
.globl _start
_start:
    lis 4, buffer@ha
    addi 4, 4, buffer@l
    bl demo
    stw 3, 4(4)
    li 0, 4
    li 3, 1
    li 5, 32
    sc
    li 0, 1
    li 3, 0
    sc
.bss
.balign 32
buffer: .space 32
