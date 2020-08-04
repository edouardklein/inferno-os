#include "u.h"
#include "../port/lib.h"
#include "mem.h"
#include "dat.h"
#include "fns.h"
#include "io.h"
#include "../port/error.h"

enum
{
    Data =        0x60,    /* data port */

    Spec =    0x80,

    PF =    Spec|0x20,    /* num pad function key */
    View =    Spec|0x00,    /* view (shift window up) */
    KF =    Spec|0x40,    /* function key */
    Shift =    Spec|0x60,
    LShift = Shift,
    RShift = Shift,
    Break =    Spec|0x61,
    Ctrl =    Spec|0x62,
    LCtrl =    Ctrl,
    RCtrl =    Ctrl,
    Latin =    Spec|0x63,
    LAlt = Latin,
    RAlt = Latin,
    Caps =    Spec|0x64,
    Num =    Spec|0x65,
    Middle =    Spec|0x66,
    No =     0x00,

    Home =    KF|13,
    Up =    KF|14,
    Pgup =    KF|15,
    Print =    KF|16,
    Left =    View,
    Right =    View,
    End =    '\r',
    Down =    View,
    Pgdown =    View,
    Ins =    KF|20,
    Del =    0x7F,

    ScLock = No,
    Esc = No,

    Rbutton = 4,
    Mbutton = 2,
    Lbutton = 1,
};

/* The A7000+ keyboard appears to correspond with set 2 of keyboard scan codes
   described in The PS/2 Mouse/Keyboard Protocol:
   https://www.avrfreaks.net/sites/default/files/PS2%20Keyboard.pdf
   with some transpositions, such as # (5d) and \ (61) */

uchar
kbtab[] = {
/*	0/8	1/9	2/a	3/b	4/c	5/d	6/e	7/f	*/
[0x00]	No,	KF|9,	'1',	KF|5,	KF|3,	KF|1,	KF|2,	KF|12,
[0x08]	'7',	KF|10,	KF|8,	KF|6,	KF|4,	'\t',	'`',	No,
[0x10]	'q',	LAlt,	LShift,	No,	LCtrl,	'q',	'1',	'i',
[0x18]	'o',	'p',	'z',	's',	'a',	'w',	'2',	's',
[0x20]	'd',	'c',	'x',	'd',	'e',	'4',	'3',	';',
[0x28]	No,	' ',	'v',	'f',	't',	'r',	'5',	'v',
[0x30]	'b',	'n',	'b',	'h',	'g',	'y',	'6',	'*',
[0x38]	No,	No,	'm',	'j',	'u',	'7',	'8',	KF|5,
[0x40]	KF|6,	',',	'k',	'i',	'o',	'0',	'9',	'7',
[0x48]	No,	'.',	'/',	'l',	';',	'p',	'-',	No,
[0x50]	No,	No,	'\'',	No,	'[',	'=',	No,	KF|11,
[0x58]	Caps,	RShift,	'\n',	']',	No,	'#',	No,	No,
[0x60]  No,	'\\',	No,	No,	No,	No,	'\b',	No,
[0x68]	No,	'1',	'4',	No,	'7',	No,	No,	No,
[0x70]	'0',	'.',	'2',	'5',	'6',	'8',	Esc,	Num,
[0x78]	KF|11,	'+',	'3',	'-',	'*',	'9',	ScLock,	No,
[0x80]	No,	No,	No,	KF|7
};

uchar
kbtabshift[] = {
 /*	0/8	1/9	2/a	3/b	4/c	5/d	6/e	7/f	*/
[0x00]	No,	KF|9,	'!',	KF|5,	KF|3,	KF|1,	KF|2,	KF|12,
[0x08]	'&',	KF|10,	KF|8,	KF|6,	KF|4,	'\t',	'¬',	No,
[0x10]	'Q',	LAlt,	LShift,	No,	LCtrl,	'Q',	'!',	'i',
[0x18]	'O',	'P',	'Z',	'S',	'A',	'W',	'"',	's',
[0x20]	'D',	'C',	'X',	'D',	'E',	'$',	'£',	';',
[0x28]	No,	' ',	'V',	'F',	'T',	'R',	'%',	'v',
[0x30]	'B',	'N',	'B',	'H',	'G',	'Y',	'^',	'*',
[0x38]	No,	No,	'M',	'J',	'U',	'&',	'*',	KF|5,
[0x40]	KF|6,	'<',	'K',	'I',	'O',	')',	'(',	'&',
[0x48]	No,	'>',	'?',	'L',	':',	'P',	'_',	No,
[0x50]	No,	No,	'@',	No,	'{',	'+',	No,	KF|11,
[0x58]	Caps,	RShift,	'\n',	'}',	No,	'~',	No,	No,
[0x60]  No,	'|',	No,	No,	No,	No,	'\b',	No,
/* Digits below this point are keypad digits. */
[0x68]	No,	'1',	'4',	No,	'7',	No,	No,	No,
[0x70]	')',	'.',	'2',	'5',	'6',	'8',	Esc,	Num,
[0x78]	KF|11,	'+',	'3',	'-',	'*',	'9',	ScLock,	No,
[0x80]	No,	No,	No,	KF|7
};

