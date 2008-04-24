# convenience library for o/mero applications

Panels: module {
	PATH: con "/dis/o/panel.dis";

	Panel: adt {
		id:	int;
		name: 	string;
		path:	string;
		cfd:	ref Sys->FD;
		dfd:	ref Sys->FD;
		rpid:	int;
		init:	fn(name: string): ref Panel;
		eventc:	fn(p: self ref Panel): chan of list of string;
		new:	fn(p: self ref Panel, name: string, id: int): ref Panel;
		newnamed:	fn(p: self ref Panel, name: string, id: int): ref Panel;
		ctl:	fn(p: self ref Panel, ctl: string): int;
		attrs:	fn(p: self ref Panel): ref Attrs;
		close:	fn(p: self ref Panel);
	};

	Attrs: adt {
		tag:	int;
		show:	int;
		col:	int;
		applid:	int;
		applpid:	int;
		clean:	int;
		font:	int;
		sel:	(int, int);
		mark:	int;
		scroll:	int;
		tab:	int;
		attrs:	list of list of string;	# list of other attrs
	};

	init:	fn();
	screens:	fn(): list of string;
	cols:	fn(scr: string): list of string;
	omero:	string;

};
