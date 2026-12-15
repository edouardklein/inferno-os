implement Tview;

#
# tview for Inferno: character-cell primitives drawn with Draw.
#
# The screen is a grid of Cell values.  Widgets lay themselves out in
# character units, draw into the grid, and the Application paints changed
# styles as runs of background and text pixels.
#

include "sys.m";
	sys: Sys;

include "draw.m";
	draw: Draw;
	Display, Image, Font, Rect, Point, Pointer, Context, Wmcontext, Screen, Chans: import draw;

include "keyboard.m";
	keyboard: Keyboard;

include "wmlib.m";
	wmlib: Wmlib;

include "tview.m";

# Default colours when a Style asks for Default.
DefFg:	con 16rD0D0D0;
DefBg:	con 16r000000;
DefBorder:	con 16r707070;
FocusBorder:	con 16rD0D0D0;
DefMain:	con 16rE0E0E0;
DefSecondary:	con 16r808080;
DefShortcut:	con 16r5FAFFF;
DefSelFg:	con 16rFFFFFF;
DefSelBg:	con 16r005080;
DefTitle:	con 16rFFFFFF;

# A border character set.
BorderChars: adt
{
	bh:	int;
	bv:	int;
	tleft:	int;
	tright:	int;
	bleft:	int;
	bright:	int;
};

single := BorderChars(16r2500, 16r2502, 16r250C, 16r2510, 16r2514, 16r2518);
double := BorderChars(16r2550, 16r2551, 16r2554, 16r2557, 16r255A, 16r255D);

Cached: adt
{
	d:	ref Display;
	rgb:	int;
	img:	ref Image;
};

cache:	array of Cached;
ncache:	int;

thestyles:	Styles;
stylesinit:	int;

init()
{
	if(sys == nil)
		sys = load Sys Sys->PATH;
	if(draw == nil)
		draw = load Draw Draw->PATH;
	if(cache == nil){
		cache = array[128] of Cached;
		ncache = 0;
	}
	if(!stylesinit){
		thestyles = Styles(DefBg, DefFg, DefBorder, FocusBorder, DefTitle,
			DefMain, DefSecondary, 16r606060, DefFg,
			DefSelBg, DefSelFg, 16r005080, 16r707070);
		stylesinit = 1;
	}
}

getstyles(): Styles
{
	init();
	return thestyles;
}

setstyles(s: Styles)
{
	init();
	thestyles = s;
}

# ---------------------------------------------------------------------------
# helpers

style(fg, bg, attr: int): Style
{
	return Style(fg, bg, attr);
}

samestyle(a, b: Style): int
{
	return a.fg == b.fg && a.bg == b.bg && a.attr == b.attr;
}

eqi(a, b: string): int
{
	if(len a != len b)
		return 0;
	for(i := 0; i < len a; i++){
		c := a[i];
		if(c >= 'A' && c <= 'Z')
			c += 'a' - 'A';
		d := b[i];
		if(d >= 'A' && d <= 'Z')
			d += 'a' - 'A';
		if(c != d)
			return 0;
	}
	return 1;
}

colorname(name: string): int
{
	case name {
	"black" => return Black;
	"maroon" or "darkred" => return Maroon;
	"green" or "darkgreen" => return Green;
	"olive" => return Olive;
	"navy" or "darkblue" => return Navy;
	"purple" => return Purple;
	"teal" => return Teal;
	"silver" or "lightgrey" or "lightgray" => return Silver;
	"grey" or "gray" => return Grey;
	"red" => return Red;
	"lime" => return Lime;
	"yellow" => return Yellow;
	"blue" => return Blue;
	"fuchsia" or "magenta" => return Fuchsia;
	"aqua" or "cyan" => return Aqua;
	"white" => return White;
	* =>
		if(len name > 0 && name[0] == '#')
			return hexcolor(name[1:]);
		return Default;
	}
}

hexcolor(s: string): int
{
	v := 0;
	for(i := 0; i < len s && i < 6; i++){
		c := s[i];
		d := 0;
		if(c >= '0' && c <= '9')
			d = c - '0';
		else if(c >= 'a' && c <= 'f')
			d = c - 'a' + 10;
		else if(c >= 'A' && c <= 'F')
			d = c - 'A' + 10;
		else
			return Default;
		v = (v << 4) | d;
	}
	return v;
}

colorimg(d: ref Display, rgb: int): ref Image
{
	if(d == nil)
		return nil;
	if(cache == nil)
		init();
	for(i := 0; i < ncache; i++)
		if(cache[i].d == d && cache[i].rgb == rgb)
			return cache[i].img;
	img := d.color((rgb << 8) | 16rFF);
	if(ncache < len cache){
		cache[ncache] = Cached(d, rgb, img);
		ncache++;
	}
	return img;
}

fgcolor(st: Style): int
{
	if(st.fg == Default)
		return thestyles.primarytext;
	return st.fg;
}

bgcolor(st: Style): int
{
	if(st.bg == Default)
		return thestyles.background;
	return st.bg;
}

visiblewidth(text: string): int
{
	return len text;
}

truncate(text: string, width: int): string
{
	if(width <= 0)
		return "";
	if(len text <= width)
		return text;
	return text[0:width];
}

# Does a string fit?  Returns the first width characters, appending an
# ellipsis when truncated.
ellipsis(text: string, width: int): string
{
	if(width <= 0)
		return "";
	if(len text <= width)
		return text;
	if(width == 1)
		return "…";
	e := "";
	e[len e] = 16r2026;
	return text[0:width-1] + e;
}

# Split text into lines on newlines.
splitlines(text: string): array of string
{
	n := 1;
	for(i := 0; i < len text; i++)
		if(text[i] == '\n')
			n++;
	lines := array[n] of string;
	start := 0;
	j := 0;
	for(i = 0; i < len text; i++){
		if(text[i] == '\n'){
			lines[j++] = text[start:i];
			start = i + 1;
		}
	}
	lines[j] = text[start:];
	return lines;
}

# ---------------------------------------------------------------------------
# TvScreen

TvScreen.init(s: self ref TvScreen, cols, rows, cw, ch: int): int
{
	s.disp = nil;
	s.img = nil;
	s.font = nil;
	if(cols < 0)
		cols = 0;
	if(rows < 0)
		rows = 0;
	if(cw < 1)
		cw = 1;
	if(ch < 1)
		ch = 1;
	s.cols = cols;
	s.rows = rows;
	s.cw = cw;
	s.ch = ch;
	s.cx = 0;
	s.cy = 0;
	s.curon = 0;
	s.cells = array[cols * rows] of Cell;
	s.clear();
	return 0;
}

TvScreen.attach(s: self ref TvScreen, d: ref Display, i: ref Image, f: ref Font)
{
	s.disp = d;
	s.img = i;
	s.font = f;
	if(f != nil){
		w := f.width("M");
		if(w < 1)
			w = 8;
		s.cw = w;
		if(f.height > 0)
			s.ch = f.height;
	}
}

TvScreen.resize(s: self ref TvScreen, cols, rows: int)
{
	if(cols < 0)
		cols = 0;
	if(rows < 0)
		rows = 0;
	if(cols == s.cols && rows == s.rows)
		return;
	n := array[cols * rows] of Cell;
	for(y := 0; y < rows && y < s.rows; y++)
		for(x := 0; x < cols && x < s.cols; x++)
			n[y * cols + x] = s.cells[y * s.cols + x];
	s.cols = cols;
	s.rows = rows;
	s.cells = n;
	s.clear();
}

TvScreen.clear(s: self ref TvScreen)
{
	s.clearstyle(Style(Default, Default, 0));
}

TvScreen.clearstyle(s: self ref TvScreen, st: Style)
{
	for(i := 0; i < len s.cells; i++){
		s.cells[i].r = ' ';
		s.cells[i].st = st;
	}
}

TvScreen.setcell(s: self ref TvScreen, x, y, r: int, st: Style)
{
	if(x < 0 || y < 0 || x >= s.cols || y >= s.rows)
		return;
	if(r < 32)
		r = ' ';
	s.cells[y * s.cols + x].r = r;
	s.cells[y * s.cols + x].st = st;
}

TvScreen.getcell(s: self ref TvScreen, x, y: int): Cell
{
	if(x < 0 || y < 0 || x >= s.cols || y >= s.rows)
		return Cell(' ', Style(Default, Default, 0));
	return s.cells[y * s.cols + x];
}

TvScreen.fill(s: self ref TvScreen, x, y, w, h: int, st: Style)
{
	if(x < 0){
		w += x;
		x = 0;
	}
	if(y < 0){
		h += y;
		y = 0;
	}
	if(x + w > s.cols)
		w = s.cols - x;
	if(y + h > s.rows)
		h = s.rows - y;
	for(j := y; j < y + h; j++)
		for(i := x; i < x + w; i++){
			c := s.cells[j * s.cols + i];
			c.r = ' ';
			c.st = st;
			s.cells[j * s.cols + i] = c;
		}
}

TvScreen.print(s: self ref TvScreen, x, y: int, text: string, st: Style, maxw: int): int
{
	if(y < 0 || y >= s.rows)
		return 0;
	n := 0;
	for(i := 0; i < len text; i++){
		if(maxw > 0 && n >= maxw)
			break;
		cx := x + n;
		if(cx >= 0 && cx < s.cols)
			s.setcell(cx, y, text[i], st);
		n++;
	}
	return n;
}

TvScreen.setcursor(s: self ref TvScreen, x, y: int)
{
	s.cx = x;
	s.cy = y;
	s.curon = 1;
}

TvScreen.hidecursor(s: self ref TvScreen)
{
	s.curon = 0;
}

TvScreen.flush(s: self ref TvScreen)
{
	if(s.img == nil || s.disp == nil || s.font == nil)
		return;
	img := s.img;
	d := s.disp;
	ox := img.r.min.x;
	oy := img.r.min.y;
	for(y := 0; y < s.rows; y++){
		x := 0;
		while(x < s.cols){
			st := s.cells[y * s.cols + x].st;
			x0 := x;
			buf := "";
			while(x < s.cols){
				c := s.cells[y * s.cols + x];
				if(!samestyle(c.st, st))
					break;
				r := c.r;
				if(r < 32)
					r = ' ';
				buf[len buf] = r;
				x++;
			}

			fg := fgcolor(st);
			bg := bgcolor(st);
			if(st.attr & AttrReverse)
				(fg, bg) = (bg, fg);

			dr := Rect((ox + x0 * s.cw, oy + y * s.ch),
				(ox + x * s.cw, oy + (y + 1) * s.ch));
			img.draw(dr, colorimg(d, bg), nil, (0, 0));

			# trailing blanks need no glyph
			n := len buf;
			while(n > 0 && buf[n-1] == ' ')
				n--;
			if(n > 0){
				fi := colorimg(d, fg);
				p := Point(ox + x0 * s.cw, oy + y * s.ch);
				img.text(p, fi, (0, 0), s.font, buf[0:n]);
				if(st.attr & AttrBold)
					img.text((p.x + 1, p.y), fi, (0, 0), s.font, buf[0:n]);
				if(st.attr & AttrUnderline){
					uy := oy + (y + 1) * s.ch - 2;
					img.draw(Rect((ox + x0 * s.cw, uy), (ox + x * s.cw, uy + 1)), fi, nil, (0, 0));
				}
			}

			# cursor: reverse the one cell
			if(s.curon && y == s.cy && s.cx >= x0 && s.cx < x){
				fi := colorimg(d, fgcolor(st));
				bi := colorimg(d, bgcolor(st));
				cp := ox + s.cx * s.cw;
				img.draw(Rect((cp, oy + y * s.ch), (cp + s.cw, oy + (y + 1) * s.ch)), fi, nil, (0, 0));
				c := s.cells[y * s.cols + s.cx];
				if(c.r >= 32 && c.r != ' '){
					cs := "";
					cs[len cs] = c.r;
					img.text((cp, oy + y * s.ch), bi, (0, 0), s.font, cs);
				}
			}
		}
	}
	img.flush(Draw->Flushnow);
}

# ---------------------------------------------------------------------------
# widget construction and common methods

mkbase(kind: int): ref Widget
{
	init();
	w := ref Widget;
	w.kind = kind;
	w.x = 0;
	w.y = 0;
	w.width = 0;
	w.height = 0;
	w.innerx = -1;
	w.innery = 0;
	w.innerw = 0;
	w.innerh = 0;
	w.padl = 0;
	w.padt = 0;
	w.padr = 0;
	w.padb = 0;
	w.bg = Default;
	w.border = BorderNone;
	w.borderstyle = Style(thestyles.border, Default, AttrNone);
	w.title = "";
	w.titlealign = AlignCenter;
	w.titlecolor = thestyles.title;
	w.focusedflag = 0;
	w.visible = 1;
	w.dontclear = 0;
	w.children = nil;
	w.fixedsize = 0;
	w.proportion = 1;
	w.gx = 0;
	w.gy = 0;
	w.gw = 1;
	w.gh = 1;
	w.minw = 0;
	w.minh = 0;
	w.page = "";
	w.pageresize = 1;
	w.focusitem = 0;
	w.focusfn = nil;
	w.blurfn = nil;
	w.inputcap = nil;
	w.mousecap = nil;
	w.pastefn = nil;
	w.drawfn = nil;
	w.resizefn = nil;
	w.contentresizefn = nil;
	w.text = nil;
	w.ld = nil;
	w.input = nil;
	w.button = nil;
	w.checkbox = nil;
	w.dropdown = nil;
	w.form = nil;
	w.flex = nil;
	w.grid = nil;
	w.pages = nil;
	w.modal = nil;
	w.frame = nil;
	w.table = nil;
	w.ta = nil;
	w.tree = nil;
	w.image = nil;
	w.app = nil;
	return w;
}

mkbox(): ref Widget
{
	return mkbase(KBox);
}

mktext(text: string): ref Widget
{
	w := mkbase(KText);
	w.text = ref TextData(text, AlignLeft, Default, 0, 1, 1, 0, 0, 0, 0, "", nil, nil, nil, nil, 0, 0, 0, 0, 0, 0, DefSelFg, DefSelBg, nil, 0, 0, 0, nil, nil, DefSelFg, DefSelBg, nil, "", 0, 0, thestyles.secondarytext, 0, 0, 0, Default, 0, 0, 0, 0, 0, nil);
	return w;
}

mktextview(text: string): ref Widget
{
	w := mkbase(KTextView);
	w.text = ref TextData(text, AlignLeft, Default, 0, 1, 1, 1, 0, 0, 0, "", nil, nil, nil, nil, 0, 0, 0, 0, 0, 0, DefSelFg, DefSelBg, nil, 0, 0, 0, nil, nil, DefSelFg, DefSelBg, nil, "", 0, 0, thestyles.secondarytext, 0, 0, 0, Default, 0, 0, 0, 0, 0, nil);
	return w;
}

mklist(): ref Widget
{
	w := mkbase(KList);
	w.ld = ref ListData(nil, nil, nil, nil, nil, 0, 0, 0, 0, 0, 0,
		thestyles.primarytext, thestyles.secondarytext, thestyles.graphics, thestyles.selectionfg, thestyles.selectionbg, 1, 1, 1, 1, 1, 0, 0,
		nil, nil, nil);
	return w;
}

mkinputfield(): ref Widget
{
	w := mkbase(KInputField);
	w.input = ref InputData("", "", "", 0, 0, 0, 0, 0, nil, nil, nil, nil, 0, 0, nil,
		Default, Default, Default, Default, 0, 0, 0, 0, 0, nil,
		Style(Default, Default, 0), Style(Default, Default, 0), Style(Default, Default, 0), 0, 0, 0, 0);
	return w;
}

mkbutton(label: string): ref Widget
{
	w := mkbase(KButton);
	w.button = ref ButtonData(label, 0, Default, Default, Default,
		Style(Default, Default, 0), Style(Default, Default, 0), Style(Default, Default, 0), nil, nil);
	return w;
}

mkcheckbox(label: string, checked: int): ref Widget
{
	w := mkbase(KCheckbox);
	w.checkbox = ref CheckboxData(label, checked != 0, "[X]", "[ ]", Default, Default, Default, Default, 0,
		0, Default, 0, Style(Default, Default, 0), Style(Default, Default, 0), Style(Default, Default, 0), nil, nil);
	return w;
}

mkdropdown(): ref Widget
{
	w := mkbase(KDropDown);
	w.dropdown = ref DropDownData(nil, 0, "", "", 0, 0, nil, thestyles.background, thestyles.primarytext, "", Default, Default, Default, 0, "", "", "", 0,
		0, 0, Style(Default, Default, 0), Style(Default, Default, 0), Style(Default, Default, 0), Style(Default, Default, 0), Style(Default, Default, 0), 0, nil);
	return w;
}

mkform(): ref Widget
{
	w := mkbase(KForm);
	w.form = ref FormData(nil, nil, 0, 0, nil, nil, w, 0, 0, 0, nil, nil,
		Default, Default, Default, 0, AlignCenter, Default, Default,
		Style(Default, Default, 0), Style(Default, Default, 0), Style(Default, Default, 0));
	return w;
}

mkflex(direction: int): ref Widget
{
	w := mkbase(KFlex);
	w.flex = ref FlexData(direction, 0, w);
	w.dontclear = 1;
	return w;
}

mkgrid(): ref Widget
{
	w := mkbase(KGrid);
	w.grid = ref GridData(nil, nil, 0, 0, 0, 0, 0, 0, 0, 16r707070, w);
	return w;
}

mkpages(): ref Widget
{
	w := mkbase(KPages);
	w.pages = ref PagesData("", w, nil);
	return w;
}

mkmodal(): ref Widget
{
	w := mkbase(KModal);
	w.modal = ref ModalData("", nil, 0, 16r000000, Default, Default, Default, Default, Default, nil, nil, w);
	return w;
}

mkframe(): ref Widget
{
	w := mkbase(KFrame);
	w.frame = ref FrameData(nil, nil, nil, 1, 1, 1, 1, 1, 1, nil, nil);
	return w;
}

mktable(): ref Widget
{
	w := mkbase(KTable);
	w.table = ref TableData(nil, nil, nil, nil, 0, 0, 0, 0, 0, 0,
		0, thestyles.graphics, 0, 0, Default, thestyles.selectionfg, thestyles.selectionbg, 0, nil, nil, nil, nil,
		0, 0, 0, 0, 0, 0, 0, 0, 0, 0, nil, 0, 0);
	return w;
}

Widget.setrect(w: self ref Widget, x, y, width, height: int): ref Widget
{
	oldw := w.width;
	oldh := w.height;
	w.x = x;
	w.y = y;
	w.width = width;
	w.height = height;
	w.innerx = -1;
	if(width != oldw || height != oldh){
		if(w.resizefn != nil)
			w.resizefn();
		if(w.contentresizefn != nil)
			w.contentresizefn();
	}
	return w;
}

Widget.setborder(w: self ref Widget, mask: int): ref Widget
{
	w.border = mask;
	return w;
}

Widget.settitle(w: self ref Widget, title: string): ref Widget
{
	w.title = title;
	return w;
}

Widget.settitlealign(w: self ref Widget, align: int): ref Widget
{
	w.titlealign = align;
	return w;
}

Widget.settitlecolor(w: self ref Widget, color: int): ref Widget
{
	w.titlecolor = color;
	return w;
}

Widget.setbg(w: self ref Widget, color: int): ref Widget
{
	w.bg = color;
	return w;
}

Widget.setborderstyle(w: self ref Widget, st: Style): ref Widget
{
	w.borderstyle = st;
	return w;
}

Widget.setpadding(w: self ref Widget, top, bottom, left, right: int): ref Widget
{
	w.padt = top;
	w.padb = bottom;
	w.padl = left;
	w.padr = right;
	return w;
}

Widget.setvisible(w: self ref Widget, on: int): ref Widget
{
	w.visible = on;
	return w;
}

Widget.setfocusfunc(w: self ref Widget, f: ref fn()): ref Widget
{
	w.focusfn = f;
	return w;
}

Widget.setblurfunc(w: self ref Widget, f: ref fn()): ref Widget
{
	w.blurfn = f;
	return w;
}

Widget.setinputcapture(w: self ref Widget, f: ref fn(k: int): int): ref Widget
{
	w.inputcap = f;
	return w;
}

Widget.setmousecapture(w: self ref Widget, f: ref fn(action, buttons, x, y: int): int): ref Widget
{
	w.mousecap = f;
	return w;
}

Widget.getrect(w: self ref Widget): (int, int, int, int)
{
	return (w.x, w.y, w.width, w.height);
}

Widget.getinnerrect(w: self ref Widget): (int, int, int, int)
{
	if(w.innerx >= 0)
		return (w.innerx, w.innery, w.innerw, w.innerh);
	x := w.x;
	y := w.y;
	width := w.width;
	height := w.height;
	if(w.border & BorderLeft){
		x++;
		width--;
	}
	if(w.border & BorderRight)
		width--;
	if(w.border & BorderTop){
		y++;
		height--;
	}
	if(w.border & BorderBottom)
		height--;
	x += w.padl;
	y += w.padt;
	width -= w.padl + w.padr;
	height -= w.padt + w.padb;
	if(width < 0)
		width = 0;
	if(height < 0)
		height = 0;
	return (x, y, width, height);
}

Widget.inrect(w: self ref Widget, x, y: int): int
{
	return x >= w.x && x < w.x + w.width && y >= w.y && y < w.y + w.height;
}

Widget.hasfocusnow(w: self ref Widget): int
{
	return w.focusedflag;
}

Widget.touch(w: self ref Widget)
{
	if(w.app != nil && w.app.running)
		w.app.queueupdate(nil);
}

Widget.focusable(w: self ref Widget): int
{
	if(!w.visible)
		return 0;
	case w.kind {
	KInputField or KButton or KCheckbox or KDropDown or KList or KTable or
	KTextArea or KTreeView =>
		return 1;
	KTextView =>
		return w.text != nil && w.text.scrollable;
	KGrid =>
		for(l := w.children; l != nil; l = tl l)
			if((hd l).focusable())
				return 0;
		return 1;
	* =>
		return 0;
	}
	return 0;
}

Widget.isfocus(w: self ref Widget): int
{
	return w.focusedflag;
}


# ---------------------------------------------------------------------------
# styled text: tview's [colour] / [fg:bg:attrs] tags, wrapping and drawing

split3(s: string): (string, string, string)
{
	a := s;
	b := "";
	c := "";
	for(i := 0; i < len s; i++)
		if(s[i] == ':'){
			a = s[0:i];
			rest := s[i+1:];
			for(j := 0; j < len rest; j++)
				if(rest[j] == ':'){
					b = rest[0:j];
					c = rest[j+1:];
					return (a, b, c);
				}
			b = rest;
			return (a, b, c);
		}
	return (a, b, c);
}

tagstyle(content: string, cur: Style): Style
{
	if(content == "-")
		return Style(Default, Default, AttrNone);
	(fg, bg, attrs) := split3(content);
	st := cur;
	if(fg != ""){
		if(fg == "-")
			st.fg = Default;
		else{
			c := colorname(fg);
			if(c != Default)
				st.fg = c;
		}
	}
	if(bg != ""){
		if(bg == "-")
			st.bg = Default;
		else{
			c := colorname(bg);
			if(c != Default)
				st.bg = c;
		}
	}
	if(attrs != ""){
		if(attrs == "-" || attrs == "0"){
			st.attr = AttrNone;
		}else{
			for(i := 0; i < len attrs; i++){
				case attrs[i] {
				'b' => st.attr |= AttrBold;
				'u' => st.attr |= AttrUnderline;
				'r' => st.attr |= AttrReverse;
				'i' => st.attr |= AttrItalic;
				}
			}
		}
	}
	return st;
}

# Turn tagged text into runes and a parallel style array.
parsetags(text: string, dyn: int, basecolor: int, regtags: int): (array of int, array of Style, array of string)
{
	n := len text;
	rs := array[n] of int;
	css := array[n] of Style;
	rgs := array[n] of string;
	base := Style(basecolor, Default, AttrNone);
	cur := base;
	curregion := "";
	k := 0;
	i := 0;
	while(i < n){
		c := text[i];
		if((dyn || regtags) && c == '['){
			if(i + 1 < n && text[i+1] == '['){
				rs[k] = '[';
				css[k] = cur;
				rgs[k] = curregion;
				k++;
				i += 2;
				continue;
			}
			j := i + 1;
			while(j < n && text[j] != ']')
				j++;
			if(j < n){
				content := text[i+1:j];
				if(regtags && len content >= 2 && content[0] == '"' && content[len content-1] == '"'){
					curregion = content[1:len content-1];
					i = j + 1;
					continue;
				}
				if(dyn){
					cur = tagstyle(content, cur);
					i = j + 1;
					continue;
				}
			}
		}
		rs[k] = c;
		css[k] = cur;
		rgs[k] = curregion;
		k++;
		i++;
	}
	return (rs[0:k], css[0:k], rgs[0:k]);
}

buildcache(t: ref TextData, maxw: int)
{
	if(t.lines != nil && t.cachew == maxw && t.cachetab == tabsize && t.cachetext == t.text)
		return;
	(rs, css, rgs) := parsetags(expandtabs(t.text, t.dynamiccolors), t.dynamiccolors, t.color, t.regiontags);
	if(t.textattr != 0)
		for(ci := 0; ci < len css; ci++)
			css[ci].attr |= t.textattr;
	n := len rs;

	sl: list of string;
	cl: list of array of Style;
	rl: list of array of string;

	i := 0;
	while(i < n){
		j := i;
		while(j < n && rs[j] != '\n')
			j++;
		if(maxw <= 0 || !t.wrap){
			(s, c, r) := mkline(rs, css, rgs, i, j);
			sl = s :: sl;
			cl = c :: cl;
			rl = r :: rl;
		}else{
			k := i;
			added := 0;
			while(k < j){
				limit := k + maxw;
				if(limit > j)
					limit = j;
				if(t.wordwrap && limit < j){
					sp := -1;
					for(p := limit; p > k; p--)
						if(rs[p] == ' '){
							sp = p;
							break;
						}
					if(sp > k)
						limit = sp;
				}
				(s, c, r) := mkline(rs, css, rgs, k, limit);
				sl = s :: sl;
				cl = c :: cl;
				rl = r :: rl;
				added++;
				k = limit;
				if(k < j && rs[k] == ' ')
					k++;
			}
			if(added == 0){
				sl = "" :: sl;
				cl = array[0] of Style :: cl;
				rl = array[0] of string :: rl;
			}
		}
		i = j;
		if(i < n && rs[i] == '\n')
			i++;
	}

	nl := 0;
	for(l := sl; l != nil; l = tl l)
		nl++;
	lines := array[nl] of string;
	linecss := array[nl] of array of Style;
	linereg := array[nl] of array of string;
	idx := nl - 1;
	for(l2 := sl; l2 != nil; l2 = tl l2){
		lines[idx] = hd l2;
		idx--;
	}
	idx = nl - 1;
	for(l3 := cl; l3 != nil; l3 = tl l3){
		linecss[idx] = hd l3;
		idx--;
	}
	idx = nl - 1;
	for(l4 := rl; l4 != nil; l4 = tl l4){
		linereg[idx] = hd l4;
		idx--;
	}

	t.lines = lines;
	t.linecss = linecss;
	t.lineregions = linereg;
	t.cachew = maxw;
	t.cachetab = tabsize;
	t.cachetext = t.text;

	# Build the region list from the per-rune tags.
	t.regions = nil;
	for(ln := 0; ln < nl; ln++){
		regs := linereg[ln];
		line := lines[ln];
		curid := "";
		start := 0;
		for(c := 0; c <= len line; c++){
			id := "";
			if(c < len regs)
				id = regs[c];
			if(id != curid){
				if(curid != "")
					t.regions = Region(curid, ln, start, ln, c) :: t.regions;
				curid = id;
				start = c;
			}
		}
	}
}

mkline(rs: array of int, css: array of Style, rgs: array of string, a, b: int): (string, array of Style, array of string)
{
	if(b < a)
		b = a;
	s := "";
	cs := array[b - a] of Style;
	rg := array[b - a] of string;
	for(i := a; i < b; i++){
		s[len s] = rs[i];
		cs[i - a] = css[i];
		rg[i - a] = rgs[i];
	}
	return (s, cs, rg);
}

drawstyled(s: ref TvScreen, x, y: int, line: string, css: array of Style, defcolor, wbg, maxw, defattr: int)
{
	n := len line;
	if(maxw < n)
		n = maxw;
	i := 0;
	while(i < n){
		st: Style;
		if(i < len css)
			st = css[i];
		else
			st = Style(defcolor, Default, AttrNone);
		if(st.fg == Default)
			st.fg = defcolor;
		if(st.bg == Default)
			st.bg = wbg;
		st.attr |= defattr;
		j := i + 1;
		while(j < n && j < len css && samestyle(css[j], css[i]))
			j++;
		s.print(x + i, y, line[i:j], st, n - i);
		i = j;
	}
}

linedraw(w: ref Widget, s: ref TvScreen, t: ref TextData)
{
	(ix, iy, iw, ih) := w.getinnerrect();
	if(iw <= 0 || ih <= 0)
		return;
	lw := 0;
	if(t.labelwidth > 0)
		lw = t.labelwidth;
	else
		lw = len t.label;
	if(lw > iw)
		lw = iw;
	if(lw > 0){
		lbg := t.labelbg;
		if(lbg == Default)
			lbg = w.bg;
		s.print(ix, iy, ellipsis(t.label, lw), Style(t.labelcolor, lbg, t.labelattr), lw);
		ix += lw;
		iw -= lw;
		if(iw <= 0)
			return;
	}
	if(t.width > 0 && t.width < iw)
		iw = t.width;
	if(t.height > 0 && t.height < ih)
		ih = t.height;
	wbg := w.bg;
	if(t.fieldbg != Default)
		wbg = t.fieldbg;
	buildcache(t, iw);
	n := len t.lines;
	base := 0;
	if(t.maxlines > 0 && n > t.maxlines){
		base = n - t.maxlines;
		n = t.maxlines;
	}
	if(t.trackend && t.scrollable && n > ih)
		t.offset = base + n - ih;
	off := t.offset;
	if(off < base)
		off = base;
	if(off > base + n - ih)
		off = base + n - ih;
	if(off < base)
		off = base;
	for(row := 0; row < ih && off + row < base + n; row++){
		line := t.lines[off + row];
		css := t.linecss[off + row];
		pad := 0;
		case t.align {
		AlignCenter =>
			pad = (iw - len line) / 2;
		AlignRight =>
			pad = iw - len line;
		}
		if(pad < 0)
			pad = 0;
		drawstyled(s, ix + pad, iy + row, line, css, t.color, wbg, iw - pad, 0);
		if(t.regiontags && t.highlights != nil && t.lineregions != nil && off + row < len t.lineregions){
			regs := t.lineregions[off + row];
			i := 0;
			while(i < len line){
				id := "";
				if(i < len regs)
					id = regs[i];
				j := i + 1;
				while(j < len line){
					id2 := "";
					if(j < len regs)
						id2 = regs[j];
					if(id2 != id)
						break;
					j++;
				}
				if(id != "" && ishighlighted(t, id)){
					x0 := ix + pad + i;
					x1 := ix + pad + j;
					if(x1 > ix + iw)
						x1 = ix + iw;
					if(x1 > x0){
						s.fill(x0, iy + row, x1 - x0, 1, Style(t.highlightfg, t.highlightbg, AttrNone));
						drawstyled(s, x0, iy + row, line[i:j], css[i:j], t.highlightfg, t.highlightbg, x1 - x0, 0);
					}
				}
				i = j;
			}
		}
		if(hasselection(t)){
			(sl, sc, el, ec) := selrange(t);
			abs := off + row;
			if(abs >= sl && abs <= el){
				s0 := 0;
				e0 := len line;
				if(abs == sl)
					s0 = sc;
				if(abs == el)
					e0 = ec;
				if(s0 < 0)
					s0 = 0;
				if(e0 > len line)
					e0 = len line;
				if(s0 < e0){
					x0 := ix + pad + s0;
					x1 := ix + pad + e0;
					if(x1 > ix + iw)
						x1 = ix + iw;
					if(x1 > x0){
						s.fill(x0, iy + row, x1 - x0, 1, Style(t.selectionfg, t.selectionbg, t.selattr));
						drawstyled(s, x0, iy + row, line[s0:e0], css[s0:e0], t.selectionfg, t.selectionbg, x1 - x0, t.selattr);
					}
				}
			}
		}
	}
	if(t.scrollable && n > ih)
		drawscrollbar(s, ix, iy, iw, ih, off - base, n);
	if(t.indicateoverflow && n > ih){
		ind := Style(16r909090, w.bg, AttrNone);
		if(off > base)
			s.setcell(ix + iw - 1, iy, 16r25B2, ind);
		if(off + ih < base + n)
			s.setcell(ix + iw - 1, iy + ih - 1, 16r25BC, ind);
	}
}

drawscrollbar(s: ref TvScreen, x, y, w, h, off, total: int)
{
	if(w < 2 || h < 1)
		return;
	track := Style(thestyles.graphics, Default, AttrNone);
	thumb := Style(thestyles.secondarytext, Default, AttrNone);
	bx := x + w - 1;
	for(i := 0; i < h; i++)
		s.setcell(bx, y + i, 16r2502, track);
	th := (h * h) / total;
	if(th < 1)
		th = 1;
	if(th > h)
		th = h;
	maxoff := total - h;
	if(maxoff < 1)
		maxoff = 1;
	ty := y + (off * (h - th)) / maxoff;
	for(i = 0; i < th; i++)
		s.setcell(bx, ty + i, 16r2588, thumb);
}

# ---------------------------------------------------------------------------
# text and text view drawing is in linedraw(); widget-specific input follows

textscroll(w: ref Widget, key: int): int
{
	t := w.text;
	if(t == nil || !t.scrollable)
		return 0;
	(nil, nil, nil, ih) := w.getinnerrect();
	n := len t.lines;
	case key {
	keyboard->Up =>
		t.offset--;
	keyboard->Down =>
		t.offset++;
	keyboard->Pgup =>
		t.offset -= ih;
	keyboard->Pgdown =>
		t.offset += ih;
	keyboard->Home =>
		t.offset = 0;
	keyboard->End =>
		t.offset = n - ih;
	* =>
		return 0;
	}
	if(t.offset > n - ih)
		t.offset = n - ih;
	if(t.offset < 0)
		t.offset = 0;
	if(t.changedfn != nil)
		t.changedfn(t.offset);
	return 1;
}

# ---------------------------------------------------------------------------
# ListData

ListData.add(d: self ref ListData, main, secondary: string, shortcut: int)
{
	n := 0;
	if(d.items != nil)
		n = len d.items;
	ni := array[n + 1] of string;
	ns := array[n + 1] of string;
	nc := array[n + 1] of int;
	nsm := array[n + 1] of int;
	for(i := 0; i < n; i++){
		ni[i] = d.items[i];
		ns[i] = d.secondary[i];
		nc[i] = d.shortcuts[i];
		nsm[i] = d.selected[i];
	}
	ni[n] = main;
	ns[n] = secondary;
	nc[n] = shortcut;
	nsm[n] = 0;
	d.items = ni;
	d.secondary = ns;
	d.shortcuts = nc;
	d.selected = nsm;
	nim := array[n + 1] of ref fn();
	for(i = 0; i < n && i < len d.itemselected; i++)
		nim[i] = d.itemselected[i];
	d.itemselected = nim;
}

ListData.clear(d: self ref ListData)
{
	d.items = nil;
	d.secondary = nil;
	d.shortcuts = nil;
	d.selected = nil;
	d.itemselected = nil;
	d.current = 0;
	d.offset = 0;
}

