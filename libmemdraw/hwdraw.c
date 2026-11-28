#include "lib9.h"
#include "draw.h"
#include "memdraw.h"

int (*memdrawhw)(Memdrawparam*);
void (*memdrawsync)(Memimage*);

int
hwdraw(Memdrawparam *p)
{
	if(memdrawhw)
		return memdrawhw(p);
	return 0;	/* could not satisfy request */
}

