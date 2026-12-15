implement Mrotest;

include "sys.m";
	sys: Sys;

include "draw.m";

Mrotest: module
{
	init:	fn(nil: ref Draw->Context, args: list of string);
};

init(nil: ref Draw->Context, args: list of string)
{
	sys = load Sys Sys->PATH;
	sys->create("/tmp/mro-src", Sys->OREAD, Sys->DMDIR|8r777);
	fd := sys->create("/tmp/mro-src/file", Sys->OWRITE, 8r644);
	if(fd != nil)
		sys->write(fd, array of byte "hello\n", 6);
	fd = nil;

	sys->create("/n/rw", Sys->OREAD, Sys->DMDIR|8r777);
	if(sys->bind("/tmp/mro-src", "/n/rw", Sys->MREPL|Sys->MREADONLY) < 0){
		sys->print("bind MREADONLY: %r\n");
		return;
	}
	sys->print("bound /tmp/mro-src on /n/rw MREADONLY\n");

	fd = sys->open("/n/rw/file", Sys->OREAD);
	if(fd == nil)
		sys->print("read open DENIED (bad): %r\n");
	else {
		buf := array[16] of byte;
		n := sys->read(fd, buf, len buf);
		sys->print("read allowed: %d bytes: %s", n, string buf[0:n]);
	}
	fd = sys->open("/n/rw/file", Sys->OWRITE);
	if(fd == nil)
		sys->print("write open denied: %r\n");
	else
		sys->print("write open ALLOWED (bad)\n");
	fd = sys->create("/n/rw/new", Sys->OWRITE, 8r644);
	if(fd == nil)
		sys->print("create denied: %r\n");
	else
		sys->print("create ALLOWED (bad)\n");
	if(sys->remove("/n/rw/file") < 0)
		sys->print("remove denied: %r\n");
	else
		sys->print("remove ALLOWED (bad)\n");

	# Sanity: a plain bind is writable.
	sys->create("/n/rw2", Sys->OREAD, Sys->DMDIR|8r777);
	if(sys->bind("/tmp/mro-src", "/n/rw2", Sys->MREPL|Sys->MCREATE) < 0)
		sys->print("plain bind: %r\n");
	else {
		fd = sys->create("/n/rw2/plain", Sys->OWRITE, 8r644);
		if(fd == nil)
			sys->print("plain create DENIED (bad): %r\n");
		else
			sys->print("plain create allowed\n");
	}
}