ListData.count(d: self ref ListData): int
{
	if(d.items == nil)
		return 0;
	return len d.items;
}

ListData.setcurrent(d: self ref ListData, index: int)
{
	n := d.count();
	if(index < 0)
		index = 0;
	if(index >= n)
		index = n - 1;
	d.current = index;
}

ListData.getcurrent(d: self ref ListData): int
{
	return d.current;
}

ListData.gettext(d: self ref ListData, index: int): (string, string)
{
	if(d.items == nil || index < 0 || index >= len d.items)
		return ("", "");
	return (d.items[index], d.secondary[index]);
}

listrows(d: ref ListData): int
{
	if(d.showsecondary)
		return 2;
	return 1;
}

listvisible(w: ref Widget): int
{
	(nil, nil, nil, ih) := w.getinnerrect();
	r := listrows(w.ld);
	if(r < 1)
		r = 1;
	return ih / r;
}

listensure(w: ref Widget)
{
	d := w.ld;
	vis := listvisible(w);
	if(vis <= 0)
		return;
	if(d.current < d.offset)
		d.offset = d.current;
	if(d.current >= d.offset + vis)
		d.offset = d.current - vis + 1;
	if(d.offset < 0)
		d.offset = 0;
}

drawlist(w: ref Widget, s: ref TvScreen)
{
	d := w.ld;
	(ix, iy, iw, ih) := w.getinnerrect();
	if(iw <= 0 || ih <= 0)
		return;
	n := d.count();
	listensure(w);
	y := iy;
	idx := d.offset;
	while(idx < n && y < iy + ih){
		main := d.items[idx];
		sel := idx == d.current && (!d.selectedfocusonly || w.focusedflag);
		line := ellipsis(main, iw);
		if(sel){
			flw := iw;
			if(!d.highlightfullline)
				flw = len line;
			s.fill(ix, y, flw, 1, Style(d.selectedcolor, d.selectedbg, AttrNone));
		}
		fg := d.maincolor;
		if(sel)
			fg = d.selectedcolor;
		if(d.mainstyletags){
			if(sel)
				drawtagged(s, ix, y, main, fg, d.selectedbg, iw, d.selectedattr);
			else
				drawtagged(s, ix, y, main, fg, w.bg, iw, d.mainattr);
		}else{
			st := Style(fg, Default, d.mainattr);
			if(sel){
				st.bg = d.selectedbg;
				st.attr |= d.selectedattr;
			}
			if(d.selected[idx])
				st.attr |= AttrBold;
			# colour the shortcut character
			sc := d.shortcuts[idx];
			pos := -1;
			if(sc >= 32)
				for(i := 0; i < len line; i++){
					c := line[i];
					if(c >= 'A' && c <= 'Z')
						c += 'a' - 'A';
					d0 := sc;
					if(d0 >= 'A' && d0 <= 'Z')
						d0 += 'a' - 'A';
					if(c == d0){
						pos = i;
						break;
					}
				}
			if(pos >= 0 && !sel){
				s.print(ix, y, line[0:pos], st, iw);
				s.setcell(ix + pos, y, line[pos], Style(d.shortcutcolor, w.bg, d.shortcutattr | AttrBold));
				s.print(ix + pos + 1, y, line[pos+1:], st, iw - pos - 1);
			}else
				s.print(ix, y, line, st, iw);
		}
		y++;
		if(d.showsecondary && y < iy + ih){
			sec := d.secondary[idx];
			if(sec != ""){
				if(d.secondarystyletags)
					drawtagged(s, ix, y, sec, d.secondarycolor, w.bg, iw, d.secondaryattr);
				else
					s.print(ix, y, ellipsis(sec, iw), Style(d.secondarycolor, w.bg, d.secondaryattr), iw);
			}
			y++;
		}
		idx++;
	}
	vis := listvisible(w);
	if(n > vis)
		drawscrollbar(s, ix, iy, iw, ih, d.offset, n);
}

listmove(w: ref Widget, delta: int): int
{
	d := w.ld;
	n := d.count();
	if(n == 0)
		return 1;
	old := d.current;
	d.current += delta;
	if(d.wraparound){
		while(d.current < 0)
			d.current += n;
		d.current = d.current % n;
	}else{
		if(d.current < 0)
			d.current = 0;
		if(d.current >= n)
			d.current = n - 1;
	}
	listensure(w);
	if(d.current != old && d.changedfn != nil){
			(main, sec) := d.gettext(d.current);
		d.changedfn(d.current, main, sec);
	}
	return 1;
}

listactivate(w: ref Widget): int
{
	d := w.ld;
	if(d.count() == 0)
		return 1;
	if(d.itemselected != nil && d.current < len d.itemselected && d.itemselected[d.current] != nil)
		d.itemselected[d.current]();
	if(d.selectedfn != nil){
			(main, sec) := d.gettext(d.current);
		d.selectedfn(d.current, main, sec);
	}
	return 1;
}

listhandle(w: ref Widget, key: int): int
{
	d := w.ld;
	n := d.count();
	ih := listvisible(w);
	case key {
	keyboard->Up =>
		return listmove(w, -1);
	keyboard->Down =>
		return listmove(w, 1);
	keyboard->Home =>
		d.current = 0;
		listensure(w);
		return 1;
	keyboard->End =>
		d.current = n - 1;
		listensure(w);
		return 1;
	keyboard->Pgup =>
		return listmove(w, -ih);
	keyboard->Pgdown =>
		return listmove(w, ih);
	'\n' or 16r0D =>
		return listactivate(w);
	}
	if(key >= 32){
		for(i := 0; i < n; i++){
			sc := d.shortcuts[i];
			if(sc >= 32){
				c := key;
				if(c >= 'A' && c <= 'Z')
					c += 'a' - 'A';
				e := sc;
				if(e >= 'A' && e <= 'Z')
					e += 'a' - 'A';
				if(c == e){
					d.current = i;
					listensure(w);
					return listactivate(w);
				}
			}
		}
	}
	if(d.donefn != nil){
		d.donefn(key);
		return 1;
	}
	return 0;
}

# ---------------------------------------------------------------------------
# InputField

InputData.settext(d: self ref InputData, text: string)
{
	d.text = text;
	d.cursor = len text;
	d.offset = 0;
	d.selstart = d.cursor;
	d.selend = d.cursor;
}

InputData.gettext(d: self ref InputData): string
{
	return d.text;
}

inputensure(w: ref Widget)
{
	d := w.input;
	fw := d.fieldwidth;
	if(fw <= 0)
		(nil, nil, fw, nil) = w.getinnerrect();
	if(fw <= 0)
		return;
	if(d.cursor < d.offset)
		d.offset = d.cursor;
	if(d.cursor >= d.offset + fw)
		d.offset = d.cursor - fw + 1;
	if(d.offset < 0)
		d.offset = 0;
}

drawinput(w: ref Widget, s: ref TvScreen)
{
	d := w.input;
	(ix, iy, iw, ih) := w.getinnerrect();
	if(iw <= 0 || ih <= 0)
		return;
	x := ix;
	fw := d.fieldwidth;
	if(fw <= 0 || fw > iw)
		fw = iw;
	if(d.label != ""){
		lw := len d.label;
		lbg := w.bg;
		if(d.labelbg != Default)
			lbg = d.labelbg;
		s.print(x, iy, d.label, Style(d.labelcolor, lbg, d.labelattr), lw);
		x += lw + 1;
		fw -= lw + 1;
		if(fw < 1)
			fw = 1;
	}
	fbg := d.fieldbg;
	if(fbg == Default)
		fbg = w.bg;
	s.fill(x, iy, fw, 1, Style(d.fieldfg, fbg, d.fieldattr));
	inputensure(w);
	text := d.text;
	shown := "";
	if(d.mask != 0){
		for(i := 0; i < len text; i++)
			shown[len shown] = d.mask;
	}else
		shown = text;
	if(len shown == 0 && d.placeholder != "" && !w.focusedflag){
		pc := d.placeholdercolor;
		if(pc == Default)
			pc = thestyles.tertiarytext;
		pbg := fbg;
		if(d.placeholderbg != Default)
			pbg = d.placeholderbg;
		s.print(x, iy, ellipsis(d.placeholder, fw), Style(pc, pbg, d.placeholderattr), fw);
	}else{
		off := d.offset;
		frag := "";
		for(i := 0; i < fw && off + i < len shown; i++)
			frag[len frag] = shown[off + i];
		s.print(x, iy, frag, Style(d.fieldfg, fbg, d.fieldattr), fw);
		if(d.selstart != d.selend){
			a := d.selstart;
			b := d.selend;
			if(a > b)
				(a, b) = (b, a);
			s0 := a - d.offset;
			e0 := b - d.offset;
			if(s0 < 0)
				s0 = 0;
			if(e0 > fw)
				e0 = fw;
			if(s0 < e0){
				s.fill(x + s0, iy, e0 - s0, 1, Style(thestyles.selectionfg, thestyles.selectionbg, AttrNone));
				s.print(x + s0, iy, shown[d.offset+s0:d.offset+e0], Style(thestyles.selectionfg, thestyles.selectionbg, AttrNone), e0 - s0);
			}
		}
	}
	if(w.focusedflag){
		cx := x + (d.cursor - d.offset);
		if(cx < x)
			cx = x;
		if(cx >= x + fw)
			cx = x + fw - 1;
		s.setcursor(cx, iy);
	}
}

inputdelsel(w: ref Widget): int
{
	d := w.input;
	if(d.selstart == d.selend)
		return 0;
	a := d.selstart;
	b := d.selend;
	if(a > b)
		(a, b) = (b, a);
	if(a < 0)
		a = 0;
	if(b > len d.text)
		b = len d.text;
	if(a < b)
		d.text = d.text[0:a] + d.text[b:];
	d.cursor = a;
	d.selstart = a;
	d.selend = a;
	inputensure(w);
	return 1;
}

inputinsert(w: ref Widget, key: int)
{
	d := w.input;
	if(d.acceptfn != nil)
		if(!d.acceptfn(d.text, key))
			return;
	ks := "";
	ks[len ks] = key;
	inputdelsel(w);
	d.text = d.text[0:d.cursor] + ks + d.text[d.cursor:];
	d.cursor++;
	d.selstart = d.cursor;
	d.selend = d.cursor;
	inputensure(w);
	inputrefresh(w);
	if(d.changedfn != nil)
		d.changedfn(d.text);
}

inputdelete(w: ref Widget)
{
	d := w.input;
	if(inputdelsel(w)){
		inputrefresh(w);
		if(d.changedfn != nil)
			d.changedfn(d.text);
		return;
	}
	if(d.cursor <= 0 || len d.text == 0)
		return;
	d.text = d.text[0:d.cursor-1] + d.text[d.cursor:];
	d.cursor--;
	inputensure(w);
	inputrefresh(w);
	if(d.changedfn != nil)
		d.changedfn(d.text);
}

inputdel(w: ref Widget)
{
	d := w.input;
	if(inputdelsel(w)){
		inputrefresh(w);
		if(d.changedfn != nil)
			d.changedfn(d.text);
		return;
	}
	if(d.cursor >= len d.text)
		return;
	d.text = d.text[0:d.cursor] + d.text[d.cursor+1:];
	inputrefresh(w);
	if(d.changedfn != nil)
		d.changedfn(d.text);
}

inputhandle(w: ref Widget, key: int): int
{
	d := w.input;
	if(d.disabled)
		return 0;
	if(d.acopen){
		case key {
		keyboard->Up =>
			if(d.acindex > 0)
				d.acindex--;
			return 1;
		keyboard->Down =>
			if(d.acsugg != nil && d.acindex < len d.acsugg - 1)
				d.acindex++;
			return 1;
		'\n' or 16r0D or '\t' =>
			inputaccept(w);
			return 1;
		16r1b =>
			d.acopen = 0;
			return 1;
		}
	}
	case key {
	8 or 16r7F =>
		inputdelete(w);
		return 1;
	keyboard->Del =>
		inputdel(w);
		return 1;
	keyboard->Left =>
		if(d.cursor > 0)
			d.cursor--;
		d.selstart = d.cursor;
		d.selend = d.cursor;
		inputensure(w);
		return 1;
	keyboard->Right =>
		if(d.cursor < len d.text)
			d.cursor++;
		d.selstart = d.cursor;
		d.selend = d.cursor;
		inputensure(w);
		return 1;
	keyboard->Home or 16r01 =>
		d.cursor = 0;
		d.selstart = 0;
		d.selend = 0;
		inputensure(w);
		return 1;
	keyboard->End or 16r05 =>
		d.cursor = len d.text;
		d.selstart = d.cursor;
		d.selend = d.cursor;
		inputensure(w);
		return 1;
	'\n' or 16r0D =>
		if(d.donefn != nil){
			d.donefn(key);
			return 1;
		}
		return 0;
	}
	if(key >= 32 && key < keyboard->Spec){
		inputinsert(w, key);
		return 1;
	}
	return 0;
}

# ---------------------------------------------------------------------------
# Button, Checkbox

drawbutton(w: ref Widget, s: ref TvScreen)
{
	(ix, iy, iw, ih) := w.getinnerrect();
	if(iw <= 0 || ih <= 0)
		return;
	label := w.button.label;
	if(w.button.disabled)
		label = "(" + label + ")";
	text := "[ " + label + " ]";
	if(len text > iw)
		text = ellipsis(text, iw);
	x := ix + (iw - len text) / 2;
	fg := w.button.labelcolor;
	bg := w.bg;
	attr := AttrNone;
	if(styleset(w.button.style)){
		if(w.button.style.fg != Default)
			fg = w.button.style.fg;
		if(w.button.style.bg != Default)
			bg = w.button.style.bg;
		attr = w.button.style.attr;
	}
	if(w.button.disabled){
		if(styleset(w.button.disabledstyle)){
			if(w.button.disabledstyle.fg != Default)
				fg = w.button.disabledstyle.fg;
			if(w.button.disabledstyle.bg != Default)
				bg = w.button.disabledstyle.bg;
			attr = w.button.disabledstyle.attr;
		}else
			fg = thestyles.tertiarytext;
	}
	if(w.focusedflag && !w.button.disabled){
		if(styleset(w.button.activatedstyle)){
			if(w.button.activatedstyle.fg != Default)
				fg = w.button.activatedstyle.fg;
			if(w.button.activatedstyle.bg != Default)
				bg = w.button.activatedstyle.bg;
			attr = w.button.activatedstyle.attr;
		}else{
			if(w.button.activatedbg != Default)
				bg = w.button.activatedbg;
			else
				bg = thestyles.selectionbg;
			if(w.button.activatedfg != Default)
				fg = w.button.activatedfg;
			else
				fg = thestyles.selectionfg;
		}
	}
	s.print(x, iy, text, Style(fg, bg, attr), iw);
}

# ---------------------------------------------------------------------------
# DropDown

dropcurrent(d: ref DropDownData): string
{
	if(d.options == nil || len d.options == 0)
		return "";
	if(d.current < 0 || d.current >= len d.options)
		return "";
	return d.options[d.current];
}

drawnodropdown(w: ref Widget, s: ref TvScreen)
{
	d := w.dropdown;
	(ix, iy, iw, ih) := w.getinnerrect();
	if(iw <= 0 || ih <= 0)
		return;
	x := ix;
	ww := iw;
	if(d.label != ""){
		lw := d.labelwidth;
		if(lw <= 0)
			lw = len d.label + 1;
		if(lw > iw)
			lw = iw;
		s.print(x, iy, ellipsis(d.label, lw), Style(d.labelcolor, w.bg, AttrNone), lw);
		x += lw;
		ww -= lw;
		if(ww <= 0)
			return;
	}
	if(d.fieldwidth > 0 && d.fieldwidth < ww)
		ww = d.fieldwidth;
	cur := dropcurrent(d);
	if(cur == "")
		cur = d.noselection;
	text := d.currentprefix + cur + d.currentsuffix;
	if(text == "")
		text = d.prefix + cur + d.suffix;
	if(len text + 2 > ww)
		text = ellipsis(text, ww - 2);
	fg := d.fieldfg;
	bg := d.fieldbg;
	attr := d.fieldattr;
	if(w.focusedflag && !d.disabled){
		if(styleset(d.focusedstyle)){
			fg = d.focusedstyle.fg;
			bg = d.focusedstyle.bg;
			attr = d.focusedstyle.attr;
		}else{
			bg = thestyles.selectionbg;
			fg = thestyles.selectionfg;
		}
	}
	if(d.disabled){
		if(styleset(d.disabledstyle)){
			fg = d.disabledstyle.fg;
			bg = d.disabledstyle.bg;
			attr = d.disabledstyle.attr;
		}else
			fg = thestyles.tertiarytext;
	}
	if(d.usestyletags)
		drawtagged(s, x + 1, iy, text, fg, bg, ww - 2, 0);
	else if(styleset(d.prefixstyle) && d.currentprefix != ""){
		s.print(x, iy, " ", Style(fg, bg, attr), 1);
		s.print(x + 1, iy, d.currentprefix, d.prefixstyle, len d.currentprefix);
		rest := ellipsis(cur + d.currentsuffix, ww - 2 - len d.currentprefix);
		s.print(x + 1 + len d.currentprefix, iy, rest, Style(fg, bg, attr), ww - 2 - len d.currentprefix);
	}else
		s.print(x, iy, " " + text, Style(fg, bg, attr), ww - 2);
	s.setcell(x + ww - 1, iy, 16r25BE, Style(Default, w.bg, AttrNone));
}

dropdownrect(w: ref Widget, s: ref TvScreen): (int, int, int, int)
{
	d := w.dropdown;
	n := 0;
	if(d.options != nil)
		n = len d.options;
	h := n + 2;
	if(h > 11)
		h = 11;
	y := w.y + w.height;
	if(y + h > s.rows)
		y = w.y - h;
	if(y < 0)
		y = 0;
	wid := w.width;
	if(wid < 6)
		wid = 6;
	return (w.x, y, wid, h);
}

drawdropdown(w: ref Widget, s: ref TvScreen)
{
	if(w.dropdown.open)
		drawoverlaylist(w, s);
}

drawoverlaylist(w: ref Widget, s: ref TvScreen)
{
	d := w.dropdown;
	(x, y, wid, h) := dropdownrect(w, s);
	if(h < 3)
		return;
	s.fill(x, y, wid, h, Style(Default, w.bg, AttrNone));
	# double border
	bs := Style(FocusBorder, w.bg, AttrNone);
	s.setcell(x, y, 16r2554, bs);
	s.setcell(x+wid-1, y, 16r2557, bs);
	s.setcell(x, y+h-1, 16r255A, bs);
	s.setcell(x+wid-1, y+h-1, 16r255D, bs);
	for(i := x+1; i < x+wid-1; i++){
		s.setcell(i, y, 16r2550, bs);
		s.setcell(i, y+h-1, 16r2550, bs);
	}
	for(i = y+1; i < y+h-1; i++){
		s.setcell(x, i, 16r2551, bs);
		s.setcell(x+wid-1, i, 16r2551, bs);
	}
	n := 0;
	if(d.options != nil)
		n = len d.options;
	vis := h - 2;
	off := 0;
	if(d.openindex >= vis)
		off = d.openindex - vis + 1;
	for(i = 0; i < vis && off + i < n; i++){
		idx := off + i;
		yy := y + 1 + i;
		ist := Style(d.listfg, Default, AttrNone);
		if(styleset(d.listitemstyle))
			ist = d.listitemstyle;
		if(idx == d.openindex){
			selst := Style(d.listfg, DefSelBg, AttrNone);
			if(styleset(d.listselectstyle))
				selst = d.listselectstyle;
			s.fill(x+1, yy, wid-2, 1, Style(selst.fg, selst.bg, selst.attr));
			ist = selst;
		}
		if(d.usestyletags)
			drawtagged(s, x+2, yy, d.options[idx], ist.fg, ist.bg, wid-4, 0);
		else
			s.print(x+2, yy, ellipsis(d.options[idx], wid-4), ist, wid-4);
	}
}

drophandle(w: ref Widget, key: int): int
{
	d := w.dropdown;
	n := 0;
	if(d.options != nil)
		n = len d.options;
	if(d.open){
		case key {
		keyboard->Up =>
			if(d.openindex > 0)
				d.openindex--;
		keyboard->Down =>
			if(d.openindex < n - 1)
				d.openindex++;
		'\n' or 16r0D or ' ' =>
			dropselect(d);
		16r1b =>
			d.open = 0;
			if(d.donefn != nil)
				d.donefn(16r1b);
		* =>
			return 0;
		}
		return 1;
	}
	if(key == 16r1b){
		if(d.donefn != nil)
			d.donefn(key);
		return 1;
	}
	case key {
	'\n' or 16r0D or ' ' =>
		d.open = 1;
		d.openindex = d.current;
		return 1;
	keyboard->Up or keyboard->Left =>
		if(d.current > 0)
			d.current--;
		return 1;
	keyboard->Down or keyboard->Right =>
		if(d.current < n - 1)
			d.current++;
		return 1;
	}
	return 0;
}

DropDownData.setoptions(d: self ref DropDownData, options: array of string)
{
	d.options = options;
	d.openindex = 0;
	if(options == nil || len options == 0)
		d.current = 0;
	else if(d.current < 0 || d.current >= len options)
		d.current = 0;
}

dropselect(d: ref DropDownData)
{
	d.current = d.openindex;
	d.open = 0;
	if(d.selectedfn != nil)
		d.selectedfn(d.current, dropcurrent(d));
}

# ---------------------------------------------------------------------------
# layout containers

listcount(l: list of ref Widget): int
{
	n := 0;
	for(; l != nil; l = tl l)
		n++;
	return n;
}

appendchild(l: list of ref Widget, w: ref Widget): list of ref Widget
{
	if(l == nil)
		return w :: nil;
	return hd l :: appendchild(tl l, w);
}

removechild(l: list of ref Widget, w: ref Widget): list of ref Widget
{
	if(l == nil)
		return nil;
	if(hd l == w)
		return tl l;
	return hd l :: removechild(tl l, w);
}

FlexData.add(d: self ref FlexData, item: ref Widget, fixedsize, proportion, focus: int)
{
	if(item == nil)
		return;
	item.fixedsize = fixedsize;
	if(proportion < 1)
		proportion = 1;
	item.proportion = proportion;
	item.focusitem = focus;
	if(d.owner != nil){
		item.app = d.owner.app;
		d.owner.children = appendchild(d.owner.children, item);
	}
}

FlexData.remove(d: self ref FlexData, item: ref Widget)
{
	if(d.owner != nil)
		d.owner.children = removechild(d.owner.children, item);
}

FlexData.count(d: self ref FlexData): int
{
	if(d.owner == nil)
		return 0;
	return listcount(d.owner.children);
}

GridData.add(d: self ref GridData, item: ref Widget, row, column, rowspan, colspan, minw, minh, focus: int)
{
	if(item == nil)
		return;
	item.gx = column;
	item.gy = row;
	if(colspan < 1)
		colspan = 1;
	if(rowspan < 1)
		rowspan = 1;
	item.gw = colspan;
	item.gh = rowspan;
	item.minw = minw;
	item.minh = minh;
	item.focusitem = focus;
	if(d.owner != nil){
		item.app = d.owner.app;
		d.owner.children = appendchild(d.owner.children, item);
	}
}

GridData.count(d: self ref GridData): int
{
	if(d.owner == nil)
		return 0;
	return listcount(d.owner.children);
}

PagesData.add(d: self ref PagesData, name: string, page: ref Widget)
{
	d.addpage(name, page, 1, 1);
}

PagesData.addpage(d: self ref PagesData, name: string, page: ref Widget, resize, visible: int)
{
	if(page == nil)
		return;
	page.page = name;
	page.pageresize = resize;
	page.visible = visible;
	if(d.owner != nil){
		page.app = d.owner.app;
		d.owner.children = appendchild(d.owner.children, page);
	}
	if(d.current == "")
		d.current = name;
	pageschanged(d);
}

PagesData.show(d: self ref PagesData, name: string)
{
	if(d.owner == nil)
		return;
	for(l := d.owner.children; l != nil; l = tl l){
		c := hd l;
		if(c.page == name){
			c.visible = 1;
			pageschanged(d);
			return;
		}
	}
}

PagesData.getcurrent(d: self ref PagesData): string
{
	return d.current;
}

FormData.add(d: self ref FormData, label: string, w: ref Widget, height: int)
{
	if(w == nil)
		return;
	n := 0;
	if(d.fields != nil)
		n = len d.fields;
	nf := array[n + 1] of ref Widget;
	nl := array[n + 1] of string;
	nh := array[n + 1] of int;
	for(i := 0; i < n; i++){
		nf[i] = d.fields[i];
		nl[i] = d.labels[i];
		nh[i] = d.itemheight[i];
	}
	nf[n] = w;
	nl[n] = label;
	nh[n] = height;
	d.fields = nf;
	d.labels = nl;
	d.itemheight = nh;
	if(d.owner != nil){
		w.app = d.owner.app;
		d.owner.children = appendchild(d.owner.children, w);
	}
}

FormData.addbutton(d: self ref FormData, label: string, selected: ref fn())
{
	b := mkbutton(label);
	b.button.selectedfn = selected;
	if(d.buttonfg != Default)
		b.button.setlabelcolor(d.buttonfg);
	if(d.buttonbg != Default)
		b.setbg(d.buttonbg);
	if(styleset(d.buttonstyle))
		b.button.setstyle(d.buttonstyle);
	if(styleset(d.buttonactivatedstyle))
		b.button.setactivatedstyle(d.buttonactivatedstyle);
	if(styleset(d.buttondisabledstyle))
		b.button.setdisabledstyle(d.buttondisabledstyle);
	d.buttons = appendchild(d.buttons, b);
	if(d.owner != nil){
		b.app = d.owner.app;
		d.owner.children = appendchild(d.owner.children, b);
	}
}

FormData.clear(d: self ref FormData)
{
	d.fields = nil;
	d.labels = nil;
	d.itemheight = nil;
	d.buttons = nil;
	d.focused = 0;
	if(d.owner != nil)
		d.owner.children = nil;
}

FormData.count(d: self ref FormData): int
{
	if(d.fields == nil)
		return 0;
	return len d.fields;
}

# ---------------------------------------------------------------------------
# borders and the draw dispatch

drawborder(w: ref Widget, s: ref TvScreen)
{
	if(w.border == BorderNone || w.width < 2 || w.height < 2)
		return;
	chars := single;
	if(w.focusedflag)
		chars = double;
	st := w.borderstyle;
	if(st.bg == Default)
		st.bg = w.bg;
	if(w.focusedflag){
		if(st.fg == Default || st.fg == thestyles.border)
			st.fg = thestyles.focusborder;
		st.attr |= AttrBold;
	}else if(st.fg == Default)
		st.fg = thestyles.border;

	x0 := w.x;
	y0 := w.y;
	x1 := w.x + w.width - 1;
	y1 := w.y + w.height - 1;

	if(w.border & BorderTop){
		for(x := x0 + 1; x < x1; x++)
			s.setcell(x, y0, chars.bh, st);
		if(w.border & BorderLeft)
			s.setcell(x0, y0, chars.tleft, st);
		if(w.border & BorderRight)
			s.setcell(x1, y0, chars.tright, st);
	}
	if(w.border & BorderBottom){
		for(x := x0 + 1; x < x1; x++)
			s.setcell(x, y1, chars.bh, st);
		if(w.border & BorderLeft)
			s.setcell(x0, y1, chars.bleft, st);
		if(w.border & BorderRight)
			s.setcell(x1, y1, chars.bright, st);
	}
	for(y := y0 + 1; y < y1; y++){
		if(w.border & BorderLeft)
			s.setcell(x0, y, chars.bv, st);
		if(w.border & BorderRight)
			s.setcell(x1, y, chars.bv, st);
	}

	if(w.title != "" && (w.border & BorderTop) && w.width >= 4){
		avail := w.width - 2;
		t := ellipsis(w.title, avail);
		tx := x0 + 1;
		case w.titlealign {
		AlignCenter =>
			tx = x0 + 1 + (avail - len t) / 2;
		AlignRight =>
			tx = x1 - len t;
		}
		s.print(tx, y0, t, Style(w.titlecolor, w.bg, AttrNone), avail);
	}
}

Widget.draw(w: self ref Widget, s: ref TvScreen)
{
	if(!w.visible || w.width <= 0 || w.height <= 0)
		return;
	if(!w.dontclear)
		s.fill(w.x, w.y, w.width, w.height, Style(Default, w.bg, AttrNone));
	drawborder(w, s);
	if(w.drawfn != nil){
		(ix, iy, iw, ih) := w.drawfn(w, s, w.x, w.y, w.width, w.height);
		w.innerx = ix;
		w.innery = iy;
		w.innerw = iw;
		w.innerh = ih;
		drawwidget(w, s);
		w.innerx = -1;
	}else{
		w.innerx = -1;
		drawwidget(w, s);
	}
}

drawwidget(w: ref Widget, s: ref TvScreen)
{
	case w.kind {
	KText or KTextView =>
		linedraw(w, s, w.text);
	KList =>
		drawlist(w, s);
	KInputField =>
		drawinput(w, s);
	KButton =>
		drawbutton(w, s);
	KCheckbox =>
		drawcheckbox(w, s);
	KDropDown =>
		drawnodropdown(w, s);
	KForm =>
		drawform(w, s);
	KFlex =>
		drawflex(w, s);
	KGrid =>
		drawgrid(w, s);
	KPages =>
		drawpages(w, s);
	KModal =>
		drawmodal(w, s);
	KFrame =>
		drawframe(w, s);
	KTable =>
		drawtable(w, s);
	KTextArea =>
		drawtextarea(w, s);
	KTreeView =>
		drawtree(w, s);
	KImage =>
		drawimage(w, s);
	}
}

# ---------------------------------------------------------------------------
# Checkbox

drawcheckbox(w: ref Widget, s: ref TvScreen)
{
	(ix, iy, iw, ih) := w.getinnerrect();
	if(iw <= 0 || ih <= 0)
		return;
	d := w.checkbox;
	mark := d.uncheckedstring;
	if(d.checked)
		mark = d.checkedstring;
	if(mark == "")
		mark = "[ ]";
	mfg := d.fieldfg;
	mbg := d.fieldbg;
	mattr := AttrNone;
	if(d.checked && styleset(d.checkedstyle)){
		mfg = d.checkedstyle.fg;
		mbg = d.checkedstyle.bg;
		mattr = d.checkedstyle.attr;
	}else if(!d.checked && styleset(d.uncheckedstyle)){
		mfg = d.uncheckedstyle.fg;
		mbg = d.uncheckedstyle.bg;
		mattr = d.uncheckedstyle.attr;
	}
	if(d.disabled){
		mfg = thestyles.tertiarytext;
	}
	if(w.focusedflag && !d.disabled){
		if(styleset(d.activatedstyle)){
			mfg = d.activatedstyle.fg;
			mbg = d.activatedstyle.bg;
			mattr = d.activatedstyle.attr;
		}else{
			if(d.activatedbg != Default)
				mbg = d.activatedbg;
			else
				mbg = thestyles.selectionbg;
			mfg = thestyles.selectionfg;
		}
	}
	s.print(ix, iy, mark, Style(mfg, mbg, mattr), len mark);
	lfg := d.labelcolor;
	if(d.disabled)
		lfg = thestyles.tertiarytext;
	lbg := w.bg;
	if(d.labelbg != Default)
		lbg = d.labelbg;
	lw := iw - len mark - 1;
	if(d.labelwidth > 0 && d.labelwidth < lw)
		lw = d.labelwidth;
	s.print(ix + len mark + 1, iy, ellipsis(d.label, lw), Style(lfg, lbg, d.labelattr), lw);
}

checkboxtoggle(w: ref Widget)
{
	d := w.checkbox;
	if(d.disabled)
		return;
	d.checked = !d.checked;
	if(d.changedfn != nil)
		d.changedfn(d.checked);
}

# ---------------------------------------------------------------------------
# Form

drawform(w: ref Widget, s: ref TvScreen)
{
	d := w.form;
	if(d == nil)
		return;
	(ix, iy, iw, ih) := w.getinnerrect();
	if(iw <= 0 || ih <= 0)
		return;
	if(d.horizontal){
		drawformh(w, s);
		return;
	}
	i: int;
	lw := d.labelwidth;
	if(lw <= 0){
		for(i = 0; i < len d.labels; i++)
			if(len d.labels[i] > lw)
				lw = len d.labels[i];
	}
	if(lw + 1 > iw / 2)
		lw = iw / 2;

	nb := 0;
	if(d.buttons != nil)
		nb = 1;
	avail := ih - nb;
	if(avail < 0)
		avail = 0;

	n := 0;
	if(d.fields != nil)
		n = len d.fields;
	hs := array[n] of int;
	total := 0;
	for(i = 0; i < n; i++){
		h := d.itemheight[i];
		if(h <= 0){
			k := d.fields[i].kind;
			if(k == KTextView || k == KTable || k == KTextArea)
				h = avail;
			else
				h = 1;
		}
		if(h < 1)
			h = 1;
		hs[i] = h;
		total += h;
	}

	scroll := d.scroll;
	if(scroll > total - avail)
		scroll = total - avail;
	if(scroll < 0)
		scroll = 0;
	fi := -1;
	if(w.app != nil){
		f := w.app.getfocus();
		for(i = 0; i < n; i++)
			if(haswidget(d.fields[i], f)){
				fi = i;
				break;
			}
	}
	if(fi >= 0){
		ry := 0;
		for(i = 0; i < fi; i++)
			ry += hs[i];
		if(ry < scroll)
			scroll = ry;
		if(ry + hs[fi] > scroll + avail)
			scroll = ry + hs[fi] - avail;
		if(scroll < 0)
			scroll = 0;
	}
	d.scroll = scroll;

	pos := 0;
	by := iy;
	for(i = 0; i < n; i++){
		h := hs[i];
		y := iy + pos - scroll;
		pos += h;
		if(y < iy || y + h > iy + avail)
			continue;
		label := d.labels[i];
		if(label != "" && lw > 0){
			lt := ellipsis(label, lw);
			s.print(ix + lw - len lt, y, lt, Style(d.labelcolor, w.bg, AttrNone), lw);
		}
		fx := ix;
		fw := iw;
		if(lw > 0){
			fx = ix + lw + 1;
			fw = iw - lw - 1;
		}
		if(fw < 1)
			fw = 1;
		f := d.fields[i];
		if(f != nil){
			applyformstyle(d, f);
			f.setrect(fx, y, fw, h);
			f.draw(s);
		}
		by = y + h;
	}
	if(d.buttons != nil)
		drawformbuttons(w, s, by);
}

# draw the form buttons after the fields, on the last row.
drawformbuttons(w: ref Widget, s: ref TvScreen, by: int)
{
	d := w.form;
	(ix, iy, iw, ih) := w.getinnerrect();
	if(by > iy + ih - 1)
		by = iy + ih - 1;
	if(by < iy)
		by = iy;
	total := 0;
	cnt := 0;
	for(l := d.buttons; l != nil; l = tl l){
		b := hd l;
		total += len b.button.label + 6;
		cnt++;
	}
	if(cnt > 1)
		total += 2 * (cnt - 1);
	bx := ix;
	case d.buttonsalign {
	AlignCenter =>
		bx = ix + (iw - total) / 2;
	AlignRight =>
		bx = ix + iw - total;
	}
	if(bx < ix)
		bx = ix;
	x := bx;
	for(l = d.buttons; l != nil; l = tl l){
		b := hd l;
		bw := len b.button.label + 6;
		if(d.buttonfg != Default)
			b.button.setlabelcolor(d.buttonfg);
		if(d.buttonbg != Default)
			b.setbg(d.buttonbg);
		if(styleset(d.buttonstyle))
			b.button.setstyle(d.buttonstyle);
		if(styleset(d.buttonactivatedstyle))
			b.button.setactivatedstyle(d.buttonactivatedstyle);
		if(styleset(d.buttondisabledstyle))
			b.button.setdisabledstyle(d.buttondisabledstyle);
		b.setrect(x, by, bw, 1);
		b.draw(s);
		x += bw + 2;
	}
}

