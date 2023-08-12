implement T;

include "opt/test/module/t.m";
include "sh.m";


test()
{
	plan(1);

	examplecmd := load Command "/opt/hubchat/dis/wm/hubchat.dis";
	ok(examplecmd != nil, "examplecmd loaded as Command");
}
