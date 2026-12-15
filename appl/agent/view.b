implement AgentView;

#
# view - show agent transcripts and results with tview-limbo.
#
#   view [-d statedir] [-n name]
#
# The left pane lists the agents found under statedir (their directories
# hold transcript.jsonl and result); the right pane shows the selected
# agent's result and transcript and refreshes once a second.
#

include "sys.m";
	sys: Sys;

include "draw.m";

include "bufio.m";
	bufio: Bufio;
	Iobuf: import bufio;

include "readdir.m";
	readdir: Readdir;

include "tview.m";
	tview: Tview;
	Widget, Application, TextData, ListData, FlexData: import tview;

AgentView: module
{
	init:	fn(ctxt: ref Draw->Context, args: list of string);
};

app:	ref Application;
tv:	ref Widget;
listw:	ref Widget;
statedir := "/tmp/agents";
current: string;
watching := 1;

init(ctxt: ref Draw->Context, args: list of string)
{
	sys = load Sys Sys->PATH;
	bufio = load Bufio Bufio->PATH;
	if(bufio == nil){
		sys->fprint(sys->fildes(2), "view: cannot load %s: %r\n", Bufio->PATH);
		return;
	}
	readdir = load Readdir Readdir->PATH;
	if(readdir == nil){
		sys->fprint(sys->fildes(2), "view: cannot load %s: %r\n", Readdir->PATH);
		return;
	}
	tview = load Tview Tview->PATH;
	if(tview == nil){
		sys->fprint(sys->fildes(2), "view: cannot load %s: %r\n", Tview->PATH);
		return;
	}
	tview->init();

	want: string;
	textonly := 0;
	for(a := tl args; a != nil; a = tl a){
		s := hd a;
		if(s == "-t"){
			textonly = 1;
			continue;
		}
		if(s == "-d" && tl a != nil){
			statedir = hd tl a;
			a = tl a;
		}else if(s == "-n" && tl a != nil){
			want = hd tl a;
			a = tl a;
		}else
			statedir = s;
	}

	listw = tview->mklist();
	listw.setborder(tview->BorderAll).settitle("agents").settitlealign(tview->AlignCenter);
	tv = tview->mktextview("");
	tv.setborder(tview->BorderAll).settitle("output").settitlealign(tview->AlignCenter);
	tv.text.setscrollable(1);
	tv.text.setwrap(1);
	tv.text.setwordwrap(1);

	populate();
	listw.ld.setselectedfunc(selected);
	if(listw.ld.count() > 0){
		cur := 0;
		if(want != nil){
			for(i := 0; i < listw.ld.count(); i++){
				(m, nil) := listw.ld.gettext(i);
				if(m == want)
					cur = i;
			}
		}
		listw.ld.setcurrent(cur);
		(m, nil) := listw.ld.gettext(cur);
		selected(cur, m, "");
	}

	if(textonly){
		if(tv.text.gettext() != "")
			sys->print("%s", tv.text.gettext());
		return;
	}

	flex := tview->mkflex(1);
	flex.flex.add(listw, 24, 0, 0);
	flex.flex.add(tv, 0, 1, 0);

	app = tview->mkapp();
	app.setroot(flex, 1);
	app.setfocus(listw);
	if(ctxt == nil){
		# No window (headless emu): the same text, on stdout.
		sys->print("%s", tv.text.gettext());
		return;
	}
	spawn watch();
	{
		err := app.run(ctxt);
		watching = 0;
		if(err != nil)
			sys->fprint(sys->fildes(2), "view: %s\n", err);
	} exception {
	"*" =>
		watching = 0;
		# A display without Wmlib: still give the output.
		sys->print("%s", tv.text.gettext());
	}
}

# Agent state directories: those holding a transcript or a result.
populate()
{
	(listw.ld).clear();
	(d, n) := readdir->init(statedir, Readdir->NAME);
	if(d == nil){
		if(n < 0)
			sys->fprint(sys->fildes(2), "view: read %s: %r\n", statedir);
		return;
	}
	for(i := 0; i < len d; i++){
		name := d[i].name;
		if(name == "." || name == "..")
			continue;
		if((d[i].mode & Sys->DMDIR) == 0)
			continue;
		if(sys->stat(statedir+"/"+name+"/result").t0 >= 0 ||
		   sys->stat(statedir+"/"+name+"/transcript.jsonl").t0 >= 0)
			listw.ld.add(name, "", 0);
	}
}

selected(index: int, main, secondary: string)
{
	current = main;
	show();
}

show()
{
	if(current == nil)
		return;
	dir := statedir+"/"+current;
	res := slurp(dir+"/result");
	tr := slurp(dir+"/transcript.jsonl");
	body := "";
	if(res != nil)
		body += "RESULT\n"+res+"\n";
	if(tr != nil)
		body += "\nTRANSCRIPT\n"+tr;
	if(body == "")
		body = "(no result or transcript yet)\n";
	tv.text.settext(body);
	tv.settitle("output: "+current);
	tv.scrolltoend();
}

watch()
{
	for(; watching; ){
		sys->sleep(1000);
		if(app == nil)
			continue;
		app.queueupdate(show);
	}
}

slurp(path: string): string
{
	fd := sys->open(path, Sys->OREAD);
	if(fd == nil)
		return nil;
	b := bufio->fopen(fd, Bufio->OREAD);
	if(b == nil)
		return nil;
	s := "";
	buf := array[8192] of byte;
	for(;;){
		n := b.read(buf, len buf);
		if(n <= 0)
			break;
		s += string buf[0:n];
	}
	b.close();
	if(s == "")
		return nil;
	return s;
}