# ---------------------------------------------------------------------------
# Flex

drawflex(w: ref Widget, s: ref TvScreen)
{
	f := w.flex;
	if(f == nil)
		return;
	(ix, iy, iw, ih) := w.getinnerrect();
	if(iw <= 0 || ih <= 0)
		return;
	n := listcount(w.children);
	if(n == 0)
		return;
	avail := ih;
	if(f.direction == 1)
		avail = iw;
	sumfix := 0;
	sumprop := 0;
	for(l := w.children; l != nil; l = tl l){
		c := hd l;
		if(c.fixedsize > 0)
			sumfix += c.fixedsize;
		else
			sumprop += c.proportion;
	}
	rem := avail - sumfix;
	if(rem < 0)
		rem = 0;
	pos := 0;
	lastflex := -1;
	i := 0;
	for(l = w.children; l != nil; l = tl l){
		c := hd l;
		size := 0;
		if(c.fixedsize > 0)
			size = c.fixedsize;
		else{
			size = rem * c.proportion / sumprop;
			lastflex = i;
		}
		if(f.direction == 0)
			c.setrect(ix, iy + pos, iw, size);
		else
			c.setrect(ix + pos, iy, size, ih);
		pos += size;
		i++;
	}
	if(lastflex >= 0){
		# give the remaining cells to the last flexible item
		c := hd w.children;
		i = 0;
		for(l = w.children; l != nil; l = tl l){
			if(i == lastflex){
				c = hd l;
				break;
			}
			i++;
		}
		if(f.direction == 0)
			c.setrect(c.x, c.y, c.width, c.height + (avail - pos));
		else
			c.setrect(c.x, c.y, c.width + (avail - pos), c.height);
	}
	for(l = w.children; l != nil; l = tl l)
		(hd l).draw(s);
}

# ---------------------------------------------------------------------------
# Grid

griddims(spec: array of int, n, avail, gap, min: int): array of int
{
	sizes := array[n] of int;
	if(n <= 0)
		return sizes;
	prop := array[n] of int;
	wt := array[n] of int;
	minset := array[n] of int;
	sumfix := 0;
	for(i := 0; i < n; i++){
		if(spec != nil && i < len spec && spec[i] > 0){
			sizes[i] = spec[i];
			sumfix += spec[i];
		}else{
			prop[i] = 1;
			w := 1;
			if(spec != nil && i < len spec && spec[i] < 0)
				w = -spec[i];
			wt[i] = w;
		}
	}
	base := avail - gap * (n - 1);
	for(pass := 0; pass < 8; pass++){
		sumw := 0;
		summin := 0;
		for(i = 0; i < n; i++){
			if(prop[i]){
				if(minset[i])
					summin += min;
				else
					sumw += wt[i];
			}
		}
		rem := base - sumfix - summin;
		changed := 0;
		for(i = 0; i < n; i++){
			if(!prop[i] || minset[i])
				continue;
			share := 0;
			if(sumw > 0)
				share = rem * wt[i] / sumw;
			if(share < min){
				minset[i] = 1;
				changed = 1;
			}else
				sizes[i] = share;
		}
		if(!changed)
			break;
	}
	for(i = 0; i < n; i++)
		if(minset[i])
			sizes[i] = min;
	# fill any leftover from rounding into the last proportional column
	last := -1;
	for(i = 0; i < n; i++)
		if(prop[i])
			last = i;
	if(last >= 0){
		total := gap * (n - 1);
		for(i = 0; i < n; i++)
			total += sizes[i];
		sizes[last] += avail - total;
		if(sizes[last] < 1)
			sizes[last] = 1;
	}
	return sizes;
}

drawgrid(w: ref Widget, s: ref TvScreen)
{
	g := w.grid;
	if(g == nil)
		return;
	(ix, iy, iw, ih) := w.getinnerrect();
	if(iw <= 0 || ih <= 0)
		return;
	gap := g.gapcols;
	if(g.borders && gap < 1)
		gap = 1;
	rgap := g.gaprows;
	if(g.borders && rgap < 1)
		rgap = 1;

	ncols := 0;
	if(g.columns != nil)
		ncols = len g.columns;
	nrows := 0;
	if(g.rows != nil)
		nrows = len g.rows;
	for(l := w.children; l != nil; l = tl l){
		c := hd l;
		if(c.gx + c.gw > ncols)
			ncols = c.gx + c.gw;
		if(c.gy + c.gh > nrows)
			nrows = c.gy + c.gh;
	}
	if(ncols == 0 || nrows == 0)
		return;
	cw := griddims(g.columns, ncols, iw, gap, g.minwidth);
	rh := griddims(g.rows, nrows, ih, rgap, g.minheight);

	# origin after the column/row offsets
	ox := ix;
	oy := iy;
	for(i := 0; i < g.coloffset && i < ncols; i++)
		ox -= cw[i] + gap;
	for(i = 0; i < g.rowoffset && i < nrows; i++)
		oy -= rh[i] + rgap;

	for(l = w.children; l != nil; l = tl l){
		c := hd l;
		x := ox;
		for(i = 0; i < c.gx && i < ncols; i++)
			x += cw[i] + gap;
		y := oy;
		for(i = 0; i < c.gy && i < nrows; i++)
			y += rh[i] + rgap;
		ww := 0;
		for(i = c.gx; i < c.gx + c.gw && i < ncols; i++)
			ww += cw[i];
		if(c.gw > 1)
			ww += gap * (c.gw - 1);
		hh := 0;
		for(i = c.gy; i < c.gy + c.gh && i < nrows; i++)
			hh += rh[i];
		if(c.gh > 1)
			hh += rgap * (c.gh - 1);
		c.setrect(x, y, ww, hh);
		c.draw(s);
	}

	if(g.borders && (gap > 0 || rgap > 0)){
		bs := Style(g.bordercolor, w.bg, AttrNone);
		x := ox;
		for(i = 0; i < ncols - 1; i++){
			x += cw[i];
			if(gap > 0)
				for(y := iy; y < iy + ih; y++)
					s.setcell(x, y, 16r2502, bs);
			x += gap;
		}
		y := oy;
		for(i = 0; i < nrows - 1; i++){
			y += rh[i];
			if(rgap > 0)
				for(x2 := ix; x2 < ix + iw; x2++)
					s.setcell(x2, y, 16r2500, bs);
			y += rgap;
		}
	}
}

# ---------------------------------------------------------------------------
# Pages

drawpages(w: ref Widget, s: ref TvScreen)
{
	p := w.pages;
	if(p == nil)
		return;
	for(l := w.children; l != nil; l = tl l){
		c := hd l;
		if(c.visible){
			if(c.pageresize)
				c.setrect(w.x, w.y, w.width, w.height);
			c.draw(s);
		}
	}
}

ModalData.addbutton(d: self ref ModalData, label: string, selected: ref fn())
{
	b := mkbutton(label);
	b.button.selectedfn = selected;
	if(d.buttonfg != Default)
		b.button.setlabelcolor(d.buttonfg);
	b.button.setactivatedcolors(d.buttonactivatedfg, d.buttonactivatedbg);
	if(d.buttonbg != Default)
		b.setbg(d.buttonbg);
	d.buttons = appendchild(d.buttons, b);
	if(d.owner != nil){
		b.app = d.owner.app;
		d.owner.children = appendchild(d.owner.children, b);
	}
}

# ---------------------------------------------------------------------------
# Modal

drawmodal(w: ref Widget, s: ref TvScreen)
{
	d := w.modal;
	if(d == nil)
		return;
	s.fill(w.x, w.y, w.width, w.height, Style(Default, d.background, AttrNone));
	wrapw := w.width * 2 / 3 - 4;
	if(wrapw < 10)
		wrapw = 10;
	lines := wordwraptext(d.text, wrapw);
	nl := len lines;
	btotal := 0;
	bn := 0;
	for(l := d.buttons; l != nil; l = tl l){
		b := hd l;
		btotal += len b.button.label + 6;
		bn++;
	}
	if(bn > 1)
		btotal += 2 * (bn - 1);
	maxw := 0;
	for(i := 0; i < nl; i++)
		if(len lines[i] > maxw)
			maxw = len lines[i];
	if(btotal > maxw)
		maxw = btotal;
	bw := maxw + 4;
	bh := nl + 2;
	if(bn > 0)
		bh += 2;
	if(d.content != nil){
		bw = w.width * 2 / 3;
		if(bw < 20)
			bw = 20;
		bh = w.height * 2 / 3;
		if(bh < 8)
			bh = 8;
	}
	if(bw > w.width)
		bw = w.width;
	if(bh > w.height)
		bh = w.height;
	if(bw < 4 || bh < 3)
		return;
	bx := w.x + (w.width - bw) / 2;
	by := w.y + (w.height - bh) / 2;
	s.fill(bx, by, bw, bh, Style(Default, w.bg, AttrNone));
	# border
	bs := Style(FocusBorder, w.bg, AttrNone);
	s.setcell(bx, by, 16r2554, bs);
	s.setcell(bx + bw - 1, by, 16r2557, bs);
	s.setcell(bx, by + bh - 1, 16r255A, bs);
	s.setcell(bx + bw - 1, by + bh - 1, 16r255D, bs);
	for(i = bx + 1; i < bx + bw - 1; i++){
		s.setcell(i, by, 16r2550, bs);
		s.setcell(i, by + bh - 1, 16r2550, bs);
	}
	for(i = by + 1; i < by + bh - 1; i++){
		s.setcell(bx, i, 16r2551, bs);
		s.setcell(bx + bw - 1, i, 16r2551, bs);
	}
	if(w.title != "" && bw >= 4){
		t := ellipsis(w.title, bw - 2);
		s.print(bx + 2, by, t, Style(w.titlecolor, w.bg, AttrNone), bw - 2);
	}
	if(d.content != nil){
		cw := bw - 4;
		ch := bh - 2;
		if(bn > 0)
			ch -= 2;
		if(cw > 0 && ch > 0){
			d.content.setrect(bx + 2, by + 1, cw, ch);
			d.content.app = w.app;
			d.content.draw(s);
		}
	}else{
		for(i = 0; i < nl && i < bh - 2; i++)
			s.print(bx + 2, by + 1 + i, ellipsis(lines[i], bw - 4), Style(d.textcolor, w.bg, AttrNone), bw - 4);
	}
	if(bn > 0){
		x := bx + (bw - btotal) / 2;
		if(x < bx + 1)
			x = bx + 1;
		y := by + bh - 2;
		for(l = d.buttons; l != nil; l = tl l){
			b := hd l;
			ww := len b.button.label + 6;
			b.setrect(x, y, ww, 1);
			b.draw(s);
			x += ww + 2;
		}
	}
}

# ---------------------------------------------------------------------------
# Frame

drawframe(w: ref Widget, s: ref TvScreen)
{
	f := w.frame;
	if(f == nil)
		return;
	x := w.x + f.left;
	y := w.y + f.top;
	ww := w.width - f.left - f.right;
	hh := w.height - f.top - f.bottom;
	if(ww <= 0 || hh <= 0)
		return;
	nh := 0;
	if(f.headertexts != nil)
		nh = len f.headertexts;
	nf := 0;
	if(f.footertexts != nil)
		nf = len f.footertexts;
	for(i := 0; i < nh && i < hh; i++)
		drawframetext(s, f.headertexts[i], x, y + i, ww);
	ytop := y + nh;
	ybot := y + hh - 1 - nf;
	for(i = 0; i < nf && i < hh; i++)
		drawframetext(s, f.footertexts[i], x, y + hh - 1 - i, ww);
	if(f.header != nil && ytop < ybot){
		f.header.setrect(x, ytop, ww, 1);
		f.header.draw(s);
		ytop += 1 + f.headerpad;
	}
	if(f.footer != nil && ybot > ytop){
		f.footer.setrect(x, ybot, ww, 1);
		f.footer.draw(s);
		ybot -= 1 + f.footerpad;
	}
	if(f.content != nil && ybot >= ytop){
		f.content.setrect(x, ytop, ww, ybot - ytop + 1);
		f.content.draw(s);
	}
}

# ---------------------------------------------------------------------------
# Table

tdrows(d: ref TableData): int
{
	if(d.cells == nil)
		return 0;
	return len d.cells;
}

tdcols(d: ref TableData): int
{
	n := 0;
	for(i := 0; i < tdrows(d); i++)
		if(d.cells[i] != nil && len d.cells[i] > n)
			n = len d.cells[i];
	return n;
}

tdgrow(d: ref TableData, rows, cols: int)
{
	for(i := tdrows(d); i < rows; i++){
		nr := array[cols] of string;
		nc := array[cols] of int;
		na := array[cols] of int;
		ne := array[cols] of int;
		nx := array[cols] of CellExtra;
		for(j := 0; j < cols; j++){
			nc[j] = Default;
			na[j] = AlignLeft;
			nx[j] = CellExtra(Default, 0, 1, 0, Style(Default, Default, 0), 0, nil, "", 0, 0, 0);
		}
		d.cells = appendrow(d.cells, nr);
		d.colors = appendrowi(d.colors, nc);
		d.aligns = appendrowi(d.aligns, na);
		d.expansion = appendrowi(d.expansion, ne);
		d.extras = appendrowextra(d.extras, nx);
	}
	for(i = 0; i < rows; i++){
		if(d.cells[i] != nil && len d.cells[i] < cols){
			nr := array[cols] of string;
			nc := array[cols] of int;
			na := array[cols] of int;
			ne := array[cols] of int;
			nx := array[cols] of CellExtra;
			for(j := 0; j < cols; j++){
				nx[j] = CellExtra(Default, 0, 1, 0, Style(Default, Default, 0), 0, nil, "", 0, 0, 0);
				if(j < len d.cells[i])
					nr[j] = d.cells[i][j];
				if(d.colors[i] != nil && j < len d.colors[i])
					nc[j] = d.colors[i][j];
				else
					nc[j] = Default;
				if(d.aligns[i] != nil && j < len d.aligns[i])
					na[j] = d.aligns[i][j];
				else
					na[j] = AlignLeft;
				if(d.expansion[i] != nil && j < len d.expansion[i])
					ne[j] = d.expansion[i][j];
				if(d.extras[i] != nil && j < len d.extras[i])
					nx[j] = d.extras[i][j];
			}
			d.cells[i] = nr;
			d.colors[i] = nc;
			d.aligns[i] = na;
			d.expansion[i] = ne;
			d.extras[i] = nx;
		}
	}
}

appendrow(a: array of array of string, r: array of string): array of array of string
{
	n := 0;
	if(a != nil)
		n = len a;
	b := array[n + 1] of array of string;
	for(i := 0; i < n; i++)
		b[i] = a[i];
	b[n] = r;
	return b;
}

appendrowi(a: array of array of int, r: array of int): array of array of int
{
	n := 0;
	if(a != nil)
		n = len a;
	b := array[n + 1] of array of int;
	for(i := 0; i < n; i++)
		b[i] = a[i];
	b[n] = r;
	return b;
}

TableData.setcell(d: self ref TableData, row, column: int, text: string, color, align: int)
{
	if(row < 0 || column < 0)
		return;
	tdgrow(d, row + 1, column + 1);
	d.cells[row][column] = text;
	if(d.colors[row] == nil){
		d.colors[row] = array[column + 1] of int;
		for(j := 0; j <= column; j++)
			d.colors[row][j] = Default;
	}
	if(d.aligns[row] == nil){
		d.aligns[row] = array[column + 1] of int;
		for(j := 0; j <= column; j++)
			d.aligns[row][j] = AlignLeft;
	}
	d.colors[row][column] = color;
	d.aligns[row][column] = align;
}

TableData.setcells(d: self ref TableData, cells: array of array of string)
{
	if(cells == nil)
		return;
	nr := len cells;
	cols := 0;
	for(i := 0; i < nr; i++)
		if(len cells[i] > cols)
			cols = len cells[i];
	d.cells = array[nr] of array of string;
	d.colors = array[nr] of array of int;
	d.aligns = array[nr] of array of int;
	d.expansion = array[nr] of array of int;
	d.extras = array[nr] of array of CellExtra;
	for(i = 0; i < nr; i++){
		r := array[cols] of string;
		c := array[cols] of int;
		a := array[cols] of int;
		e := array[cols] of int;
		x := array[cols] of CellExtra;
		for(j := 0; j < cols; j++){
			if(j < len cells[i])
				r[j] = cells[i][j];
			c[j] = Default;
			a[j] = AlignLeft;
			x[j] = CellExtra(Default, 0, 1, 0, Style(Default, Default, 0), 0, nil, "", 0, 0, 0);
		}
		d.cells[i] = r;
		d.colors[i] = c;
		d.aligns[i] = a;
		d.expansion[i] = e;
		d.extras[i] = x;
	}
}

TableData.getcell(d: self ref TableData, row, column: int): string
{
	if(row < 0 || row >= tdrows(d))
		return "";
	if(column < 0 || column >= len d.cells[row])
		return "";
	return d.cells[row][column];
}

TableData.rowcount(d: self ref TableData): int
{
	return tdrows(d);
}

TableData.columncount(d: self ref TableData): int
{
	return tdcols(d);
}

TableData.clear(d: self ref TableData)
{
	d.cells = nil;
	d.colors = nil;
	d.aligns = nil;
	d.row = 0;
	d.column = 0;
	d.offsetrow = 0;
	d.offsetcol = 0;
}

TableData.selectcell(d: self ref TableData, row, column: int)
{
	if(row >= 0 && row < tdrows(d))
		d.row = row;
	if(column >= 0 && column < tdcols(d))
		d.column = column;
}

tabletext(d: ref TableData, r, c: int): (string, int, int)
{
	text := "";
	if(r < tdrows(d) && d.cells[r] != nil && c < len d.cells[r])
		text = d.cells[r][c];
	color := d.cellcolor;
	align := AlignLeft;
	if(r < len d.colors && d.colors[r] != nil && c < len d.colors[r])
		color = d.colors[r][c];
	if(r < len d.aligns && d.aligns[r] != nil && c < len d.aligns[r])
		align = d.aligns[r][c];
	if(d.cellchangedfn != nil){
		(t, co, al, nil) := d.cellchangedfn(r, c);
		text = t;
		if(co != Default)
			color = co;
		align = al;
	}
	return (text, color, align);
}

tablecolwidths(d: ref TableData, cols, avail, borders: int): array of int
{
	cw := array[cols] of int;
	total := 0;
	for(c := 0; c < cols; c++){
		m := 1;
		for(r := 0; r < tdrows(d); r++){
			if(!d.evaluateallrows && d.visible_rows > 0){
				if(r >= d.fixedrows && (r < d.fixedrows + d.offsetrow ||
				    r >= d.fixedrows + d.offsetrow + d.visible_rows))
					continue;
			}
			(text, nil, nil) := tabletext(d, r, c);
			l := len text;
			ex := tableextra(d, r, c);
			if(ex.maxwidth > 0 && l > ex.maxwidth)
				l = ex.maxwidth;
			if(l > m)
				m = l;
		}
		cw[c] = m + 1;
		total += cw[c];
	}
	if(borders)
		total += cols - 1;
	if(total < avail && cols > 0){
		exp := array[cols] of int;
		sumexp := 0;
		for(c = 0; c < cols; c++){
			m := 0;
			for(r := 0; r < tdrows(d); r++)
				if(d.expansion[r] != nil && c < len d.expansion[r] && d.expansion[r][c] > m)
					m = d.expansion[r][c];
			exp[c] = m;
			sumexp += m;
		}
		if(sumexp > 0){
			extra := avail - total;
			acc := 0;
			last := -1;
			for(c = 0; c < cols; c++){
				if(exp[c] <= 0)
					continue;
				add := extra * exp[c] / sumexp;
				cw[c] += add;
				acc += add;
				last = c;
			}
			if(last >= 0)
				cw[last] += extra - acc;
		}
	}
	if(total > avail && total > 0){
		for(c = 0; c < cols; c++){
			cw[c] = cw[c] * avail / total;
			if(cw[c] < 1)
				cw[c] = 1;
		}
	}
	return cw;
}

tableselectionvisible(w: ref Widget)
{
	d := w.table;
	(ix, iy, iw, ih) := w.getinnerrect();
	rh := 1;
	if(d.borders)
		rh = 2;
	vis := (ih - d.fixedrows * rh) / rh;
	if(vis < 1)
		vis = 1;
	if(d.row < d.fixedrows)
		return;
	sr := d.row - d.fixedrows;
	if(sr < d.offsetrow)
		d.offsetrow = sr;
	if(sr >= d.offsetrow + vis)
		d.offsetrow = sr - vis + 1;
	if(d.offsetrow < 0)
		d.offsetrow = 0;
	cols := tdcols(d);
	cw := tablecolwidths(d, cols, iw, d.borders);
	viscols := 0;
	tot := 0;
	for(c := 0; c < cols; c++){
		if(tot + cw[c] > iw)
			break;
		tot += cw[c];
		viscols++;
	}
	if(viscols < 1)
		viscols = 1;
	if(d.column >= d.fixedcols){
		sc := d.column - d.fixedcols;
		if(sc < d.offsetcol)
			d.offsetcol = sc;
		if(sc >= d.offsetcol + viscols)
			d.offsetcol = sc - viscols + 1;
		if(d.offsetcol < 0)
			d.offsetcol = 0;
	}
}

drawtable(w: ref Widget, s: ref TvScreen)
{
	d := w.table;
	if(d == nil)
		return;
	(ix, iy, iw, ih) := w.getinnerrect();
	if(iw <= 0 || ih <= 0)
		return;
	rows := tdrows(d);
	cols := tdcols(d);
	if(rows == 0 || cols == 0)
		return;
	rh := 1;
	if(d.borders)
		rh = 2;
	vis0 := (ih - d.fixedrows * rh) / rh;
	if(vis0 < 1)
		vis0 = 1;
	d.visible_rows = vis0;
	tableselectionvisible(w);
	cw := tablecolwidths(d, cols, iw, d.borders);

	# fixed rows first
	y := iy;
	r := 0;
	while(r < d.fixedrows && r < rows && y + rh <= iy + ih){
		tabledrawrow(w, s, r, ix, y, cw);
		y += rh;
		r++;
	}
	vis := (iy + ih - y) / rh;
	if(vis < 0)
		vis = 0;
	for(i := 0; i < vis; i++){
		rr := d.fixedrows + d.offsetrow + i;
		if(rr >= rows)
			break;
		tabledrawrow(w, s, rr, ix, y, cw);
		y += rh;
	}
}

tabledrawrow(w: ref Widget, s: ref TvScreen, r, x, y: int, cw: array of int)
{
	d := w.table;
	(nil, nil, iw, ih) := w.getinnerrect();
	cols := tdcols(d);
	xx := x;
	c := 0;
	# fixed columns
	while(c < d.fixedcols && c < cols){
		tabledrawcell(w, s, r, c, xx, y, cw[c]);
		xx += cw[c];
		if(d.borders)
			xx++;
		c++;
	}
	c = d.fixedcols + d.offsetcol;
	while(c < cols && xx < x + iw){
		ww := cw[c];
		if(xx + ww > x + iw)
			ww = x + iw - xx;
		if(ww < 1)
			break;
		tabledrawcell(w, s, r, c, xx, y, ww);
		xx += cw[c];
		if(d.borders)
			xx++;
		c++;
	}
	if(d.borders && y + 1 < w.y + w.height){
		sep := 16r2500;
		if(d.separator > 0)
			sep = d.separator;
		for(i := x; i < x + iw; i++)
			s.setcell(i, y + 1, sep, Style(d.bordercolor, w.bg, AttrNone));
	}
}

tabledrawcell(w: ref Widget, s: ref TvScreen, r, c, x, y, ww: int)
{
	d := w.table;
	(text, color, align) := tabletext(d, r, c);
	if(color == Default)
		color = thestyles.primarytext;
	extra := CellExtra(Default, 0, 1, 0, Style(Default, Default, 0), 0, nil, "", 0, 0, 0);
	if(d.extras != nil && r < len d.extras && d.extras[r] != nil && c < len d.extras[r])
		extra = d.extras[r][c];
	if(extra.maxwidth > 0 && ww > extra.maxwidth)
		ww = extra.maxwidth;
	if(d.extras != nil && r < len d.extras && d.extras[r] != nil && c < len d.extras[r]){
		d.extras[r][c].lastx = x;
		d.extras[r][c].lasty = y;
		d.extras[r][c].lastwidth = ww;
	}
	sel := tableselected(d, r, c) && extra.selectable != 0;
	fg := color;
	bg := w.bg;
	attr := extra.attributes;
	if(extra.transparent)
		bg = w.bg;
	else if(extra.background != Default)
		bg = extra.background;
	if(sel){
		fg = d.selectedfg;
		bg = d.selectedbg;
		attr = d.selectedattr;
		if(styleset(extra.selectedstyle)){
			fg = extra.selectedstyle.fg;
			bg = extra.selectedstyle.bg;
			attr = extra.selectedstyle.attr;
		}
		s.fill(x, y, ww, 1, Style(fg, bg, attr));
	}
	t := ellipsis(text, ww);
	tx := x;
	case align {
	AlignRight =>
		tx = x + ww - len t;
	AlignCenter =>
		tx = x + (ww - len t) / 2;
	}
	if(tx < x)
		tx = x;
	s.print(tx, y, t, Style(fg, bg, attr), ww);
}

tablehandle(w: ref Widget, key: int): int
{
	d := w.table;
	if(key == 16r1b){
		if(d.donefn != nil)
			d.donefn(key);
		return 1;
	}
	rows := tdrows(d);
	cols := tdcols(d);
	if(rows == 0 || cols == 0)
		return 0;
	oldr := d.row;
	oldc := d.column;
	(ix, iy, iw, ih) := w.getinnerrect();
	case key {
	keyboard->Up =>
		d.rangesel = 0;
		if(d.row > 0)
			d.row--;
		else if(d.wrapvertical)
			d.row = rows - 1;
	keyboard->Down =>
		d.rangesel = 0;
		if(d.row < rows - 1)
			d.row++;
		else if(d.wrapvertical)
			d.row = 0;
	keyboard->Left =>
		d.rangesel = 0;
		if(d.column > 0)
			d.column--;
		else if(d.wraphorizontal)
			d.column = cols - 1;
	keyboard->Right =>
		d.rangesel = 0;
		if(d.column < cols - 1)
			d.column++;
		else if(d.wraphorizontal)
			d.column = 0;
	keyboard->Home =>
		d.row = 0;
	keyboard->End =>
		d.row = rows - 1;
	keyboard->Pgup =>
		d.row -= ih;
		if(d.row < 0)
			d.row = 0;
	keyboard->Pgdown =>
		d.row += ih;
		if(d.row >= rows)
			d.row = rows - 1;
	'\n' or 16r0D =>
		if(d.selectedfn != nil)
			d.selectedfn(d.row, d.column);
		return 1;
	16r1b =>
		if(d.donefn != nil)
			d.donefn(key);
		return 1;
	* =>
		return 0;
	}
	tableselectionvisible(w);
	if((d.row != oldr || d.column != oldc) && d.selectionfn != nil)
		d.selectionfn(d.row, d.column);
	return 1;
}

tablemouse(w: ref Widget, action, x, y: int): int
{
	d := w.table;
	(ix, iy, iw, ih) := w.getinnerrect();
	if(x < ix || y < iy || x >= ix + iw || y >= iy + ih)
		return 0;
	cols := tdcols(d);
	cw := tablecolwidths(d, cols, iw, d.borders);
	rh := 1;
	if(d.borders)
		rh = 2;
	row := d.fixedrows + d.offsetrow + (y - iy - d.fixedrows * rh) / rh;
	if(y - iy < d.fixedrows * rh)
		row = (y - iy) / rh;
	xx := ix;
	col := -1;
	c := 0;
	while(c < d.fixedcols && c < cols){
		if(x >= xx && x < xx + cw[c]){
			col = c;
			break;
		}
		xx += cw[c];
		if(d.borders)
			xx++;
		c++;
	}
	if(col < 0){
		c = d.fixedcols + d.offsetcol;
		while(c < cols && xx < ix + iw){
			if(x >= xx && x < xx + cw[c]){
				col = c;
				break;
			}
			xx += cw[c];
			if(d.borders)
				xx++;
			c++;
		}
	}
	if(row < 0 || row >= tdrows(d) || col < 0 || col >= cols)
		return 0;
	case action {
	MouseLeftDown =>
		d.selr1 = row;
		d.selc1 = col;
		d.selr2 = row;
		d.selc2 = col;
		d.rangesel = 1;
		d.selecting = 1;
		d.row = row;
		d.column = col;
		if(d.selectionfn != nil)
			d.selectionfn(row, col);
	MouseMove =>
		if(d.selecting){
			d.selr2 = row;
			d.selc2 = col;
			d.row = row;
			d.column = col;
			if(d.selectionfn != nil)
				d.selectionfn(row, col);
		}
	MouseLeftUp =>
		d.selecting = 0;
	MouseLeftClick =>
		ex := tableextra(d, row, col);
		if(ex.clickedfn != nil)
			ex.clickedfn();
	MouseLeftDoubleClick =>
		ex := tableextra(d, row, col);
		if(ex.clickedfn != nil)
			ex.clickedfn();
		if(d.selectedfn != nil)
			d.selectedfn(row, col);
	* =>
		;
	}
	return 1;
}

# ---------------------------------------------------------------------------
# focus, key and mouse dispatch

currapp: ref Application;

dosetfocus(p: ref Widget)
{
	if(currapp != nil)
		currapp.setfocus(p);
}

noop()
{
}

haswidget(w, t: ref Widget): int
{
	if(w == nil || t == nil)
		return 0;
	if(w == t)
		return 1;
	if(w.kind == KFrame){
		f := w.frame;
		if(f != nil){
			if(haswidget(f.content, t) || haswidget(f.header, t) || haswidget(f.footer, t))
				return 1;
		}
	}
	for(l := w.children; l != nil; l = tl l)
		if(haswidget(hd l, t))
			return 1;
	return 0;
}

concatlist(a, b: list of ref Widget): list of ref Widget
{
	if(a == nil)
		return b;
	return hd a :: concatlist(tl a, b);
}

collectfocus(w: ref Widget): list of ref Widget
{
	if(w == nil || !w.visible)
		return nil;
	if(w.focusable())
		return w :: nil;
	case w.kind {
	KPages =>
		p := w.pages;
		if(p != nil){
			f := p.getfront();
			if(f != nil)
				return collectfocus(f);
			cur: ref Widget;
			for(l := w.children; l != nil; l = tl l)
				if((hd l).page == p.current)
					cur = hd l;
			if(cur != nil)
				return collectfocus(cur);
		}
		return nil;
	KFrame =>
		f := w.frame;
		if(f != nil){
			r := collectfocus(f.content);
			if(r != nil)
				return r;
		}
	}
	r: list of ref Widget;
	for(l := w.children; l != nil; l = tl l)
		r = concatlist(r, collectfocus(hd l));
	return r;
}

firstfocus(w: ref Widget): ref Widget
{
	l := collectfocus(w);
	if(l == nil)
		return nil;
	return hd l;
}

findpath(w, t: ref Widget): list of ref Widget
{
	if(w == nil || t == nil)
		return nil;
	if(w == t)
		return w :: nil;
	if(w.kind == KFrame){
		f := w.frame;
		if(f != nil){
			p := findpath(f.content, t);
			if(p != nil)
				return w :: p;
			p = findpath(f.header, t);
			if(p != nil)
				return w :: p;
			p = findpath(f.footer, t);
			if(p != nil)
				return w :: p;
		}
	}
	for(l := w.children; l != nil; l = tl l){
		p := findpath(hd l, t);
		if(p != nil)
			return w :: p;
	}
	return nil;
}

Application.setfocus(a: self ref Application, w: ref Widget)
{
	if(w == nil)
		return;
	if(!w.focusable()){
		f := firstfocus(w);
		if(f == nil)
			return;
		w = f;
	}
	if(a.focus == w)
		return;
	if(a.focus != nil && a.focus.kind == KInputField && a.focus.input != nil)
		a.focus.input.acopen = 0;
	for(p := findpath(a.root, a.focus); p != nil; p = tl p){
		q := hd p;
		q.focusedflag = 0;
		if(q.blurfn != nil)
			q.blurfn();
	}
	a.focus = w;
	for(p2 := findpath(a.root, w); p2 != nil; p2 = tl p2){
		q := hd p2;
		q.focusedflag = 1;
		if(q.focusfn != nil)
			q.focusfn();
	}
}

Application.getfocus(a: self ref Application): ref Widget
{
	return a.focus;
}

focuscount(l: list of ref Widget): int
{
	n := 0;
	for(; l != nil; l = tl l)
		n++;
	return n;
}

appfocusnext(a: ref Application, delta: int)
{
	l := collectfocus(a.root);
	n := focuscount(l);
	if(n == 0)
		return;
	idx := -1;
	i := 0;
	while(l != nil){
		if(hd l == a.focus){
			idx = i;
			break;
		}
		l = tl l;
		i++;
	}
	if(idx < 0)
		idx = 0;
	else{
		idx += delta;
		while(idx < 0)
			idx += n;
		idx = idx % n;
	}
	l = collectfocus(a.root);
	i = 0;
	while(l != nil && i < idx){
		l = tl l;
		i++;
	}
	if(l != nil)
		a.setfocus(hd l);
}

appdispatchkey(a: ref Application, key: int)
{
	if(key < 0)
		return;
	if(a.inputcap != nil){
		k := a.inputcap(key);
		if(k < 0)
			return;
		key = k;
	}
	if(a.pasteon && key == 16r16){
		a.pastesnarf();
		return;
	}
	if(key == '\t'){
		if(a.focus != nil && a.focus.kind == KInputField && a.focus.input.acopen){
			if(a.focus.handle(key, dosetfocus))
				return;
		}
		if(a.focus != nil && a.focus.kind == KTextArea){
			if(a.focus.handle(key, dosetfocus))
				return;
		}
		appfocusnext(a, 1);
		return;
	}
	if(key == keyboard->BackTab){
		appfocusnext(a, -1);
		return;
	}
	path := findpath(a.root, a.focus);
	if(path == nil){
		if(a.root == nil)
			return;
		path = a.root :: nil;
	}
	for(p := path; p != nil; p = tl p)
		if((hd p).handle(key, dosetfocus))
			return;
}

formhandle(w: ref Widget, key: int): int
{
	d := w.form;
	if(d == nil)
		return 0;
	if(key == 16r1b){
		if(d.cancelfn != nil)
			d.cancelfn();
		return 1;
	}
	if(key == '\n' || key == 16r0D){
		if(d.submitfn != nil){
			d.submitfn();
			return 1;
		}
	}
	if(d.fields == nil)
		return 0;
	n := len d.fields;
	cur := -1;
	for(i := 0; i < n; i++)
		if(haswidget(d.fields[i], w.app.getfocus())){
			cur = i;
			break;
		}
	case key {
	keyboard->Up =>
		if(cur > 0)
			w.app.setfocus(d.fields[cur - 1]);
		else
			return 0;
	keyboard->Down =>
		if(cur >= 0 && cur < n - 1)
			w.app.setfocus(d.fields[cur + 1]);
		else
			return 0;
	* =>
		return 0;
	}
	return 1;
}

