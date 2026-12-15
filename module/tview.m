#
# tview: a character-cell widget library for Inferno, in the spirit of
# rivo/tview for Go.  Primitives draw through Draw into a window; the
# screen is a grid of cells, so layout, borders, focus and scrolling all
# work in character units.
#
# Primitives: Box (background, border, title, padding), Text, TextView
# (tags, word wrap, scrolling), List, InputField, Button, Checkbox,
# DropDown, Form, Flex, Grid, Pages, Modal, Frame, Table, TextArea and
# TreeView.  Containers hold ref Widgets; the Application routes keys and
# mouse events along the focus chain.
#
# Notes:
#  - ANSI text is parsed as UTF-8 runes; SGR codes become style tags and DEC
#    Special Graphics (ESC ( 0) becomes Unicode box-drawing characters.
#  - Image samples 24-bit colour into upper-half blocks; no dithering is
#    needed because Draw has true colour.
#  - Callbacks are function references, not closures: state lives in the
#    widget's data reference or in module globals.
#
# A widget is a ref Widget.  Common settings are methods on Widget;
# widget-specific state and operations hang off the data reference that
# mk*() installs (w.ld, w.input, w.form, ...).
#
# Setters do not redraw.  The Application redraws after every event.
# A goroutine that changes state should wrap the change with
# Application.queueupdate().
#
Tview: module
{
	PATH:	con "/dis/lib/tview.dis";

	init:	fn();

	# Colours are 0xRRGGBB; Default asks for the style's own default.
	Default:	con -1;
	Black:		con 16r000000;
	Maroon:		con 16r800000;
	Green:		con 16r008000;
	Olive:		con 16r808000;
	Navy:		con 16r000080;
	Purple:		con 16r800080;
	Teal:		con 16r008080;
	Silver:		con 16rC0C0C0;
	Grey:		con 16r808080;
	Red:		con 16rFF0000;
	Lime:		con 16r00FF00;
	Yellow:		con 16rFFFF00;
	Blue:		con 16r0000FF;
	Fuchsia:	con 16rFF00FF;
	Aqua:		con 16r00FFFF;
	White:		con 16rFFFFFF;

	# Text attributes, OR them together in Style.attr.
	AttrNone:		con 0;
	AttrBold:		con 1;
	AttrUnderline:		con 2;
	AttrReverse:		con 4;
	AttrItalic:		con 8;

	# Horizontal and vertical alignment.
	AlignLeft:	con 0;
	AlignCenter:	con 1;
	AlignRight:	con 2;
	AlignTop:	con 3;
	AlignMiddle:	con 4;
	AlignBottom:	con 5;

	# Border sides, OR them together.
	BorderNone:	con 0;
	BorderLeft:	con 1;
	BorderRight:	con 2;
	BorderTop:	con 4;
	BorderBottom:	con 8;
	BorderAll:	con 15;

	# Mouse actions passed to Widget.mouse and mouse callbacks.
	MouseMove:		con 0;
	MouseLeftDown:		con 1;
	MouseLeftUp:		con 2;
	MouseLeftClick:		con 3;
	MouseLeftDoubleClick:	con 4;
	MouseMiddleDown:	con 5;
	MouseMiddleUp:		con 6;
	MouseMiddleClick:	con 7;
	MouseMiddleDoubleClick:	con 8;
	MouseRightDown:		con 9;
	MouseRightUp:		con 10;
	MouseRightClick:	con 11;
	MouseRightDoubleClick:	con 12;
	MouseScrollUp:		con 13;
	MouseScrollDown:	con 14;
	MouseScrollLeft:	con 15;
	MouseScrollRight:	con 16;

	# Widget kinds.
	KBox:		con 0;
	KText:		con 1;
	KTextView:	con 2;
	KList:		con 3;
	KInputField:	con 4;
	KButton:	con 5;
	KCheckbox:	con 6;
	KDropDown:	con 7;
	KForm:		con 8;
	KFlex:		con 9;
	KGrid:		con 10;
	KPages:		con 11;
	KModal:		con 12;
	KFrame:		con 13;
	KTable:		con 14;
	KTextArea:	con 15;
	KTreeView:	con 16;
	KImage:		con 17;

	# Default colours for the primitives.  getstyles() returns the
	# current theme; change fields and call setstyles() to replace it.
	Styles: adt
	{
		background:	int;
		foreground:	int;
		border:		int;
		focusborder:	int;
		title:		int;
		primarytext:	int;
		secondarytext:	int;
		tertiarytext:	int;
		inversetext:	int;
		selectionbg:	int;
		selectionfg:	int;
		contrastbg:	int;
		graphics:	int;
	};

	getstyles:	fn(): Styles;
	setstyles:	fn(s: Styles);
	settabsize:	fn(n: int);
	gettabsize:	fn(): int;

	# Image dithering modes (stored; Draw is true colour).
	DitheringNone:			con 0;
	DitheringFloydSteinberg:	con 1;
	TrueColor:			con 16777216;

	# An event injected with QueueEvent.
	Event: adt
	{
		kind:	int;	# EventKey or EventMouse
		key:	int;
		x:	int;
		y:	int;
		buttons:	int;
	};

	EventKey:	con 0;
	EventMouse:	con 1;

	# A foreground/background/attribute triple.
	Style: adt
	{
		fg:	int;
		bg:	int;
		attr:	int;
	};

	# One character cell.
	Cell: adt
	{
		r:	int;
		st:	Style;
	};

	# A clickable region of a TextView; line/column are rune offsets
	# into the displayed (wrapped) text.
	Region: adt
	{
		id:		string;
		startline:	int;
		startcol:	int;
		endline:	int;
		endcol:	int;
	};

	# The character-cell screen.  init() sizes the cell buffer; attach()
	# gives it an image and font to paint through.  With no image the
	# screen still maintains its cells, which is what the unit tests use.
	TvScreen: adt
	{
		disp:	ref Draw->Display;
		img:	ref Draw->Image;
		font:	ref Draw->Font;
		cw:	int;		# cell width in pixels
		ch:	int;		# cell height in pixels
		cols:	int;
		rows:	int;
		cells:	array of Cell;
		cx:	int;		# cursor cell
		cy:	int;
		curon:	int;

		init:	fn(s: self ref TvScreen, cols, rows, cw, ch: int): int;
		attach:	fn(s: self ref TvScreen, d: ref Draw->Display, i: ref Draw->Image, f: ref Draw->Font);
		resize:	fn(s: self ref TvScreen, cols, rows: int);
		clear:	fn(s: self ref TvScreen);
		clearstyle:	fn(s: self ref TvScreen, st: Style);
		setcell:	fn(s: self ref TvScreen, x, y, r: int, st: Style);
		getcell:	fn(s: self ref TvScreen, x, y: int): Cell;
		fill:	fn(s: self ref TvScreen, x, y, w, h: int, st: Style);
		# print draws text at x,y clipped to maxw cells (maxw <= 0: no clip
		# other than the screen edge).  It returns the number of cells used.
		print:	fn(s: self ref TvScreen, x, y: int, text: string, st: Style, maxw: int): int;
		flush:	fn(s: self ref TvScreen);
		setcursor:	fn(s: self ref TvScreen, x, y: int);
		hidecursor:	fn(s: self ref TvScreen);
	};

	# Per-widget text (Text and TextView).
	TextData: adt
	{
		text:		string;
		align:		int;
		color:		int;
		dynamiccolors:	int;
		wrap:		int;
		wordwrap:	int;
		scrollable:	int;
		offset:		int;		# first visible line
		cachew:		int;		# width the cache was built for
		cachetab:	int;		# tab size the cache was built for
		cachetext:	string;		# text the cache was built from
		lines:		array of string;	# wrapped lines, cached
		linecss:	array of array of Style;	# per-rune styles
		regions:	list of Region;
		changedfn:	ref fn(offset: int);
		selectable:	int;
		selstartline:	int;
		selstartcol:	int;
		selendline:	int;
		selendcol:	int;
		selecting:	int;
		selectionfg:	int;
		selectionbg:	int;
		selectionfn:	ref fn(text: string);
		trackend:	int;
		indicateoverflow:	int;
		regiontags:	int;
		lineregions:	array of array of string;
		highlights:	list of string;
		highlightfg:	int;
		highlightbg:	int;
		highlightedfn:	ref fn(added, removed: array of string);
		label:		string;
		labelwidth:	int;
		maxlines:	int;
		labelcolor:	int;
		width:		int;
		height:		int;
		disabled:	int;
		fieldbg:	int;
		textattr:	int;
		labelbg:	int;
		labelattr:	int;
		selattr:	int;
		togglehighlights:	int;
		donefn:		ref fn(key: int);

		settext:	fn(d: self ref TextData, text: string);
		gettext:	fn(d: self ref TextData): string;
		getselection:	fn(d: self ref TextData): string;
		setregions:	fn(d: self ref TextData, on: int);
		highlight:	fn(d: self ref TextData, ids: array of string);
		getregiontext:	fn(d: self ref TextData, id: string): string;
		getregions:	fn(d: self ref TextData): array of string;
		gethighlights:	fn(d: self ref TextData): array of string;
		write:		fn(d: self ref TextData, text: string);
		clear:		fn(d: self ref TextData);
		getoriginalcount:	fn(d: self ref TextData): int;
		getwrappedcount:	fn(d: self ref TextData): int;
		getscrolloffset:	fn(d: self ref TextData): int;
		scrolltohighlight:	fn(d: self ref TextData);
		setlabel:	fn(d: self ref TextData, label: string);
		getlabel:	fn(d: self ref TextData): string;
		setlabelwidth:	fn(d: self ref TextData, width: int);
		getlabelwidth:	fn(d: self ref TextData): int;
		setmaxlines:	fn(d: self ref TextData, n: int);
		setlabelcolor:	fn(d: self ref TextData, color: int);
		setdonefunc:	fn(d: self ref TextData, f: ref fn(key: int));
		setwidth:	fn(d: self ref TextData, width: int);
		setheight:	fn(d: self ref TextData, height: int);
		setdisabled:	fn(d: self ref TextData, on: int);
		getdisabled:	fn(d: self ref TextData): int;
		setformattributes:	fn(d: self ref TextData, labelwidth, labelcolor, boxbg, fieldtext, fieldbg: int);
		settextstyle:	fn(d: self ref TextData, st: Style);
		gettextstyle:	fn(d: self ref TextData): Style;
		setlabelstyle:	fn(d: self ref TextData, st: Style);
		getlabelstyle:	fn(d: self ref TextData): Style;
		setselectedstyle:	fn(d: self ref TextData, st: Style);
		getselectedstyle:	fn(d: self ref TextData): Style;
		setbackgroundcolor:	fn(d: self ref TextData, color: int);
		setchangedfunc:	fn(d: self ref TextData, f: ref fn(offset: int));
		setdynamiccolors:	fn(d: self ref TextData, on: int);
		setscrollable:	fn(d: self ref TextData, on: int);
		settextalign:	fn(d: self ref TextData, align: int);
		settextcolor:	fn(d: self ref TextData, color: int);
		setwrap:	fn(d: self ref TextData, on: int);
		setwordwrap:	fn(d: self ref TextData, on: int);
		settogglehighlights:	fn(d: self ref TextData, on: int);
		sethighlightedfunc:	fn(d: self ref TextData, f: ref fn(added, removed: array of string));
		setsize:	fn(d: self ref TextData, width, height: int);
		getfieldwidth:	fn(d: self ref TextData): int;
		getfieldheight:	fn(d: self ref TextData): int;
		getoriginallinecount:	fn(d: self ref TextData): int;
		getwrappedlinecount:	fn(d: self ref TextData): int;
		batchwriter:	fn(d: self ref TextData): ref BatchWriter;
	};

	# List widget state.
	ListData: adt
	{
		items:		array of string;
		secondary:	array of string;
		shortcuts:	array of int;
		selected:	array of int;	# 1 if item is selected (multi-select)
		itemselected:	array of ref fn();
		mainattr:	int;
		secondaryattr:	int;
		shortcutattr:	int;
		selectedattr:	int;
		current:	int;
		offset:		int;
		maincolor:	int;
		secondarycolor:	int;
		shortcutcolor:	int;
		selectedcolor:	int;
		selectedbg:	int;
		showsecondary:	int;
		wrap:		int;
		wraparound:	int;
		mainstyletags:	int;
		secondarystyletags:	int;
		selectedfocusonly:	int;
		highlightfullline:	int;
		changedfn:	ref fn(index: int, main, secondary: string);
		selectedfn:	ref fn(index: int, main, secondary: string);
		donefn:		ref fn(key: int);

		add:		fn(d: self ref ListData, main, secondary: string, shortcut: int);
		clear:		fn(d: self ref ListData);
		count:		fn(d: self ref ListData): int;
		setcurrent:	fn(d: self ref ListData, index: int);
		getcurrent:	fn(d: self ref ListData): int;
		gettext:	fn(d: self ref ListData, index: int): (string, string);
		setcolors:	fn(d: self ref ListData, main, secondary, shortcut, selectedfg, selectedbg: int);
		setoffset:	fn(d: self ref ListData, offset: int);
		getoffset:	fn(d: self ref ListData): int;
		setsecondarytext:	fn(d: self ref ListData, on: int);
		setwrap:	fn(d: self ref ListData, on: int);
		setwraparound:	fn(d: self ref ListData, on: int);
		removeitem:	fn(d: self ref ListData, index: int);
		getcount:	fn(d: self ref ListData): int;
		setusestyletags:	fn(d: self ref ListData, main, secondary: int);
		setselectedfocusonly:	fn(d: self ref ListData, on: int);
		sethighlightfullline:	fn(d: self ref ListData, on: int);
		insertitem:	fn(d: self ref ListData, index: int, main, secondary: string, shortcut: int);
		setitemtext:	fn(d: self ref ListData, index: int, main, secondary: string);
		finditems:	fn(d: self ref ListData, text: string): array of int;
		addselected:	fn(d: self ref ListData, main, secondary: string, shortcut: int, selected: ref fn());
		getselectedfunc:	fn(d: self ref ListData): ref fn(index: int, main, secondary: string);
		getitemselectedfunc:	fn(d: self ref ListData, index: int): ref fn();
		additem:	fn(d: self ref ListData, main, secondary: string, shortcut: int);
		getitemcount:	fn(d: self ref ListData): int;
		getitemtext:	fn(d: self ref ListData, index: int): (string, string);
		getcurrentitem:	fn(d: self ref ListData): int;
		setcurrentitem:	fn(d: self ref ListData, index: int);
		setselectedfunc:	fn(d: self ref ListData, f: ref fn(index: int, main, secondary: string));
		setchangedfunc:	fn(d: self ref ListData, f: ref fn(index: int, main, secondary: string));
		setdonefunc:	fn(d: self ref ListData, f: ref fn(key: int));
		getusestyletags:	fn(d: self ref ListData): (int, int);
		setmaintextcolor:	fn(d: self ref ListData, color: int);
		setsecondarytextcolor:	fn(d: self ref ListData, color: int);
		setshortcutcolor:	fn(d: self ref ListData, color: int);
		setselectedtextcolor:	fn(d: self ref ListData, color: int);
		setselectedbackgroundcolor:	fn(d: self ref ListData, color: int);
		setmaintextstyle:	fn(d: self ref ListData, st: Style);
		setsecondarytextstyle:	fn(d: self ref ListData, st: Style);
		setshortcutstyle:	fn(d: self ref ListData, st: Style);
		setselectedstyle:	fn(d: self ref ListData, st: Style);
		showsecondarytext:	fn(d: self ref ListData, on: int);
	};

	# InputField state.
	InputData: adt
	{
		text:		string;
		label:		string;
		placeholder:	string;
		fieldwidth:	int;
		cursor:		int;
		offset:		int;
		mask:		int;		# 0 for none
		disabled:	int;
		acceptfn:	ref fn(text: string, key: int): int;
		changedfn:	ref fn(text: string);
		donefn:		ref fn(key: int);
		suggestfn:	ref fn(text: string): array of string;
		acopen:		int;
		acindex:	int;
		acsugg:		array of string;
		labelcolor:	int;
		fieldfg:	int;
		fieldbg:	int;
		placeholdercolor:	int;
		labelbg:	int;
		labelattr:	int;
		fieldattr:	int;
		placeholderbg:	int;
		placeholderattr:	int;
		autocompletedfn:	ref fn(text: string);
		acbg:		Style;
		acmain:		Style;
		acselected:	Style;
		selstart:	int;
		selend:		int;
		acusetags:	int;
		labelwidth:	int;

		settext:	fn(d: self ref InputData, text: string);
		gettext:	fn(d: self ref InputData): string;
		setlabel:	fn(d: self ref InputData, label: string);
		setplaceholder:	fn(d: self ref InputData, text: string);
		setfieldwidth:	fn(d: self ref InputData, width: int);
		setmask:	fn(d: self ref InputData, mask: int);
		getfieldwidth:	fn(d: self ref InputData): int;
		getlabel:	fn(d: self ref InputData): string;
		setdisabled:	fn(d: self ref InputData, on: int);
		getdisabled:	fn(d: self ref InputData): int;
		setlabelcolor:	fn(d: self ref InputData, color: int);
		setfieldcolors:	fn(d: self ref InputData, fg, bg: int);
		setplaceholdertextcolor:	fn(d: self ref InputData, color: int);
		setlabelstyle:	fn(d: self ref InputData, st: Style);
		getlabelstyle:	fn(d: self ref InputData): Style;
		setfieldstyle:	fn(d: self ref InputData, st: Style);
		getfieldstyle:	fn(d: self ref InputData): Style;
		setplaceholderstyle:	fn(d: self ref InputData, st: Style);
		getplaceholderstyle:	fn(d: self ref InputData): Style;
		setautocompletestyles:	fn(d: self ref InputData, background, main, selected: Style);
		select:		fn(d: self ref InputData, start, end: int);
		setautocompleteusetags:	fn(d: self ref InputData, on: int);
		setformattributes:	fn(d: self ref InputData, labelwidth, labelcolor, boxbg, fieldtext, fieldbg: int);
		setlabelwidth:	fn(d: self ref InputData, width: int);
		setmaskcharacter:	fn(d: self ref InputData, mask: int);
		setfieldbackgroundcolor:	fn(d: self ref InputData, color: int);
		setfieldtextcolor:	fn(d: self ref InputData, color: int);
		setacceptancefunc:	fn(d: self ref InputData, f: ref fn(text: string, key: int): int);
		setchangedfunc:	fn(d: self ref InputData, f: ref fn(text: string));
		setdonefunc:	fn(d: self ref InputData, f: ref fn(key: int));
		setautocompletefunc:	fn(d: self ref InputData, f: ref fn(text: string): array of string);
		setautocompletedfunc:	fn(d: self ref InputData, f: ref fn(text: string));
		getfieldheight:	fn(d: self ref InputData): int;
	};

	# Button state.
	ButtonData: adt
	{
		label:		string;
		disabled:	int;
		labelcolor:	int;
		activatedfg:	int;
		activatedbg:	int;
		style:		Style;
		activatedstyle:	Style;
		disabledstyle:	Style;
		exitfn:		ref fn(key: int);
		selectedfn:	ref fn();

		setlabel:	fn(d: self ref ButtonData, label: string);
		getlabel:	fn(d: self ref ButtonData): string;
		setdisabled:	fn(d: self ref ButtonData, on: int);
		setlabelcolor:	fn(d: self ref ButtonData, color: int);
		setactivatedcolors:	fn(d: self ref ButtonData, fg, bg: int);
		setstyle:	fn(d: self ref ButtonData, st: Style);
		setactivatedstyle:	fn(d: self ref ButtonData, st: Style);
		setdisabledstyle:	fn(d: self ref ButtonData, st: Style);
		setexitfunc:	fn(d: self ref ButtonData, f: ref fn(key: int));
		setformattributes:	fn(d: self ref ButtonData, labelwidth, labelcolor, boxbg, fieldtext, fieldbg: int);
		getdisabled:	fn(d: self ref ButtonData): int;
		isdisabled:	fn(d: self ref ButtonData): int;
		setselectedfunc:	fn(d: self ref ButtonData, f: ref fn());
		setlabelcoloractivated:	fn(d: self ref ButtonData, color: int);
		setbackgroundcoloractivated:	fn(d: self ref ButtonData, color: int);
	};

	# Checkbox state.
	CheckboxData: adt
	{
		label:		string;
		checked:	int;
		checkedstring:	string;
		uncheckedstring:	string;
		labelcolor:	int;
		fieldfg:	int;
		fieldbg:	int;
		activatedbg:	int;
		disabled:	int;
		labelwidth:	int;
		labelbg:	int;
		labelattr:	int;
		checkedstyle:	Style;
		uncheckedstyle:	Style;
		activatedstyle:	Style;
		donefn:		ref fn(key: int);
		changedfn:	ref fn(checked: int);

		setlabel:	fn(d: self ref CheckboxData, label: string);
		setchecked:	fn(d: self ref CheckboxData, on: int);
		ischecked:	fn(d: self ref CheckboxData): int;
		getlabel:	fn(d: self ref CheckboxData): string;
		setcheckedstring:	fn(d: self ref CheckboxData, s: string);
		setuncheckedstring:	fn(d: self ref CheckboxData, s: string);
		setlabelcolor:	fn(d: self ref CheckboxData, color: int);
		setfieldcolors:	fn(d: self ref CheckboxData, fg, bg: int);
		setactivatedcolor:	fn(d: self ref CheckboxData, color: int);
		setdisabled:	fn(d: self ref CheckboxData, on: int);
		getdisabled:	fn(d: self ref CheckboxData): int;
		setformattributes:	fn(d: self ref CheckboxData, labelwidth, labelcolor, boxbg, fieldtext, fieldbg: int);
		setlabelwidth:	fn(d: self ref CheckboxData, width: int);
		setlabelstyle:	fn(d: self ref CheckboxData, st: Style);
		setuncheckedstyle:	fn(d: self ref CheckboxData, st: Style);
		setcheckedstyle:	fn(d: self ref CheckboxData, st: Style);
		setactivatedstyle:	fn(d: self ref CheckboxData, st: Style);
		setfieldbackgroundcolor:	fn(d: self ref CheckboxData, color: int);
		setfieldtextcolor:	fn(d: self ref CheckboxData, color: int);
		setchangedfunc:	fn(d: self ref CheckboxData, f: ref fn(checked: int));
		setdonefunc:	fn(d: self ref CheckboxData, f: ref fn(key: int));
		getfieldwidth:	fn(d: self ref CheckboxData): int;
		getfieldheight:	fn(d: self ref CheckboxData): int;
	};

	# DropDown state.  The open list is drawn as an overlay by the
	# Application after the widget tree.
	DropDownData: adt
	{
		options:	array of string;
		current:	int;
		prefix:		string;
		suffix:		string;
		open:		int;
		openindex:	int;		# highlighted item while open
		selectedfn:	ref fn(index: int, text: string);
		listbg:		int;
		listfg:		int;
		label:		string;
		labelcolor:	int;
		fieldfg:	int;
		fieldbg:	int;
		disabled:	int;
		currentprefix:	string;
		currentsuffix:	string;
		noselection:	string;
		fieldwidth:	int;
		labelwidth:	int;
		fieldattr:	int;
		focusedstyle:	Style;
		disabledstyle:	Style;
		prefixstyle:	Style;
		listitemstyle:	Style;
		listselectstyle:	Style;
		usestyletags:	int;
		donefn:		ref fn(key: int);

		setoptions:	fn(d: self ref DropDownData, options: array of string);
		setcurrent:	fn(d: self ref DropDownData, index: int);
		getcurrent:	fn(d: self ref DropDownData): int;
		setprefix:	fn(d: self ref DropDownData, prefix: string);
		setsuffix:	fn(d: self ref DropDownData, suffix: string);
		addoption:	fn(d: self ref DropDownData, option: string);
		removeoption:	fn(d: self ref DropDownData, index: int);
		getoptioncount:	fn(d: self ref DropDownData): int;
		isopen:		fn(d: self ref DropDownData): int;
		setlabel:	fn(d: self ref DropDownData, label: string);
		getlabel:	fn(d: self ref DropDownData): string;
		setfieldcolors:	fn(d: self ref DropDownData, fg, bg: int);
		setdisabled:	fn(d: self ref DropDownData, on: int);
		settextoptions:	fn(d: self ref DropDownData, prefix, suffix, currentprefix, currentsuffix, noselection: string);
		setformattributes:	fn(d: self ref DropDownData, labelwidth, labelcolor, boxbg, fieldtext, fieldbg: int);
		setfieldwidth:	fn(d: self ref DropDownData, width: int);
		getfieldwidth:	fn(d: self ref DropDownData): int;
		getfieldheight:	fn(d: self ref DropDownData): int;
		getcurrentoption:	fn(d: self ref DropDownData): int;
		setcurrentoption:	fn(d: self ref DropDownData, index: int);
		getdisabled:	fn(d: self ref DropDownData): int;
		setlabelcolor:	fn(d: self ref DropDownData, color: int);
		setlabelstyle:	fn(d: self ref DropDownData, st: Style);
		setlabelwidth:	fn(d: self ref DropDownData, width: int);
		setfieldbackgroundcolor:	fn(d: self ref DropDownData, color: int);
		setfieldtextcolor:	fn(d: self ref DropDownData, color: int);
		setfieldstyle:	fn(d: self ref DropDownData, st: Style);
		setfocusedstyle:	fn(d: self ref DropDownData, st: Style);
		setdisabledstyle:	fn(d: self ref DropDownData, st: Style);
		setprefixstyle:	fn(d: self ref DropDownData, st: Style);
		setprefixtextcolor:	fn(d: self ref DropDownData, color: int);
		setliststyles:	fn(d: self ref DropDownData, item, selected: Style);
		setusestyletags:	fn(d: self ref DropDownData, on: int);
		setdonefunc:	fn(d: self ref DropDownData, f: ref fn(key: int));
		setselectedfunc:	fn(d: self ref DropDownData, f: ref fn(index: int, text: string));
	};

	# Form state.  Items are parallel arrays; the label is drawn to the
	# left of the field.  A negative field height means "1 for simple
	# widgets, the rest of the form for the last item".
	FormData: adt
	{
		labels:		array of string;
		fields:		array of ref Widget;
		focused:	int;
		labelwidth:	int;
		itemheight:	array of int;
		buttons:	list of ref Widget;
		owner:		ref Widget;
		scroll:		int;
		horizontal:	int;
		itempadding:	int;
		submitfn:	ref fn();
		cancelfn:	ref fn();
		labelcolor:	int;
		fieldfg:	int;
		fieldbg:	int;
		fieldattr:	int;
		buttonsalign:	int;
		buttonbg:	int;
		buttonfg:	int;
		buttonstyle:	Style;
		buttonactivatedstyle:	Style;
		buttondisabledstyle:	Style;

		add:		fn(d: self ref FormData, label: string, w: ref Widget, height: int);
		addbutton:	fn(d: self ref FormData, label: string, selected: ref fn());
		addinputfield:	fn(d: self ref FormData, label: string, width: int, text: string, acceptance: ref fn(text: string, key: int): int): ref Widget;
		addpasswordfield:	fn(d: self ref FormData, label: string, width: int, text: string, acceptance: ref fn(text: string, key: int): int): ref Widget;
		addcheckbox:	fn(d: self ref FormData, label: string, checked: int, changed: ref fn(checked: int)): ref Widget;
		adddropdown:	fn(d: self ref FormData, label: string, options: array of string, selected: ref fn(index: int, text: string)): ref Widget;
		addtextview:	fn(d: self ref FormData, label, text: string, height: int): ref Widget;
		addtextarea:	fn(d: self ref FormData, label, text: string, height: int): ref Widget;
		removeitem:	fn(d: self ref FormData, index: int);
		sethorizontal:	fn(d: self ref FormData, on: int);
		setitempadding:	fn(d: self ref FormData, n: int);
		getitem:	fn(d: self ref FormData, index: int): ref Widget;
		getbuttoncount:	fn(d: self ref FormData): int;
		getbutton:	fn(d: self ref FormData, index: int): ref Widget;
		setfocus:	fn(d: self ref FormData, index: int);
		getfocusedindex:	fn(d: self ref FormData): int;
		setsubmitfunc:	fn(d: self ref FormData, f: ref fn());
		setcancelfunc:	fn(d: self ref FormData, f: ref fn());
		setlabelcolor:	fn(d: self ref FormData, color: int);
		setfieldtextcolor:	fn(d: self ref FormData, color: int);
		setfieldbackgroundcolor:	fn(d: self ref FormData, color: int);
		setfieldstyle:	fn(d: self ref FormData, st: Style);
		setbuttonsalign:	fn(d: self ref FormData, align: int);
		setbuttonbackgroundcolor:	fn(d: self ref FormData, color: int);
		setbuttontextcolor:	fn(d: self ref FormData, color: int);
		setbuttonstyle:	fn(d: self ref FormData, st: Style);
		setbuttonactivatedstyle:	fn(d: self ref FormData, st: Style);
		setbuttondisabledstyle:	fn(d: self ref FormData, st: Style);
		getbuttonindex:	fn(d: self ref FormData, label: string): int;
		getformitembylabel:	fn(d: self ref FormData, label: string): ref Widget;
		getformitemindex:	fn(d: self ref FormData, label: string): int;
		addformitem:	fn(d: self ref FormData, w: ref Widget, label: string);
		addimage:	fn(d: self ref FormData, label: string, img: ref Draw->Image, width, height, colors: int);
		clearbuttons:	fn(d: self ref FormData);
		getfocuseditemindex:	fn(d: self ref FormData): int;
		getformitem:	fn(d: self ref FormData, index: int): ref Widget;
		getformitemcount:	fn(d: self ref FormData): int;
		removebutton:	fn(d: self ref FormData, index: int);
		removeformitem:	fn(d: self ref FormData, index: int);
		clear:		fn(d: self ref FormData);
		count:		fn(d: self ref FormData): int;
	};

	# Flex state.
	FlexData: adt
	{
		direction:	int;		# 0: one item per row, 1: one per column
		fullscreen:	int;
		owner:		ref Widget;

		add:		fn(d: self ref FlexData, item: ref Widget, fixedsize, proportion, focus: int);
		remove:		fn(d: self ref FlexData, item: ref Widget);
		count:		fn(d: self ref FlexData): int;
		setdirection:	fn(d: self ref FlexData, direction: int);
		setfullscreen:	fn(d: self ref FlexData, on: int);
		getitem:	fn(d: self ref FlexData, index: int): ref Widget;
		clear:		fn(d: self ref FlexData);
		resizeitem:	fn(d: self ref FlexData, index, fixedsize, proportion: int);
		additem:	fn(d: self ref FlexData, item: ref Widget, fixedsize, proportion, focus: int);
		removeitem:	fn(d: self ref FlexData, item: ref Widget);
		getitemcount:	fn(d: self ref FlexData): int;
	};

	# Grid state.
	GridData: adt
	{
		rows:		array of int;
		columns:	array of int;
		gaprows:	int;
		gapcols:	int;
		minwidth:	int;
		minheight:	int;
		rowoffset:	int;
		coloffset:	int;
		borders:	int;
		bordercolor:	int;
		owner:		ref Widget;

		add:		fn(d: self ref GridData, item: ref Widget, row, column, rowspan, colspan, minw, minh, focus: int);
		count:		fn(d: self ref GridData): int;
		setoffset:	fn(d: self ref GridData, row, column: int);
		getoffset:	fn(d: self ref GridData): (int, int);
		removeitem:	fn(d: self ref GridData, item: ref Widget);
		clear:		fn(d: self ref GridData);
		setgap:		fn(d: self ref GridData, rows, columns: int);
		setminsize:	fn(d: self ref GridData, width, height: int);
		setborders:	fn(d: self ref GridData, on, color: int);
		getitem:	fn(d: self ref GridData, index: int): ref Widget;
		additem:	fn(d: self ref GridData, item: ref Widget, row, column, rowspan, colspan, minw, minh, focus: int);
		setborderscolor:	fn(d: self ref GridData, color: int);
		setcolumns:	fn(d: self ref GridData, columns: array of int);
		setrows:	fn(d: self ref GridData, rows: array of int);
		setsize:	fn(d: self ref GridData, numrows, numcols, rowsize, colsize: int);
	};

	# Pages state.
	PagesData: adt
	{
		current:	string;
		owner:		ref Widget;
		changedfn:	ref fn();

		add:		fn(d: self ref PagesData, name: string, page: ref Widget);
		addpage:	fn(d: self ref PagesData, name: string, page: ref Widget, resize, visible: int);
		show:		fn(d: self ref PagesData, name: string);
		hide:		fn(d: self ref PagesData, name: string, hidden: int);
		remove:		fn(d: self ref PagesData, name: string);
		getcurrent:	fn(d: self ref PagesData): string;
		count:		fn(d: self ref PagesData): int;
		names:		fn(d: self ref PagesData): array of string;
		clear:		fn(d: self ref PagesData);
		haspage:	fn(d: self ref PagesData, name: string): int;
		switchto:	fn(d: self ref PagesData, name: string);
		getpage:	fn(d: self ref PagesData, name: string): ref Widget;
		front:		fn(d: self ref PagesData, name: string);
		back:		fn(d: self ref PagesData, name: string);
		getfront:	fn(d: self ref PagesData): ref Widget;
		setchangedfunc:	fn(d: self ref PagesData, f: ref fn());
		addandswitchtopage:	fn(d: self ref PagesData, name: string, page: ref Widget);
		getpagecount:	fn(d: self ref PagesData): int;
		getpagenames:	fn(d: self ref PagesData): array of string;
		hidepage:	fn(d: self ref PagesData, name: string);
		showpage:	fn(d: self ref PagesData, name: string);
		switchtopage:	fn(d: self ref PagesData, name: string);
		removepage:	fn(d: self ref PagesData, name: string);
		sendtofront:	fn(d: self ref PagesData, name: string);
		sendtoback:	fn(d: self ref PagesData, name: string);
		getfrontpage:	fn(d: self ref PagesData): ref Widget;
	};

	# Modal state.
	ModalData: adt
	{
		text:		string;
		buttons:	list of ref Widget;
		current:	int;
		background:	int;	# colour behind the modal frame
		textcolor:	int;
		buttonbg:	int;
		buttonfg:	int;
		buttonactivatedfg:	int;
		buttonactivatedbg:	int;
		content:	ref Widget;
		donefn:		ref fn(button: int, label: string);
		owner:		ref Widget;

		addbutton:	fn(d: self ref ModalData, label: string, selected: ref fn());
		addbuttons:	fn(d: self ref ModalData, labels: array of string);
		clear:		fn(d: self ref ModalData);
		settext:	fn(d: self ref ModalData, text: string);
		settextcolor:	fn(d: self ref ModalData, color: int);
		setbuttoncolors:	fn(d: self ref ModalData, bg, fg: int);
		setcontent:	fn(d: self ref ModalData, w: ref Widget);
		setfocus:	fn(d: self ref ModalData, index: int);
		setbuttonstyles:	fn(d: self ref ModalData, fg, bg, activatedfg, activatedbg: int);
		clearbuttons:	fn(d: self ref ModalData);
		setbackgroundcolor:	fn(d: self ref ModalData, color: int);
		setbuttonbackgroundcolor:	fn(d: self ref ModalData, color: int);
		setbuttontextcolor:	fn(d: self ref ModalData, color: int);
		setbuttonstyle:	fn(d: self ref ModalData, st: Style);
		setbuttonactivatedstyle:	fn(d: self ref ModalData, st: Style);
		setdonefunc:	fn(d: self ref ModalData, f: ref fn(button: int, label: string));
	};

	# A line of frame text.
	FrameText: adt
	{
		text:	string;
		align:	int;
		color:	int;
	};

	# Frame state.
	FrameData: adt
	{
		header:		ref Widget;
		footer:		ref Widget;
		content:	ref Widget;
		top:		int;
		bottom:		int;
		headerpad:	int;
		footerpad:	int;
		left:		int;
		right:		int;
		headertexts:	array of FrameText;
		footertexts:	array of FrameText;

		setheader:	fn(f: self ref FrameData, w: ref Widget);
		setfooter:	fn(f: self ref FrameData, w: ref Widget);
		setcontent:	fn(f: self ref FrameData, w: ref Widget);
		setprimitive:	fn(f: self ref FrameData, w: ref Widget);
		getprimitive:	fn(f: self ref FrameData): ref Widget;
		setcontenttext:	fn(f: self ref FrameData, text: string);
		clear:		fn(f: self ref FrameData);
		setborders:	fn(f: self ref FrameData, top, bottom, headerpad, footerpad, left, right: int);
		addtext:	fn(f: self ref FrameData, text: string, header: int, align, color: int);
	};

	# Extra per-cell style, kept beside the text/colour/alignment arrays.
	CellExtra: adt
	{
		background:	int;
		attributes:	int;
		selectable:	int;
		transparent:	int;
		selectedstyle:	Style;
		maxwidth:	int;
		clickedfn:	ref fn(): int;
		reference:	string;
		lastx:		int;
		lasty:		int;
		lastwidth:	int;
	};

	# Table state.
	TableData: adt
	{
		cells:		array of array of string;
		colors:		array of array of int;
		aligns:		array of array of int;
		expansion:	array of array of int;
		row:		int;		# selected cell
		column:		int;
		offsetrow:	int;
		offsetcol:	int;
		fixedrows:	int;
		fixedcols:	int;
		borders:	int;
		bordercolor:	int;
		separator:	int;
		selectable:	int;
		cellcolor:	int;
		selectedfg:	int;
		selectedbg:	int;
		selectedattr:	int;
		cellchangedfn:	ref fn(row, column: int): (string, int, int, int);
		selectionfn:	ref fn(row, column: int);
		selectedfn:	ref fn(row, column: int);
		donefn:		ref fn(key: int);
		rowsselectable:	int;
		colsselectable:	int;
		wrapvertical:	int;
		wraphorizontal:	int;
		rangesel:	int;
		selr1:		int;
		selc1:		int;
		selr2:		int;
		selc2:		int;
		selecting:	int;
		extras:		array of array of CellExtra;
		evaluateallrows:	int;
		visible_rows:	int;

		setcell:	fn(d: self ref TableData, row, column: int, text: string, color, align: int);
		setcells:	fn(d: self ref TableData, cells: array of array of string);
		getcell:	fn(d: self ref TableData, row, column: int): string;
		rowcount:	fn(d: self ref TableData): int;
		columncount:	fn(d: self ref TableData): int;
		clear:		fn(d: self ref TableData);
		selectcell:	fn(d: self ref TableData, row, column: int);
		setborders:	fn(d: self ref TableData, on, color: int);
		setfixed:	fn(d: self ref TableData, rows, columns: int);
		setselectable:	fn(d: self ref TableData, on: int);
		setseparator:	fn(d: self ref TableData, color: int);
		setexpansion:	fn(d: self ref TableData, row, column, expansion: int);
		setoffset:	fn(d: self ref TableData, row, column: int);
		scrolltobeginning:	fn(d: self ref TableData);
		scrolltoend:	fn(d: self ref TableData, visiblerows: int);
		insertrow:	fn(d: self ref TableData, row: int, cells: array of string);
		removerow:	fn(d: self ref TableData, row: int);
		insertcolumn:	fn(d: self ref TableData, column: int, cells: array of string);
		removecolumn:	fn(d: self ref TableData, column: int);
		getoffset:	fn(d: self ref TableData): (int, int);
		setselectablemodes:	fn(d: self ref TableData, rows, columns: int);
		getselectable:	fn(d: self ref TableData): (int, int);
		setwrapselection:	fn(d: self ref TableData, vertical, horizontal: int);
		selectrange:	fn(d: self ref TableData, r1, c1, r2, c2: int);
		getselectionrange:	fn(d: self ref TableData): (int, int, int, int);
		getselection:	fn(d: self ref TableData): (int, int);
		clearselection:	fn(d: self ref TableData);
		cellat:		fn(d: self ref TableData, row, column: int): ref TableCell;
		setevaluateallrows:	fn(d: self ref TableData, on: int);
		getevaluateallrows:	fn(d: self ref TableData): int;
		setselectedstyle:	fn(d: self ref TableData, st: Style);
		getselectedstyle:	fn(d: self ref TableData): Style;
		getrowcount:	fn(d: self ref TableData): int;
		getcolumncount:	fn(d: self ref TableData): int;
		select:		fn(d: self ref TableData, row, column: int);
		setborderscolor:	fn(d: self ref TableData, color: int);
		setcellsimple:	fn(d: self ref TableData, row, column: int, text: string);
		setcontent:	fn(d: self ref TableData, f: ref fn(row, column: int): (string, int, int, int));
		setdonefunc:	fn(d: self ref TableData, f: ref fn(key: int));
		setselectedfunc:	fn(d: self ref TableData, f: ref fn(row, column: int));
		setselectionchangedfunc:	fn(d: self ref TableData, f: ref fn(row, column: int));
	};

	# The TextArea's undo stack.  snapshots of text and cursor.
	UndoData: adt
	{
		texts:	array of string;
		rows:	array of int;
		cols:	array of int;
		n:	int;
		pos:	int;
	};

	# Multi-line text editor state.
	TextAreaData: adt
	{
		text:		string;
		label:		string;
		row:		int;
		column:		int;
		offsetrow:	int;
		offsetcol:	int;
		fieldwidth:	int;
		acceptfn:	ref fn(text: string, key: int): int;
		changedfn:	ref fn(text: string);
		donefn:		ref fn(key: int);
		selrow:		int;
		selcol:		int;
		selecting:	int;
		selectfg:	int;
		selectbg:	int;
		undostack:	ref UndoData;
		wrap:		int;
		wordwrap:	int;
		maxlength:	int;
		copyfn:		ref fn(text: string);
		pastefn:	ref fn(): string;
		labelwidth:	int;
		placeholder:	string;
		labelcolor:	int;
		placeholdercolor:	int;
		textcolor:	int;
		width:		int;
		height:		int;
		disabled:	int;
		fieldbg:	int;
		textattr:	int;
		labelbg:	int;
		labelattr:	int;
		selattr:	int;
		placeholderbg:	int;
		placeholderattr:	int;
		movedfn:	ref fn();

		settext:	fn(d: self ref TextAreaData, text: string);
		gettext:	fn(d: self ref TextAreaData): string;
		getselection:	fn(d: self ref TextAreaData): string;
		hasselection:	fn(d: self ref TextAreaData): int;
		selectall:	fn(d: self ref TextAreaData);
		undo:		fn(d: self ref TextAreaData);
		redo:		fn(d: self ref TextAreaData);
		getlength:	fn(d: self ref TextAreaData): int;
		gettextlength:	fn(d: self ref TextAreaData): int;
		getcursor:	fn(d: self ref TextAreaData): (int, int, int, int);
		select:		fn(d: self ref TextAreaData, start, end: int);
		replace:	fn(d: self ref TextAreaData, start, end: int, text: string);
		setwrap:	fn(d: self ref TextAreaData, on: int);
		setwordwrap:	fn(d: self ref TextAreaData, on: int);
		setmaxlength:	fn(d: self ref TextAreaData, n: int);
		setclipboard:	fn(d: self ref TextAreaData, copy: ref fn(text: string), pastefrom: ref fn(): string);
		getclipboardtext:	fn(d: self ref TextAreaData): string;
		setlabel:	fn(d: self ref TextAreaData, label: string);
		getlabel:	fn(d: self ref TextAreaData): string;
		setlabelwidth:	fn(d: self ref TextAreaData, width: int);
		getlabelwidth:	fn(d: self ref TextAreaData): int;
		setplaceholder:	fn(d: self ref TextAreaData, text: string);
		setlabelcolor:	fn(d: self ref TextAreaData, color: int);
		setplaceholdercolor:	fn(d: self ref TextAreaData, color: int);
		settextcolor:	fn(d: self ref TextAreaData, color: int);
		setwidth:	fn(d: self ref TextAreaData, width: int);
		setheight:	fn(d: self ref TextAreaData, height: int);
		setdisabled:	fn(d: self ref TextAreaData, on: int);
		getdisabled:	fn(d: self ref TextAreaData): int;
		setformattributes:	fn(d: self ref TextAreaData, labelwidth, labelcolor, boxbg, fieldtext, fieldbg: int);
		setlabelstyle:	fn(d: self ref TextAreaData, st: Style);
		getlabelstyle:	fn(d: self ref TextAreaData): Style;
		settextstyle:	fn(d: self ref TextAreaData, st: Style);
		gettextstyle:	fn(d: self ref TextAreaData): Style;
		setselectedstyle:	fn(d: self ref TextAreaData, st: Style);
		getselectedstyle:	fn(d: self ref TextAreaData): Style;
		setplaceholderstyle:	fn(d: self ref TextAreaData, st: Style);
		getplaceholderstyle:	fn(d: self ref TextAreaData): Style;
		setoffset:	fn(d: self ref TextAreaData, row, column: int);
		getoffset:	fn(d: self ref TextAreaData): (int, int);
		setsize:	fn(d: self ref TextAreaData, width, height: int);
		getfieldwidth:	fn(d: self ref TextAreaData): int;
		getfieldheight:	fn(d: self ref TextAreaData): int;
		setchangedfunc:	fn(d: self ref TextAreaData, f: ref fn(text: string));
		setmovedfunc:	fn(d: self ref TextAreaData, f: ref fn());
	};

	# A tree node.  Add children with add(); the tree draws and walks
	# the hierarchy itself.
	TreeNode: adt
	{
		text:		string;
		parent:		ref TreeNode;
		children:	list of ref TreeNode;
		expanded:	int;
		color:		int;
		selectable:	int;
		reference:	string;
		textstyle:	Style;
		selectedstyle:	Style;
		selectedfn:	ref fn(node: ref TreeNode);
		indent:		int;

		setindent:	fn(n: self ref TreeNode, indent: int);
		walk:		fn(n: self ref TreeNode, callback: ref fn(node, parent: ref TreeNode): int): ref TreeNode;
		add:		fn(n: self ref TreeNode, text: string): ref TreeNode;
		gettext:	fn(n: self ref TreeNode): string;
		settext:	fn(n: self ref TreeNode, text: string);
		isexpanded:	fn(n: self ref TreeNode): int;
		expand:		fn(n: self ref TreeNode);
		collapse:	fn(n: self ref TreeNode);
		clearchildren:	fn(n: self ref TreeNode);
		childcount:	fn(n: self ref TreeNode): int;
		getlevel:	fn(n: self ref TreeNode): int;
		setcolor:	fn(n: self ref TreeNode, color: int);
		getcolor:	fn(n: self ref TreeNode): int;
		setselectable:	fn(n: self ref TreeNode, on: int);
		getselectable:	fn(n: self ref TreeNode): int;
		setreference:	fn(n: self ref TreeNode, reference: string);
		getreference:	fn(n: self ref TreeNode): string;
		settextstyle:	fn(n: self ref TreeNode, st: Style);
		gettextstyle:	fn(n: self ref TreeNode): Style;
		setselectedstyle:	fn(n: self ref TreeNode, st: Style);
		getselectedstyle:	fn(n: self ref TreeNode): Style;
		addchild:	fn(n: self ref TreeNode, text: string): ref TreeNode;
		getchildren:	fn(n: self ref TreeNode): list of ref TreeNode;
		setchildren:	fn(n: self ref TreeNode, children: list of ref TreeNode);
		removechild:	fn(n: self ref TreeNode, child: ref TreeNode);
		setexpanded:	fn(n: self ref TreeNode, on: int);
		expandall:	fn(n: self ref TreeNode, on: int);
		collapseall:	fn(n: self ref TreeNode);
		setselectedfunc:	fn(n: self ref TreeNode, f: ref fn(node: ref TreeNode));
		setselectedtextstyle:	fn(n: self ref TreeNode, st: Style);
		getselectedtextstyle:	fn(n: self ref TreeNode): Style;
	};

	# TreeView state.
	TreeData: adt
	{
		root:		ref TreeNode;
		current:	ref TreeNode;
		offset:		int;
		textcolor:	int;
		indicatorcolor:	int;
		selectedcolor:	int;
		selectedbg:	int;
		selectedfn:	ref fn(node: ref TreeNode);
		changedfn:	ref fn(node: ref TreeNode);
		indent:		int;
		graphics:	int;
		donefn:		ref fn(key: int);
		toplevel:	int;
		prefixes:	array of string;
		align:		int;

		setroot:	fn(d: self ref TreeData, text: string): ref TreeNode;
		addnode:	fn(d: self ref TreeData, parent: ref TreeNode, text: string): ref TreeNode;
		select:		fn(d: self ref TreeData, node: ref TreeNode);
		getcurrent:	fn(d: self ref TreeData): ref TreeNode;
		remove:		fn(d: self ref TreeData, node: ref TreeNode);
		count:		fn(d: self ref TreeData): int;
		setindent:	fn(d: self ref TreeData, n: int);
		setgraphics:	fn(d: self ref TreeData, on: int);
		clear:		fn(d: self ref TreeData);
		getroot:	fn(d: self ref TreeData): ref TreeNode;
		setcurrent:	fn(d: self ref TreeData, node: ref TreeNode);
		getnodecount:	fn(d: self ref TreeData): int;
		expandall:	fn(d: self ref TreeData, expanded: int);
		move:		fn(d: self ref TreeData, delta: int);
		getrowcount:	fn(d: self ref TreeData): int;
		getscrolloffset:	fn(d: self ref TreeData): int;
		setdonefunc:	fn(d: self ref TreeData, f: ref fn(key: int));
		getcurrentnode:	fn(d: self ref TreeData): ref TreeNode;
		setcurrentnode:	fn(d: self ref TreeData, node: ref TreeNode);
		setgraphicscolor:	fn(d: self ref TreeData, color: int);
		setselectedfunc:	fn(d: self ref TreeData, f: ref fn(node: ref TreeNode));
		setchangedfunc:	fn(d: self ref TreeData, f: ref fn(node: ref TreeNode));
		getselectedfunc:	fn(d: self ref TreeData): ref fn(node: ref TreeNode);
		settoplevel:	fn(d: self ref TreeData, level: int);
		setprefixes:	fn(d: self ref TreeData, prefixes: array of string);
		setalign:	fn(d: self ref TreeData, on: int);
		getpath:	fn(d: self ref TreeData, node: ref TreeNode): string;
	};

	# Image state.  The source image is sampled into upper-half-block
	# characters: the foreground is the top pixel of a cell, the
	# background the bottom pixel.
	ImageData: adt
	{
		img:		ref Draw->Image;
		colors:		int;
		width:		int;	# cells; 0 = auto, negative = percent
		height:		int;
		aspect:		int;	# cell width/height, scaled by 1000
		alignh:		int;
		alignv:		int;
		label:		string;
		labelwidth:	int;
		dithering:	int;
		labelcolor:	int;
		labelbg:	int;
		labelattr:	int;
		disabled:	int;

		setcolors:	fn(d: self ref ImageData, colors: int);
		getcolors:	fn(d: self ref ImageData): int;
		setdithering:	fn(d: self ref ImageData, mode: int);
		getdithering:	fn(d: self ref ImageData): int;
		setimage:	fn(d: self ref ImageData, img: ref Draw->Image);
		setsize:	fn(d: self ref ImageData, width, height: int);
		setalign:	fn(d: self ref ImageData, alignh, alignv: int);
		setaspectratio:	fn(d: self ref ImageData, ratio: real);
		setlabel:	fn(d: self ref ImageData, label: string);
		getlabel:	fn(d: self ref ImageData): string;
		setlabelwidth:	fn(d: self ref ImageData, width: int);
		setlabelstyle:	fn(d: self ref ImageData, st: Style);
		getlabelstyle:	fn(d: self ref ImageData): Style;
		setdisabled:	fn(d: self ref ImageData, on: int);
		getdisabled:	fn(d: self ref ImageData): int;
		getfieldwidth:	fn(d: self ref ImageData): int;
		getfieldheight:	fn(d: self ref ImageData): int;
		setformattributes:	fn(d: self ref ImageData, labelwidth, labelcolor, boxbg, fieldtext, fieldbg: int);
	};

	# A writer which turns ANSI escape sequences into TextView style
	# tags.  Text written with write() is appended to the widget's text.
	AnsiWriter: adt
	{
		tv:		ref Widget;
		out:		string;
		fg:		int;
		bg:		int;
		attr:		int;
		state:		int;
		param:		string;
		altcharset:	int;

		write:		fn(a: self ref AnsiWriter, s: string): int;
		gettext:	fn(a: self ref AnsiWriter): string;
		reset:		fn(a: self ref AnsiWriter);
	};

	# A batch writer appends raw text to a TextView; the Application
	# redraws after the event rather than on every write.
	BatchWriter: adt
	{
		d:	ref TextData;

		write:	fn(b: self ref BatchWriter, s: string): int;
	};

	# A TableCell is a view of one cell; its setters write through to the
	# table's arrays.
	TableCell: adt
	{
		t:	ref TableData;
		row:	int;
		column:	int;

		settext:	fn(c: self ref TableCell, text: string);
		gettext:	fn(c: self ref TableCell): string;
		setcolor:	fn(c: self ref TableCell, color: int);
		getcolor:	fn(c: self ref TableCell): int;
		setbackground:	fn(c: self ref TableCell, color: int);
		getbackground:	fn(c: self ref TableCell): int;
		setattributes:	fn(c: self ref TableCell, attr: int);
		getattributes:	fn(c: self ref TableCell): int;
		setalign:	fn(c: self ref TableCell, align: int);
		getalign:	fn(c: self ref TableCell): int;
		setexpansion:	fn(c: self ref TableCell, expansion: int);
		getexpansion:	fn(c: self ref TableCell): int;
		setselectable:	fn(c: self ref TableCell, on: int);
		getselectable:	fn(c: self ref TableCell): int;
		settransparency:	fn(c: self ref TableCell, on: int);
		gettransparency:	fn(c: self ref TableCell): int;
		setstyle:	fn(c: self ref TableCell, st: Style);
		getstyle:	fn(c: self ref TableCell): Style;
		setbackgroundcolor:	fn(c: self ref TableCell, color: int);
		settextcolor:	fn(c: self ref TableCell, color: int);
		setselectedstyle:	fn(c: self ref TableCell, st: Style);
		getselectedstyle:	fn(c: self ref TableCell): Style;
		setmaxwidth:	fn(c: self ref TableCell, width: int);
		getmaxwidth:	fn(c: self ref TableCell): int;
		setclickedfunc:	fn(c: self ref TableCell, f: ref fn(): int);
		getclickedfunc:	fn(c: self ref TableCell): ref fn(): int;
		setreference:	fn(c: self ref TableCell, reference: string);
		getreference:	fn(c: self ref TableCell): string;
		getlastposition:	fn(c: self ref TableCell): (int, int, int);
	};

	# A primitive.  All state is public; use the setters below for the
	# common parts and the data references for widget-specific state.
	Widget: adt
	{
		kind:		int;
		x:		int;
		y:		int;
		width:		int;
		height:		int;
		innerx:		int;
		innery:		int;
		innerw:		int;
		innerh:		int;
		padl:		int;
		padt:		int;
		padr:		int;
		padb:		int;
		bg:		int;
		border:		int;
		borderstyle:	Style;
		title:		string;
		titlealign:	int;
		titlecolor:	int;
		focusedflag:	int;
		visible:	int;
		dontclear:	int;

		children:	list of ref Widget;

		# Flex/Grid layout information attached to each item.
		fixedsize:	int;
		proportion:	int;
		gx:		int;
		gy:		int;
		gw:		int;
		gh:		int;
		minw:		int;
		minh:		int;
		page:		string;
		pageresize:	int;
		focusitem:	int;

		focusfn:	ref fn();
		blurfn:		ref fn();
		inputcap:	ref fn(k: int): int;
		mousecap:	ref fn(action, buttons, x, y: int): int;
		pastefn:	ref fn(text: string);
		drawfn:		ref fn(w: ref Widget, s: ref TvScreen, x, y, width, height: int): (int, int, int, int);
		resizefn:	ref fn();
		contentresizefn:	ref fn();

		text:		ref TextData;
		ld:		ref ListData;
		input:		ref InputData;
		button:		ref ButtonData;
		checkbox:	ref CheckboxData;
		dropdown:	ref DropDownData;
		form:		ref FormData;
		flex:		ref FlexData;
		grid:		ref GridData;
		pages:		ref PagesData;
		modal:		ref ModalData;
		frame:		ref FrameData;
		table:		ref TableData;
		ta:		ref TextAreaData;
		tree:		ref TreeData;
		image:		ref ImageData;

		app:		ref Application;

		# Common setters (they return the widget for chaining).
		setrect:	fn(w: self ref Widget, x, y, width, height: int): ref Widget;
		setborder:	fn(w: self ref Widget, mask: int): ref Widget;
		settitle:	fn(w: self ref Widget, title: string): ref Widget;
		settitlealign:	fn(w: self ref Widget, align: int): ref Widget;
		settitlecolor:	fn(w: self ref Widget, color: int): ref Widget;
		setbg:		fn(w: self ref Widget, color: int): ref Widget;
		setborderstyle:	fn(w: self ref Widget, style: Style): ref Widget;
		setpadding:	fn(w: self ref Widget, top, bottom, left, right: int): ref Widget;
		setvisible:	fn(w: self ref Widget, on: int): ref Widget;
		setbackgroundcolor:	fn(w: self ref Widget, color: int): ref Widget;
		setbordercolor:	fn(w: self ref Widget, color: int): ref Widget;
		setborderattributes:	fn(w: self ref Widget, attr: int): ref Widget;
		setborderpadding:	fn(w: self ref Widget, top, bottom, left, right: int): ref Widget;
		setboxresizefunc:	fn(w: self ref Widget, f: ref fn()): ref Widget;
		getmousecapture:	fn(w: self ref Widget): ref fn(action, buttons, x, y: int): int;
		autocomplete:	fn(w: self ref Widget);
		setfocusfunc:	fn(w: self ref Widget, f: ref fn()): ref Widget;
		setblurfunc:	fn(w: self ref Widget, f: ref fn()): ref Widget;
		setinputcapture:	fn(w: self ref Widget, f: ref fn(k: int): int): ref Widget;
		getinputcapture:	fn(w: self ref Widget): ref fn(k: int): int;
		setmousecapture:	fn(w: self ref Widget, f: ref fn(action, buttons, x, y: int): int): ref Widget;
		setpastefunc:	fn(w: self ref Widget, f: ref fn(text: string)): ref Widget;
		setdrawfunc:	fn(w: self ref Widget, f: ref fn(w: ref Widget, s: ref TvScreen, x, y, width, height: int): (int, int, int, int)): ref Widget;
		getdrawfunc:	fn(w: self ref Widget): ref fn(w: ref Widget, s: ref TvScreen, x, y, width, height: int): (int, int, int, int);
		setresizefunc:	fn(w: self ref Widget, f: ref fn()): ref Widget;
		setcontentresizefunc:	fn(w: self ref Widget, f: ref fn()): ref Widget;

		getrect:	fn(w: self ref Widget): (int, int, int, int);
		getinnerrect:	fn(w: self ref Widget): (int, int, int, int);
		gettitle:	fn(w: self ref Widget): string;
		gettitlealign:	fn(w: self ref Widget): int;
		gettitlecolor:	fn(w: self ref Widget): int;
		getbg:		fn(w: self ref Widget): int;
		getbordercolor:	fn(w: self ref Widget): int;
		getborderstyle:	fn(w: self ref Widget): Style;
		getborderattributes:	fn(w: self ref Widget): int;
		getborderpadding:	fn(w: self ref Widget): (int, int, int, int);
		getbackgroundcolor:	fn(w: self ref Widget): int;
		inrect:		fn(w: self ref Widget, x, y: int): int;
		ininnerrect:	fn(w: self ref Widget, x, y: int): int;
		hasfocusnow:	fn(w: self ref Widget): int;
		touch:		fn(w: self ref Widget);

		draw:		fn(w: self ref Widget, s: ref TvScreen);
		handle:		fn(w: self ref Widget, key: int, setfocus: ref fn(p: ref Widget)): int;
		mouse:		fn(w: self ref Widget, action, buttons, x, y: int, setfocus: ref fn(p: ref Widget)): int;
		paste:		fn(w: self ref Widget, text: string): int;
		focusable:	fn(w: self ref Widget): int;
		isfocus:	fn(w: self ref Widget): int;
		focus:		fn(w: self ref Widget);
		blur:		fn(w: self ref Widget);
		hasfocus:	fn(w: self ref Widget): int;
		allowexit:	fn(w: self ref Widget, key: int): int;
		scrollto:	fn(w: self ref Widget, line: int);
		scrolltobeginning:	fn(w: self ref Widget);
		scrolltoend:	fn(w: self ref Widget);
	};

	# The application: window, screen, focus and event loop.
	Application: adt
	{
		root:		ref Widget;
		screen:		ref TvScreen;
		ctxt:		ref Draw->Context;
		wm:		ref Draw->Wmcontext;
		img:		ref Draw->Image;
		disp:		ref Draw->Display;
		font:		ref Draw->Font;
		focus:		ref Widget;
		updates:	chan of ref fn();
		stopch:		chan of int;
		mouseon:	int;
		bg:		int;
		fg:		int;
		running:	int;
		lastclick:	int;
		clickwidget:	ref Widget;
		presswidget:	ref Widget;
		buttons:	int;
		fullscreen:	int;
		pasteon:	int;
		lastx:		int;
		lasty:		int;
		title:		string;
		suspended:	int;
		events:		chan of ref Event;
		beforedraw:	ref fn(s: ref TvScreen);
		afterdraw:	ref fn(s: ref TvScreen);
		inputcap:	ref fn(k: int): int;
		mousecap:	ref fn(action, buttons, x, y: int): int;

		setroot:	fn(a: self ref Application, root: ref Widget, fullscreen: int);
		run:		fn(a: self ref Application, ctxt: ref Draw->Context): string;
		stop:		fn(a: self ref Application);
		draw:		fn(a: self ref Application);
		queueupdate:	fn(a: self ref Application, f: ref fn());
		setfocus:	fn(a: self ref Application, w: ref Widget);
		getfocus:	fn(a: self ref Application): ref Widget;
		enablemouse:	fn(a: self ref Application, on: int);
		enablepaste:	fn(a: self ref Application, on: int);
		paste:		fn(a: self ref Application, text: string);
		pastesnarf:	fn(a: self ref Application);
		queueupdatedraw:	fn(a: self ref Application, f: ref fn());
		setbeforedraw:	fn(a: self ref Application, f: ref fn(s: ref TvScreen));
		getbeforedraw:	fn(a: self ref Application): ref fn(s: ref TvScreen);
		setafterdraw:	fn(a: self ref Application, f: ref fn(s: ref TvScreen));
		getafterdraw:	fn(a: self ref Application): ref fn(s: ref TvScreen);
		setinputcapture:	fn(a: self ref Application, f: ref fn(k: int): int);
		getinputcapture:	fn(a: self ref Application): ref fn(k: int): int;
		setmousecapture:	fn(a: self ref Application, f: ref fn(action, buttons, x, y: int): int);
		getmousecapture:	fn(a: self ref Application): ref fn(action, buttons, x, y: int): int;
		settitle:	fn(a: self ref Application, title: string);
		gettitle:	fn(a: self ref Application): string;
		queueevent:	fn(a: self ref Application, ev: ref Event);
		setbeforedrawfunc:	fn(a: self ref Application, f: ref fn(s: ref TvScreen));
		getbeforedrawfunc:	fn(a: self ref Application): ref fn(s: ref TvScreen);
		setafterdrawfunc:	fn(a: self ref Application, f: ref fn(s: ref TvScreen));
		getafterdrawfunc:	fn(a: self ref Application): ref fn(s: ref TvScreen);
		resizetofullscreen:	fn(a: self ref Application);
		getscreen:	fn(a: self ref Application): ref TvScreen;
		setscreen:	fn(a: self ref Application, s: ref TvScreen);
		suspend:	fn(a: self ref Application, f: ref fn()): int;
		resume:		fn(a: self ref Application);
		forcedraw:	fn(a: self ref Application);
		sync:		fn(a: self ref Application);
		size:		fn(a: self ref Application): (int, int);
	};

	# Constructors.
	mkbox:		fn(): ref Widget;
	mktext:		fn(text: string): ref Widget;
	mktextview:	fn(text: string): ref Widget;
	mklist:		fn(): ref Widget;
	mkinputfield:	fn(): ref Widget;
	mkbutton:	fn(label: string): ref Widget;
	mkcheckbox:	fn(label: string, checked: int): ref Widget;
	mkdropdown:	fn(): ref Widget;
	mkform:		fn(): ref Widget;
	mkflex:		fn(direction: int): ref Widget;
	mkgrid:		fn(): ref Widget;
	mkpages:	fn(): ref Widget;
	mkmodal:	fn(): ref Widget;
	mkframe:	fn(): ref Widget;
	mktable:	fn(): ref Widget;
	mktextarea:	fn(): ref Widget;
	mktreeview:	fn(): ref Widget;
	mkimage:	fn(): ref Widget;
	mkansiwriter:	fn(tv: ref Widget): ref AnsiWriter;
	mkbatchwriter:	fn(tv: ref Widget): ref BatchWriter;
	mkapp:		fn(): ref Application;

	# Helpers.
	style:		fn(fg, bg, attr: int): Style;
	colorname:	fn(name: string): int;
	visiblewidth:	fn(text: string): int;
	truncate:	fn(text: string, width: int): string;
};

