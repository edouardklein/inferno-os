implement Tstllm;

include "sys.m";
	sys: Sys;

include "draw.m";

include "llm9p.m";
	llm9p: Llm9p;

include "readdir.m";
	readdir: Readdir;

Tstllm: module
{
	init:	fn(nil: ref Draw->Context, args: list of string);
};

init(nil: ref Draw->Context, args: list of string)
{
	sys = load Sys Sys->PATH;
	readdir = load Readdir Readdir->PATH;
	llm9p = load Llm9p Llm9p->PATH;
	if(llm9p == nil)
		raise "fail:cannot load llm9p";
	llm9p->init();

	(fd, err) := llm9p->connect("tcp!127.0.0.1!15646");
	if(err != nil)
		raise "fail:"+err;
	sys->create("/tmp/llmtest", Sys->OREAD, Sys->DMDIR|8r777);
	err = llm9p->mount(fd, "/tmp/llmtest");
	if(err != nil)
		raise "fail:"+err;

	req := "{\"model\":\"mock\",\"messages\":[{\"role\":\"user\",\"content\":\"say hi\"}]}";
	resp: string;
	(resp, err) = llm9p->ask("/tmp/llmtest", req);
	if(err != nil){
		sys->print("ask error: %s\n", err);
		raise "fail:ask";
	}
	sys->print("ask ok: %s\n", resp);
	s: string;
	(s, err) = llm9p->readfile("/tmp/llmtest", "version");
	sys->print("version=%s err=%s\n", s, err);
	(s, err) = llm9p->readfile("/tmp/llmtest", "status");
	sys->print("status=%s err=%s\n", s, err);
	(d, n) := readdir->init("/tmp/llmtest", Readdir->NAME);
	sys->print("dir n=%d:", n);
	for(i := 0; i < len d; i++)
		sys->print(" %s", d[i].name);
	sys->print("\n");
}