Widget.handle(w: self ref Widget, key: int, setfocus: ref fn(p: ref Widget)): int
{
	if(w.inputcap != nil){
		k := w.inputcap(key);
		if(k < 0)
			return 1;
		key = k;
	}
	case w.kind {
	KText or KTextView =>
		if(w.text != nil && w.text.disabled)
			return 0;
		if(key == 16r1b || key == '\n' || key == 16r0D || key == '\t' || key == keyboard->BackTab){
			if(w.text.donefn != nil){
				w.text.donefn(key);
				return 1;
			}
		}
		return textscroll(w, key);
	KList =>
		return listhandle(w, key);
	KInputField =>
		return inputhandle(w, key);
	KButton =>
		if(key == 16r1b || key == '\t' || key == keyboard->BackTab){
			if(w.button.exitfn != nil)
				w.button.exitfn(key);
			return 0;
		}
		if(key == '\n' || key == 16r0D || key == ' '){
			if(!w.button.disabled && w.button.selectedfn != nil){
				w.button.selectedfn();
				return 1;
			}
			return 0;
		}
	KCheckbox =>
		if(key == 16r1b){
			if(w.checkbox.donefn != nil)
				w.checkbox.donefn(key);
			return 1;
		}
		if(key == '\n' || key == 16r0D || key == ' '){
			checkboxtoggle(w);
			return 1;
		}
	KDropDown =>
		return drophandle(w, key);
	KForm =>
		return formhandle(w, key);
	KTable =>
		return tablehandle(w, key);
	KTextArea =>
		return tahandle(w, key);
	KTreeView =>
		return treehandle(w, key);
	KModal =>
		if(key == 16r1b){
			if(w.modal.donefn != nil)
				w.modal.donefn(-1, "");
			return 1;
		}
		if(key == '\n' || key == 16r0D || key == ' '){
			i := 0;
			for(l := w.modal.buttons; l != nil; l = tl l){
				b := hd l;
				if(w.app != nil && haswidget(b, w.app.getfocus())){
					if(w.modal.donefn != nil)
						w.modal.donefn(i, b.button.label);
					return 1;
				}
				i++;
			}
		}
	KGrid =>
		g := w.grid;
		if(g == nil)
			return 0;
		case key {
		keyboard->Up =>
			if(g.rowoffset > 0)
				g.rowoffset--;
		keyboard->Down =>
			g.rowoffset++;
		keyboard->Left =>
			if(g.coloffset > 0)
				g.coloffset--;
		keyboard->Right =>
			g.coloffset++;
		* =>
			return 0;
		}
		return 1;
	}
	return 0;
}

Widget.mouse(w: self ref Widget, action, buttons, x, y: int, setfocus: ref fn(p: ref Widget)): int
{
	if(w.mousecap != nil){
		r := w.mousecap(action, buttons, x, y);
		if(r < 0)
			return 1;
	}
	case w.kind {
	KList =>
		case action {
		MouseScrollUp =>
			return listmove(w, -1);
		MouseScrollDown =>
			return listmove(w, 1);
		MouseLeftDown or MouseLeftClick or MouseLeftDoubleClick =>
			(ix, iy, iw, ih) := w.getinnerrect();
			if(x < ix || x >= ix + iw || y < iy || y >= iy + ih)
				return 0;
			r := listrows(w.ld);
			if(r < 1)
				r = 1;
			idx := w.ld.offset + (y - iy) / r;
			if(idx < 0 || idx >= w.ld.count())
				return 1;
			w.ld.current = idx;
			listensure(w);
			if(action != MouseLeftDown && w.ld.changedfn != nil){
				(main, sec) := w.ld.gettext(idx);
				w.ld.changedfn(idx, main, sec);
			}
			if(action == MouseLeftDoubleClick)
				return listactivate(w);
			return 1;
		}
	KTable =>
		case action {
		MouseScrollUp =>
			if(w.table.offsetrow > 0)
				w.table.offsetrow--;
			return 1;
		MouseScrollDown =>
			w.table.offsetrow++;
			return 1;
		MouseLeftDown or MouseLeftClick or MouseLeftDoubleClick or MouseMove or MouseLeftUp =>
			return tablemouse(w, action, x, y);
		}
	KInputField =>
		d := w.input;
		if(d.acopen && inputacmouse(w, x, y)){
			if(action != MouseLeftDown)
				inputaccept(w);
			return 1;
		}
		if(action == MouseLeftDown || action == MouseLeftClick){
			(ix, iy, iw, ih) := w.getinnerrect();
			if(d.label != "")
				ix += len d.label + 1;
			n := x - ix + d.offset;
			if(n < 0)
				n = 0;
			if(n > len d.text)
				n = len d.text;
			d.cursor = n;
			inputensure(w);
			return 1;
		}
	KButton =>
		if(action == MouseLeftClick || action == MouseLeftDoubleClick){
			if(!w.button.disabled && w.button.selectedfn != nil){
				w.button.selectedfn();
				return 1;
			}
			return 0;
		}
	KCheckbox =>
		if(action == MouseLeftClick || action == MouseLeftDoubleClick){
			checkboxtoggle(w);
			return 1;
		}
	KDropDown =>
		d := w.dropdown;
		if(d.open){
			(x0, y0, ww, hh) := dropdownrect(w, w.app.screen);
			if(x >= x0 && x < x0 + ww && y >= y0 && y < y0 + hh){
				off := 0;
				if(d.openindex >= hh - 2)
					off = d.openindex - (hh - 2) + 1;
				idx := off + (y - y0 - 1);
				if(idx >= 0 && (d.options == nil || idx < len d.options)){
					d.openindex = idx;
					if(action != MouseLeftDown)
						dropselect(d);
				}
				return 1;
			}
			d.open = 0;
			return 1;
		}
		if(action == MouseLeftDown){
			d.open = 1;
			d.openindex = d.current;
			return 1;
		}
	KText or KTextView =>
		case action {
		MouseScrollUp =>
			if(w.text.scrollable){
				w.text.offset--;
				if(w.text.offset < 0)
					w.text.offset = 0;
				return 1;
			}
		MouseScrollDown =>
			if(w.text.scrollable){
				w.text.offset++;
				return 1;
			}
		MouseLeftDown =>
			if(w.text.selectable){
				(l, c) := textpos(w, x, y);
				w.text.selstartline = l;
				w.text.selstartcol = c;
				w.text.selendline = l;
				w.text.selendcol = c;
				w.text.selecting = 1;
				return 1;
			}
		MouseMove =>
			if(w.text.selectable && w.text.selecting){
				(l, c) := textpos(w, x, y);
				w.text.selendline = l;
				w.text.selendcol = c;
				return 1;
			}
		MouseLeftUp =>
			if(w.text.selectable && w.text.selecting){
				w.text.selecting = 0;
				if(w.text.selectionfn != nil && hasselection(w.text))
					w.text.selectionfn(w.text.getselection());
				return 1;
			}
		MouseLeftClick =>
			if(w.text.regiontags && !w.text.selectable){
				(l, c) := textpos(w, x, y);
				if(w.text.lineregions != nil && l >= 0 && l < len w.text.lineregions){
					regs := w.text.lineregions[l];
					id := "";
					if(c >= 0 && c < len regs)
						id = regs[c];
					if(id != ""){
						w.text.highlight(array[] of {id});
						return 1;
					}
				}
			}
		}
	KTextArea =>
		if(w.ta.disabled)
			return 0;
		case action {
		MouseLeftDown =>
			(r, c) := tapos(w, x, y);
			d := w.ta;
			d.row = r;
			d.column = c;
			d.selrow = r;
			d.selcol = c;
			d.selecting = 1;
			if(d.movedfn != nil)
				d.movedfn();
			return 1;
		MouseMove =>
			if(w.ta.selecting){
				(r, c) := tapos(w, x, y);
				w.ta.row = r;
				w.ta.column = c;
				return 1;
			}
		MouseLeftUp =>
			if(w.ta.selecting){
				w.ta.selecting = 0;
				return 1;
			}
		}
	KTreeView =>
		if(action == MouseMove){
			if((buttons & 1) != 0){
				d := w.tree;
				(nil, iy, nil, nil) := w.getinnerrect();
				a := treeitems(d);
				idx := d.offset + (y - iy);
				if(idx >= 0 && idx < len a && a[idx].n.selectable != 0)
					treeselect(w, a[idx].n);
				return 1;
			}
			return 0;
		}
		if(action == MouseLeftDown || action == MouseLeftClick || action == MouseLeftDoubleClick){
			d := w.tree;
			(nil, iy, nil, nil) := w.getinnerrect();
			a := treeitems(d);
			idx := d.offset + (y - iy);
			if(idx >= 0 && idx < len a && a[idx].n.selectable != 0){
				treeselect(w, a[idx].n);
				if(action == MouseLeftDoubleClick && a[idx].n.children != nil)
					a[idx].n.expanded = !a[idx].n.expanded;
			}
			return 1;
		}
	KModal =>
		if(action == MouseLeftClick || action == MouseLeftDoubleClick){
			i := 0;
			for(l := w.modal.buttons; l != nil; l = tl l){
				b := hd l;
				if(b.inrect(x, y)){
					if(w.modal.donefn != nil)
						w.modal.donefn(i, b.button.label);
					return 1;
				}
				i++;
			}
		}
	KForm =>
		case action {
		MouseScrollUp =>
			formscroll(w, -1);
			return 1;
		MouseScrollDown =>
			formscroll(w, 1);
			return 1;
		}
	KGrid =>
		return gridmouse(w, action);
	}
	return 0;
}

# ---------------------------------------------------------------------------
# Application

mkapp(): ref Application
{
	a := ref Application;
	a.root = nil;
	a.screen = nil;
	a.ctxt = nil;
	a.wm = nil;
	a.img = nil;
	a.disp = nil;
	a.font = nil;
	a.focus = nil;
	a.updates = chan[64] of ref fn();
	a.stopch = chan[1] of int;
	a.mouseon = 1;
	a.bg = DefBg;
	a.fg = DefFg;
	a.running = 0;
	a.lastclick = 0;
	a.clickwidget = nil;
	a.presswidget = nil;
	a.buttons = 0;
	a.fullscreen = 1;
	a.pasteon = 0;
	a.lastx = 0;
	a.lasty = 0;
	a.title = "";
	a.suspended = 0;
	a.events = chan[64] of ref Event;
	a.beforedraw = nil;
	a.afterdraw = nil;
	a.inputcap = nil;
	a.mousecap = nil;
	return a;
}

setapp(a: ref Application, w: ref Widget)
{
	if(w == nil)
		return;
	w.app = a;
	if(w.kind == KFrame){
		f := w.frame;
		if(f != nil){
			setapp(a, f.header);
			setapp(a, f.footer);
			setapp(a, f.content);
		}
	}
	for(l := w.children; l != nil; l = tl l)
		setapp(a, hd l);
	case w.kind {
	KForm =>
		d := w.form;
		if(d != nil)
			for(i := 0; i < len d.fields; i++)
				setapp(a, d.fields[i]);
	}
}

Application.setroot(a: self ref Application, root: ref Widget, fullscreen: int)
{
	a.root = root;
	a.fullscreen = fullscreen;
	if(root == nil)
		return;
	setapp(a, root);
	if(a.screen != nil && fullscreen)
		root.setrect(0, 0, a.screen.cols, a.screen.rows);
	f := firstfocus(root);
	if(f != nil)
		a.setfocus(f);
}

Application.queueupdate(a: self ref Application, f: ref fn())
{
	if(f == nil)
		f = noop;
	alt {
	a.updates <-= f =>
		;
	* =>
		spawn sendupdate(a.updates, f);
	}
}

sendupdate(c: chan of ref fn(), f: ref fn())
{
	c <-= f;
}

Application.stop(a: self ref Application)
{
	alt {
	a.stopch <-= 1 =>
		;
	* =>
		;
	}
}

Application.enablemouse(a: self ref Application, on: int)
{
	a.mouseon = on;
}

Application.size(a: self ref Application): (int, int)
{
	if(a.screen == nil)
		return (0, 0);
	return (a.screen.cols, a.screen.rows);
}

Application.draw(a: self ref Application)
{
	if(a.suspended)
		return;
	if(a.screen == nil || a.root == nil)
		return;
	if(a.fullscreen)
		a.root.setrect(0, 0, a.screen.cols, a.screen.rows);
	a.screen.clearstyle(Style(a.fg, a.bg, AttrNone));
	a.screen.hidecursor();
	if(a.beforedraw != nil)
		a.beforedraw(a.screen);
	a.root.draw(a.screen);
	drawoverlays(a.root, a.screen);
	if(a.afterdraw != nil)
		a.afterdraw(a.screen);
	a.screen.flush();
}

drawoverlays(w: ref Widget, s: ref TvScreen)
{
	if(w == nil || !w.visible)
		return;
	if(w.kind == KDropDown && w.dropdown.open){
		drawdropdown(w, s);
		return;
	}
	if(w.kind == KInputField && w.input.acopen){
		drawautocomplete(w, s);
		return;
	}
	if(w.kind == KFrame){
		f := w.frame;
		if(f != nil){
			drawoverlays(f.header, s);
			drawoverlays(f.footer, s);
			drawoverlays(f.content, s);
		}
		return;
	}
	for(l := w.children; l != nil; l = tl l)
		drawoverlays(hd l, s);
}

# the deepest widget under a screen cell
hitwidget(w: ref Widget, x, y: int): ref Widget
{
	if(w == nil || !w.visible || !w.inrect(x, y))
		return nil;
	case w.kind {
	KFrame =>
		f := w.frame;
		if(f != nil){
			g := hitwidget(f.content, x, y);
			if(g != nil)
				return g;
			g = hitwidget(f.header, x, y);
			if(g != nil)
				return g;
			g = hitwidget(f.footer, x, y);
			if(g != nil)
				return g;
		}
		return w;
	KPages =>
		p := w.pages;
		if(p != nil){
			f := p.getfront();
			if(f != nil)
				return hitwidget(f, x, y);
			for(l := w.children; l != nil; l = tl l){
				c := hd l;
				if(c.page == p.current)
					return hitwidget(c, x, y);
			}
		}
	}
	# children last-added are on top
	l := w.children;
	rev: list of ref Widget;
	for(; l != nil; l = tl l)
		rev = hd l :: rev;
	for(l = rev; l != nil; l = tl l){
		g := hitwidget(hd l, x, y);
		if(g != nil)
			return g;
	}
	return w;
}

findopen(w: ref Widget, s: ref TvScreen, x, y: int): ref Widget
{
	if(w == nil || !w.visible)
		return nil;
	if(w.kind == KInputField && w.input.acopen){
		(x0, y0, ww, hh) := inputacrect(w, s);
		if(x >= x0 && x < x0 + ww && y >= y0 && y < y0 + hh)
			return w;
	}
	if(w.kind == KDropDown && w.dropdown.open){
		(x0, y0, ww, hh) := dropdownrect(w, s);
		if(x >= x0 && x < x0 + ww && y >= y0 && y < y0 + hh)
			return w;
	}
	if(w.kind == KFrame){
		f := w.frame;
		if(f != nil){
			g := findopen(f.header, s, x, y);
			if(g != nil)
				return g;
			g = findopen(f.footer, s, x, y);
			if(g != nil)
				return g;
			g = findopen(f.content, s, x, y);
			if(g != nil)
				return g;
		}
	}
	for(l := w.children; l != nil; l = tl l){
		g := findopen(hd l, s, x, y);
		if(g != nil)
			return g;
	}
	return nil;
}

apphit(a: ref Application, x, y: int): ref Widget
{
	if(a.root == nil)
		return nil;
	g := findopen(a.root, a.screen, x, y);
	if(g != nil)
		return g;
	return hitwidget(a.root, x, y);
}

sendmouse(a: ref Application, w: ref Widget, action, x, y: int)
{
	if(w == nil)
		return;
	if(a.mousecap != nil && a.mousecap(action, a.buttons, x, y) < 0)
		return;
	path := findpath(a.root, w);
	if(path == nil)
		path = w :: nil;
	for(p := path; p != nil; p = tl p)
		if((hd p).mouse(action, a.buttons, x, y, dosetfocus))
			return;
}

apppointer(a: ref Application, p: ref Pointer)
{
	if(a.screen == nil)
		return;
	x := p.xy.x / a.screen.cw;
	y := p.xy.y / a.screen.ch;
	moved := x != a.lastx || y != a.lasty;
	a.lastx = x;
	a.lasty = y;
	old := a.buttons;
	a.buttons = p.buttons;
	b := p.buttons;

	if(moved && b == old && (b & 7) != 0 && a.presswidget != nil)
		sendmouse(a, a.presswidget, MouseMove, x, y);

	if(b & 1 && !(old & 1)){
		w := apphit(a, x, y);
		a.presswidget = w;
		if(w != nil){
			a.setfocus(w);
			sendmouse(a, w, MouseLeftDown, x, y);
		}
	}
	if(!(b & 1) && (old & 1)){
		w := a.presswidget;
		if(w == nil)
			w = apphit(a, x, y);
		if(w != nil){
			sendmouse(a, w, MouseLeftUp, x, y);
			if(a.lastclick != 0 && p.msec - a.lastclick < 500 && a.clickwidget == w){
				sendmouse(a, w, MouseLeftDoubleClick, x, y);
				a.lastclick = 0;
			}else{
				sendmouse(a, w, MouseLeftClick, x, y);
				a.lastclick = p.msec;
				a.clickwidget = w;
			}
		}
		a.presswidget = nil;
	}
	if(b & 2 && !(old & 2)){
		w := apphit(a, x, y);
		if(w != nil){
			a.setfocus(w);
			sendmouse(a, w, MouseMiddleDown, x, y);
		}
	}
	if(!(b & 2) && (old & 2)){
		w := apphit(a, x, y);
		if(w != nil)
			sendmouse(a, w, MouseMiddleUp, x, y);
	}
	if(b & 4 && !(old & 4)){
		w := apphit(a, x, y);
		if(w != nil){
			a.setfocus(w);
			sendmouse(a, w, MouseRightDown, x, y);
		}
	}
	if(!(b & 4) && (old & 4)){
		w := apphit(a, x, y);
		if(w != nil)
			sendmouse(a, w, MouseRightUp, x, y);
	}
	if(b & 8 && !(old & 8)){
		w := apphit(a, x, y);
		if(w != nil)
			sendmouse(a, w, MouseScrollUp, x, y);
	}
	if(b & 16 && !(old & 16)){
		w := apphit(a, x, y);
		if(w != nil)
			sendmouse(a, w, MouseScrollDown, x, y);
	}
	if(b & 32 && !(old & 32)){
		w := apphit(a, x, y);
		if(w != nil)
			sendmouse(a, w, MouseScrollLeft, x, y);
	}
	if(b & 64 && !(old & 64)){
		w := apphit(a, x, y);
		if(w != nil)
			sendmouse(a, w, MouseScrollRight, x, y);
	}
}

# ---------------------------------------------------------------------------
# window setup and the event loop

kbdreader(keys: chan of int)
{
	if(sys == nil)
		sys = load Sys Sys->PATH;
	fd := sys->open("/dev/keyboard", Sys->OREAD);
	if(fd == nil)
		return;
	buf := array[128] of byte;
	while((n := sys->read(fd, buf, len buf)) > 0){
		s := string buf[0:n];
		for(i := 0; i < len s; i++)
			keys <-= s[i];
	}
}

bytes2ptr(b: array of byte): ref Pointer
{
	if(len b < 1 + 4 * 12 || int b[0] != 'm')
		return nil;
	x := int string b[1:13];
	y := int string b[13:25];
	but := int string b[25:37];
	msec := int string b[37:49];
	return ref Pointer(but, (x, y), msec);
}

ptrreader(ptr: chan of ref Pointer)
{
	if(sys == nil)
		sys = load Sys Sys->PATH;
	fd := sys->open("/dev/pointer", Sys->OREAD);
	if(fd == nil)
		return;
	buf := array[1 + 4 * 12] of byte;
	while((n := sys->read(fd, buf, len buf)) > 0){
		p := bytes2ptr(buf[0:n]);
		if(p != nil)
			ptr <-= p;
	}
}

Application.run(a: self ref Application, ctxt: ref Context): string
{
	if(a.screen != nil)
		return "already running";
	init();
	wmlib = load Wmlib Wmlib->PATH;
	if(wmlib == nil)
		return "cannot load " + Wmlib->PATH;
	wmlib->init();
	if(ctxt == nil){
		ctxt = wmlib->makedrawcontext();
		if(ctxt == nil)
			return "no display";
	}
	a.ctxt = ctxt;
	a.disp = ctxt.display;

	fontpath := "/fonts/dejavu/DejaVuSansMono/unicode.14.font";
	font := Font.open(a.disp, fontpath);
	if(font == nil)
		font = Font.open(a.disp, "*default*");
	cw := 8;
	ch := 16;
	if(font != nil){
		cw = font.width("M");
		if(cw < 1)
			cw = 8;
		if(font.height > 0)
			ch = font.height;
	}
	cols := 100;
	rows := 40;
	rect := Rect((0, 0), (cols * cw, rows * ch));

	img: ref Image;
	if(ctxt.wm != nil){
		wm := wmlib->connect(ctxt);
		if(wm == nil)
			return "cannot connect to window manager";
		a.wm = wm;
		img = wmlib->reshape(wm, "new", rect, nil, "place");
		if(img == nil)
			return "cannot create window";
		wmlib->startinput(wm, "kbd" :: "ptr" :: nil);
	}else{
		wm := wmlib->connect(ctxt);
		if(wm == nil)
			return "cannot connect to display";
		a.wm = wm;
		scr := ctxt.screen;
		if(scr == nil)
			scr = Screen.allocate(ctxt.display.image, ctxt.display.color(Draw->White), 0);
		if(scr == nil)
			return "no screen";
		img = scr.newwindow(rect, Draw->Refbackup, Draw->Nofill);
		if(img == nil)
			return "cannot create window";
		spawn kbdreader(wm.kbd);
		spawn ptrreader(wm.ptr);
	}
	a.img = img;
	a.font = font;
	cols = img.r.dx() / cw;
	rows = img.r.dy() / ch;
	if(cols < 1)
		cols = 1;
	if(rows < 1)
		rows = 1;
	screen := ref TvScreen;
	screen.init(cols, rows, cw, ch);
	screen.attach(a.disp, img, font);
	a.screen = screen;

	if(a.root != nil){
		if(a.fullscreen)
			a.root.setrect(0, 0, cols, rows);
		setapp(a, a.root);
		if(a.focus == nil || findpath(a.root, a.focus) == nil){
			f := firstfocus(a.root);
			if(f != nil)
				a.setfocus(f);
		}
	}
	currapp = a;
	a.running = 1;
	a.draw();
	for(;;){
		alt {
		c := <-a.wm.ctl =>
			if(c != nil){
				(nil, ni, nil) := wmlib->wmctl(a.wm, c);
				if(ni != nil && ni != a.img){
					a.img = ni;
					cc := ni.r.dx() / cw;
					rr := ni.r.dy() / ch;
					if(cc < 1)
						cc = 1;
					if(rr < 1)
						rr = 1;
					a.screen.attach(a.disp, ni, font);
					a.screen.resize(cc, rr);
					if(a.root != nil && a.fullscreen)
						a.root.setrect(0, 0, cc, rr);
					a.draw();
				}
			}
		k := <-a.wm.kbd =>
			appdispatchkey(a, k);
			a.draw();
		p := <-a.wm.ptr =>
			if(a.mouseon)
				apppointer(a, p);
			a.draw();
		u := <-a.updates =>
			if(u != nil)
				u();
			a.draw();
		ev := <-a.events =>
			if(ev.kind == EventKey)
				appdispatchkey(a, ev.key);
			else if(a.screen != nil)
				apppointer(a, ref Pointer(ev.buttons, (ev.x * a.screen.cw, ev.y * a.screen.ch), 0));
			a.draw();
		<-a.stopch =>
			break;
		}
	}
	a.running = 0;
	return "";
}

# ---------------------------------------------------------------------------
# TextArea

mktextarea(): ref Widget
{
	w := mkbase(KTextArea);
	w.ta = ref TextAreaData("", "", 0, 0, 0, 0, 0, nil, nil, nil,
		0, 0, 0, DefSelFg, DefSelBg, nil, 1, 1, 0, nil, nil,
		0, "", thestyles.secondarytext, thestyles.tertiarytext, Default, 0, 0, 0, Default, 0, 0, 0, 0, 0, 0, nil);
	taundoreset(w.ta);
	return w;
}

TextAreaData.settext(d: self ref TextAreaData, text: string)
{
	d.text = taexpandtabs(text);
	d.row = 0;
	d.column = 0;
	d.offsetrow = 0;
	d.offsetcol = 0;
	d.selrow = 0;
	d.selcol = 0;
	d.selecting = 0;
	taundoreset(d);
}

TextAreaData.gettext(d: self ref TextAreaData): string
{
	return d.text;
}

talinepos(text: string, row: int): (int, int)
{
	start := 0;
	r := 0;
	for(i := 0; i < len text; i++){
		if(r == row)
			break;
		if(text[i] == '\n'){
			r++;
			start = i + 1;
		}
	}
	if(r < row)
		return (len text, len text);
	end := start;
	while(end < len text && text[end] != '\n')
		end++;
	return (start, end);
}

talines(text: string): int
{
	n := 1;
	for(i := 0; i < len text; i++)
		if(text[i] == '\n')
			n++;
	return n;
}

tainsert(w: ref Widget, str: string)
{
	d := w.ta;
	str = taexpandtabs(str);
	tadelsel(w);
	if(d.maxlength > 0){
		avail := d.maxlength - len d.text;
		if(avail < 0)
			avail = 0;
		if(len str > avail)
			str = str[0:avail];
		if(str == "")
			return;
	}
	(start, nil) := talinepos(d.text, d.row);
	idx := start + d.column;
	d.text = d.text[0:idx] + str + d.text[idx:];
	d.column += len str;
	d.selrow = d.row;
	d.selcol = d.column;
	taundopush(d);
	if(d.changedfn != nil)
		d.changedfn(d.text);
}

tabackspace(w: ref Widget)
{
	d := w.ta;
	if(tadelsel(w)){
		d.selrow = d.row;
		d.selcol = d.column;
		taundopush(d);
		if(d.changedfn != nil)
			d.changedfn(d.text);
		return;
	}
	(start, end) := talinepos(d.text, d.row);
	if(d.column > 0){
		idx := start + d.column;
		d.text = d.text[0:idx-1] + d.text[idx:];
		d.column--;
	}else if(d.row > 0){
		d.text = d.text[0:start-1] + d.text[start:];
		d.row--;
		(pstart, pend) := talinepos(d.text, d.row);
		d.column = pend - pstart;
	}
	d.selrow = d.row;
	d.selcol = d.column;
	taundopush(d);
	if(d.changedfn != nil)
		d.changedfn(d.text);
}

tadelete(w: ref Widget)
{
	d := w.ta;
	if(tadelsel(w)){
		d.selrow = d.row;
		d.selcol = d.column;
		taundopush(d);
		if(d.changedfn != nil)
			d.changedfn(d.text);
		return;
	}
	(start, end) := talinepos(d.text, d.row);
	idx := start + d.column;
	if(d.column < end - start)
		d.text = d.text[0:idx] + d.text[idx+1:];
	else if(end < len d.text)
		d.text = d.text[0:idx] + d.text[idx+1:];
	else
		return;
	d.selrow = d.row;
	d.selcol = d.column;
	taundopush(d);
	if(d.changedfn != nil)
		d.changedfn(d.text);
}

tahandle(w: ref Widget, key: int): int
{
	d := w.ta;
	if(d.disabled)
		return 0;
	(start, end) := talinepos(d.text, d.row);
	linelen := end - start;
	nlines := talines(d.text);
	(nil, nil, nil, ih) := w.getinnerrect();
	if(d.wrap){
		case key {
		keyboard->Up =>
			tamovevisual(w, -1);
			d.selrow = d.row;
			d.selcol = d.column;
			return 1;
		keyboard->Down =>
			tamovevisual(w, 1);
			d.selrow = d.row;
			d.selcol = d.column;
			return 1;
		keyboard->Pgup =>
			tamovevisual(w, -ih);
			d.selrow = d.row;
			d.selcol = d.column;
			return 1;
		keyboard->Pgdown =>
			tamovevisual(w, ih);
			d.selrow = d.row;
			d.selcol = d.column;
			return 1;
		}
	}
	case key {
	9 =>
		tabs := "";
		for(k := 0; k < tabsize; k++)
			tabs[len tabs] = ' ';
		tainsert(w, tabs);
		return 1;
	17 =>
		if(d.copyfn != nil && d.hasselection())
			d.copyfn(d.getselection());
		return 1;
	24 =>
		if(d.hasselection()){
			if(d.copyfn != nil)
				d.copyfn(d.getselection());
			tadelsel(w);
			d.selrow = d.row;
			d.selcol = d.column;
			taundopush(d);
			if(d.changedfn != nil)
				d.changedfn(d.text);
		}
		return 1;
	22 =>
		if(d.pastefn != nil){
			s := d.pastefn();
			if(s != nil)
				tainsert(w, s);
		}
		return 1;
	12 =>
		d.selectall();
		return 1;
	26 =>
		d.undo();
		return 1;
	25 =>
		d.redo();
		return 1;
	8 or 16r7F =>
		tabackspace(w);
	keyboard->Del =>
		tadelete(w);
	keyboard->Left =>
		if(d.column > 0)
			d.column--;
		else if(d.row > 0){
			d.row--;
			(ps, pe) := talinepos(d.text, d.row);
			d.column = pe - ps;
		}
	keyboard->Right =>
		if(d.column < linelen)
			d.column++;
		else if(d.row < nlines - 1){
			d.row++;
			d.column = 0;
		}
	keyboard->Up =>
		if(d.row > 0)
			d.row--;
	keyboard->Down =>
		if(d.row < nlines - 1)
			d.row++;
	keyboard->Home =>
		d.column = 0;
	keyboard->End =>
		d.column = linelen;
	keyboard->Pgup =>
		d.row -= ih;
		if(d.row < 0)
			d.row = 0;
	keyboard->Pgdown =>
		d.row += ih;
		if(d.row >= nlines)
			d.row = nlines - 1;
	'\n' or 16r0D =>
		tainsert(w, "\n");
		d.row++;
		d.column = 0;
	* =>
		if(key >= 32 && key < keyboard->Spec){
			ks := "";
			ks[len ks] = key;
			tainsert(w, ks);
		}else
			return 0;
	}
	# keep the column inside the (possibly new) line
	(s2, e2) := talinepos(d.text, d.row);
	if(d.column > e2 - s2)
		d.column = e2 - s2;
	# keyboard movement clears any selection
	d.selrow = d.row;
	d.selcol = d.column;
	if(d.movedfn != nil)
		d.movedfn();
	return 1;
}

drawtextarea(w: ref Widget, s: ref TvScreen)
{
	d := w.ta;
	if(d == nil)
		return;
	if(d.wrap){
		drawtextareawrap(w, s);
		return;
	}
	(ix, iy, iw, ih) := w.getinnerrect();
	if(iw <= 0 || ih <= 0)
		return;
	lw := 0;
	if(d.labelwidth > 0)
		lw = d.labelwidth;
	else
		lw = len d.label;
	if(lw > iw)
		lw = iw;
	if(lw > 0){
		lbg := w.bg;
		if(d.labelbg != Default)
			lbg = d.labelbg;
		s.print(ix, iy, ellipsis(d.label, lw), Style(d.labelcolor, lbg, d.labelattr), lw);
		ix += lw;
		iw -= lw;
		if(iw <= 0)
			return;
	}
	if(d.width > 0 && d.width < iw)
		iw = d.width;
	if(d.height > 0 && d.height < ih)
		ih = d.height;
	fbg := w.bg;
	if(d.fieldbg != Default)
		fbg = d.fieldbg;
	if(d.text == "" && d.placeholder != "")
		pbg := fbg;
		if(d.placeholderbg != Default)
			pbg = d.placeholderbg;
		s.print(ix, iy, ellipsis(d.placeholder, iw), Style(d.placeholdercolor, pbg, d.placeholderattr), iw);
	colw := d.fieldwidth;
	if(colw <= 0 || colw > iw)
		colw = iw;
	if(d.row < d.offsetrow)
		d.offsetrow = d.row;
	if(d.row >= d.offsetrow + ih)
		d.offsetrow = d.row - ih + 1;
	if(d.offsetrow < 0)
		d.offsetrow = 0;
	if(d.column < d.offsetcol)
		d.offsetcol = d.column;
	if(d.column >= d.offsetcol + colw)
		d.offsetcol = d.column - colw + 1;
	if(d.offsetcol < 0)
		d.offsetcol = 0;
	nlines := talines(d.text);
	sel := d.hasselection();
	sr := 0;
	sc := 0;
	er := 0;
	ec := 0;
	if(sel)
		(sr, sc, er, ec) = taselection(d);
	for(i := 0; i < ih && d.offsetrow + i < nlines; i++){
		l := d.offsetrow + i;
		(start, end) := talinepos(d.text, l);
		full := d.text[start:end];
		line := "";
		if(d.offsetcol < len full)
			line = full[d.offsetcol:];
		s.print(ix, iy + i, line, Style(d.textcolor, fbg, d.textattr), colw);
		if(sel && l >= sr && l <= er){
			a := 0;
			b := len full;
			if(l == sr)
				a = sc;
			if(l == er)
				b = ec;
			if(a < d.offsetcol)
				a = d.offsetcol;
			if(b > d.offsetcol + colw)
				b = d.offsetcol + colw;
			if(a < b){
				x0 := ix + a - d.offsetcol;
				s.fill(x0, iy + i, b - a, 1, Style(d.selectfg, d.selectbg, d.selattr));
				s.print(x0, iy + i, full[a:b], Style(d.selectfg, d.selectbg, d.selattr), b - a);
			}
		}
	}
	if(w.focusedflag)
		s.setcursor(ix + d.column - d.offsetcol, iy + d.row - d.offsetrow);
}

# ---------------------------------------------------------------------------
# TreeView

mktreeview(): ref Widget
{
	w := mkbase(KTreeView);
	w.tree = ref TreeData(nil, nil, 0, DefMain, DefSecondary, DefSelFg, DefSelBg, nil, nil, 2, 1, nil, 0, nil, 0);
	return w;
}

mkimage(): ref Widget
{
	w := mkbase(KImage);
	w.image = ref ImageData(nil, 0, 0, 0, 500, AlignCenter, AlignMiddle, "", 0, DitheringFloydSteinberg, Default, Default, 0, 0);
	return w;
}

mkansiwriter(tv: ref Widget): ref AnsiWriter
{
	a := ref AnsiWriter(tv, "", Default, Default, AttrNone, 0, "", 0);
	if(tv != nil && tv.text != nil)
		tv.text.dynamiccolors = 1;
	return a;
}

TreeNode.add(n: self ref TreeNode, text: string): ref TreeNode
{
	c := ref TreeNode(text, n, nil, 0, Default, 1, "", Style(Default, Default, 0), Style(Default, Default, 0), nil, 0);
	n.children = appendnode(n.children, c);
	return c;
}

appendnode(l: list of ref TreeNode, n: ref TreeNode): list of ref TreeNode
{
	if(l == nil)
		return n :: nil;
	return hd l :: appendnode(tl l, n);
}

TreeData.setroot(d: self ref TreeData, text: string): ref TreeNode
{
	r := ref TreeNode(text, nil, nil, 1, Default, 1, "", Style(Default, Default, 0), Style(Default, Default, 0), nil, 0);
	d.root = r;
	d.current = r;
	d.offset = 0;
	return r;
}

TreeData.addnode(d: self ref TreeData, parent: ref TreeNode, text: string): ref TreeNode
{
	if(parent == nil)
		parent = d.root;
	if(parent == nil)
		return nil;
	return parent.add(text);
}

