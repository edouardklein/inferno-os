#include "5.out.h" // NSNAME
#include "gc.h"

long	breakpc;
long	nbreak;
struct Case*	cases;
struct Node	constnode;
struct Node	fconstnode;
long	continpc;
long	curarg;
long	cursafe;
struct Prog*	firstp;
struct Prog*	lastp;
long	maxargsafe;
int	mnstring;
struct Multab multab[20];
int	hintabsize;
struct Node*	nodrat;
struct Node*	nodret;
struct Node*	nodsafe;
long	nrathole;
long	nstring;
struct Prog*	p;
long	pc;
struct Node	regnode;
char	string[NSNAME];
struct Sym*	symrathole;
struct Node	znode;
struct Prog	zprog;
char	reg[NREG+NFREG];
long	exregoffset;
long	exfregoffset;
int	suppress;
struct Rgn	region[NRGN];
struct Rgn*	rgp;
int	nregion;
int	nvar;
struct Bits	s;
struct Bits	params;
struct Bits	consts;
struct Bits	addrs;

long	regbits;
long	exregbits;

int	change;

struct Reg*	firstr;
struct Reg*	lastr;
struct Reg	zreg;
struct Reg*	freer;
Var	var[NVAR];
long*	idom;
struct Reg**	rpo2r;
long	maxnr;

char*	anames[];
struct Hintab	hintab[];