uchar
kbtabesc1[] = {
/*	0/8	1/9	2/a	3/b	4/c	5/d	6/e	7/f	*/
[0x00]	No,	No,	No,	No,	No,	No,	No,	No,
[0x08]	No,	No,	No,	No,	No,	No,	No,	No,
[0x10]	No,	RAlt,	No,	No,	RCtrl,	No,	No,	No,
[0x18]	No,	No,	No,	No,	'\n',	Ctrl,	No,	No,
[0x20]	No,	No,	No,	No,	No,	No,	No,	No,
[0x28]	No,	No,	Shift,	No,	No,	No,	No,	No,
[0x30]	No,	No,	No,	No,	No,	'/',	No,	Print,
[0x38]	Latin,	No,	No,	No,	No,	No,	No,	No,
[0x40]	No,	No,	No,	No,	No,	No,	Break,	Home,
[0x48]	Up,	Pgup,	'/',	Left,	No,	Right,	No,	End,
[0x50]	Down,	Pgdown,	Ins,	Del,	No,	No,	No,	No,
[0x58]	No,	No,	No,	No,	No,	No,	No,	No,
[0x60]	No,	No,	No,	No,	No,	No,	No,	No,
[0x68]	No,	End,	No,	Left,	Home,	No,	No,	No,
[0x70]	Ins,	Del,	Down,	No,	Right,	Up,	No,	No,
[0x78]	No,	No,	Pgdown,	No,	No,	Pgup,	No,	No,
[0x80]	No,	No,	No,	No
};

static	int	keybuttons;
static	uchar	ccc;
static	int	shift;

struct kbdregs
{
    int data;
    u32int control;
};

typedef struct kbdregs kbdregs;

#define KEYBOARD_ADDR 0x03200004;

void
kbdintr(void)
{
    int s, c, i;
    static int esc1, esc2;
    static int caps;
    static int ctl;
    static int num;
    static int collecting, nk;
    static int alt;
    static Rune kc[5];
    static int keyup;

    /* Get the character from the keyboard data register. */
    kbdregs *kbd = (kbdregs *)KEYBOARD_ADDR;
    c = kbd->data;

    /* 0xe0 is the first of a 2 character sequence */
    if (c == 0xe0) {
        esc1 = 1;
        return;
    } else if (c == 0xe1) {
        esc2 = 2;
        return;
    } else if (c == 0xf0) {
        keyup = 1;
        /* Since escape codes appear before 0xf0 in a key release and each
           key code will be preceded by 0xf0, we can reset the escape counters. */
        esc1 = 0;
        esc2 = 0;
        return;
    }

    if (c > sizeof kbtab) {
/*        print("unknown key %ux\n", c|keyup); */
        return;
    }

    if (keyup) {
        /* Handle modifiers and discard any other key codes. */
        switch(kbtab[c]) {
        case Latin:
            alt = 0;
            break;
        case Shift:
            shift = 0;
            break;
        case Ctrl:
            ctl = 0;
            break;
        }
        keyup--;
        return;
    } else if (esc1) {
        c = kbtabesc1[c];
        esc1 = 0;
    } else if (esc2) {
        esc2--;
        return;
    } else if (shift)
        c = kbtabshift[c];
    else
        c = kbtab[c];

    if (caps && c<='z' && c>='a')
        c += 'A' - 'a';

    /*
      *  normal character
     */
    if (!(c & Spec)) {
        if (ctl) {
            if (alt && c == Del)
                exit(0);
            c &= 0x1f;
        }
        if (!collecting) {
            kbdputc(kbdq, c);
            return;
        }
        kc[nk++] = c;
        c = latin1(kc, nk);
        if (c < -1)    /* need more keystrokes */
            return;
        if (c != -1)    /* valid sequence */
            kbdputc(kbdq, c);
        else    /* dump characters */
            for (i=0; i<nk; i++)
                kbdputc(kbdq, kc[i]);
        nk = 0;
        collecting = 0;
        return;
    } else {
        switch(c) {
        case Caps:
            caps ^= 1;
            return;
        case Num:
            num ^= 1;
            return;
        case Shift:
            shift = 1;
            return;
        case Latin:
            alt = 1;
            collecting = 1;
            nk = 0;
            return;
        case Ctrl:
            ctl = 1;
            return;
        }
    }
    kbdputc(kbdq, c);
}

void
kbdinit(void)
{
    /* Unmask the keyboard receive interrupt. */
    irqregs *irqB = (irqregs *)IRQB_ADDR;
    irqB->mask |= IRQB_KEYBD_RX;

    kbdq = qopen(4*1024, 0, 0, 0);
    qnoblock(kbdq, 1);
}