TreeData.select(d: self ref TreeData, node: ref TreeNode)
{
	if(node != nil)
		d.current = node;
}

TreeData.getcurrent(d: self ref TreeData): ref TreeNode
{
	return d.current;
}

TreeItem: adt
{
	n:	ref TreeNode;
	depth:	int;
};

appenditem(l: list of TreeItem, it: TreeItem): list of TreeItem
{
	if(l == nil)
		return it :: nil;
	return hd l :: appenditem(tl l, it);
}

treewalk(n: ref TreeNode, depth, toplevel: int, acc: list of TreeItem): list of TreeItem
{
	if(n == nil)
		return acc;
	if(depth >= toplevel)
		acc = appenditem(acc, TreeItem(n, depth));
	if(n.expanded)
		for(l := n.children; l != nil; l = tl l)
			acc = treewalk(hd l, depth + 1, toplevel, acc);
	return acc;
}

treeitems(d: ref TreeData): array of TreeItem
{
	l := treewalk(d.root, 0, d.toplevel, nil);
	n := 0;
	for(t := l; t != nil; t = tl t)
		n++;
	a := array[n] of TreeItem;
	i := 0;
	for(t = l; t != nil; t = tl t){
		a[i] = hd t;
		i++;
	}
	return a;
}

treeindex(a: array of TreeItem, node: ref TreeNode): int
{
	for(i := 0; i < len a; i++)
		if(a[i].n == node)
			return i;
	return -1;
}

treeselect(w: ref Widget, node: ref TreeNode)
{
	d := w.tree;
	if(node == nil || node == d.current)
		return;
	d.current = node;
	if(d.changedfn != nil)
		d.changedfn(node);
}

treeactivate(w: ref Widget)
{
	d := w.tree;
	if(d.current == nil)
		return;
	if(d.current.selectedfn != nil)
		d.current.selectedfn(d.current);
	if(d.selectedfn != nil)
		d.selectedfn(d.current);
}

drawtree(w: ref Widget, s: ref TvScreen)
{
	d := w.tree;
	if(d == nil || d.root == nil)
		return;
	(ix, iy, iw, ih) := w.getinnerrect();
	if(iw <= 0 || ih <= 0)
		return;
	a := treeitems(d);
	n := len a;
	if(n == 0)
		return;
	maxrel := 0;
	for(j := 0; j < n; j++)
		if(a[j].depth - d.toplevel > maxrel)
			maxrel = a[j].depth - d.toplevel;
	ci := treeindex(a, d.current);
	if(ci < 0)
		ci = 0;
	if(ci < d.offset)
		d.offset = ci;
	if(ci >= d.offset + ih)
		d.offset = ci - ih + 1;
	if(d.offset < 0)
		d.offset = 0;
	for(row := 0; row < ih; row++){
		idx := d.offset + row;
		if(idx >= n)
			break;
		it := a[idx];
		y := iy + row;
		sel := it.n == d.current;
		nfg := d.textcolor;
		nbg := Default;
		nattr := AttrNone;
		if(styleset(it.n.textstyle)){
			nfg = it.n.textstyle.fg;
			nbg = it.n.textstyle.bg;
			nattr = it.n.textstyle.attr;
		}
		if(it.n.color != Default)
			nfg = it.n.color;
		if(sel){
			if(styleset(it.n.selectedstyle)){
				nfg = it.n.selectedstyle.fg;
				nbg = it.n.selectedstyle.bg;
				nattr = it.n.selectedstyle.attr;
				s.fill(ix, y, iw, 1, Style(nfg, nbg, nattr));
			}else{
				nfg = d.selectedcolor;
				s.fill(ix, y, iw, 1, Style(d.selectedcolor, d.selectedbg, AttrNone));
			}
		}
		rel := it.depth - d.toplevel;
		ind := d.indent;
		if(it.n.indent > 0)
			ind = it.n.indent;
		x := ix + rel * ind;
		if(d.align && !d.graphics)
			x = ix + maxrel * d.indent;
		if(d.prefixes != nil && len d.prefixes > 0){
			p := d.prefixes[rel % len d.prefixes];
			s.print(x, y, p, Style(d.indicatorcolor, Default, AttrNone), len p);
			x += len p;
		}else if(d.graphics){
			if(it.n.children != nil){
				mark := 16r25B8;	# right-pointing triangle
				if(it.n.expanded)
					mark = 16r25BE;	# down-pointing triangle
				s.setcell(x, y, mark, Style(d.indicatorcolor, Default, AttrNone));
			}
			x += 2;
		}
		s.print(x, y, ellipsis(it.n.text, ix + iw - x), Style(nfg, nbg, nattr), ix + iw - x);
	}
	if(n > ih)
		drawscrollbar(s, ix, iy, iw, ih, d.offset, n);
}

treehandle(w: ref Widget, key: int): int
{
	d := w.tree;
	if(d == nil || d.root == nil)
		return 0;
	a := treeitems(d);
	n := len a;
	if(n == 0)
		return 0;
	ci := treeindex(a, d.current);
	if(ci < 0)
		ci = 0;
	(nil, nil, nil, ih) := w.getinnerrect();
	case key {
	keyboard->Up =>
		treeselect(w, a[treenext(a, ci, -1)].n);
	keyboard->Down =>
		treeselect(w, a[treenext(a, ci, 1)].n);
	keyboard->Right =>
		cur := d.current;
		if(cur.children != nil){
			if(!cur.expanded)
				cur.expanded = 1;
			else
				treeselect(w, hd cur.children);
		}
	keyboard->Left =>
		cur := d.current;
		if(cur.expanded && cur.children != nil)
			cur.expanded = 0;
		else if(cur.parent != nil)
			treeselect(w, cur.parent);
	keyboard->Pgup =>
		ti := ci - ih;
		if(ti < 0)
			ti = 0;
		treeselect(w, a[treenext(a, ti, -1)].n);
	keyboard->Pgdown =>
		tj := ci + ih;
		if(tj >= n)
			tj = n - 1;
		treeselect(w, a[treenext(a, tj, 1)].n);
	'\n' or 16r0D =>
		treeactivate(w);
		return 1;
	' ' =>
		cur := d.current;
		if(cur.children != nil)
			cur.expanded = !cur.expanded;
	* =>
		if(d.donefn != nil){
			d.donefn(key);
			return 1;
		}
		return 0;
	}
	return 1;
}

# ---------------------------------------------------------------------------
# TextView selection

selrange(t: ref TextData): (int, int, int, int)
{
	sl := t.selstartline;
	sc := t.selstartcol;
	el := t.selendline;
	ec := t.selendcol;
	if(sl > el || (sl == el && sc > ec)){
		(sl, el) = (el, sl);
		(sc, ec) = (ec, sc);
	}
	return (sl, sc, el, ec);
}

hasselection(t: ref TextData): int
{
	if(t == nil || !t.selectable)
		return 0;
	(sl, sc, el, ec) := selrange(t);
	return sl != el || sc != ec;
}

TextData.settext(d: self ref TextData, text: string)
{
	d.text = text;
	d.cachetext = "";
	d.cachew = -1;
	d.lines = nil;
	d.linecss = nil;
	d.offset = 0;
}

TextData.gettext(d: self ref TextData): string
{
	return d.text;
}

TextData.getselection(d: self ref TextData): string
{
	if(d.lines == nil || !hasselection(d))
		return "";
	(sl, sc, el, ec) := selrange(d);
	out := "";
	for(l := sl; l <= el && l < len d.lines; l++){
		line := d.lines[l];
		a := 0;
		b := len line;
		if(l == sl)
			a = sc;
		if(l == el)
			b = ec;
		if(a < 0)
			a = 0;
		if(b > len line)
			b = len line;
		if(a < b)
			out += line[a:b];
		if(l < el)
			out += "\n";
	}
	return out;
}

textpos(w: ref Widget, x, y: int): (int, int)
{
	(ix, iy, iw, nil) := w.getinnerrect();
	t := w.text;
	if(t == nil)
		return (0, 0);
	buildcache(t, iw);
	if(t.lines == nil || len t.lines == 0)
		return (0, 0);
	line := t.offset + (y - iy);
	if(line < 0)
		line = 0;
	if(line >= len t.lines)
		line = len t.lines - 1;
	pad := 0;
	case t.align {
	AlignCenter =>
		pad = (iw - len t.lines[line]) / 2;
	AlignRight =>
		pad = iw - len t.lines[line];
	}
	col := x - ix - pad;
	if(col < 0)
		col = 0;
	if(col > len t.lines[line])
		col = len t.lines[line];
	return (line, col);
}

# ---------------------------------------------------------------------------
# Image: sample the source into upper-half blocks
#
# Each cell shows two source pixels: the upper half block's foreground is
# the top pixel and its background is the bottom pixel.  This is the same
# idea as tview's Image, without dithering: tview dithers because a
# terminal palette is small, while Inferno's Draw has 24-bit colour.

drawimage(w: ref Widget, s: ref TvScreen)
{
	d := w.image;
	if(d == nil || d.img == nil || s.disp == nil)
		return;
	(ix, iy, iw, ih) := w.getinnerrect();
	if(iw <= 0 || ih <= 0)
		return;
	if(d.label != ""){
		lw := d.labelwidth;
		if(lw <= 0)
			lw = len d.label + 1;
		lbg := w.bg;
		if(d.labelbg != Default)
			lbg = d.labelbg;
		s.print(ix, iy, ellipsis(d.label, lw), Style(d.labelcolor, lbg, d.labelattr), lw);
		ix += lw;
		iw -= lw;
		if(iw <= 0)
			return;
	}
	src := d.img;
	ipw := src.r.dx();
	iph := src.r.dy();
	if(ipw <= 0 || iph <= 0)
		return;

	asp := d.aspect;
	if(asp <= 0)
		asp = 500;
	tw := iw;
	th := ih;
	if(d.width > 0)
		tw = d.width;
	else if(d.width < 0)
		tw = iw * (-d.width) / 100;
	if(d.height > 0)
		th = d.height;
	else if(d.height < 0)
		th = ih * (-d.height) / 100;
	if(d.width == 0 && d.height == 0){
		th = tw * iph * asp / (ipw * 1000);
		if(th > ih){
			th = ih;
			tw = th * ipw * 1000 / (iph * asp);
		}
	}else if(d.width == 0)
		tw = th * ipw * 1000 / (iph * asp);
	else if(d.height == 0)
		th = tw * iph * asp / (ipw * 1000);
	if(tw > iw)
		tw = iw;
	if(th > ih)
		th = ih;
	if(tw < 1)
		tw = 1;
	if(th < 1)
		th = 1;

	bx := ix;
	by := iy;
	case d.alignh {
	AlignCenter =>
		bx = ix + (iw - tw) / 2;
	AlignRight =>
		bx = ix + iw - tw;
	}
	case d.alignv {
	AlignMiddle =>
		by = iy + (ih - th) / 2;
	AlignBottom =>
		by = iy + ih - th;
	}

	# Work in RGB24 so a row is three bytes per pixel.
	rgb := src;
	if(!src.chans.eq(Draw->RGB24)){
		rgb = s.disp.newimage(src.r, Draw->RGB24, 0, Draw->Black);
		if(rgb == nil)
			return;
		rgb.draw(rgb.r, src, nil, src.r.min);
	}
	nsamp := tw * 2 * th;
	samp := array[nsamp] of int;
	rowbuf := array[ipw * 3] of byte;
	for(h := 0; h < 2 * th; h++){
		ys := h * iph / (2 * th);
		if(ys >= iph)
			ys = iph - 1;
		rt := Rect((rgb.r.min.x, rgb.r.min.y + ys), (rgb.r.max.x, rgb.r.min.y + ys + 1));
		if(rgb.readpixels(rt, rowbuf) != len rowbuf)
			break;
		for(cx := 0; cx < tw; cx++){
			sx := cx * ipw / tw;
			if(sx >= ipw)
				sx = ipw - 1;
			samp[h*tw+cx] = (int rowbuf[sx*3] << 16) | (int rowbuf[sx*3+1] << 8) | int rowbuf[sx*3+2];
		}
	}
	levels := 256;
	if(d.colors > 0 && d.colors < TrueColor)
		levels = quantlevels(d.colors);
	if(levels < 256){
		if(d.dithering == DitheringFloydSteinberg)
			fldither(samp, tw, 2 * th, levels);
		else
			for(i := 0; i < len samp; i++)
				samp[i] = quantizergb(samp[i], levels);
	}
	for(cy := 0; cy < th; cy++){
		for(cx := 0; cx < tw; cx++){
			fg := samp[(2*cy)*tw+cx];
			bg := samp[(2*cy+1)*tw+cx];
			s.setcell(bx + cx, by + cy, 16r2580, Style(fg, bg, AttrNone));
		}
	}
}

# ---------------------------------------------------------------------------
# ANSI writer
#
# Limbo strings are UTF-8 runes, so the parser is rune based.  SGR
# sequences become tview style tags.  DEC Special Graphics (ESC ( 0),
# what ncurses uses for line drawing) is mapped to the Unicode box
# drawing characters, i.e. its UTF-8 equivalents.

splitfields(s: string): array of string
{
	n := 1;
	for(i := 0; i < len s; i++)
		if(s[i] == ';')
			n++;
	a := array[n] of string;
	j := 0;
	start := 0;
	for(i = 0; i < len s; i++)
		if(s[i] == ';'){
			a[j] = s[start:i];
			j++;
			start = i + 1;
		}
	a[j] = s[start:];
	return a;
}

ansicolorname(n: int): int
{
	case n {
	0 => return Black;
	1 => return Maroon;
	2 => return Green;
	3 => return Olive;
	4 => return Navy;
	5 => return Purple;
	6 => return Teal;
	7 => return Silver;
	8 => return Grey;
	9 => return Red;
	10 => return Lime;
	11 => return Yellow;
	12 => return Blue;
	13 => return Fuchsia;
	14 => return Aqua;
	15 => return White;
	}
	return Default;
}

ansi256(n: int): int
{
	if(n < 16)
		return ansicolorname(n);
	if(n <= 231){
		r := (n - 16) / 36;
		g := ((n - 16) / 6) % 6;
		b := (n - 16) % 6;
		return ((255 * r / 5) << 16) | ((255 * g / 5) << 8) | (255 * b / 5);
	}
	if(n <= 255){
		g := 255 * (n - 232) / 23;
		return (g << 16) | (g << 8) | g;
	}
	return Default;
}

colstr(c: int): string
{
	if(c == Default)
		return "-";
	return sys->sprint("#%02x%02x%02x", (c >> 16) & 255, (c >> 8) & 255, c & 255);
}

attrstr(attr: int): string
{
	if(attr == AttrNone)
		return "-";
	s := "";
	if(attr & AttrBold)
		s[len s] = 'b';
	if(attr & AttrUnderline)
		s[len s] = 'u';
	if(attr & AttrReverse)
		s[len s] = 'r';
	if(attr & AttrItalic)
		s[len s] = 'i';
	return s;
}

ansiapply(a: ref AnsiWriter, param: string)
{
	fields := splitfields(param);
	i := 0;
	while(i < len fields){
		f := fields[i];
		case f {
		"" or "0" =>
			a.fg = Default;
			a.bg = Default;
			a.attr = AttrNone;
		"1" =>
			a.attr |= AttrBold;
		"2" or "22" =>
			a.attr &= ~AttrBold;
		"3" =>
			a.attr |= AttrItalic;
		"23" =>
			a.attr &= ~AttrItalic;
		"4" =>
			a.attr |= AttrUnderline;
		"24" =>
			a.attr &= ~AttrUnderline;
		"7" =>
			a.attr |= AttrReverse;
		"27" =>
			a.attr &= ~AttrReverse;
		"30" or "31" or "32" or "33" or "34" or "35" or "36" or "37" =>
			a.fg = ansicolorname(int f - 30);
		"39" =>
			a.fg = Default;
		"40" or "41" or "42" or "43" or "44" or "45" or "46" or "47" =>
			a.bg = ansicolorname(int f - 40);
		"49" =>
			a.bg = Default;
		"90" or "91" or "92" or "93" or "94" or "95" or "96" or "97" =>
			a.fg = ansicolorname(int f - 82);
		"100" or "101" or "102" or "103" or "104" or "105" or "106" or "107" =>
			a.bg = ansicolorname(int f - 92);
		"38" or "48" =>
			c := Default;
			if(i + 1 < len fields){
				if(fields[i+1] == "5" && i + 2 < len fields){
					c = ansi256(int fields[i+2]);
					i += 2;
				}else if(fields[i+1] == "2" && i + 4 < len fields){
					r := int fields[i+2];
					g := int fields[i+3];
					b := int fields[i+4];
					c = (r << 16) | (g << 8) | b;
					i += 4;
				}
			}
			if(f == "38")
				a.fg = c;
			else
				a.bg = c;
		}
		i++;
	}
	# Emit a fully specified tag; "-" in a field means the default.
	tag := "";
	if(a.fg == Default && a.bg == Default && a.attr == AttrNone)
		tag = "[-]";
	else
		tag = "[" + colstr(a.fg) + ":" + colstr(a.bg) + ":" + attrstr(a.attr) + "]";
	a.out += tag;
}

# DEC Special Graphics: the characters ncurses emits with ESC ( 0,
# translated to their Unicode equivalents.
decgraphic(c: int): int
{
	case c {
	'`' => return 16r25C6;	# ◆
	'a' => return 16r2592;	# ▒
	'f' => return 16r00B0;	# °
	'g' => return 16r00B1;	# ±
	'j' => return 16r2518;	# ┘
	'k' => return 16r2510;	# ┐
	'l' => return 16r250C;	# ┌
	'm' => return 16r2514;	# └
	'n' => return 16r253C;	# ┼
	'o' => return 16r23BA;	# ⎺
	'p' => return 16r23BB;	# ⎻
	'q' => return 16r2500;	# ─
	'r' => return 16r23BC;	# ⎼
	's' => return 16r23BD;	# ⎽
	't' => return 16r251C;	# ├
	'u' => return 16r2524;	# ┤
	'v' => return 16r2534;	# ┴
	'w' => return 16r252C;	# ┬
	'x' => return 16r2502;	# │
	'y' => return 16r2264;	# ≤
	'z' => return 16r2265;	# ≥
	'{' => return 16r03C0;	# π
	'|' => return 16r2260;	# ≠
	'}' => return 16r00A3;	# £
	'~' => return 16r00B7;	# ·
	}
	return c;
}

AnsiWriter.reset(a: self ref AnsiWriter)
{
	a.out = "";
	a.fg = Default;
	a.bg = Default;
	a.attr = AttrNone;
	a.state = 0;
	a.param = "";
	a.altcharset = 0;
	if(a.tv != nil && a.tv.text != nil)
		a.tv.text.text = "";
}

AnsiWriter.gettext(a: self ref AnsiWriter): string
{
	return a.out;
}

AnsiWriter.write(a: self ref AnsiWriter, s: string): int
{
	for(i := 0; i < len s; i++){
		r := s[i];
		case a.state {
		0 =>
			if(r == 16r1b){
				a.state = 1;
				continue;
			}
			if(r == 13){
				# CR: a progress line is rewritten.  Ignore CRLF.
				if(i + 1 < len s && s[i+1] == '\n')
					continue;
				j := len a.out;
				while(j > 0 && a.out[j-1] != '\n')
					j--;
				a.out = a.out[0:j];
				continue;
			}
			if(r == 8){
				if(len a.out > 0)
					a.out = a.out[0:len a.out-1];
				continue;
			}
			if(r == '['){
				a.out += "[[]";
				continue;
			}
			if(a.altcharset)
				r = decgraphic(r);
			a.out[len a.out] = r;
		1 =>
			a.state = 0;
			case r {
			'[' =>
				a.param = "";
				a.state = 2;
			'(' =>
				a.state = 4;
			']' or 'P' or 'X' or '^' or '_' =>
				a.state = 3;
			'c' =>
				a.fg = Default;
				a.bg = Default;
				a.attr = AttrNone;
				a.out += "[-]";
			}
		2 =>
			if((r >= '0' && r <= '?') || (r >= ' ' && r <= '/')){
				a.param[len a.param] = r;
			}else if(r >= '@' && r <= '~'){
				case r {
				'm' =>
					ansiapply(a, a.param);
				'E' =>
					n := int a.param;
					if(n < 1)
						n = 1;
					for(k := 0; k < n; k++)
						a.out += "\n";
				'K' =>
					j := len a.out;
					while(j > 0 && a.out[j-1] != '\n')
						j--;
					a.out = a.out[0:j];
				}
				a.state = 0;
			}else
				a.state = 0;
		3 =>
			if(r == 16r1b)
				a.state = 1;
			else if(r == 7)
				a.state = 0;
		4 =>
			if(r == '0')
				a.altcharset = 1;
			else if(r == 'B')
				a.altcharset = 0;
			a.state = 0;
		}
	}
	if(a.tv != nil && a.tv.text != nil){
		a.tv.text.dynamiccolors = 1;
		a.tv.text.text = a.out;
	}
	return len s;
}

# ---------------------------------------------------------------------------
# InputField autocomplete

inputrefresh(w: ref Widget)
{
	d := w.input;
	if(d.suggestfn == nil || len d.text == 0){
		d.acopen = 0;
		d.acindex = 0;
		d.acsugg = nil;
		return;
	}
	sug := d.suggestfn(d.text);
	d.acsugg = sug;
	if(sug != nil && len sug > 0){
		d.acopen = 1;
		if(d.acindex >= len sug)
			d.acindex = 0;
	}else{
		d.acopen = 0;
		d.acindex = 0;
	}
}

inputaccept(w: ref Widget)
{
	d := w.input;
	if(d.acsugg == nil || d.acindex < 0 || d.acindex >= len d.acsugg)
		return;
	d.text = d.acsugg[d.acindex];
	d.cursor = len d.text;
	d.offset = 0;
	d.acopen = 0;
	d.acindex = 0;
	if(d.changedfn != nil)
		d.changedfn(d.text);
	if(d.autocompletedfn != nil)
		d.autocompletedfn(d.text);
}

inputacrect(w: ref Widget, s: ref TvScreen): (int, int, int, int)
{
	d := w.input;
	n := 0;
	if(d.acsugg != nil)
		n = len d.acsugg;
	h := n + 2;
	if(h > 9)
		h = 9;
	wid := 10;
	for(i := 0; i < n; i++){
		l := len d.acsugg[i] + 4;
		if(l > wid)
			wid = l;
	}
	if(wid > s.cols)
		wid = s.cols;
	x := w.x;
	y := w.y + w.height;
	if(y + h > s.rows)
		y = w.y - h;
	if(y < 0)
		y = 0;
	if(x + wid > s.cols)
		x = s.cols - wid;
	if(x < 0)
		x = 0;
	return (x, y, wid, h);
}

drawautocomplete(w: ref Widget, s: ref TvScreen)
{
	d := w.input;
	(x, y, wid, h) := inputacrect(w, s);
	if(h < 3 || wid < 3)
		return;
	popfg := Default;
	popbg := w.bg;
	popattr := AttrNone;
	if(styleset(d.acbg)){
		popfg = d.acbg.fg;
		popbg = d.acbg.bg;
		popattr = d.acbg.attr;
	}
	s.fill(x, y, wid, h, Style(popfg, popbg, popattr));
	bs := Style(16r707070, popbg, AttrNone);
	s.setcell(x, y, 16r250C, bs);
	s.setcell(x+wid-1, y, 16r2510, bs);
	s.setcell(x, y+h-1, 16r2514, bs);
	s.setcell(x+wid-1, y+h-1, 16r2518, bs);
	for(i := x+1; i < x+wid-1; i++){
		s.setcell(i, y, 16r2500, bs);
		s.setcell(i, y+h-1, 16r2500, bs);
	}
	for(i = y+1; i < y+h-1; i++){
		s.setcell(x, i, 16r2502, bs);
		s.setcell(x+wid-1, i, 16r2502, bs);
	}
	n := 0;
	if(d.acsugg != nil)
		n = len d.acsugg;
	vis := h - 2;
	off := 0;
	if(d.acindex >= vis)
		off = d.acindex - vis + 1;
	for(i = 0; i < vis && off + i < n; i++){
		idx := off + i;
		yy := y + 1 + i;
		ist := Style(Default, popbg, AttrNone);
		if(styleset(d.acmain))
			ist = d.acmain;
		if(idx == d.acindex){
			selst := Style(DefSelFg, DefSelBg, AttrNone);
			if(styleset(d.acselected))
				selst = d.acselected;
			s.fill(x+1, yy, wid-2, 1, Style(selst.fg, selst.bg, selst.attr));
			ist = selst;
		}
		if(d.acusetags)
			drawtagged(s, x+2, yy, d.acsugg[idx], ist.fg, ist.bg, wid-4, 0);
		else
			s.print(x+2, yy, ellipsis(d.acsugg[idx], wid-4), ist, wid-4);
	}
}

inputacmouse(w: ref Widget, x, y: int): int
{
	d := w.input;
	if(!d.acopen)
		return 0;
	if(w.app == nil || w.app.screen == nil)
		return 0;
	(x0, y0, ww, hh) := inputacrect(w, w.app.screen);
	if(x < x0 || x >= x0 + ww || y < y0 || y >= y0 + hh)
		return 0;
	vis := hh - 2;
	off := 0;
	if(d.acindex >= vis)
		off = d.acindex - vis + 1;
	idx := off + (y - y0 - 1);
	if(idx >= 0 && d.acsugg != nil && idx < len d.acsugg)
		d.acindex = idx;
	return 1;
}

# ---------------------------------------------------------------------------
# Paste

Widget.setpastefunc(w: self ref Widget, f: ref fn(text: string)): ref Widget
{
	w.pastefn = f;
	return w;
}

Widget.paste(w: self ref Widget, text: string): int
{
	if(w.pastefn != nil){
		w.pastefn(text);
		return 1;
	}
	case w.kind {
	KInputField =>
		d := w.input;
		clean := "";
		for(i := 0; i < len text; i++){
			c := text[i];
			if(c == '\n' || c == '\r')
				c = ' ';
			clean[len clean] = c;
		}
		d.text = d.text[0:d.cursor] + clean + d.text[d.cursor:];
		d.cursor += len clean;
		inputensure(w);
		inputrefresh(w);
		if(d.changedfn != nil)
			d.changedfn(d.text);
		return 1;
	KTextArea =>
		d := w.ta;
		if(d.disabled)
			return 0;
		text = taexpandtabs(text);
		tadelsel(w);
		if(d.maxlength > 0){
			avail := d.maxlength - len d.text;
			if(avail < 0)
				avail = 0;
			if(len text > avail)
				text = text[0:avail];
			if(text == "")
				return 1;
		}
		(start, nil) := talinepos(d.text, d.row);
		idx := start + d.column;
		d.text = d.text[0:idx] + text + d.text[idx:];
		nl := 0;
		last := -1;
		for(i := 0; i < len text; i++)
			if(text[i] == '\n'){
				nl++;
				last = i;
			}
		if(nl == 0)
			d.column += len text;
		else{
			d.row += nl;
			d.column = len text - last - 1;
		}
		d.selrow = d.row;
		d.selcol = d.column;
		taundopush(d);
		if(d.changedfn != nil)
			d.changedfn(d.text);
		return 1;
	}
	return 0;
}

Application.enablepaste(a: self ref Application, on: int)
{
	a.pasteon = on;
}

Application.paste(a: self ref Application, text: string)
{
	if(text == nil)
		return;
	path := findpath(a.root, a.focus);
	if(path == nil){
		if(a.root == nil)
			return;
		path = a.root :: nil;
	}
	for(p := path; p != nil; p = tl p)
		if((hd p).paste(text))
			return;
}

Application.pastesnarf(a: self ref Application)
{
	if(wmlib == nil){
		wmlib = load Wmlib Wmlib->PATH;
		if(wmlib != nil)
			wmlib->init();
	}
	if(wmlib != nil){
		s := wmlib->snarfget();
		if(s != nil)
			a.paste(s);
	}
}

# ---------------------------------------------------------------------------
# Form and Grid scrolling

formheight(d: ref FormData, avail: int): int
{
	total := 0;
	for(i := 0; i < len d.fields; i++){
		h := d.itemheight[i];
		if(h <= 0){
			k := d.fields[i].kind;
			if(k == KTextView || k == KTable || k == KTextArea)
				h = avail;
			else
				h = 1;
		}
		if(h < 1)
			h = 1;
		total += h;
	}
	return total;
}

formscroll(w: ref Widget, delta: int)
{
	d := w.form;
	(nil, nil, nil, ih) := w.getinnerrect();
	avail := ih;
	if(d.buttons != nil)
		avail--;
	if(avail < 1)
		avail = 1;
	total := formheight(d, avail);
	max := total - avail;
	if(max < 0)
		max = 0;
	d.scroll += delta;
	if(d.scroll > max)
		d.scroll = max;
	if(d.scroll < 0)
		d.scroll = 0;
}

gridmouse(w: ref Widget, action: int): int
{
	g := w.grid;
	if(g == nil)
		return 0;
	case action {
	MouseScrollUp =>
		if(g.rowoffset > 0)
			g.rowoffset--;
	MouseScrollDown =>
		g.rowoffset++;
	MouseScrollLeft =>
		if(g.coloffset > 0)
			g.coloffset--;
	MouseScrollRight =>
		g.coloffset++;
	* =>
		return 0;
	}
	return 1;
}

# ---------------------------------------------------------------------------
# API coverage: callbacks, scrolling, pages, form helpers and setters

Widget.setdrawfunc(w: self ref Widget, f: ref fn(w: ref Widget, s: ref TvScreen, x, y, width, height: int): (int, int, int, int)): ref Widget
{
	w.drawfn = f;
	return w;
}

Widget.setresizefunc(w: self ref Widget, f: ref fn()): ref Widget
{
	w.resizefn = f;
	return w;
}

Widget.setcontentresizefunc(w: self ref Widget, f: ref fn()): ref Widget
{
	w.contentresizefn = f;
	return w;
}

Widget.gettitle(w: self ref Widget): string
{
	return w.title;
}

Widget.getbg(w: self ref Widget): int
{
	return w.bg;
}

Widget.ininnerrect(w: self ref Widget, x, y: int): int
{
	(ix, iy, iw, ih) := w.getinnerrect();
	return x >= ix && x < ix + iw && y >= iy && y < iy + ih;
}

Widget.scrollto(w: self ref Widget, line: int)
{
	t := w.text;
	if(t == nil || !t.scrollable)
		return;
	(nil, nil, iw, ih) := w.getinnerrect();
	if(iw > 0)
		buildcache(t, iw);
	n := 0;
	if(t.lines != nil)
		n = len t.lines;
	if(line > n - ih)
		line = n - ih;
	if(line < 0)
		line = 0;
	t.offset = line;
	if(t.changedfn != nil)
		t.changedfn(line);
}

Widget.scrolltobeginning(w: self ref Widget)
{
	if(w.text != nil)
		w.scrollto(0);
}

Widget.scrolltoend(w: self ref Widget)
{
	t := w.text;
	if(t == nil)
		return;
	(nil, nil, iw, ih) := w.getinnerrect();
	if(iw > 0)
		buildcache(t, iw);
	n := 0;
	if(t.lines != nil)
		n = len t.lines;
	w.scrollto(n - ih);
}

# --- List setters ---------------------------------------------------------

ListData.setcolors(d: self ref ListData, main, secondary, shortcut, selectedfg, selectedbg: int)
{
	d.maincolor = main;
	d.secondarycolor = secondary;
	d.shortcutcolor = shortcut;
	d.selectedcolor = selectedfg;
	d.selectedbg = selectedbg;
}

ListData.setoffset(d: self ref ListData, offset: int)
{
	if(offset < 0)
		offset = 0;
	d.offset = offset;
}

ListData.getoffset(d: self ref ListData): int
{
	return d.offset;
}

ListData.setsecondarytext(d: self ref ListData, on: int)
{
	d.showsecondary = on;
}

ListData.setwrap(d: self ref ListData, on: int)
{
	d.wrap = on;
}

ListData.setwraparound(d: self ref ListData, on: int)
{
	d.wraparound = on;
}

# --- Table setters --------------------------------------------------------

TableData.setborders(d: self ref TableData, on, color: int)
{
	d.borders = on;
	if(color != Default)
		d.bordercolor = color;
}

TableData.setfixed(d: self ref TableData, rows, columns: int)
{
	d.fixedrows = rows;
	d.fixedcols = columns;
}

TableData.setselectable(d: self ref TableData, on: int)
{
	d.selectable = on;
}

TableData.setseparator(d: self ref TableData, rune: int)
{
	d.separator = rune;
}

TableData.setexpansion(d: self ref TableData, row, column, expansion: int)
{
	if(row < 0 || column < 0)
		return;
	if(expansion < 0)
		expansion = 0;
	tdgrow(d, row + 1, column + 1);
	d.expansion[row][column] = expansion;
}

# --- DropDown setters -----------------------------------------------------

DropDownData.setcurrent(d: self ref DropDownData, index: int)
{
	if(d.options == nil)
		return;
	if(index < 0)
		index = 0;
	if(index >= len d.options)
		index = len d.options - 1;
	d.current = index;
}

DropDownData.getcurrent(d: self ref DropDownData): int
{
	return d.current;
}

DropDownData.setprefix(d: self ref DropDownData, prefix: string)
{
	d.prefix = prefix;
}

DropDownData.setsuffix(d: self ref DropDownData, suffix: string)
{
	d.suffix = suffix;
}

# --- Frame setters --------------------------------------------------------

FrameData.setheader(f: self ref FrameData, w: ref Widget)
{
	f.header = w;
}

FrameData.setfooter(f: self ref FrameData, w: ref Widget)
{
	f.footer = w;
}

FrameData.setcontent(f: self ref FrameData, w: ref Widget)
{
	f.content = w;
}

# --- Form helpers ---------------------------------------------------------

FormData.addinputfield(d: self ref FormData, label: string, width: int, text: string, acceptance: ref fn(text: string, key: int): int): ref Widget
{
	w := mkinputfield();
	w.input.fieldwidth = width;
	w.input.text = text;
	w.input.cursor = len text;
	w.input.acceptfn = acceptance;
	d.add(label, w, 1);
	return w;
}

FormData.addpasswordfield(d: self ref FormData, label: string, width: int, text: string, acceptance: ref fn(text: string, key: int): int): ref Widget
{
	w := d.addinputfield(label, width, text, acceptance);
	w.input.mask = '*';
	return w;
}

FormData.addcheckbox(d: self ref FormData, label: string, checked: int, changed: ref fn(checked: int)): ref Widget
{
	w := mkcheckbox(label, checked);
	w.checkbox.changedfn = changed;
	d.add("", w, 1);
	return w;
}

FormData.adddropdown(d: self ref FormData, label: string, options: array of string, selected: ref fn(index: int, text: string)): ref Widget
{
	w := mkdropdown();
	w.dropdown.setoptions(options);
	w.dropdown.selectedfn = selected;
	d.add(label, w, 1);
	return w;
}

FormData.addtextview(d: self ref FormData, label, text: string, height: int): ref Widget
{
	w := mktextview(text);
	d.add(label, w, height);
	return w;
}

FormData.addtextarea(d: self ref FormData, label, text: string, height: int): ref Widget
{
	w := mktextarea();
	w.ta.settext(text);
	d.add(label, w, height);
	return w;
}

