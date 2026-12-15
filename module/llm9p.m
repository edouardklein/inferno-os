#
# llm9p.m - client for the llm9p OpenAI-compatible 9P service
#
# A connection is dialled (or opened from a device such as #~/ns) and
# mounted at a directory; ask() writes one JSON request to ask and reads
# one framed reply.
#

Llm9p: module
{
	PATH:	con "/dis/lib/llm9p.dis";

	init:	fn();

	# addr is "ns" for #~/ns, a path beginning with #, or a dial
	# address such as tcp!127.0.0.1!5640.
	connect:	fn(addr: string): (ref Sys->FD, string);

	# mount an already-open 9P connection at mnt (which must exist).
	mount:	fn(fd: ref Sys->FD, mnt: string): string;

	# One chat request.  req is the JSON object described in
	# llm9p(4); returns the reply body or an error string.
	ask:	fn(mnt: string, req: string): (string, string);

	# Read a plain file (models, status, version) from the service.
	readfile:	fn(mnt: string, name: string): (string, string);
};
