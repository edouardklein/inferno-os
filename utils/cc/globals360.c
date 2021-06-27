// Globals for the CC thing

// Do not #include in other files!

#include "cc.h"

int	canreach;
int	warnreach;
long	firstbit,lastbit;
int	ncontin;
char*	typeswitch;
Type*	types[NTYPE];
int	newvlongcode;
long	nearln;
char*	typecmplx;
int	hasdoubled;
long	stkoff;
Type*	thisfn;
int	thechar;
Sym*	firstarg;
Type*	firstargtype;
char*	typeword;
Bits	externs;
Bits	zbits;
Sym*	symstring;

Hist*	hist;
Hist*	ehist;

char*	pathname;
Biobuf	outbuf;
int	packflg;
char*	thestring;
long	lastfield;
Type*	tfield;
int	profileflg;
Sym*	hash[NHASH];
int	nerrors;
Node*	nodproto;
Type*	fntypes[NTYPE];
char	symb[NSYMB];
Node*	initlist;
Decl*	dclstack;
long	autoffset;
int	autobn;
int	blockno;
Node*	nodcast;
Decl*	firstdcl;
Type*	lastdcl;
long	lineno;
Biobuf	diagbuf;
Type*	tufield;
Type	*strf,*strl;
int	fproundflg;
char*	outfile;
Io*	iostack;
long	nhunk;
int	peekc;
char*	hunk;
Io*	iofree;
Io*	ionext;
int	ninclude;
int	nterm;
int	newflag;
Term	term[NTERM];
int	taggen;
Type*	lasttype;
long	thunk;
char	lastclass;

enstruct en;
//char*	include[NINCLUDE]; NINCLUDE not found yet
//struct
//{
//	Type*	tenum;		/* type of entire enum */
//	Type*	cenum;		/* type of current enum run */
//	vlong	lastenum;	/* value of current enum */
//	double	floatenum;	/* value of current enum */
//} en;