FormData.removeitem(d: self ref FormData, index: int)
{
	n := 0;
	if(d.fields != nil)
		n = len d.fields;
	if(index < 0 || index >= n)
		return;
	nf := array[n - 1] of ref Widget;
	nl := array[n - 1] of string;
	nh := array[n - 1] of int;
	j := 0;
	for(i := 0; i < n; i++){
		if(i == index)
			continue;
		nf[j] = d.fields[i];
		nl[j] = d.labels[i];
		nh[j] = d.itemheight[i];
		j++;
	}
	removed := d.fields[index];
	d.fields = nf;
	d.labels = nl;
	d.itemheight = nh;
	if(d.owner != nil){
		d.owner.children = removechild(d.owner.children, removed);
		if(d.focused > index)
			d.focused--;
	}
}

# --- Pages management -----------------------------------------------------

PagesData.hide(d: self ref PagesData, name: string, hidden: int)
{
	if(d.owner == nil)
		return;
	for(l := d.owner.children; l != nil; l = tl l)
		if((hd l).page == name)
			(hd l).visible = !hidden;
	pageschanged(d);
}

PagesData.remove(d: self ref PagesData, name: string)
{
	if(d.owner == nil)
		return;
	next: list of ref Widget;
	for(l := d.owner.children; l != nil; l = tl l){
		c := hd l;
		if(c.page != name)
			next = appendchild(next, c);
	}
	d.owner.children = next;
	if(d.current == name){
		d.current = "";
		if(next != nil)
			d.current = (hd next).page;
	}
	pageschanged(d);
}

PagesData.count(d: self ref PagesData): int
{
	if(d.owner == nil)
		return 0;
	return listcount(d.owner.children);
}

PagesData.names(d: self ref PagesData): array of string
{
	if(d.owner == nil)
		return nil;
	n := listcount(d.owner.children);
	a := array[n] of string;
	i := 0;
	for(l := d.owner.children; l != nil; l = tl l){
		a[i] = (hd l).page;
		i++;
	}
	return a;
}

# --- Application callbacks ------------------------------------------------

Application.queueupdatedraw(a: self ref Application, f: ref fn())
{
	a.queueupdate(f);
}

Application.setbeforedraw(a: self ref Application, f: ref fn(s: ref TvScreen))
{
	a.beforedraw = f;
}

Application.setafterdraw(a: self ref Application, f: ref fn(s: ref TvScreen))
{
	a.afterdraw = f;
}

# ---------------------------------------------------------------------------
# TextView regions

instringarray(a: array of string, s: string): int
{
	if(a == nil)
		return 0;
	for(i := 0; i < len a; i++)
		if(a[i] == s)
			return 1;
	return 0;
}

instringlist(l: list of string, s: string): int
{
	for(; l != nil; l = tl l)
		if(hd l == s)
			return 1;
	return 0;
}

listtoarray(l: list of string): array of string
{
	n := 0;
	for(t := l; t != nil; t = tl t)
		n++;
	a := array[n] of string;
	i := 0;
	for(t = l; t != nil; t = tl t){
		a[i] = hd t;
		i++;
	}
	return a;
}

istringlist(l: list of string, s: string): int
{
	for(; l != nil; l = tl l)
		if(hd l == s)
			return 1;
	return 0;
}

ishighlighted(d: ref TextData, id: string): int
{
	if(id == "")
		return 0;
	return instringlist(d.highlights, id);
}

TextData.setregions(d: self ref TextData, on: int)
{
	d.regiontags = on;
	d.cachetext = "";
	d.cachew = -1;
	d.lines = nil;
	d.linecss = nil;
	d.lineregions = nil;
}

TextData.highlight(d: self ref TextData, ids: array of string)
{
	added: list of string;
	removed: list of string;
	for(l := d.highlights; l != nil; l = tl l)
		if(!instringarray(ids, hd l))
			removed = hd l :: removed;
	for(i := 0; i < len ids; i++)
		if(ids[i] != "" && !instringlist(d.highlights, ids[i]))
			added = ids[i] :: added;
	nl: list of string;
	for(i = 0; i < len ids; i++)
		if(ids[i] != "")
			nl = ids[i] :: nl;
	d.highlights = nl;
	if(d.highlightedfn != nil)
		d.highlightedfn(listtoarray(added), listtoarray(removed));
}

TextData.getregions(d: self ref TextData): array of string
{
	uniq: list of string;
	n := 0;
	for(r := d.regions; r != nil; r = tl r){
		id := (hd r).id;
		if(id != "" && !instringlist(uniq, id)){
			uniq = id :: uniq;
			n++;
		}
	}
	a := array[n] of string;
	i := 0;
	for(l := uniq; l != nil; l = tl l){
		a[i] = hd l;
		i++;
	}
	return a;
}

TextData.getregiontext(d: self ref TextData, id: string): string
{
	if(d.lines == nil || id == "")
		return "";
	out := "";
	last := -1;
	for(r := d.regions; r != nil; r = tl r){
		reg := hd r;
		if(reg.id != id)
			continue;
		if(reg.startline < 0 || reg.startline >= len d.lines)
			continue;
		line := d.lines[reg.startline];
		a := reg.startcol;
		b := reg.endcol;
		if(a < 0)
			a = 0;
		if(b > len line)
			b = len line;
		if(a < b){
			if(last >= 0 && reg.startline != last)
				out += "\n";
			out += line[a:b];
			last = reg.startline;
		}
	}
	return out;
}

# --- Form layout options --------------------------------------------------

FormData.sethorizontal(d: self ref FormData, on: int)
{
	d.horizontal = on;
}

FormData.setitempadding(d: self ref FormData, n: int)
{
	if(n < 0)
		n = 0;
	d.itempadding = n;
}

drawformh(w: ref Widget, s: ref TvScreen)
{
	d := w.form;
	(ix, iy, iw, ih) := w.getinnerrect();
	if(iw <= 0 || ih <= 0)
		return;
	pad := d.itempadding;
	x := ix;
	y := iy;
	lineh := 1;
	for(i := 0; i < len d.fields; i++){
		f := d.fields[i];
		label := d.labels[i];
		lw := len label;
		fw := 10;
		case f.kind {
		KInputField =>
			if(f.input.fieldwidth > 0)
				fw = f.input.fieldwidth;
		KCheckbox =>
			fw = 4 + len f.checkbox.label;
		KDropDown =>
			fw = 12;
		KButton =>
			fw = len f.button.label + 6;
		}
		tw := lw + 1 + fw;
		if(x > ix && x + tw > ix + iw){
			x = ix;
			y += lineh + 1;
			lineh = 1;
		}
		h := d.itemheight[i];
		if(h <= 0)
			h = 1;
		if(y + h > iy + ih)
			break;
		if(label != "" && lw > 0)
			s.print(x, y, label, Style(d.labelcolor, w.bg, AttrNone), lw);
		applyformstyle(d, f);
		f.setrect(x + lw + 1, y, fw, h);
		f.draw(s);
		x += tw + pad;
		if(h > lineh)
			lineh = h;
	}
	if(d.buttons != nil)
		drawformbuttons(w, s, iy + ih - 1);
}

# --- TreeView node management --------------------------------------------

removenode(l: list of ref TreeNode, n: ref TreeNode): list of ref TreeNode
{
	if(l == nil)
		return nil;
	if(hd l == n)
		return tl l;
	return hd l :: removenode(tl l, n);
}

countnodes(n: ref TreeNode): int
{
	if(n == nil)
		return 0;
	c := 1;
	for(l := n.children; l != nil; l = tl l)
		c += countnodes(hd l);
	return c;
}

TreeData.remove(d: self ref TreeData, node: ref TreeNode)
{
	if(node == nil)
		return;
	if(node.parent != nil)
		node.parent.children = removenode(node.parent.children, node);
	else if(d.root == node){
		d.root = nil;
		d.current = nil;
	}
	if(d.current == node)
		d.current = d.root;
}

TreeData.count(d: self ref TreeData): int
{
	return countnodes(d.root);
}

TreeData.setindent(d: self ref TreeData, n: int)
{
	if(n < 0)
		n = 0;
	d.indent = n;
}

TreeData.setgraphics(d: self ref TreeData, on: int)
{
	d.graphics = on;
}

# ---------------------------------------------------------------------------
# TextArea selection and undo

taselection(d: ref TextAreaData): (int, int, int, int)
{
	sr := d.selrow;
	sc := d.selcol;
	er := d.row;
	ec := d.column;
	if(sr > er || (sr == er && sc > ec)){
		(sr, er) = (er, sr);
		(sc, ec) = (ec, sc);
	}
	return (sr, sc, er, ec);
}

TextAreaData.hasselection(d: self ref TextAreaData): int
{
	return d.selrow != d.row || d.selcol != d.column;
}

TextAreaData.getselection(d: self ref TextAreaData): string
{
	if(!d.hasselection())
		return "";
	(sr, sc, er, ec) := taselection(d);
	lines := splitlines(d.text);
	out := "";
	for(l := sr; l <= er && l < len lines; l++){
		line := lines[l];
		a := 0;
		b := len line;
		if(l == sr)
			a = sc;
		if(l == er)
			b = ec;
		if(a < 0)
			a = 0;
		if(b > len line)
			b = len line;
		if(a < b)
			out += line[a:b];
		if(l < er)
			out += "\n";
	}
	return out;
}

TextAreaData.selectall(d: self ref TextAreaData)
{
	d.selrow = 0;
	d.selcol = 0;
	d.row = talines(d.text) - 1;
	(start, end) := talinepos(d.text, d.row);
	d.column = end - start;
	d.selecting = 0;
}

tadelsel(w: ref Widget): int
{
	d := w.ta;
	if(!d.hasselection())
		return 0;
	(sr, sc, er, ec) := taselection(d);
	(sstart, send) := talinepos(d.text, sr);
	(estart, eend) := talinepos(d.text, er);
	a := sstart + sc;
	b := estart + ec;
	if(a < 0)
		a = 0;
	if(b > len d.text)
		b = len d.text;
	if(a < b)
		d.text = d.text[0:a] + d.text[b:];
	d.row = sr;
	d.column = sc;
	d.selrow = sr;
	d.selcol = sc;
	return 1;
}

taundoreset(d: ref TextAreaData)
{
	d.undostack = ref UndoData(nil, nil, nil, 0, -1);
	taundopush(d);
}

taundopush(d: ref TextAreaData)
{
	u := d.undostack;
	if(u == nil){
		u = ref UndoData(nil, nil, nil, 0, -1);
		d.undostack = u;
	}
	if(u.pos + 1 >= 100){
		for(i := 0; i < u.pos; i++){
			u.texts[i] = u.texts[i+1];
			u.rows[i] = u.rows[i+1];
			u.cols[i] = u.cols[i+1];
		}
		u.pos--;
	}
	n := u.pos + 1;
	nt := array[n + 1] of string;
	nr := array[n + 1] of int;
	nc := array[n + 1] of int;
	for(i := 0; i < n; i++){
		nt[i] = u.texts[i];
		nr[i] = u.rows[i];
		nc[i] = u.cols[i];
	}
	nt[n] = d.text;
	nr[n] = d.row;
	nc[n] = d.column;
	u.texts = nt;
	u.rows = nr;
	u.cols = nc;
	u.n = n + 1;
	u.pos = n;
}

tarestore(d: ref TextAreaData, pos: int)
{
	u := d.undostack;
	if(u == nil || pos < 0 || pos >= u.n)
		return;
	u.pos = pos;
	d.text = u.texts[pos];
	d.row = u.rows[pos];
	d.column = u.cols[pos];
	d.selrow = d.row;
	d.selcol = d.column;
	if(d.changedfn != nil)
		d.changedfn(d.text);
}

TextAreaData.undo(d: self ref TextAreaData)
{
	if(d.undostack == nil || d.undostack.pos <= 0)
		return;
	tarestore(d, d.undostack.pos - 1);
}

TextAreaData.redo(d: self ref TextAreaData)
{
	if(d.undostack == nil || d.undostack.pos + 1 >= d.undostack.n)
		return;
	tarestore(d, d.undostack.pos + 1);
}

tapos(w: ref Widget, x, y: int): (int, int)
{
	d := w.ta;
	(ix, iy, iw, ih) := w.getinnerrect();
	if(d.wrap){
		colw := d.fieldwidth;
		if(colw <= 0 || colw > iw)
			colw = iw;
		vis := tavisl(d, colw);
		if(len vis == 0)
			return (0, 0);
		r := y - iy + d.offsetrow;
		if(r < 0)
			r = 0;
		if(r >= len vis)
			r = len vis - 1;
		v := vis[r];
		c := v.start + (x - ix);
		if(c < v.start)
			c = v.start;
		if(c > v.end)
			c = v.end;
		return (v.row, c);
	}
	r := y - iy + d.offsetrow;
	n := talines(d.text);
	if(r < 0)
		r = 0;
	if(r >= n)
		r = n - 1;
	(start, end) := talinepos(d.text, r);
	c := x - ix + d.offsetcol;
	if(c < 0)
		c = 0;
	if(c > end - start)
		c = end - start;
	return (r, c);
}

# ---------------------------------------------------------------------------
# Modal helpers

ModalData.addbuttons(d: self ref ModalData, labels: array of string)
{
	for(i := 0; i < len labels; i++)
		d.addbutton(labels[i], nil);
}

ModalData.clear(d: self ref ModalData)
{
	if(d.owner != nil)
		for(l := d.buttons; l != nil; l = tl l)
			d.owner.children = removechild(d.owner.children, hd l);
	d.buttons = nil;
	d.current = 0;
}

ModalData.settext(d: self ref ModalData, text: string)
{
	d.text = text;
}

ModalData.settextcolor(d: self ref ModalData, color: int)
{
	d.textcolor = color;
}

ModalData.setbuttoncolors(d: self ref ModalData, bg, fg: int)
{
	d.buttonbg = bg;
	d.buttonfg = fg;
	for(l := d.buttons; l != nil; l = tl l){
		b := hd l;
		b.setbg(bg);
		b.button.setlabelcolor(fg);
	}
}

ModalData.setcontent(d: self ref ModalData, content: ref Widget)
{
	d.content = content;
	if(content != nil && d.owner != nil)
		content.app = d.owner.app;
}

ModalData.setfocus(d: self ref ModalData, index: int)
{
	n := 0;
	for(l := d.buttons; l != nil; l = tl l)
		n++;
	if(index < 0 || index >= n)
		return;
	if(d.owner != nil && d.owner.app != nil){
		i := 0;
		for(l := d.buttons; l != nil; l = tl l){
			if(i == index){
				d.owner.app.setfocus(hd l);
				return;
			}
			i++;
		}
	}
}

# ---------------------------------------------------------------------------
# Remaining widget API

ListData.removeitem(d: self ref ListData, index: int)
{
	n := d.count();
	if(index < 0 || index >= n)
		return;
	ni := array[n - 1] of string;
	ns := array[n - 1] of string;
	nc := array[n - 1] of int;
	nm := array[n - 1] of int;
	j := 0;
	for(i := 0; i < n; i++){
		if(i == index)
			continue;
		ni[j] = d.items[i];
		ns[j] = d.secondary[i];
		nc[j] = d.shortcuts[i];
		nm[j] = d.selected[i];
		j++;
	}
	nim := array[n - 1] of ref fn();
	j = 0;
	for(i = 0; i < n; i++){
		if(i == index)
			continue;
		if(i < len d.itemselected)
			nim[j] = d.itemselected[i];
		j++;
	}
	d.items = ni;
	d.secondary = ns;
	d.shortcuts = nc;
	d.selected = nm;
	d.itemselected = nim;
	if(d.current >= n - 1)
		d.current = n - 2;
	if(d.current < 0)
		d.current = 0;
	if(d.offset > d.current)
		d.offset = d.current;
}

ListData.getcount(d: self ref ListData): int
{
	return d.count();
}

TreeData.clear(d: self ref TreeData)
{
	d.root = nil;
	d.current = nil;
	d.offset = 0;
}

TreeData.getroot(d: self ref TreeData): ref TreeNode
{
	return d.root;
}

TreeData.setcurrent(d: self ref TreeData, node: ref TreeNode)
{
	if(node != nil)
		d.current = node;
}

TreeData.getnodecount(d: self ref TreeData): int
{
	return countnodes(d.root);
}

setexpanded(n: ref TreeNode, on: int)
{
	if(n == nil)
		return;
	n.expanded = on;
	for(l := n.children; l != nil; l = tl l)
		setexpanded(hd l, on);
}

TreeData.expandall(d: self ref TreeData, expanded: int)
{
	setexpanded(d.root, expanded);
}

FormData.getitem(d: self ref FormData, index: int): ref Widget
{
	if(index < 0 || index >= len d.fields)
		return nil;
	return d.fields[index];
}

FormData.getbuttoncount(d: self ref FormData): int
{
	return listcount(d.buttons);
}

FormData.getbutton(d: self ref FormData, index: int): ref Widget
{
	i := 0;
	for(l := d.buttons; l != nil; l = tl l){
		if(i == index)
			return hd l;
		i++;
	}
	return nil;
}

FormData.setfocus(d: self ref FormData, index: int)
{
	if(index < 0 || index >= len d.fields)
		return;
	if(d.owner != nil && d.owner.app != nil)
		d.owner.app.setfocus(d.fields[index]);
}

FormData.getfocusedindex(d: self ref FormData): int
{
	if(d.owner == nil || d.owner.app == nil)
		return -1;
	f := d.owner.app.getfocus();
	for(i := 0; i < len d.fields; i++)
		if(haswidget(d.fields[i], f))
			return i;
	return -1;
}

TableData.setoffset(d: self ref TableData, row, column: int)
{
	if(row < 0)
		row = 0;
	if(column < 0)
		column = 0;
	d.offsetrow = row;
	d.offsetcol = column;
}

TableData.scrolltobeginning(d: self ref TableData)
{
	d.offsetrow = 0;
	d.offsetcol = 0;
}

TableData.scrolltoend(d: self ref TableData, visiblerows: int)
{
	if(visiblerows < 1)
		visiblerows = 1;
	n := tdrows(d);
	d.offsetrow = n - visiblerows;
	if(d.offsetrow < 0)
		d.offsetrow = 0;
}

TextData.gethighlights(d: self ref TextData): array of string
{
	return listtoarray(d.highlights);
}

Widget.gettitlealign(w: self ref Widget): int
{
	return w.titlealign;
}

Widget.gettitlecolor(w: self ref Widget): int
{
	return w.titlecolor;
}

Widget.getbordercolor(w: self ref Widget): int
{
	return w.borderstyle.fg;
}

InputData.setlabel(d: self ref InputData, label: string)
{
	d.label = label;
}

InputData.setplaceholder(d: self ref InputData, text: string)
{
	d.placeholder = text;
}

InputData.setfieldwidth(d: self ref InputData, width: int)
{
	d.fieldwidth = width;
}

InputData.setmask(d: self ref InputData, mask: int)
{
	d.mask = mask;
}

ButtonData.setlabel(d: self ref ButtonData, label: string)
{
	d.label = label;
}

ButtonData.getlabel(d: self ref ButtonData): string
{
	return d.label;
}

ButtonData.setdisabled(d: self ref ButtonData, on: int)
{
	d.disabled = on;
}

CheckboxData.setlabel(d: self ref CheckboxData, label: string)
{
	d.label = label;
}

CheckboxData.setchecked(d: self ref CheckboxData, on: int)
{
	d.checked = on;
}

CheckboxData.ischecked(d: self ref CheckboxData): int
{
	return d.checked;
}

Application.getscreen(a: self ref Application): ref TvScreen
{
	return a.screen;
}

Application.setinputcapture(a: self ref Application, f: ref fn(k: int): int)
{
	a.inputcap = f;
}

Application.setmousecapture(a: self ref Application, f: ref fn(action, buttons, x, y: int): int)
{
	a.mousecap = f;
}

# Draw text with style tags (used by List items).
drawtagged(s: ref TvScreen, x, y: int, text: string, defcolor, wbg, maxw, defattr: int)
{
	(rs, css, nil) := parsetags(text, 1, defcolor, 0);
	if(defattr != 0)
		for(ci := 0; ci < len css; ci++)
			css[ci].attr |= defattr;
	str := "";
	for(i := 0; i < len rs; i++)
		str[len str] = rs[i];
	drawstyled(s, x, y, str, css, defcolor, wbg, maxw, 0);
}

ListData.setusestyletags(d: self ref ListData, main, secondary: int)
{
	d.mainstyletags = main;
	d.secondarystyletags = secondary;
}

# Wrap plain text to a width, preserving explicit newlines and words.
wordwraptext(text: string, width: int): array of string
{
	lines := splitlines(text);
	out: list of string;
	if(width < 1)
		width = 1;
	for(li := 0; li < len lines; li++){
		para := lines[li];
		start := 0;
		if(len para == 0){
			out = "" :: out;
			continue;
		}
		while(start < len para){
			limit := start + width;
			if(limit > len para)
				limit = len para;
			if(limit < len para){
				sp := -1;
				for(p := limit; p > start; p--)
					if(para[p] == ' '){
						sp = p;
						break;
					}
				if(sp > start)
					limit = sp;
			}
			seg := para[start:limit];
			out = seg :: out;
			start = limit;
			if(start < len para && para[start] == ' ')
				start++;
		}
	}
	n := 0;
	for(l := out; l != nil; l = tl l)
		n++;
	a := array[n] of string;
	i := n - 1;
	for(l = out; l != nil; l = tl l){
		a[i] = hd l;
		i--;
	}
	return a;
}

# ---------------------------------------------------------------------------
# Table row and column editing

TableData.insertrow(d: self ref TableData, row: int, cells: array of string)
{
	n := tdrows(d);
	if(row < 0)
		row = 0;
	if(row > n)
		row = n;
	cols := tdcols(d);
	if(len cells > cols)
		cols = len cells;
	tdgrow(d, n + 1, cols);
	for(i := n; i > row; i--){
		d.cells[i] = d.cells[i-1];
		d.colors[i] = d.colors[i-1];
		d.aligns[i] = d.aligns[i-1];
		d.expansion[i] = d.expansion[i-1];
		d.extras[i] = d.extras[i-1];
	}
	nr := array[cols] of string;
	nc := array[cols] of int;
	na := array[cols] of int;
	ne := array[cols] of int;
	nx := array[cols] of CellExtra;
	for(j := 0; j < cols; j++){
		if(j < len cells)
			nr[j] = cells[j];
		nc[j] = Default;
		na[j] = AlignLeft;
		nx[j] = CellExtra(Default, 0, 1, 0, Style(Default, Default, 0), 0, nil, "", 0, 0, 0);
	}
	d.cells[row] = nr;
	d.colors[row] = nc;
	d.aligns[row] = na;
	d.expansion[row] = ne;
	d.extras[row] = nx;
	if(d.row >= row)
		d.row++;
}

TableData.removerow(d: self ref TableData, row: int)
{
	n := tdrows(d);
	if(row < 0 || row >= n)
		return;
	if(n == 1){
		d.clear();
		return;
	}
	cells := array[n-1] of array of string;
	colors := array[n-1] of array of int;
	aligns := array[n-1] of array of int;
	exp := array[n-1] of array of int;
	extras := array[n-1] of array of CellExtra;
	j := 0;
	for(i := 0; i < n; i++){
		if(i == row)
			continue;
		cells[j] = d.cells[i];
		colors[j] = d.colors[i];
		aligns[j] = d.aligns[i];
		exp[j] = d.expansion[i];
		extras[j] = d.extras[i];
		j++;
	}
	d.cells = cells;
	d.colors = colors;
	d.aligns = aligns;
	d.expansion = exp;
	d.extras = extras;
	if(d.row >= n - 1)
		d.row = n - 2;
	if(d.offsetrow > d.row)
		d.offsetrow = d.row;
}

TableData.insertcolumn(d: self ref TableData, column: int, cells: array of string)
{
	n := tdrows(d);
	cols := tdcols(d);
	if(column < 0)
		column = 0;
	if(column > cols)
		column = cols;
	for(i := 0; i < n; i++){
		nr := array[cols + 1] of string;
		nc := array[cols + 1] of int;
		na := array[cols + 1] of int;
		ne := array[cols + 1] of int;
		nx := array[cols + 1] of CellExtra;
		for(j := 0; j < cols + 1; j++){
			nx[j] = CellExtra(Default, 0, 1, 0, Style(Default, Default, 0), 0, nil, "", 0, 0, 0);
			src := j;
			if(j > column)
				src = j - 1;
			if(j == column){
				if(i < len cells)
					nr[j] = cells[i];
				nc[j] = Default;
				na[j] = AlignLeft;
			}else{
				if(d.cells[i] != nil && src < len d.cells[i])
					nr[j] = d.cells[i][src];
				if(d.colors[i] != nil && src < len d.colors[i])
					nc[j] = d.colors[i][src];
				else
					nc[j] = Default;
				if(d.aligns[i] != nil && src < len d.aligns[i])
					na[j] = d.aligns[i][src];
				else
					na[j] = AlignLeft;
				if(d.expansion[i] != nil && src < len d.expansion[i])
					ne[j] = d.expansion[i][src];
				if(d.extras[i] != nil && src < len d.extras[i])
					nx[j] = d.extras[i][src];
			}
		}
		d.cells[i] = nr;
		d.colors[i] = nc;
		d.aligns[i] = na;
		d.expansion[i] = ne;
		d.extras[i] = nx;
	}
	if(d.column >= column)
		d.column++;
}

TableData.removecolumn(d: self ref TableData, column: int)
{
	n := tdrows(d);
	cols := tdcols(d);
	if(column < 0 || column >= cols)
		return;
	if(cols == 1){
		for(i := 0; i < n; i++){
			d.cells[i] = nil;
			d.colors[i] = nil;
			d.aligns[i] = nil;
			d.expansion[i] = nil;
		}
		d.column = 0;
		return;
	}
	for(i := 0; i < n; i++){
		nr := array[cols - 1] of string;
		nc := array[cols - 1] of int;
		na := array[cols - 1] of int;
		ne := array[cols - 1] of int;
		nx := array[cols - 1] of CellExtra;
		j := 0;
		for(src := 0; src < cols; src++){
			nx[j] = CellExtra(Default, 0, 1, 0, Style(Default, Default, 0), 0, nil, "", 0, 0, 0);
			if(src == column)
				continue;
			if(d.cells[i] != nil && src < len d.cells[i])
				nr[j] = d.cells[i][src];
			if(d.colors[i] != nil && src < len d.colors[i])
				nc[j] = d.colors[i][src];
			else
				nc[j] = Default;
			if(d.aligns[i] != nil && src < len d.aligns[i])
				na[j] = d.aligns[i][src];
			else
				na[j] = AlignLeft;
			if(d.expansion[i] != nil && src < len d.expansion[i])
				ne[j] = d.expansion[i][src];
			if(d.extras[i] != nil && src < len d.extras[i])
				nx[j] = d.extras[i][src];
			j++;
		}
		d.cells[i] = nr;
		d.colors[i] = nc;
		d.aligns[i] = na;
		d.expansion[i] = ne;
		d.extras[i] = nx;
	}
	if(d.column >= cols - 1)
		d.column = cols - 2;
}

TableData.getoffset(d: self ref TableData): (int, int)
{
	return (d.offsetrow, d.offsetcol);
}

# ---------------------------------------------------------------------------
# List editing

ListData.insertitem(d: self ref ListData, index: int, main, secondary: string, shortcut: int)
{
	n := d.count();
	if(index < 0)
		index = 0;
	if(index > n)
		index = n;
	ni := array[n + 1] of string;
	ns := array[n + 1] of string;
	nc := array[n + 1] of int;
	nm := array[n + 1] of int;
	for(i := 0; i < index; i++){
		ni[i] = d.items[i];
		ns[i] = d.secondary[i];
		nc[i] = d.shortcuts[i];
		nm[i] = d.selected[i];
	}
	ni[index] = main;
	ns[index] = secondary;
	nc[index] = shortcut;
	nim := array[n + 1] of ref fn();
	for(i = 0; i < index && i < len d.itemselected; i++)
		nim[i] = d.itemselected[i];
	for(i = index; i < n; i++){
		if(i < len d.itemselected)
			nim[i+1] = d.itemselected[i];
		ni[i+1] = d.items[i];
		ns[i+1] = d.secondary[i];
		nc[i+1] = d.shortcuts[i];
		nm[i+1] = d.selected[i];
	}
	d.items = ni;
	d.secondary = ns;
	d.shortcuts = nc;
	d.selected = nm;
	d.itemselected = nim;
}

ListData.setitemtext(d: self ref ListData, index: int, main, secondary: string)
{
	if(index < 0 || index >= d.count())
		return;
	d.items[index] = main;
	d.secondary[index] = secondary;
}

contains(text, sub: string): int
{
	if(sub == "")
		return 1;
	if(len sub > len text)
		return 0;
	for(i := 0; i + len sub <= len text; i++){
		ok := 1;
		for(j := 0; j < len sub; j++){
			a := text[i+j];
			b := sub[j];
			if(a >= 'A' && a <= 'Z')
				a += 'a' - 'A';
			if(b >= 'A' && b <= 'Z')
				b += 'a' - 'A';
			if(a != b){
				ok = 0;
				break;
			}
		}
		if(ok)
			return 1;
	}
	return 0;
}

ListData.finditems(d: self ref ListData, text: string): array of int
{
	matches: list of int;
	n := 0;
	for(i := 0; i < d.count(); i++)
		if(contains(d.items[i], text)){
			matches = i :: matches;
			n++;
		}
	a := array[n] of int;
	j := n - 1;
	for(l := matches; l != nil; l = tl l){
		a[j] = hd l;
		j--;
	}
	return a;
}

# ---------------------------------------------------------------------------
# Pages, Frame and widget helpers

PagesData.clear(d: self ref PagesData)
{
	if(d.owner != nil)
		d.owner.children = nil;
	d.current = "";
	pageschanged(d);
}

PagesData.haspage(d: self ref PagesData, name: string): int
{
	if(d.owner == nil)
		return 0;
	for(l := d.owner.children; l != nil; l = tl l)
		if((hd l).page == name)
			return 1;
	return 0;
}

PagesData.switchto(d: self ref PagesData, name: string)
{
	if(d.owner == nil)
		return;
	for(l := d.owner.children; l != nil; l = tl l){
		c := hd l;
		if(c.page == name){
			c.visible = 1;
			d.current = name;
			if(d.owner.app != nil)
				d.owner.app.setfocus(firstfocus(c));
		}else
			c.visible = 0;
	}
	pageschanged(d);
}

PagesData.getpage(d: self ref PagesData, name: string): ref Widget
{
	if(d.owner == nil)
		return nil;
	for(l := d.owner.children; l != nil; l = tl l)
		if((hd l).page == name)
			return hd l;
	return nil;
}

FrameData.setprimitive(f: self ref FrameData, w: ref Widget)
{
	f.content = w;
}

FrameData.getprimitive(f: self ref FrameData): ref Widget
{
	return f.content;
}

FrameData.setcontenttext(f: self ref FrameData, text: string)
{
	f.content = mktextview(text);
}

FrameData.clear(f: self ref FrameData)
{
	f.header = nil;
	f.footer = nil;
	f.content = nil;
}

# ---------------------------------------------------------------------------
# TextView helpers

TextData.write(d: self ref TextData, text: string)
{
	d.text += text;
	d.cachetext = "";
	d.cachew = -1;
	d.lines = nil;
	d.linecss = nil;
}

TextData.clear(d: self ref TextData)
{
	d.text = "";
	d.cachetext = "";
	d.cachew = -1;
	d.lines = nil;
	d.linecss = nil;
	d.offset = 0;
}

TextData.getoriginalcount(d: self ref TextData): int
{
	return len splitlines(d.text);
}

TextData.getwrappedcount(d: self ref TextData): int
{
	if(d.lines == nil)
		return len splitlines(d.text);
	return len d.lines;
}

TextData.getscrolloffset(d: self ref TextData): int
{
	return d.offset;
}

TextData.scrolltohighlight(d: self ref TextData)
{
	if(d.regions == nil || d.highlights == nil)
		return;
	for(r := d.regions; r != nil; r = tl r){
		reg := hd r;
		if(istringlist(d.highlights, reg.id)){
			d.offset = reg.startline;
			return;
		}
	}
}

# ---------------------------------------------------------------------------
# TextArea index-based selection and replacement

pos2rc(text: string, pos: int): (int, int)
{
	if(pos < 0)
		pos = 0;
	if(pos > len text)
		pos = len text;
	row := 0;
	start := 0;
	for(i := 0; i < pos; i++)
		if(text[i] == '\n'){
			row++;
			start = i + 1;
		}
	return (row, pos - start);
}

TextAreaData.getlength(d: self ref TextAreaData): int
{
	return len d.text;
}

TextAreaData.getcursor(d: self ref TextAreaData): (int, int, int, int)
{
	return taselection(d);
}

TextAreaData.select(d: self ref TextAreaData, start, end: int)
{
	if(start < 0)
		start = 0;
	if(start > len d.text)
		start = len d.text;
	if(end < 0)
		end = 0;
	if(end > len d.text)
		end = len d.text;
	if(end < start){
		(start, end) = (end, start);
	}
	(sr, sc) := pos2rc(d.text, start);
	(er, ec) := pos2rc(d.text, end);
	d.selrow = sr;
	d.selcol = sc;
	d.row = er;
	d.column = ec;
	d.selecting = 0;
}

TextAreaData.replace(d: self ref TextAreaData, start, end: int, text: string)
{
	if(start < 0)
		start = 0;
	if(start > len d.text)
		start = len d.text;
	if(end < 0)
		end = 0;
	if(end > len d.text)
		end = len d.text;
	if(end < start){
		(start, end) = (end, start);
	}
	d.text = d.text[0:start] + text + d.text[end:];
	pos := start + len text;
	(r, c) := pos2rc(d.text, pos);
	d.row = r;
	d.column = c;
	d.selrow = r;
	d.selcol = c;
	taundopush(d);
	if(d.changedfn != nil)
		d.changedfn(d.text);
}

# ---------------------------------------------------------------------------
# Tree node operations

TreeNode.gettext(n: self ref TreeNode): string
{
	return n.text;
}

TreeNode.settext(n: self ref TreeNode, text: string)
{
	n.text = text;
}

TreeNode.isexpanded(n: self ref TreeNode): int
{
	return n.expanded;
}

TreeNode.expand(n: self ref TreeNode)
{
	n.expanded = 1;
}

TreeNode.collapse(n: self ref TreeNode)
{
	n.expanded = 0;
}

TreeNode.clearchildren(n: self ref TreeNode)
{
	n.children = nil;
}

TreeNode.childcount(n: self ref TreeNode): int
{
	c := 0;
	for(l := n.children; l != nil; l = tl l)
		c++;
	return c;
}

TreeNode.getlevel(n: self ref TreeNode): int
{
	l := 0;
	for(p := n.parent; p != nil; p = p.parent)
		l++;
	return l;
}

TreeData.move(d: self ref TreeData, delta: int)
{
	a := treeitems(d);
	n := len a;
	if(n == 0)
		return;
	ci := treeindex(a, d.current);
	if(ci < 0)
		ci = 0;
	ci += delta;
	if(ci < 0)
		ci = 0;
	if(ci >= n)
		ci = n - 1;
	d.current = a[ci].n;
	if(d.changedfn != nil)
		d.changedfn(d.current);
}

TreeData.getrowcount(d: self ref TreeData): int
{
	return len treeitems(d);
}

TreeData.getscrolloffset(d: self ref TreeData): int
{
	return d.offset;
}

TreeData.setdonefunc(d: self ref TreeData, f: ref fn(key: int))
{
	d.donefn = f;
}

# ---------------------------------------------------------------------------
# DropDown option editing

DropDownData.addoption(d: self ref DropDownData, option: string)
{
	n := 0;
	if(d.options != nil)
		n = len d.options;
	a := array[n + 1] of string;
	for(i := 0; i < n; i++)
		a[i] = d.options[i];
	a[n] = option;
	d.options = a;
}

