implement Nsprobe;

include "sys.m";
	sys: Sys;

include "draw.m";

Nsprobe: module
{
	init:	fn(nil: ref Draw->Context, args: list of string);
};

try(name: string, mode: int)
{
	fd := sys->open(name, mode);
	if(fd == nil)
		sys->print("%s: %r\n", name);
	else
		sys->print("%s: ok\n", name);
}

init(nil: ref Draw->Context, args: list of string)
{
	sys = load Sys Sys->PATH;
	sys->print("ns ORDWR: ");
	try("#~/ns", Sys->ORDWR);
	sys->print("ns OREAD: ");
	try("#~/ns", Sys->OREAD);
	sys->print("host ORDWR: ");
	try("#~/host", Sys->ORDWR);
	sys->print("ctl OREAD: ");
	try("#~/ctl", Sys->OREAD);
}
