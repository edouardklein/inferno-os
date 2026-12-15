implement WstatOwnerTest;

#
# A wstat of a host file (#U) that names another owner must be refused,
# whole: the mode it also asks for must not change.  Naming the owner the
# file already has (a stat written back) is no change.
#

include "sys.m";
	sys: Sys;

include "draw.m";

WstatOwnerTest: module
{
	init:	fn(nil: ref Draw->Context, args: list of string);
};

path := "/tmp/wstat-owner";

init(nil: ref Draw->Context, args: list of string)
{
	sys = load Sys Sys->PATH;
	fd := sys->create(path, Sys->OWRITE|Sys->OTRUNC, 8r644);
	if(fd == nil){
		sys->print("create: %r\n");
		raise "fail:create";
	}
	sys->write(fd, array of byte "x\n", 2);
	fd = nil;

	(ok, d) := sys->stat(path);
	if(ok < 0){
		sys->print("stat: %r\n");
		raise "fail:stat";
	}
	owner := d.uid;

	# another owner, and a mode change in the same wstat
	bad := sys->nulldir;
	bad.uid = "nobody";
	bad.mode = 8r600;
	if(sys->wstat(path, bad) >= 0)
		sys->print("FAIL: foreign owner accepted\n");
	else
		sys->print("ok: foreign owner refused: %r\n");
	(ok, d) = sys->stat(path);
	if((d.mode & 8r777) == 8r644)
		sys->print("ok: mode unchanged after refusal\n");
	else
		sys->print("FAIL: mode became %uo\n", d.mode & 8r777);

	# the owner it has: a stat written back, with a mode change
	same := sys->nulldir;
	same.uid = owner;
	same.mode = 8r600;
	if(sys->wstat(path, same) < 0)
		sys->print("FAIL: same owner refused: %r\n");
	else
		sys->print("ok: same owner accepted\n");
	(ok, d) = sys->stat(path);
	if((d.mode & 8r777) == 8r600)
		sys->print("ok: mode changed to 0600\n");
	else
		sys->print("FAIL: mode is %uo\n", d.mode & 8r777);

	# a too-long owner is refused, not copied
	bad = sys->nulldir;
	bad.uid = "x";
	for(i := 0; i < 65480; i++)
		bad.uid += "x";
	if(sys->wstat(path, bad) >= 0)
		sys->print("FAIL: long owner accepted\n");
	else
		sys->print("ok: long owner refused\n");

	sys->remove(path);
}