DropDownData.removeoption(d: self ref DropDownData, index: int)
{
	n := 0;
	if(d.options != nil)
		n = len d.options;
	if(index < 0 || index >= n)
		return;
	if(n == 1){
		d.options = nil;
		d.current = 0;
		return;
	}
	a := array[n - 1] of string;
	j := 0;
	for(i := 0; i < n; i++){
		if(i == index)
			continue;
		a[j] = d.options[i];
		j++;
	}
	d.options = a;
	if(d.current >= n - 1)
		d.current = n - 2;
}

DropDownData.getoptioncount(d: self ref DropDownData): int
{
	if(d.options == nil)
		return 0;
	return len d.options;
}

DropDownData.isopen(d: self ref DropDownData): int
{
	return d.open;
}

# ---------------------------------------------------------------------------
# Checkbox and Input helpers

CheckboxData.getlabel(d: self ref CheckboxData): string
{
	return d.label;
}

CheckboxData.setcheckedstring(d: self ref CheckboxData, s: string)
{
	d.checkedstring = s;
}

CheckboxData.setuncheckedstring(d: self ref CheckboxData, s: string)
{
	d.uncheckedstring = s;
}

InputData.getfieldwidth(d: self ref InputData): int
{
	return d.fieldwidth;
}

InputData.getlabel(d: self ref InputData): string
{
	return d.label;
}

InputData.setdisabled(d: self ref InputData, on: int)
{
	d.disabled = on;
}

InputData.getdisabled(d: self ref InputData): int
{
	return d.disabled;
}

# ---------------------------------------------------------------------------
# TextArea word wrapping

drawtextareawrap(w: ref Widget, s: ref TvScreen)
{
	d := w.ta;
	(ix, iy, iw, ih) := w.getinnerrect();
	if(iw <= 0 || ih <= 0)
		return;
	lw := 0;
	if(d.labelwidth > 0)
		lw = d.labelwidth;
	else
		lw = len d.label;
	if(lw > iw)
		lw = iw;
	if(lw > 0){
		lbg := w.bg;
		if(d.labelbg != Default)
			lbg = d.labelbg;
		s.print(ix, iy, ellipsis(d.label, lw), Style(d.labelcolor, lbg, d.labelattr), lw);
		ix += lw;
		iw -= lw;
		if(iw <= 0)
			return;
	}
	if(d.width > 0 && d.width < iw)
		iw = d.width;
	if(d.height > 0 && d.height < ih)
		ih = d.height;
	fbg := w.bg;
	if(d.fieldbg != Default)
		fbg = d.fieldbg;
	if(d.text == "" && d.placeholder != "")
		pbg := fbg;
		if(d.placeholderbg != Default)
			pbg = d.placeholderbg;
		s.print(ix, iy, ellipsis(d.placeholder, iw), Style(d.placeholdercolor, pbg, d.placeholderattr), iw);
	colw := d.fieldwidth;
	if(colw <= 0 || colw > iw)
		colw = iw;
	vis := tavisl(d, colw);
	if(len vis == 0)
		return;
	vi := tavifind(vis, d);
	if(vi < d.offsetrow)
		d.offsetrow = vi;
	if(vi >= d.offsetrow + ih)
		d.offsetrow = vi - ih + 1;
	if(d.offsetrow < 0)
		d.offsetrow = 0;
	sel := d.hasselection();
	sr := 0;
	sc := 0;
	er := 0;
	ec := 0;
	if(sel)
		(sr, sc, er, ec) = taselection(d);
	for(i := 0; i < ih && d.offsetrow + i < len vis; i++){
		v := vis[d.offsetrow + i];
		(start, end) := talinepos(d.text, v.row);
		full := d.text[start:end];
		seg := "";
		if(v.start < len full){
			e := v.end;
			if(e > len full)
				e = len full;
			if(v.start < e)
				seg = full[v.start:e];
		}
		s.print(ix, iy + i, seg, Style(d.textcolor, fbg, d.textattr), colw);
		if(sel && v.row >= sr && v.row <= er){
			la := v.start;
			lb := v.end;
			if(v.row == sr && sc > la)
				la = sc;
			if(v.row == er && ec < lb)
				lb = ec;
			if(la < v.start)
				la = v.start;
			if(lb > v.end)
				lb = v.end;
			if(la < lb){
				c0 := la - v.start;
				c1 := lb - v.start;
				s.fill(ix + c0, iy + i, c1 - c0, 1, Style(d.selectfg, d.selectbg, d.selattr));
				s.print(ix + c0, iy + i, full[la:lb], Style(d.selectfg, d.selectbg, d.selattr), c1 - c0);
			}
		}
	}
	if(w.focusedflag)
		s.setcursor(ix + d.column - vis[vi].start, iy + vi - d.offsetrow);
}


TVisLine: adt
{
	row:	int;
	start:	int;
	end:	int;
};

tavisl(d: ref TextAreaData, width: int): array of TVisLine
{
	if(width < 1)
		width = 1;
	lines := splitlines(d.text);
	out: list of TVisLine;
	for(r := 0; r < len lines; r++){
		line := lines[r];
		if(!d.wrap || len line <= width){
			out = TVisLine(r, 0, len line) :: out;
			continue;
		}
		start := 0;
		added := 0;
		while(start < len line){
			limit := start + width;
			if(limit > len line)
				limit = len line;
			if(d.wordwrap && limit < len line){
				sp := -1;
				for(p := limit; p > start; p--)
					if(line[p] == ' '){
						sp = p;
						break;
					}
				if(sp > start)
					limit = sp;
			}
			out = TVisLine(r, start, limit) :: out;
			added++;
			start = limit;
			if(start < len line && line[start] == ' ')
				start++;
		}
		if(added == 0)
			out = TVisLine(r, 0, 0) :: out;
	}
	n := 0;
	for(l := out; l != nil; l = tl l)
		n++;
	a := array[n] of TVisLine;
	i := n - 1;
	for(l = out; l != nil; l = tl l){
		a[i] = hd l;
		i--;
	}
	return a;
}

tavifind(vis: array of TVisLine, d: ref TextAreaData): int
{
	for(i := 0; i < len vis; i++){
		v := vis[i];
		if(v.row == d.row && d.column >= v.start && d.column <= v.end)
			return i;
	}
	return 0;
}

tamovevisual(w: ref Widget, delta: int)
{
	d := w.ta;
	(nil, nil, iw, ih) := w.getinnerrect();
	colw := d.fieldwidth;
	if(colw <= 0 || colw > iw)
		colw = iw;
	vis := tavisl(d, colw);
	if(len vis == 0)
		return;
	vi := tavifind(vis, d);
	want := d.column - vis[vi].start;
	ti := vi + delta;
	if(ti < 0)
		ti = 0;
	if(ti >= len vis)
		ti = len vis - 1;
	t := vis[ti];
	n := t.end - t.start;
	if(want > n)
		want = n;
	if(want < 0)
		want = 0;
	d.row = t.row;
	d.column = t.start + want;
}

TextAreaData.setwrap(d: self ref TextAreaData, on: int)
{
	d.wrap = on;
	d.offsetcol = 0;
	d.offsetrow = 0;
}

TextAreaData.setwordwrap(d: self ref TextAreaData, on: int)
{
	d.wordwrap = on;
}

# ---------------------------------------------------------------------------
# Table selection modes and rectangular ranges

TableData.setselectablemodes(d: self ref TableData, rows, columns: int)
{
	d.rowsselectable = rows;
	d.colsselectable = columns;
	d.selectable = rows || columns;
}

TableData.getselectable(d: self ref TableData): (int, int)
{
	return (d.rowsselectable, d.colsselectable);
}

TableData.setwrapselection(d: self ref TableData, vertical, horizontal: int)
{
	d.wrapvertical = vertical;
	d.wraphorizontal = horizontal;
}

TableData.selectrange(d: self ref TableData, r1, c1, r2, c2: int)
{
	d.selr1 = r1;
	d.selc1 = c1;
	d.selr2 = r2;
	d.selc2 = c2;
	d.rangesel = 1;
	d.selecting = 0;
	d.row = r2;
	d.column = c2;
}

TableData.getselectionrange(d: self ref TableData): (int, int, int, int)
{
	if(!d.rangesel)
		return (d.row, d.column, d.row, d.column);
	r1 := d.selr1;
	c1 := d.selc1;
	r2 := d.selr2;
	c2 := d.selc2;
	if(r1 > r2)
		(r1, r2) = (r2, r1);
	if(c1 > c2)
		(c1, c2) = (c2, c1);
	return (r1, c1, r2, c2);
}

TableData.getselection(d: self ref TableData): (int, int)
{
	return (d.row, d.column);
}

TableData.clearselection(d: self ref TableData)
{
	d.rangesel = 0;
	d.selecting = 0;
}

tableselected(d: ref TableData, r, c: int): int
{
	if(d.rangesel){
		(r1, c1, r2, c2) := d.getselectionrange();
		if(r >= r1 && r <= r2 && c >= c1 && c <= c2)
			return 1;
	}
	modes := d.rowsselectable || d.colsselectable;
	if(modes){
		if(d.rowsselectable && !d.colsselectable)
			return r == d.row;
		if(d.colsselectable && !d.rowsselectable)
			return c == d.column;
		return r == d.row && c == d.column;
	}
	return d.selectable && r == d.row && c == d.column;
}

# ---------------------------------------------------------------------------
# Tree node metadata

TreeNode.setcolor(n: self ref TreeNode, color: int)
{
	n.color = color;
}

TreeNode.getcolor(n: self ref TreeNode): int
{
	return n.color;
}

TreeNode.setselectable(n: self ref TreeNode, on: int)
{
	n.selectable = on;
}

TreeNode.getselectable(n: self ref TreeNode): int
{
	return n.selectable;
}

TreeNode.setreference(n: self ref TreeNode, reference: string)
{
	n.reference = reference;
}

TreeNode.getreference(n: self ref TreeNode): string
{
	return n.reference;
}

treenext(a: array of TreeItem, idx, delta: int): int
{
	i := idx + delta;
	while(i >= 0 && i < len a && a[i].n.selectable == 0)
		i += delta;
	if(i < 0 || i >= len a)
		return idx;
	return i;
}

# ---------------------------------------------------------------------------
# TextArea clipboard and length limit

TextAreaData.setmaxlength(d: self ref TextAreaData, n: int)
{
	d.maxlength = n;
}

TextAreaData.setclipboard(d: self ref TextAreaData, copy: ref fn(text: string), pastefrom: ref fn(): string)
{
	d.copyfn = copy;
	d.pastefn = pastefrom;
}

TextAreaData.getclipboardtext(d: self ref TextAreaData): string
{
	if(d.pastefn != nil)
		return d.pastefn();
	return "";
}

# ---------------------------------------------------------------------------
# TextView batch writer

mkbatchwriter(tv: ref Widget): ref BatchWriter
{
	d: ref TextData;
	if(tv != nil)
		d = tv.text;
	return ref BatchWriter(d);
}

BatchWriter.write(b: self ref BatchWriter, s: string): int
{
	if(b.d == nil)
		return 0;
	b.d.write(s);
	return len s;
}

# ---------------------------------------------------------------------------
# Application terminal calls (Inferno has no text terminal to restore)

Application.setscreen(a: self ref Application, s: ref TvScreen)
{
	if(s == nil)
		return;
	a.screen = s;
	if(a.root != nil && a.fullscreen)
		a.root.setrect(0, 0, s.cols, s.rows);
	a.draw();
}

Application.suspend(a: self ref Application, f: ref fn()): int
{
	if(a.screen == nil)
		return 0;
	a.suspended = 1;
	a.screen.hidecursor();
	if(a.wm != nil && wmlib != nil)
		(nil, nil, nil) := wmlib->wmctl(a.wm, "task");
	if(f != nil)
		f();
	a.resume();
	return 1;
}

Application.resume(a: self ref Application)
{
	if(a.wm != nil && wmlib != nil)
		(nil, nil, nil) := wmlib->wmctl(a.wm, "untask");
	a.suspended = 0;
	a.draw();
}

Application.forcedraw(a: self ref Application)
{
	a.draw();
}

Application.sync(a: self ref Application)
{
	a.draw();
}

# ---------------------------------------------------------------------------
# TextView label, max lines and done callback

TextData.setlabel(d: self ref TextData, label: string)
{
	d.label = label;
}

TextData.getlabel(d: self ref TextData): string
{
	return d.label;
}

TextData.setlabelwidth(d: self ref TextData, width: int)
{
	d.labelwidth = width;
}

TextData.getlabelwidth(d: self ref TextData): int
{
	return d.labelwidth;
}

TextData.setmaxlines(d: self ref TextData, n: int)
{
	if(n < 0)
		n = 0;
	d.maxlines = n;
}

TextData.setlabelcolor(d: self ref TextData, color: int)
{
	d.labelcolor = color;
}

TextData.setdonefunc(d: self ref TextData, f: ref fn(key: int))
{
	d.donefn = f;
}

# ---------------------------------------------------------------------------
# TextArea label, placeholder and styles

TextAreaData.setlabel(d: self ref TextAreaData, label: string)
{
	d.label = label;
}

TextAreaData.getlabel(d: self ref TextAreaData): string
{
	return d.label;
}

TextAreaData.setlabelwidth(d: self ref TextAreaData, width: int)
{
	d.labelwidth = width;
}

TextAreaData.getlabelwidth(d: self ref TextAreaData): int
{
	return d.labelwidth;
}

TextAreaData.setplaceholder(d: self ref TextAreaData, text: string)
{
	d.placeholder = text;
}

TextAreaData.setlabelcolor(d: self ref TextAreaData, color: int)
{
	d.labelcolor = color;
}

TextAreaData.setplaceholdercolor(d: self ref TextAreaData, color: int)
{
	d.placeholdercolor = color;
}

TextAreaData.settextcolor(d: self ref TextAreaData, color: int)
{
	d.textcolor = color;
}

# ---------------------------------------------------------------------------
# Form submit and cancel

FormData.setsubmitfunc(d: self ref FormData, f: ref fn())
{
	d.submitfn = f;
}

FormData.setcancelfunc(d: self ref FormData, f: ref fn())
{
	d.cancelfn = f;
}

# ---------------------------------------------------------------------------
# TreeView top level, prefixes, alignment and paths

TreeData.settoplevel(d: self ref TreeData, level: int)
{
	if(level < 0)
		level = 0;
	d.toplevel = level;
}

TreeData.setprefixes(d: self ref TreeData, prefixes: array of string)
{
	d.prefixes = prefixes;
}

TreeData.setalign(d: self ref TreeData, on: int)
{
	d.align = on;
}

TreeData.getpath(d: self ref TreeData, node: ref TreeNode): string
{
	if(node == nil)
		return "";
	out := node.text;
	for(p := node.parent; p != nil; p = p.parent)
		out = p.text + "/" + out;
	return out;
}

appendrowextra(a: array of array of CellExtra, r: array of CellExtra): array of array of CellExtra
{
	n := 0;
	if(a != nil)
		n = len a;
	b := array[n + 1] of array of CellExtra;
	for(i := 0; i < n; i++)
		b[i] = a[i];
	b[n] = r;
	return b;
}

# ---------------------------------------------------------------------------
# TableCell view objects

TableData.cellat(d: self ref TableData, row, column: int): ref TableCell
{
	if(row < 0 || column < 0)
		return nil;
	tdgrow(d, row + 1, column + 1);
	return ref TableCell(d, row, column);
}

TableCell.settext(c: self ref TableCell, text: string)
{
	tdgrow(c.t, c.row + 1, c.column + 1);
	c.t.cells[c.row][c.column] = text;
}

TableCell.gettext(c: self ref TableCell): string
{
	if(c.t.cells == nil || c.row >= tdrows(c.t))
		return "";
	if(c.column >= len c.t.cells[c.row])
		return "";
	return c.t.cells[c.row][c.column];
}

TableCell.setcolor(c: self ref TableCell, color: int)
{
	tdgrow(c.t, c.row + 1, c.column + 1);
	c.t.colors[c.row][c.column] = color;
}

TableCell.getcolor(c: self ref TableCell): int
{
	if(c.t.colors == nil || c.row >= len c.t.colors)
		return Default;
	if(c.column >= len c.t.colors[c.row])
		return Default;
	return c.t.colors[c.row][c.column];
}

TableCell.setbackground(c: self ref TableCell, color: int)
{
	tdgrow(c.t, c.row + 1, c.column + 1);
	c.t.extras[c.row][c.column].background = color;
}

TableCell.getbackground(c: self ref TableCell): int
{
	if(c.t.extras == nil || c.row >= len c.t.extras)
		return Default;
	if(c.column >= len c.t.extras[c.row])
		return Default;
	return c.t.extras[c.row][c.column].background;
}

TableCell.setattributes(c: self ref TableCell, attr: int)
{
	tdgrow(c.t, c.row + 1, c.column + 1);
	c.t.extras[c.row][c.column].attributes = attr;
}

TableCell.getattributes(c: self ref TableCell): int
{
	if(c.t.extras == nil || c.row >= len c.t.extras)
		return 0;
	if(c.column >= len c.t.extras[c.row])
		return 0;
	return c.t.extras[c.row][c.column].attributes;
}

TableCell.setalign(c: self ref TableCell, align: int)
{
	tdgrow(c.t, c.row + 1, c.column + 1);
	c.t.aligns[c.row][c.column] = align;
}

TableCell.getalign(c: self ref TableCell): int
{
	if(c.t.aligns == nil || c.row >= len c.t.aligns)
		return AlignLeft;
	if(c.column >= len c.t.aligns[c.row])
		return AlignLeft;
	return c.t.aligns[c.row][c.column];
}

TableCell.setexpansion(c: self ref TableCell, expansion: int)
{
	if(expansion < 0)
		expansion = 0;
	tdgrow(c.t, c.row + 1, c.column + 1);
	c.t.expansion[c.row][c.column] = expansion;
}

TableCell.getexpansion(c: self ref TableCell): int
{
	if(c.t.expansion == nil || c.row >= len c.t.expansion)
		return 0;
	if(c.column >= len c.t.expansion[c.row])
		return 0;
	return c.t.expansion[c.row][c.column];
}

TableCell.setselectable(c: self ref TableCell, on: int)
{
	tdgrow(c.t, c.row + 1, c.column + 1);
	c.t.extras[c.row][c.column].selectable = on;
}

TableCell.getselectable(c: self ref TableCell): int
{
	if(c.t.extras == nil || c.row >= len c.t.extras)
		return 1;
	if(c.column >= len c.t.extras[c.row])
		return 1;
	return c.t.extras[c.row][c.column].selectable;
}

# ---------------------------------------------------------------------------
# Flex, Grid, Pages and getter helpers

FlexData.setdirection(d: self ref FlexData, direction: int)
{
	d.direction = direction;
}

FlexData.setfullscreen(d: self ref FlexData, on: int)
{
	d.fullscreen = on;
}

FlexData.getitem(d: self ref FlexData, index: int): ref Widget
{
	if(d.owner == nil)
		return nil;
	i := 0;
	for(l := d.owner.children; l != nil; l = tl l){
		if(i == index)
			return hd l;
		i++;
	}
	return nil;
}

FlexData.clear(d: self ref FlexData)
{
	if(d.owner != nil)
		d.owner.children = nil;
}

FlexData.resizeitem(d: self ref FlexData, index, fixedsize, proportion: int)
{
	w := d.getitem(index);
	if(w == nil)
		return;
	w.fixedsize = fixedsize;
	if(proportion < 1)
		proportion = 1;
	w.proportion = proportion;
}

GridData.setoffset(d: self ref GridData, row, column: int)
{
	if(row < 0)
		row = 0;
	if(column < 0)
		column = 0;
	d.rowoffset = row;
	d.coloffset = column;
}

GridData.getoffset(d: self ref GridData): (int, int)
{
	return (d.rowoffset, d.coloffset);
}

GridData.removeitem(d: self ref GridData, item: ref Widget)
{
	if(d.owner != nil)
		d.owner.children = removechild(d.owner.children, item);
}

GridData.clear(d: self ref GridData)
{
	if(d.owner != nil)
		d.owner.children = nil;
	d.rowoffset = 0;
	d.coloffset = 0;
}

GridData.setgap(d: self ref GridData, rows, columns: int)
{
	if(rows < 0)
		rows = 0;
	if(columns < 0)
		columns = 0;
	d.gaprows = rows;
	d.gapcols = columns;
}

GridData.setminsize(d: self ref GridData, width, height: int)
{
	if(width < 0)
		width = 0;
	if(height < 0)
		height = 0;
	d.minwidth = width;
	d.minheight = height;
}

GridData.setborders(d: self ref GridData, on, color: int)
{
	d.borders = on;
	if(color != Default)
		d.bordercolor = color;
}

PagesData.front(d: self ref PagesData, name: string)
{
	if(d.owner == nil)
		return;
	page: ref Widget;
	rest: list of ref Widget;
	for(l := d.owner.children; l != nil; l = tl l){
		if((hd l).page == name)
			page = hd l;
		else
			rest = appendchild(rest, hd l);
	}
	if(page == nil)
		return;
	d.owner.children = appendchild(rest, page);
}

PagesData.back(d: self ref PagesData, name: string)
{
	if(d.owner == nil)
		return;
	page: ref Widget;
	rest: list of ref Widget;
	for(l := d.owner.children; l != nil; l = tl l){
		if((hd l).page == name)
			page = hd l;
		else
			rest = appendchild(rest, hd l);
	}
	if(page == nil)
		return;
	d.owner.children = page :: rest;
}

PagesData.getfront(d: self ref PagesData): ref Widget
{
	if(d.owner == nil)
		return nil;
	front: ref Widget;
	for(l := d.owner.children; l != nil; l = tl l)
		if((hd l).visible)
			front = hd l;
	return front;
}

Application.getinputcapture(a: self ref Application): ref fn(k: int): int
{
	return a.inputcap;
}

Application.getmousecapture(a: self ref Application): ref fn(action, buttons, x, y: int): int
{
	return a.mousecap;
}

Widget.getinputcapture(w: self ref Widget): ref fn(k: int): int
{
	return w.inputcap;
}

Widget.getdrawfunc(w: self ref Widget): ref fn(w: ref Widget, s: ref TvScreen, x, y, width, height: int): (int, int, int, int)
{
	return w.drawfn;
}

# ---------------------------------------------------------------------------
# Global tab size and remaining setters

tabsize := 4;

settabsize(n: int)
{
	if(n > 0)
		tabsize = n;
}

gettabsize(): int
{
	return tabsize;
}

Application.settitle(a: self ref Application, title: string)
{
	a.title = title;
	if(sys == nil)
		init();
	fd := sys->open("/dev/label", Sys->OWRITE);
	if(fd != nil)
		sys->write(fd, array of byte title, len array of byte title);
}

Application.gettitle(a: self ref Application): string
{
	return a.title;
}

ListData.setselectedfocusonly(d: self ref ListData, on: int)
{
	d.selectedfocusonly = on;
}

ListData.sethighlightfullline(d: self ref ListData, on: int)
{
	d.highlightfullline = on;
}

ButtonData.setlabelcolor(d: self ref ButtonData, color: int)
{
	d.labelcolor = color;
}

ButtonData.setactivatedcolors(d: self ref ButtonData, fg, bg: int)
{
	d.activatedfg = fg;
	d.activatedbg = bg;
}

CheckboxData.setlabelcolor(d: self ref CheckboxData, color: int)
{
	d.labelcolor = color;
}

CheckboxData.setfieldcolors(d: self ref CheckboxData, fg, bg: int)
{
	d.fieldfg = fg;
	d.fieldbg = bg;
}

CheckboxData.setactivatedcolor(d: self ref CheckboxData, color: int)
{
	d.activatedbg = color;
}

DropDownData.setlabel(d: self ref DropDownData, label: string)
{
	d.label = label;
}

DropDownData.getlabel(d: self ref DropDownData): string
{
	return d.label;
}

DropDownData.setfieldcolors(d: self ref DropDownData, fg, bg: int)
{
	d.fieldfg = fg;
	d.fieldbg = bg;
}

DropDownData.setdisabled(d: self ref DropDownData, on: int)
{
	d.disabled = on;
}

DropDownData.settextoptions(d: self ref DropDownData, prefix, suffix, currentprefix, currentsuffix, noselection: string)
{
	d.prefix = prefix;
	d.suffix = suffix;
	d.currentprefix = currentprefix;
	d.currentsuffix = currentsuffix;
	d.noselection = noselection;
}

InputData.setlabelcolor(d: self ref InputData, color: int)
{
	d.labelcolor = color;
}

InputData.setfieldcolors(d: self ref InputData, fg, bg: int)
{
	d.fieldfg = fg;
	d.fieldbg = bg;
}

InputData.setplaceholdertextcolor(d: self ref InputData, color: int)
{
	d.placeholdercolor = color;
}

TableData.setevaluateallrows(d: self ref TableData, on: int)
{
	d.evaluateallrows = on;
}

TableData.getevaluateallrows(d: self ref TableData): int
{
	return d.evaluateallrows;
}

TableCell.settransparency(c: self ref TableCell, on: int)
{
	tdgrow(c.t, c.row + 1, c.column + 1);
	c.t.extras[c.row][c.column].transparent = on;
}

TableCell.gettransparency(c: self ref TableCell): int
{
	if(c.t.extras == nil || c.row >= len c.t.extras)
		return 0;
	if(c.column >= len c.t.extras[c.row])
		return 0;
	return c.t.extras[c.row][c.column].transparent;
}

FrameData.setborders(f: self ref FrameData, top, bottom, headerpad, footerpad, left, right: int)
{
	f.top = top;
	f.bottom = bottom;
	f.headerpad = headerpad;
	f.footerpad = footerpad;
	f.left = left;
	f.right = right;
}

ImageData.setcolors(d: self ref ImageData, colors: int)
{
	d.colors = colors;
}

ImageData.getcolors(d: self ref ImageData): int
{
	return d.colors;
}

ImageData.setdithering(d: self ref ImageData, mode: int)
{
	d.dithering = mode;
}

ImageData.getdithering(d: self ref ImageData): int
{
	return d.dithering;
}

# ---------------------------------------------------------------------------
# Tab expansion

# Tabs become spaces up to the next tab stop, outside style tags.
expandtabs(text: string, dyn: int): string
{
	out := "";
	col := 0;
	i := 0;
	while(i < len text){
		c := text[i];
		if(dyn && c == '['){
			if(i + 1 < len text && text[i+1] == '['){
				out += "[[]";
				col++;
				i += 2;
				continue;
			}
			j := i + 1;
			while(j < len text && text[j] != ']')
				j++;
			if(j < len text){
				out += text[i:j+1];
				i = j + 1;
				continue;
			}
		}
		if(c == '\t'){
			n := tabsize - col % tabsize;
			if(n < 1)
				n = tabsize;
			for(k := 0; k < n; k++)
				out[len out] = ' ';
			col += n;
			i++;
			continue;
		}
		out[len out] = c;
		if(c == '\n')
			col = 0;
		else
			col++;
		i++;
	}
	return out;
}

# TextArea tabs are a fixed number of spaces (tview's TabSize).
taexpandtabs(s: string): string
{
	if(tabsize < 1)
		return s;
	out := "";
	for(i := 0; i < len s; i++){
		if(s[i] == '\t'){
			for(k := 0; k < tabsize; k++)
				out[len out] = ' ';
		}else
			out[len out] = s[i];
	}
	return out;
}

# ---------------------------------------------------------------------------
# Form-item sizing and Pages/Modal/Frame extras

TextData.setwidth(d: self ref TextData, width: int)
{
	d.width = width;
}

TextData.setheight(d: self ref TextData, height: int)
{
	d.height = height;
}

TextData.setdisabled(d: self ref TextData, on: int)
{
	d.disabled = on;
}

TextData.getdisabled(d: self ref TextData): int
{
	return d.disabled;
}

TextData.setformattributes(d: self ref TextData, labelwidth, labelcolor, boxbg, fieldtext, fieldbg: int)
{
	d.labelwidth = labelwidth;
	d.labelcolor = labelcolor;
	d.color = fieldtext;
	d.fieldbg = fieldbg;
}

TextAreaData.setwidth(d: self ref TextAreaData, width: int)
{
	d.width = width;
}

TextAreaData.setheight(d: self ref TextAreaData, height: int)
{
	d.height = height;
}

TextAreaData.setdisabled(d: self ref TextAreaData, on: int)
{
	d.disabled = on;
}

TextAreaData.getdisabled(d: self ref TextAreaData): int
{
	return d.disabled;
}

TextAreaData.setformattributes(d: self ref TextAreaData, labelwidth, labelcolor, boxbg, fieldtext, fieldbg: int)
{
	d.labelwidth = labelwidth;
	d.labelcolor = labelcolor;
	d.textcolor = fieldtext;
	d.fieldbg = fieldbg;
}

PagesData.setchangedfunc(d: self ref PagesData, f: ref fn())
{
	d.changedfn = f;
}

pageschanged(d: ref PagesData)
{
	if(d.changedfn != nil)
		d.changedfn();
}

ModalData.setbuttonstyles(d: self ref ModalData, fg, bg, activatedfg, activatedbg: int)
{
	d.buttonfg = fg;
	d.buttonbg = bg;
	d.buttonactivatedfg = activatedfg;
	d.buttonactivatedbg = activatedbg;
	for(l := d.buttons; l != nil; l = tl l){
		b := hd l;
		b.button.setlabelcolor(fg);
		b.button.setactivatedcolors(activatedfg, activatedbg);
		if(bg != Default)
			b.setbg(bg);
	}
}

FrameData.addtext(f: self ref FrameData, text: string, header: int, align, color: int)
{
	ft := FrameText(text, align, color);
	if(header)
		f.headertexts = appendframetext(f.headertexts, ft);
	else
		f.footertexts = appendframetext(f.footertexts, ft);
}

appendframetext(a: array of FrameText, t: FrameText): array of FrameText
{
	n := 0;
	if(a != nil)
		n = len a;
	b := array[n + 1] of FrameText;
	for(i := 0; i < n; i++)
		b[i] = a[i];
	b[n] = t;
	return b;
}

drawframetext(s: ref TvScreen, ft: FrameText, x, y, ww: int)
{
	if(ww <= 0)
		return;
	t := ellipsis(ft.text, ww);
	x0 := x;
	case ft.align {
	AlignCenter =>
		x0 = x + (ww - len t) / 2;
	AlignRight =>
		x0 = x + ww - len t;
	}
	if(x0 < x)
		x0 = x;
	s.print(x0, y, t, Style(ft.color, Default, AttrNone), ww - (x0 - x));
}

Widget.getborderstyle(w: self ref Widget): Style
{
	return w.borderstyle;
}

Widget.getborderattributes(w: self ref Widget): int
{
	return w.borderstyle.attr;
}

Widget.getborderpadding(w: self ref Widget): (int, int, int, int)
{
	return (w.padt, w.padb, w.padl, w.padr);
}

Widget.getbackgroundcolor(w: self ref Widget): int
{
	return w.bg;
}

# ---------------------------------------------------------------------------
# Image colour quantization

quantlevels(n: int): int
{
	if(n >= TrueColor)
		return 256;
	l := 2;
	while((l + 1) * (l + 1) * (l + 1) <= n)
		l++;
	return l;
}

quantchan(v, levels: int): int
{
	if(levels >= 256)
		return v;
	if(v < 0)
		v = 0;
	if(v > 255)
		v = 255;
	q := (v * (levels - 1) + 127) / 255;
	return q * 255 / (levels - 1);
}

quantizergb(c, levels: int): int
{
	r := quantchan((c >> 16) & 255, levels);
	g := quantchan((c >> 8) & 255, levels);
	b := quantchan(c & 255, levels);
	return (r << 16) | (g << 8) | b;
}

fldither(buf: array of int, w, h, levels: int)
{
	cur := array[w * 3] of int;
	nxt := array[w * 3] of int;
	for(y := 0; y < h; y++){
		for(x := 0; x < w; x++){
			i := y * w + x;
			c := buf[i];
			r := ((c >> 16) & 255) + cur[x*3];
			g := ((c >> 8) & 255) + cur[x*3+1];
			b := (c & 255) + cur[x*3+2];
			if(r < 0) r = 0;
			if(r > 255) r = 255;
			if(g < 0) g = 0;
			if(g > 255) g = 255;
			if(b < 0) b = 0;
			if(b > 255) b = 255;
			qr := quantchan(r, levels);
			qg := quantchan(g, levels);
			qb := quantchan(b, levels);
			buf[i] = (qr << 16) | (qg << 8) | qb;
			er := r - qr;
			eg := g - qg;
			eb := b - qb;
			if(x + 1 < w){
				cur[(x+1)*3] += er * 7 / 16;
				cur[(x+1)*3+1] += eg * 7 / 16;
				cur[(x+1)*3+2] += eb * 7 / 16;
			}
			if(y + 1 < h){
				if(x > 0){
					nxt[(x-1)*3] += er * 3 / 16;
					nxt[(x-1)*3+1] += eg * 3 / 16;
					nxt[(x-1)*3+2] += eb * 3 / 16;
				}
				nxt[x*3] += er * 5 / 16;
				nxt[x*3+1] += eg * 5 / 16;
				nxt[x*3+2] += eb * 5 / 16;
				if(x + 1 < w){
					nxt[(x+1)*3] += er / 16;
					nxt[(x+1)*3+1] += eg / 16;
					nxt[(x+1)*3+2] += eb / 16;
				}
			}
		}
		for(i := 0; i < len cur; i++)
			cur[i] = nxt[i];
		for(i = 0; i < len nxt; i++)
			nxt[i] = 0;
	}
}

# ---------------------------------------------------------------------------
# Style-object accessors

TextData.settextstyle(d: self ref TextData, st: Style)
{
	d.color = st.fg;
	d.fieldbg = st.bg;
	d.textattr = st.attr;
}

TextData.gettextstyle(d: self ref TextData): Style
{
	return Style(d.color, d.fieldbg, d.textattr);
}

TextData.setlabelstyle(d: self ref TextData, st: Style)
{
	d.labelcolor = st.fg;
	d.labelbg = st.bg;
	d.labelattr = st.attr;
}

TextData.getlabelstyle(d: self ref TextData): Style
{
	return Style(d.labelcolor, d.labelbg, d.labelattr);
}

TextData.setselectedstyle(d: self ref TextData, st: Style)
{
	d.selectionfg = st.fg;
	d.selectionbg = st.bg;
	d.selattr = st.attr;
}

TextData.getselectedstyle(d: self ref TextData): Style
{
	return Style(d.selectionfg, d.selectionbg, d.selattr);
}

TextAreaData.setlabelstyle(d: self ref TextAreaData, st: Style)
{
	d.labelcolor = st.fg;
	d.labelbg = st.bg;
	d.labelattr = st.attr;
}

TextAreaData.getlabelstyle(d: self ref TextAreaData): Style
{
	return Style(d.labelcolor, d.labelbg, d.labelattr);
}

TextAreaData.settextstyle(d: self ref TextAreaData, st: Style)
{
	d.textcolor = st.fg;
	d.fieldbg = st.bg;
	d.textattr = st.attr;
}

TextAreaData.gettextstyle(d: self ref TextAreaData): Style
{
	return Style(d.textcolor, d.fieldbg, d.textattr);
}

TextAreaData.setselectedstyle(d: self ref TextAreaData, st: Style)
{
	d.selectfg = st.fg;
	d.selectbg = st.bg;
	d.selattr = st.attr;
}

TextAreaData.getselectedstyle(d: self ref TextAreaData): Style
{
	return Style(d.selectfg, d.selectbg, d.selattr);
}

TextAreaData.setplaceholderstyle(d: self ref TextAreaData, st: Style)
{
	d.placeholdercolor = st.fg;
	d.placeholderbg = st.bg;
	d.placeholderattr = st.attr;
}

