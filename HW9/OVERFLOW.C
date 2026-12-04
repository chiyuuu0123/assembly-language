#include <dos.h>
#include <stdio.h>

typedef void (__interrupt __far *vector_handler)(void);

static volatile unsigned hits;

static void __interrupt __far __loadds overflow_isr(void)
{
    ++hits;
}

static unsigned add_with_into(int left, int right, unsigned *flags)
{
    /* Watcom's C diagnostics do not see assignments inside _asm. */
    unsigned raw = 0;
    unsigned saved_flags = 0;
    _asm {
        mov ax,left
        add ax,right
        into
        pushf
        pop dx
        mov saved_flags,dx
        mov raw,ax
    }
    *flags = saved_flags;
    return raw;
}

struct example {
    int left;
    int right;
    unsigned raw;
    unsigned overflow;
    unsigned carry;
};

static const struct example cases[] = {
    {12, 30, 42U, 0, 0},
    {32767, 1, 0x8000U, 1, 0},
    {-32767 - 1, -1, 0x7FFFU, 1, 1},
    {-1, 1, 0U, 0, 1},
    {32766, 1, 0x7FFFU, 0, 0}
};

struct observation {
    unsigned raw;
    unsigned flags;
    unsigned interrupts;
};

int main(void)
{
    struct observation observed[sizeof cases / sizeof cases[0]];
    vector_handler previous;
    unsigned i;
    int installed;
    int restored;
    int passed = 1;

    previous = _dos_getvect(4);
    _dos_setvect(4, overflow_isr);
    installed = _dos_getvect(4) == overflow_isr;
    if (installed) {
        for (i = 0; i < sizeof cases / sizeof cases[0]; ++i) {
            unsigned before = hits;
            observed[i].raw = add_with_into(cases[i].left, cases[i].right, &observed[i].flags);
            observed[i].interrupts = hits - before;
        }
    }
    _dos_setvect(4, previous);
    restored = _dos_getvect(4) == previous;

    if (!installed || !restored) {
        puts("FAIL: could not install or restore interrupt vector 4");
        return 1;
    }
    for (i = 0; i < sizeof cases / sizeof cases[0]; ++i) {
        unsigned cf = observed[i].flags & 1U;
        unsigned of = (observed[i].flags >> 11) & 1U;
        long signed_view = (long)observed[i].raw;
        if (observed[i].raw >= 0x8000U) {
            signed_view -= 65536L;
        }
        printf("%d + %d -> %ld (0x%04X) CF=%u OF=%u INT4=%u",
               cases[i].left, cases[i].right, signed_view, observed[i].raw,
               cf, of, observed[i].interrupts);
        if (observed[i].interrupts) {
            fputs("  signed overflow", stdout);
        }
        putchar('\n');
        if (observed[i].raw != cases[i].raw || cf != cases[i].carry ||
            of != cases[i].overflow || observed[i].interrupts != cases[i].overflow) {
            passed = 0;
        }
    }
    printf("INT4 total: %u\nVector 4 restored: yes\n", hits);
    return passed ? 0 : 1;
}
