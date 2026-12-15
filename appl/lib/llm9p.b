implement Llm9p;

#
# llm9p - client for the llm9p 9P LLM service
#

include "sys.m";
	sys: Sys;
	FD: import Sys;

include "draw.m";

include "bufio.m";
	bufio: Bufio;
	Iobuf: import bufio;

include "dial.m";
	dial: Dial;

include "llm9p.m";

init()
{
	sys = load Sys Sys->PATH;
	bufio = load Bufio Bufio->PATH;
	if(bufio == nil)
		raise "fail:llm9p: cannot load "+Bufio->PATH;
	dial = load Dial Dial->PATH;
	if(dial == nil)
		raise "fail:llm9p: cannot load "+Dial->PATH;
}

connect(addr: string): (ref FD, string)
{
	path := addr;
	if(addr == "ns")
		path = "#~/ns";
	if(path != nil && path[0] == '#'){
		fd := sys->open(path, Sys->ORDWR);
		if(fd == nil)
			return (nil, sys->sprint("cannot open %s: %r", path));
		return (fd, nil);
	}
	c := dial->dial(addr, nil);
	if(c == nil)
		return (nil, sys->sprint("cannot dial %s: %r", addr));
	return (c.dfd, nil);
}

mount(fd: ref FD, mnt: string): string
{
	if(fd == nil)
		return "no 9P connection";
	if(sys->mount(fd, nil, mnt, Sys->MREPL|Sys->MCREATE, nil) < 0)
		return sys->sprint("cannot mount on %s: %r", mnt);
	return nil;
}

ask(mnt: string, req: string): (string, string)
{
	fd := sys->open(mnt+"/ask", Sys->ORDWR);
	if(fd == nil)
		return ("", sys->sprint("cannot open %s/ask: %r", mnt));

	a := array of byte (req+"\n");
	for(off := 0; off < len a; ){
		n := sys->write(fd, a[off:], len a - off);
		if(n <= 0)
			return ("", sys->sprint("write ask: %r"));
		off += n;
	}
	if(sys->seek(fd, big 0, Sys->SEEKSTART) < big 0)
		return ("", sys->sprint("seek ask: %r"));

	bio := bufio->fopen(fd, Bufio->OREAD);
	if(bio == nil)
		return ("", sys->sprint("bufio: %r"));
	line := bio.gets('\n');
	if(line == nil)
		return ("", "no reply from llm9p");
	if(len line > 0 && line[len line-1] == '\n')
		line = line[0:len line-1];
	(nil, toks) := sys->tokenize(line, " \t");
	if(toks == nil || tl toks == nil)
		return ("", "bad reply header: "+line);
	status := hd toks;
	n := int hd tl toks;
	if(n < 0)
		return ("", "bad reply length in: "+line);

	body := array[n] of byte;
	got := 0;
	while(got < n){
		k := bio.read(body[got:], n - got);
		if(k <= 0)
			return ("", sys->sprint("short reply (%d of %d)", got, n));
		got += k;
	}
	bio.close();
	if(status == "ok")
		return (string body, nil);
	return ("", string body);
}

readfile(mnt: string, name: string): (string, string)
{
	fd := sys->open(mnt+"/"+name, Sys->OREAD);
	if(fd == nil)
		return ("", sys->sprint("cannot open %s/%s: %r", mnt, name));
	bio := bufio->fopen(fd, Bufio->OREAD);
	if(bio == nil)
		return ("", sys->sprint("bufio: %r"));
	s := "";
	buf := array[8192] of byte;
	for(;;){
		n := bio.read(buf, len buf);
		if(n < 0)
			return ("", sys->sprint("read %s: %r", name));
		if(n == 0)
			break;
		s += string buf[0:n];
	}
	bio.close();
	return (s, nil);
}
