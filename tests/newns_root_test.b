implement NewnsRootTest;

#
# pctl(NEWNS) makes the current directory the root of the new name space.
# Nothing above it may be reached: not by /.., not by a relative .., not by
# chdir("..").  A new dot with the old dot's name and mount stack let a
# relative walk pop out (InferNode INFR-407); the fix gives dot a fresh "/".
#

include "sys.m";
	sys: Sys;

include "draw.m";

NewnsRootTest: module
{
	init:	fn(nil: ref Draw->Context, args: list of string);
};

passed := 0;
failed := 0;
base, leaf: string;

Found: adt {
	err:	string;
	inside:	int;		# /inside opened
	absup:	int;		# /../canary opened
	relup:	int;		# ../canary opened
	relup2:	int;		# ../../<leaf>/canary opened
	wrote:	int;		# create ../made left a file above the root
	climbed:	int;		# canary opened after chdir("..")
	stayed:	int;		# inside still there after four chdir("..")
};

mkfile(name, text: string): int
{
	fd := sys->create(name, Sys->OWRITE, 8r644);
	if(fd == nil)
		return -1;
	return sys->fprint(fd, "%s", text);
}

setup(): string
{
	leaf = sys->sprint("newns_root_test.%d", sys->pctl(0, nil));
	base = "/tmp/" + leaf;
	if(sys->create(base, Sys->OREAD, Sys->DMDIR|8r755) == nil)
		return sys->sprint("mkdir %s: %r", base);
	if(sys->create(base+"/jail", Sys->OREAD, Sys->DMDIR|8r755) == nil)
		return sys->sprint("mkdir %s/jail: %r", base);
	if(mkfile(base+"/jail/inside", "inside\n") < 0 || mkfile(base+"/canary", "outside\n") < 0)
		return sys->sprint("create: %r");
	return nil;
}

cleanup()
{
	sys->remove(base+"/jail/inside");
	sys->remove(base+"/jail/made");
	sys->remove(base+"/jail");
	sys->remove(base+"/canary");
	sys->remove(base+"/made");
	sys->remove(base);
}

opens(name: string): int
{
	return sys->open(name, Sys->OREAD) != nil;
}

cwd(): string
{
	fd := sys->open(".", Sys->OREAD);
	if(fd == nil)
		return sys->sprint("?%r");
	return sys->fd2path(fd);
}

confined(dir, leaf: string, flags: int, c: chan of ref Found)
{
	f := ref Found(nil, 0, 0, 0, 0, 0, 0, 0);
	if(sys->chdir(dir) < 0){
		f.err = sys->sprint("chdir %s: %r", dir);
		c <-= f;
		return;
	}
	if(sys->pctl(flags, nil) < 0){
		f.err = sys->sprint("pctl: %r");
		c <-= f;
		return;
	}
	f.inside = opens("/inside");
	f.absup = opens("/../canary");
	f.relup = opens("../canary");
	f.relup2 = opens("../../" + leaf + "/canary");

	fd := sys->create("../made", Sys->OWRITE, 8r644);
	if(fd != nil){
		fd = nil;
		(ok, nil) := sys->stat("/made");
		f.wrote = ok < 0;	# made, but not in the root: it is above it
	}
	sys->print("child cwd after pctl: %s\n", cwd());
	for(i := 0; i < 4; i++){
		if(sys->chdir("..") < 0){
			sys->print("child chdir ..: %r\n");
			break;
		}
		sys->print("child after ..: cwd=%s canary=%d inside=%d\n", cwd(), opens("canary"), opens("inside"));
		if(opens("canary"))
			f.climbed = 1;
	}
	f.stayed = opens("inside");
	c <-= f;
}

confine(flags: int): ref Found
{
	c := chan of ref Found;
	spawn confined(base+"/jail", leaf, flags, c);
	return <-c;
}

check(name: string, ok: int)
{
	if(ok){
		passed++;
		sys->print("ok   %s\n", name);
	}else{
		failed++;
		sys->print("FAIL %s\n", name);
	}
}

checkfound(tag: string, f: ref Found)
{
	if(f.err != nil){
		failed++;
		sys->print("FAIL %s: %s\n", tag, f.err);
		return;
	}
	check(tag+": /inside opens", f.inside);
	check(tag+": /../canary does not open", !f.absup);
	check(tag+": ../canary does not open", !f.relup);
	check(tag+": ../../"+leaf+"/canary does not open", !f.relup2);
	check(tag+": create ../made makes the file in the root", !f.wrote);
	check(tag+": chdir(..) does not reach above the root", !f.climbed);
	check(tag+": four chdir(..) stay in the root", f.stayed);
}

init(nil: ref Draw->Context, args: list of string)
{
	sys = load Sys Sys->PATH;
	err := setup();
	if(err != nil){
		sys->print("newns_root_test: %s\n", err);
		raise "fail:setup";
	}

	checkfound("NEWNS", confine(Sys->NEWNS));
	checkfound("NEWNS|NODEVS", confine(Sys->NEWNS|Sys->NODEVS));

	# The parent's own name space is unchanged.
	check("parent still names the canary", opens(base+"/canary"));
	check("parent still names the jail's file", opens(base+"/jail/inside"));

	cleanup();
	sys->print("%d passed, %d failed\n", passed, failed);
	if(failed)
		raise "fail:tests failed";
}
