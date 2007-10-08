Dat: module {
	# Qid types for panels
	# Qids are panelid(16bits) replid(8bits) type(8bits)
	Qdir,		# directory for panel
	Qdata,	# data file
	Qctl,		# attributes and ctl ops
	Qimage,	# scaled down image
	Qmax: con iota;

	mnt:		string;
	debug:	int;
	appl:		big;
	slash:	big;
	user:		string;

	srv:		ref Styxserver;
	evc:		chan of (int, string, string);	# pid, path, ev
	sys:	Sys;
	err:	Error;
	str:	String;
	names: Names;
	panels: Panels;
	styx: Styx;
	styxs: Styxservers;
	daytime: Daytime;
};