TextAreaData.getplaceholderstyle(d: self ref TextAreaData): Style
{
	return Style(d.placeholdercolor, d.placeholderbg, d.placeholderattr);
}

InputData.setlabelstyle(d: self ref InputData, st: Style)
{
	d.labelcolor = st.fg;
	d.labelbg = st.bg;
	d.labelattr = st.attr;
}

InputData.getlabelstyle(d: self ref InputData): Style
{
	return Style(d.labelcolor, d.labelbg, d.labelattr);
}

InputData.setfieldstyle(d: self ref InputData, st: Style)
{
	d.fieldfg = st.fg;
	d.fieldbg = st.bg;
	d.fieldattr = st.attr;
}

InputData.getfieldstyle(d: self ref InputData): Style
{
	return Style(d.fieldfg, d.fieldbg, d.fieldattr);
}

InputData.setplaceholderstyle(d: self ref InputData, st: Style)
{
	d.placeholdercolor = st.fg;
	d.placeholderbg = st.bg;
	d.placeholderattr = st.attr;
}

InputData.getplaceholderstyle(d: self ref InputData): Style
{
	return Style(d.placeholdercolor, d.placeholderbg, d.placeholderattr);
}

InputData.setautocompletestyles(d: self ref InputData, background, main, selected: Style)
{
	d.acbg = background;
	d.acmain = main;
	d.acselected = selected;
}

ButtonData.setstyle(d: self ref ButtonData, st: Style)
{
	d.style = st;
}

ButtonData.setactivatedstyle(d: self ref ButtonData, st: Style)
{
	d.activatedstyle = st;
}

ButtonData.setdisabledstyle(d: self ref ButtonData, st: Style)
{
	d.disabledstyle = st;
}

TableData.setselectedstyle(d: self ref TableData, st: Style)
{
	d.selectedfg = st.fg;
	d.selectedbg = st.bg;
	d.selectedattr = st.attr;
}

TableData.getselectedstyle(d: self ref TableData): Style
{
	return Style(d.selectedfg, d.selectedbg, d.selectedattr);
}

TableCell.setstyle(c: self ref TableCell, st: Style)
{
	c.setcolor(st.fg);
	c.setbackground(st.bg);
	c.setattributes(st.attr);
}

TableCell.getstyle(c: self ref TableCell): Style
{
	return Style(c.getcolor(), c.getbackground(), c.getattributes());
}

TreeNode.settextstyle(n: self ref TreeNode, st: Style)
{
	n.textstyle = st;
}

TreeNode.gettextstyle(n: self ref TreeNode): Style
{
	return n.textstyle;
}

TreeNode.setselectedstyle(n: self ref TreeNode, st: Style)
{
	n.selectedstyle = st;
}

TreeNode.getselectedstyle(n: self ref TreeNode): Style
{
	return n.selectedstyle;
}

styleset(st: Style): int
{
	return !(st.fg == Default && st.bg == Default && st.attr == AttrNone);
}

Application.queueevent(a: self ref Application, ev: ref Event)
{
	if(ev == nil)
		return;
	if(a.running){
		a.events <-= ev;
		return;
	}
	if(ev.kind == EventKey)
		appdispatchkey(a, ev.key);
	else if(a.screen != nil){
		p := ref Pointer(ev.buttons, (ev.x * a.screen.cw, ev.y * a.screen.ch), 0);
		apppointer(a, p);
	}
	if(a.screen != nil && a.root != nil)
		a.draw();
}

# ---------------------------------------------------------------------------
# Form styles and lookups

FormData.setlabelcolor(d: self ref FormData, color: int)
{
	d.labelcolor = color;
}

FormData.setfieldtextcolor(d: self ref FormData, color: int)
{
	d.fieldfg = color;
}

FormData.setfieldbackgroundcolor(d: self ref FormData, color: int)
{
	d.fieldbg = color;
}

FormData.setfieldstyle(d: self ref FormData, st: Style)
{
	d.fieldfg = st.fg;
	d.fieldbg = st.bg;
	d.fieldattr = st.attr;
}

FormData.setbuttonsalign(d: self ref FormData, align: int)
{
	d.buttonsalign = align;
}

FormData.setbuttonbackgroundcolor(d: self ref FormData, color: int)
{
	d.buttonbg = color;
}

FormData.setbuttontextcolor(d: self ref FormData, color: int)
{
	d.buttonfg = color;
}

FormData.setbuttonstyle(d: self ref FormData, st: Style)
{
	d.buttonstyle = st;
}

FormData.setbuttonactivatedstyle(d: self ref FormData, st: Style)
{
	d.buttonactivatedstyle = st;
}

FormData.setbuttondisabledstyle(d: self ref FormData, st: Style)
{
	d.buttondisabledstyle = st;
}

FormData.getbuttonindex(d: self ref FormData, label: string): int
{
	i := 0;
	for(l := d.buttons; l != nil; l = tl l){
		if((hd l).button.label == label)
			return i;
		i++;
	}
	return -1;
}

FormData.getformitembylabel(d: self ref FormData, label: string): ref Widget
{
	for(i := 0; i < len d.fields; i++)
		if(d.labels[i] == label)
			return d.fields[i];
	return nil;
}

FormData.getformitemindex(d: self ref FormData, label: string): int
{
	for(i := 0; i < len d.fields; i++)
		if(d.labels[i] == label)
			return i;
	return -1;
}

CheckboxData.setdisabled(d: self ref CheckboxData, on: int)
{
	d.disabled = on;
}

CheckboxData.getdisabled(d: self ref CheckboxData): int
{
	return d.disabled;
}

InputData.select(d: self ref InputData, start, end: int)
{
	if(start < 0)
		start = 0;
	if(start > len d.text)
		start = len d.text;
	if(end < 0)
		end = 0;
	if(end > len d.text)
		end = len d.text;
	if(end < start)
		(start, end) = (end, start);
	d.selstart = start;
	d.selend = end;
	d.cursor = end;
	if(d.cursor < d.offset)
		d.offset = d.cursor;
}

InputData.setautocompleteusetags(d: self ref InputData, on: int)
{
	d.acusetags = on;
}

Application.getbeforedraw(a: self ref Application): ref fn(s: ref TvScreen)
{
	return a.beforedraw;
}

Application.getafterdraw(a: self ref Application): ref fn(s: ref TvScreen)
{
	return a.afterdraw;
}

applyformstyle(d: ref FormData, f: ref Widget)
{
	if(f == nil)
		return;
	case f.kind {
	KInputField =>
		if(d.fieldfg != Default)
			f.input.fieldfg = d.fieldfg;
		if(d.fieldbg != Default)
			f.input.fieldbg = d.fieldbg;
		if(d.fieldattr != 0)
			f.input.fieldattr = d.fieldattr;
		if(d.labelcolor != Default)
			f.input.labelcolor = d.labelcolor;
	KTextArea =>
		if(d.fieldfg != Default)
			f.ta.textcolor = d.fieldfg;
		if(d.fieldbg != Default)
			f.ta.fieldbg = d.fieldbg;
		if(d.fieldattr != 0)
			f.ta.textattr = d.fieldattr;
		if(d.labelcolor != Default)
			f.ta.labelcolor = d.labelcolor;
	KTextView =>
		if(d.fieldfg != Default)
			f.text.color = d.fieldfg;
		if(d.fieldbg != Default)
			f.text.fieldbg = d.fieldbg;
		if(d.fieldattr != 0)
			f.text.textattr = d.fieldattr;
	}
}

# ---------------------------------------------------------------------------
# Form attributes, exit callbacks and remaining getters

ListData.addselected(d: self ref ListData, main, secondary: string, shortcut: int, selected: ref fn())
{
	d.add(main, secondary, shortcut);
	n := d.count() - 1;
	if(n >= 0){
		if(d.itemselected == nil || len d.itemselected < n + 1){
			a := array[n + 1] of ref fn();
			for(i := 0; i < n && d.itemselected != nil && i < len d.itemselected; i++)
				a[i] = d.itemselected[i];
			d.itemselected = a;
		}
		d.itemselected[n] = selected;
	}
}

ListData.getselectedfunc(d: self ref ListData): ref fn(index: int, main, secondary: string)
{
	return d.selectedfn;
}

ListData.getitemselectedfunc(d: self ref ListData, index: int): ref fn()
{
	if(d.itemselected == nil || index < 0 || index >= len d.itemselected)
		return nil;
	return d.itemselected[index];
}

InputData.setformattributes(d: self ref InputData, labelwidth, labelcolor, boxbg, fieldtext, fieldbg: int)
{
	d.labelwidth = labelwidth;
	d.labelcolor = labelcolor;
	d.fieldfg = fieldtext;
	d.fieldbg = fieldbg;
}

CheckboxData.setformattributes(d: self ref CheckboxData, labelwidth, labelcolor, boxbg, fieldtext, fieldbg: int)
{
	d.labelcolor = labelcolor;
	d.fieldfg = fieldtext;
	d.fieldbg = fieldbg;
}

DropDownData.setformattributes(d: self ref DropDownData, labelwidth, labelcolor, boxbg, fieldtext, fieldbg: int)
{
	d.labelcolor = labelcolor;
	d.fieldfg = fieldtext;
	d.fieldbg = fieldbg;
}

DropDownData.setfieldwidth(d: self ref DropDownData, width: int)
{
	d.fieldwidth = width;
}

DropDownData.getfieldwidth(d: self ref DropDownData): int
{
	return d.fieldwidth;
}

DropDownData.getfieldheight(d: self ref DropDownData): int
{
	return 1;
}

ButtonData.setexitfunc(d: self ref ButtonData, f: ref fn(key: int))
{
	d.exitfn = f;
}

ButtonData.setformattributes(d: self ref ButtonData, labelwidth, labelcolor, boxbg, fieldtext, fieldbg: int)
{
	d.labelcolor = fieldtext;
	d.style = Style(fieldtext, fieldbg, AttrNone);
}

Widget.allowexit(w: self ref Widget, key: int): int
{
	case w.kind {
	KCheckbox =>
		return key != '\n' && key != 16r0D;
	KDropDown =>
		return !w.dropdown.open && key != '\n' && key != 16r0D;
	KTextArea =>
		return key == '\t' || key == keyboard->BackTab || key == 16r1b;
	}
	return 1;
}

GridData.getitem(d: self ref GridData, index: int): ref Widget
{
	if(d.owner == nil)
		return nil;
	i := 0;
	for(l := d.owner.children; l != nil; l = tl l){
		if(i == index)
			return hd l;
		i++;
	}
	return nil;
}

# ---------------------------------------------------------------------------
# tview-name aliases and remaining accessors

TextData.setbackgroundcolor(d: self ref TextData, color: int)
{
	d.fieldbg = color;
}

TextData.setchangedfunc(d: self ref TextData, f: ref fn(offset: int))
{
	d.changedfn = f;
}

TextData.setdynamiccolors(d: self ref TextData, on: int)
{
	d.dynamiccolors = on;
}

TextData.setscrollable(d: self ref TextData, on: int)
{
	d.scrollable = on;
}

TextData.settextalign(d: self ref TextData, align: int)
{
	d.align = align;
}

TextData.settextcolor(d: self ref TextData, color: int)
{
	d.color = color;
}

TextData.setwrap(d: self ref TextData, on: int)
{
	d.wrap = on;
}

TextData.setwordwrap(d: self ref TextData, on: int)
{
	d.wordwrap = on;
}

TextData.settogglehighlights(d: self ref TextData, on: int)
{
	d.togglehighlights = on;
}

TextData.sethighlightedfunc(d: self ref TextData, f: ref fn(added, removed: array of string))
{
	d.highlightedfn = f;
}

TextData.setsize(d: self ref TextData, width, height: int)
{
	d.width = width;
	d.height = height;
}

TextData.getfieldwidth(d: self ref TextData): int
{
	return d.width;
}

TextData.getfieldheight(d: self ref TextData): int
{
	return d.height;
}

TextData.getoriginallinecount(d: self ref TextData): int
{
	return d.getoriginalcount();
}

TextData.getwrappedlinecount(d: self ref TextData): int
{
	return d.getwrappedcount();
}

TextAreaData.setoffset(d: self ref TextAreaData, row, column: int)
{
	if(row < 0)
		row = 0;
	if(column < 0)
		column = 0;
	d.offsetrow = row;
	d.offsetcol = column;
}

TextAreaData.getoffset(d: self ref TextAreaData): (int, int)
{
	return (d.offsetrow, d.offsetcol);
}

TextAreaData.setsize(d: self ref TextAreaData, width, height: int)
{
	d.width = width;
	d.height = height;
}

TextAreaData.getfieldwidth(d: self ref TextAreaData): int
{
	return d.width;
}

TextAreaData.getfieldheight(d: self ref TextAreaData): int
{
	if(d.height > 0)
		return d.height;
	return 1;
}

TextAreaData.setchangedfunc(d: self ref TextAreaData, f: ref fn(text: string))
{
	d.changedfn = f;
}

TextAreaData.setmovedfunc(d: self ref TextAreaData, f: ref fn())
{
	d.movedfn = f;
}

InputData.setlabelwidth(d: self ref InputData, width: int)
{
	d.labelwidth = width;
}

InputData.setmaskcharacter(d: self ref InputData, mask: int)
{
	d.mask = mask;
}

InputData.setfieldbackgroundcolor(d: self ref InputData, color: int)
{
	d.fieldbg = color;
}

InputData.setfieldtextcolor(d: self ref InputData, color: int)
{
	d.fieldfg = color;
}

InputData.setacceptancefunc(d: self ref InputData, f: ref fn(text: string, key: int): int)
{
	d.acceptfn = f;
}

InputData.setchangedfunc(d: self ref InputData, f: ref fn(text: string))
{
	d.changedfn = f;
}

InputData.setdonefunc(d: self ref InputData, f: ref fn(key: int))
{
	d.donefn = f;
}

InputData.setautocompletefunc(d: self ref InputData, f: ref fn(text: string): array of string)
{
	d.suggestfn = f;
}

InputData.setautocompletedfunc(d: self ref InputData, f: ref fn(text: string))
{
	d.autocompletedfn = f;
}

InputData.getfieldheight(d: self ref InputData): int
{
	return 1;
}

CheckboxData.setlabelwidth(d: self ref CheckboxData, width: int)
{
	d.labelwidth = width;
}

CheckboxData.setlabelstyle(d: self ref CheckboxData, st: Style)
{
	d.labelcolor = st.fg;
	d.labelbg = st.bg;
	d.labelattr = st.attr;
}

CheckboxData.setuncheckedstyle(d: self ref CheckboxData, st: Style)
{
	d.uncheckedstyle = st;
}

CheckboxData.setcheckedstyle(d: self ref CheckboxData, st: Style)
{
	d.checkedstyle = st;
}

CheckboxData.setactivatedstyle(d: self ref CheckboxData, st: Style)
{
	d.activatedstyle = st;
}

CheckboxData.setfieldbackgroundcolor(d: self ref CheckboxData, color: int)
{
	d.fieldbg = color;
}

CheckboxData.setfieldtextcolor(d: self ref CheckboxData, color: int)
{
	d.fieldfg = color;
}

CheckboxData.setchangedfunc(d: self ref CheckboxData, f: ref fn(checked: int))
{
	d.changedfn = f;
}

CheckboxData.setdonefunc(d: self ref CheckboxData, f: ref fn(key: int))
{
	d.donefn = f;
}

CheckboxData.getfieldwidth(d: self ref CheckboxData): int
{
	return 1;
}

CheckboxData.getfieldheight(d: self ref CheckboxData): int
{
	return 1;
}

DropDownData.getcurrentoption(d: self ref DropDownData): int
{
	return d.current;
}

DropDownData.setcurrentoption(d: self ref DropDownData, index: int)
{
	d.setcurrent(index);
}

DropDownData.getdisabled(d: self ref DropDownData): int
{
	return d.disabled;
}

DropDownData.setlabelcolor(d: self ref DropDownData, color: int)
{
	d.labelcolor = color;
}

DropDownData.setlabelstyle(d: self ref DropDownData, st: Style)
{
	d.labelcolor = st.fg;
}

DropDownData.setlabelwidth(d: self ref DropDownData, width: int)
{
	d.labelwidth = width;
}

DropDownData.setfieldbackgroundcolor(d: self ref DropDownData, color: int)
{
	d.fieldbg = color;
}

DropDownData.setfieldtextcolor(d: self ref DropDownData, color: int)
{
	d.fieldfg = color;
}

DropDownData.setfieldstyle(d: self ref DropDownData, st: Style)
{
	d.fieldfg = st.fg;
	d.fieldbg = st.bg;
	d.fieldattr = st.attr;
}

DropDownData.setfocusedstyle(d: self ref DropDownData, st: Style)
{
	d.focusedstyle = st;
}

DropDownData.setdisabledstyle(d: self ref DropDownData, st: Style)
{
	d.disabledstyle = st;
}

DropDownData.setprefixstyle(d: self ref DropDownData, st: Style)
{
	d.prefixstyle = st;
}

DropDownData.setprefixtextcolor(d: self ref DropDownData, color: int)
{
	d.prefixstyle = Style(color, Default, AttrNone);
}

DropDownData.setliststyles(d: self ref DropDownData, item, selected: Style)
{
	d.listitemstyle = item;
	d.listselectstyle = selected;
}

DropDownData.setusestyletags(d: self ref DropDownData, on: int)
{
	d.usestyletags = on;
}

DropDownData.setdonefunc(d: self ref DropDownData, f: ref fn(key: int))
{
	d.donefn = f;
}

DropDownData.setselectedfunc(d: self ref DropDownData, f: ref fn(index: int, text: string))
{
	d.selectedfn = f;
}

ImageData.setimage(d: self ref ImageData, img: ref Draw->Image)
{
	d.img = img;
}

ImageData.setsize(d: self ref ImageData, width, height: int)
{
	d.width = width;
	d.height = height;
}

ImageData.setalign(d: self ref ImageData, alignh, alignv: int)
{
	d.alignh = alignh;
	d.alignv = alignv;
}

ImageData.setaspectratio(d: self ref ImageData, ratio: real)
{
	d.aspect = int(ratio * 1000.0);
}

ImageData.setlabel(d: self ref ImageData, label: string)
{
	d.label = label;
}

ImageData.getlabel(d: self ref ImageData): string
{
	return d.label;
}

ImageData.setlabelwidth(d: self ref ImageData, width: int)
{
	d.labelwidth = width;
}

ImageData.setlabelstyle(d: self ref ImageData, st: Style)
{
	d.labelcolor = st.fg;
	d.labelbg = st.bg;
	d.labelattr = st.attr;
}

ImageData.getlabelstyle(d: self ref ImageData): Style
{
	return Style(d.labelcolor, d.labelbg, d.labelattr);
}

ImageData.setdisabled(d: self ref ImageData, on: int)
{
	d.disabled = on;
}

ImageData.getdisabled(d: self ref ImageData): int
{
	return d.disabled;
}

ImageData.getfieldwidth(d: self ref ImageData): int
{
	return d.width;
}

ImageData.getfieldheight(d: self ref ImageData): int
{
	return d.height;
}

ImageData.setformattributes(d: self ref ImageData, labelwidth, labelcolor, boxbg, fieldtext, fieldbg: int)
{
	d.labelwidth = labelwidth;
	d.labelcolor = labelcolor;
}

ListData.additem(d: self ref ListData, main, secondary: string, shortcut: int)
{
	d.add(main, secondary, shortcut);
}

ListData.getitemcount(d: self ref ListData): int
{
	return d.count();
}

ListData.getitemtext(d: self ref ListData, index: int): (string, string)
{
	return d.gettext(index);
}

ListData.getcurrentitem(d: self ref ListData): int
{
	return d.current;
}

ListData.setcurrentitem(d: self ref ListData, index: int)
{
	d.setcurrent(index);
}

ListData.setselectedfunc(d: self ref ListData, f: ref fn(index: int, main, secondary: string))
{
	d.selectedfn = f;
}

ListData.setchangedfunc(d: self ref ListData, f: ref fn(index: int, main, secondary: string))
{
	d.changedfn = f;
}

ListData.setdonefunc(d: self ref ListData, f: ref fn(key: int))
{
	d.donefn = f;
}

ListData.getusestyletags(d: self ref ListData): (int, int)
{
	return (d.mainstyletags, d.secondarystyletags);
}

ListData.setmaintextcolor(d: self ref ListData, color: int)
{
	d.maincolor = color;
}

ListData.setsecondarytextcolor(d: self ref ListData, color: int)
{
	d.secondarycolor = color;
}

ListData.setshortcutcolor(d: self ref ListData, color: int)
{
	d.shortcutcolor = color;
}

ListData.setselectedtextcolor(d: self ref ListData, color: int)
{
	d.selectedcolor = color;
}

ListData.setselectedbackgroundcolor(d: self ref ListData, color: int)
{
	d.selectedbg = color;
}

ListData.setmaintextstyle(d: self ref ListData, st: Style)
{
	d.maincolor = st.fg;
	d.mainattr = st.attr;
}

ListData.setsecondarytextstyle(d: self ref ListData, st: Style)
{
	d.secondarycolor = st.fg;
	d.secondaryattr = st.attr;
}

ListData.setshortcutstyle(d: self ref ListData, st: Style)
{
	d.shortcutcolor = st.fg;
	d.shortcutattr = st.attr;
}

ListData.setselectedstyle(d: self ref ListData, st: Style)
{
	d.selectedcolor = st.fg;
	d.selectedbg = st.bg;
	d.selectedattr = st.attr;
}

ListData.showsecondarytext(d: self ref ListData, on: int)
{
	d.showsecondary = on;
}

FormData.addformitem(d: self ref FormData, w: ref Widget, label: string)
{
	d.add(label, w, 0);
}

FormData.addimage(d: self ref FormData, label: string, img: ref Draw->Image, width, height, colors: int)
{
	w := mkimage();
	w.image.setimage(img);
	w.image.setsize(width, height);
	w.image.setcolors(colors);
	d.add(label, w, 0);
}

FormData.clearbuttons(d: self ref FormData)
{
	if(d.owner != nil)
		for(l := d.buttons; l != nil; l = tl l)
			d.owner.children = removechild(d.owner.children, hd l);
	d.buttons = nil;
}

FormData.getfocuseditemindex(d: self ref FormData): int
{
	return d.getfocusedindex();
}

FormData.getformitem(d: self ref FormData, index: int): ref Widget
{
	return d.getitem(index);
}

FormData.getformitemcount(d: self ref FormData): int
{
	return d.count();
}

FormData.removebutton(d: self ref FormData, index: int)
{
	i := 0;
	next: list of ref Widget;
	for(l := d.buttons; l != nil; l = tl l){
		b := hd l;
		if(i == index){
			if(d.owner != nil)
				d.owner.children = removechild(d.owner.children, b);
		}else
			next = appendchild(next, b);
		i++;
	}
	d.buttons = next;
}

FormData.removeformitem(d: self ref FormData, index: int)
{
	d.removeitem(index);
}

GridData.additem(d: self ref GridData, item: ref Widget, row, column, rowspan, colspan, minw, minh, focus: int)
{
	d.add(item, row, column, rowspan, colspan, minw, minh, focus);
}

GridData.setborderscolor(d: self ref GridData, color: int)
{
	d.bordercolor = color;
}

GridData.setcolumns(d: self ref GridData, columns: array of int)
{
	d.columns = columns;
}

GridData.setrows(d: self ref GridData, rows: array of int)
{
	d.rows = rows;
}

GridData.setsize(d: self ref GridData, numrows, numcols, rowsize, colsize: int)
{
	d.rows = array[numrows] of int;
	d.columns = array[numcols] of int;
	for(i := 0; i < numrows; i++)
		d.rows[i] = rowsize;
	for(i = 0; i < numcols; i++)
		d.columns[i] = colsize;
}

ModalData.clearbuttons(d: self ref ModalData)
{
	d.clear();
}

ModalData.setbackgroundcolor(d: self ref ModalData, color: int)
{
	d.background = color;
}

ModalData.setbuttonbackgroundcolor(d: self ref ModalData, color: int)
{
	d.setbuttoncolors(color, d.buttonfg);
}

ModalData.setbuttontextcolor(d: self ref ModalData, color: int)
{
	d.setbuttoncolors(d.buttonbg, color);
}

ModalData.setbuttonstyle(d: self ref ModalData, st: Style)
{
	d.setbuttoncolors(st.bg, st.fg);
}

ModalData.setbuttonactivatedstyle(d: self ref ModalData, st: Style)
{
	d.setbuttonstyles(d.buttonfg, d.buttonbg, st.fg, st.bg);
}

ModalData.setdonefunc(d: self ref ModalData, f: ref fn(button: int, label: string))
{
	d.donefn = f;
}

PagesData.addandswitchtopage(d: self ref PagesData, name: string, page: ref Widget)
{
	d.addpage(name, page, 1, 1);
	d.switchto(name);
}

PagesData.getpagecount(d: self ref PagesData): int
{
	return d.count();
}

PagesData.getpagenames(d: self ref PagesData): array of string
{
	return d.names();
}

PagesData.hidepage(d: self ref PagesData, name: string)
{
	d.hide(name, 1);
}

PagesData.showpage(d: self ref PagesData, name: string)
{
	d.show(name);
}

PagesData.switchtopage(d: self ref PagesData, name: string)
{
	d.switchto(name);
}

PagesData.removepage(d: self ref PagesData, name: string)
{
	d.remove(name);
}

PagesData.sendtofront(d: self ref PagesData, name: string)
{
	d.front(name);
}

PagesData.sendtoback(d: self ref PagesData, name: string)
{
	d.back(name);
}

PagesData.getfrontpage(d: self ref PagesData): ref Widget
{
	return d.getfront();
}

TableData.getrowcount(d: self ref TableData): int
{
	return d.rowcount();
}

TableData.getcolumncount(d: self ref TableData): int
{
	return d.columncount();
}

TableData.select(d: self ref TableData, row, column: int)
{
	d.selectcell(row, column);
}

TableData.setborderscolor(d: self ref TableData, color: int)
{
	d.bordercolor = color;
}

TableData.setcellsimple(d: self ref TableData, row, column: int, text: string)
{
	d.setcell(row, column, text, Default, AlignLeft);
}

TableData.setcontent(d: self ref TableData, f: ref fn(row, column: int): (string, int, int, int))
{
	d.cellchangedfn = f;
}

TableData.setdonefunc(d: self ref TableData, f: ref fn(key: int))
{
	d.donefn = f;
}

TableData.setselectedfunc(d: self ref TableData, f: ref fn(row, column: int))
{
	d.selectedfn = f;
}

TableData.setselectionchangedfunc(d: self ref TableData, f: ref fn(row, column: int))
{
	d.selectionfn = f;
}

TableCell.setbackgroundcolor(c: self ref TableCell, color: int)
{
	c.setbackground(color);
}

TableCell.settextcolor(c: self ref TableCell, color: int)
{
	c.setcolor(color);
}

TreeNode.addchild(n: self ref TreeNode, text: string): ref TreeNode
{
	return n.add(text);
}

TreeNode.getchildren(n: self ref TreeNode): list of ref TreeNode
{
	return n.children;
}

TreeNode.setchildren(n: self ref TreeNode, children: list of ref TreeNode)
{
	n.children = children;
	for(l := children; l != nil; l = tl l)
		(hd l).parent = n;
}

TreeNode.removechild(n: self ref TreeNode, child: ref TreeNode)
{
	n.children = removenode(n.children, child);
	if(child != nil)
		child.parent = nil;
}

TreeNode.setexpanded(n: self ref TreeNode, on: int)
{
	n.expanded = on;
}

TreeNode.expandall(n: self ref TreeNode, on: int)
{
	n.expanded = on;
	for(l := n.children; l != nil; l = tl l)
		(hd l).expandall(on);
}

TreeNode.collapseall(n: self ref TreeNode)
{
	n.expandall(0);
}

TreeNode.setselectedfunc(n: self ref TreeNode, f: ref fn(node: ref TreeNode))
{
	n.selectedfn = f;
}

TreeNode.setselectedtextstyle(n: self ref TreeNode, st: Style)
{
	n.selectedstyle = st;
}

TreeNode.getselectedtextstyle(n: self ref TreeNode): Style
{
	return n.selectedstyle;
}

TreeData.getcurrentnode(d: self ref TreeData): ref TreeNode
{
	return d.current;
}

TreeData.setcurrentnode(d: self ref TreeData, node: ref TreeNode)
{
	d.setcurrent(node);
}

TreeData.setgraphicscolor(d: self ref TreeData, color: int)
{
	d.indicatorcolor = color;
}

TreeData.setselectedfunc(d: self ref TreeData, f: ref fn(node: ref TreeNode))
{
	d.selectedfn = f;
}

TreeData.setchangedfunc(d: self ref TreeData, f: ref fn(node: ref TreeNode))
{
	d.changedfn = f;
}

Application.setbeforedrawfunc(a: self ref Application, f: ref fn(s: ref TvScreen))
{
	a.beforedraw = f;
}

Application.getbeforedrawfunc(a: self ref Application): ref fn(s: ref TvScreen)
{
	return a.beforedraw;
}

Application.setafterdrawfunc(a: self ref Application, f: ref fn(s: ref TvScreen))
{
	a.afterdraw = f;
}

Application.getafterdrawfunc(a: self ref Application): ref fn(s: ref TvScreen)
{
	return a.afterdraw;
}

Application.resizetofullscreen(a: self ref Application)
{
	if(a.screen != nil && a.root != nil)
		a.root.setrect(0, 0, a.screen.cols, a.screen.rows);
}

Widget.setbackgroundcolor(w: self ref Widget, color: int): ref Widget
{
	w.bg = color;
	return w;
}

Widget.setbordercolor(w: self ref Widget, color: int): ref Widget
{
	w.borderstyle.fg = color;
	return w;
}

Widget.setborderattributes(w: self ref Widget, attr: int): ref Widget
{
	w.borderstyle.attr = attr;
	return w;
}

Widget.setborderpadding(w: self ref Widget, top, bottom, left, right: int): ref Widget
{
	w.padt = top;
	w.padb = bottom;
	w.padl = left;
	w.padr = right;
	return w;
}

Widget.setboxresizefunc(w: self ref Widget, f: ref fn()): ref Widget
{
	w.resizefn = f;
	return w;
}

Widget.getmousecapture(w: self ref Widget): ref fn(action, buttons, x, y: int): int
{
	return w.mousecap;
}

Widget.autocomplete(w: self ref Widget)
{
	if(w.kind == KInputField && w.input != nil)
		inputrefresh(w);
}

ButtonData.getdisabled(d: self ref ButtonData): int
{
	return d.disabled;
}

ButtonData.isdisabled(d: self ref ButtonData): int
{
	return d.disabled;
}

ButtonData.setselectedfunc(d: self ref ButtonData, f: ref fn())
{
	d.selectedfn = f;
}

ButtonData.setlabelcoloractivated(d: self ref ButtonData, color: int)
{
	d.activatedfg = color;
}

ButtonData.setbackgroundcoloractivated(d: self ref ButtonData, color: int)
{
	d.activatedbg = color;
}

FlexData.additem(d: self ref FlexData, item: ref Widget, fixedsize, proportion, focus: int)
{
	d.add(item, fixedsize, proportion, focus);
}

FlexData.removeitem(d: self ref FlexData, item: ref Widget)
{
	d.remove(item);
}

FlexData.getitemcount(d: self ref FlexData): int
{
	return d.count();
}

TableCell.setselectedstyle(c: self ref TableCell, st: Style)
{
	tdgrow(c.t, c.row + 1, c.column + 1);
	c.t.extras[c.row][c.column].selectedstyle = st;
}

TableCell.getselectedstyle(c: self ref TableCell): Style
{
	if(c.t.extras == nil || c.row >= len c.t.extras)
		return Style(Default, Default, AttrNone);
	if(c.column >= len c.t.extras[c.row])
		return Style(Default, Default, AttrNone);
	return c.t.extras[c.row][c.column].selectedstyle;
}

TextAreaData.gettextlength(d: self ref TextAreaData): int
{
	return d.getlength();
}

TextData.batchwriter(d: self ref TextData): ref BatchWriter
{
	return ref BatchWriter(d);
}

TreeNode.setindent(n: self ref TreeNode, indent: int)
{
	n.indent = indent;
}

TreeData.getselectedfunc(d: self ref TreeData): ref fn(node: ref TreeNode)
{
	return d.selectedfn;
}

TableCell.setmaxwidth(c: self ref TableCell, width: int)
{
	tdgrow(c.t, c.row + 1, c.column + 1);
	c.t.extras[c.row][c.column].maxwidth = width;
}

TableCell.getmaxwidth(c: self ref TableCell): int
{
	if(c.t.extras == nil || c.row >= len c.t.extras)
		return 0;
	if(c.column >= len c.t.extras[c.row])
		return 0;
	return c.t.extras[c.row][c.column].maxwidth;
}

TableCell.setclickedfunc(c: self ref TableCell, f: ref fn(): int)
{
	tdgrow(c.t, c.row + 1, c.column + 1);
	c.t.extras[c.row][c.column].clickedfn = f;
}

TableCell.getclickedfunc(c: self ref TableCell): ref fn(): int
{
	if(c.t.extras == nil || c.row >= len c.t.extras)
		return nil;
	if(c.column >= len c.t.extras[c.row])
		return nil;
	return c.t.extras[c.row][c.column].clickedfn;
}

TableCell.setreference(c: self ref TableCell, reference: string)
{
	tdgrow(c.t, c.row + 1, c.column + 1);
	c.t.extras[c.row][c.column].reference = reference;
}

TableCell.getreference(c: self ref TableCell): string
{
	if(c.t.extras == nil || c.row >= len c.t.extras)
		return "";
	if(c.column >= len c.t.extras[c.row])
		return "";
	return c.t.extras[c.row][c.column].reference;
}

tableextra(d: ref TableData, r, c: int): CellExtra
{
	if(d.extras != nil && r >= 0 && r < len d.extras && d.extras[r] != nil && c >= 0 && c < len d.extras[r])
		return d.extras[r][c];
	return CellExtra(Default, 0, 1, 0, Style(Default, Default, AttrNone), 0, nil, "", 0, 0, 0);
}

concatnodes(a, b: list of ref TreeNode): list of ref TreeNode
{
	if(a == nil)
		return b;
	return hd a :: concatnodes(tl a, b);
}

TreeNode.walk(n: self ref TreeNode, callback: ref fn(node, parent: ref TreeNode): int): ref TreeNode
{
	n.parent = nil;
	stack: list of ref TreeNode;
	stack = n :: nil;
	while(stack != nil){
		node := hd stack;
		stack = tl stack;
		if(callback(node, node.parent) != 0){
			for(l := node.children; l != nil; l = tl l)
				(hd l).parent = node;
			stack = concatnodes(node.children, stack);
		}
	}
	return n;
}

Widget.focus(w: self ref Widget)
{
	if(w.app != nil){
		w.app.setfocus(w);
		return;
	}
	w.focusedflag = 1;
	if(w.focusfn != nil)
		w.focusfn();
}

Widget.blur(w: self ref Widget)
{
	w.focusedflag = 0;
	if(w.blurfn != nil)
		w.blurfn();
}

Widget.hasfocus(w: self ref Widget): int
{
	return w.focusedflag;
}

TableCell.getlastposition(c: self ref TableCell): (int, int, int)
{
	if(c.t.extras == nil || c.row >= len c.t.extras)
		return (0, 0, 0);
	if(c.column >= len c.t.extras[c.row])
		return (0, 0, 0);
	e := c.t.extras[c.row][c.column];
	return (e.lastx, e.lasty, e.lastwidth);
}
