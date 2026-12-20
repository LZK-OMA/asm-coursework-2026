/* hw9.c  --  Turbo C 2.0 + TASM (DOS, 16 bit)
 * Build in a separate directory: tcc -B -ehw9c.exe hw9.c
 * Keep the generated HW9.ASM and HW9.OBJ away from the MASM version.
 */
#include <stdio.h>
#include <dos.h>

static volatile int ovf;

void interrupt new_int4(void)
{
    ovf = 1;
}

int main(void)
{
    void interrupt (*old4)(void);
    int a, b;

    old4 = getvect(4);
    setvect(4, new_int4);

    /* 8-bit addition: carry only. */
    ovf = 0;
    asm mov al, 0xff
    asm add al, 1
    asm into
    a = ovf;

    /* 8-bit addition: signed overflow. */
    ovf = 0;
    asm mov al, 0x7f
    asm add al, 1
    asm into
    b = ovf;

    setvect(4, old4);
    printf("case 1: %s\n", a ? "overflow" : "no overflow");
    printf("case 2: %s\n", b ? "overflow" : "no overflow");
    return a != 0 || b != 1;
}
