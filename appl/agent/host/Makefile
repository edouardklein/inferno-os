# llm9p: the host-side 9P LLM bridge.
#
#   make            build ./llm9p
#   make IXP=...    point at a libixp checkout (default ../../../libixp)
#
# libcurl's headers live under the multiarch include directory on Debian.
# Override CURLINC if yours differ.

ROOT	?= ../../..
IXP	?= $(ROOT)/../libixp
CURLINC	?= /usr/include/x86_64-linux-gnu
CC	?= cc
CFLAGS	?= -O2 -g -Wall -Wextra -Wno-unused-parameter
CPPFLAGS = -I. -I$(IXP)/include -I$(CURLINC)
LDLIBS	= $(IXP)/build/libixp.a -lcurl -lpthread

all: llm9p

llm9p: llm9p.c cJSON.c cJSON.h
	$(CC) $(CPPFLAGS) $(CFLAGS) -pthread -o $@ llm9p.c cJSON.c $(LDLIBS)

clean:
	rm -f llm9p

.PHONY: all clean
