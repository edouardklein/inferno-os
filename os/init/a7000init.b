implement Init;

#
# Acorn A7000+
#

include "sys.m";
    sys: Sys;
    print, bind: import sys;

include "draw.m";
    draw: Draw;
    Context, Display, Image, Point, Rect: import draw;

include "sh.m";

#include "bufio.m";
#    bufio: Bufio;

Init: module
{
    init:	fn(nil: ref Context, nil: list of string);
};

init(context: ref Context, nil: list of string)
{
    sys = load Sys Sys->PATH;
#    bufio = load Bufio Bufio->PATH;
	
    print("Ported to the Acorn A7000+ by David Boddie\n\n");

    bind("#c", "/dev", sys->MAFTER);
    bind("#r", "/dev", sys->MAFTER);

    #
    # default namespace
    #
    bind("#c", "/dev", sys->MREPL);			# console
    bind("#t", "/dev", sys->MAFTER);		# serial port
    bind("#m", "/dev", sys->MAFTER);		# mouse pointer
#   bind("#r", "/dev", sys->MAFTER);		# RTC
    bind("#p", "/prog", sys->MREPL);		# prog device

# A simple nested loop test:
#    for (i := 1; i <= 12; i++) {
#        for (j := 1; j <= 12; j++)
#            print("%3d ", i * j);
#
#        print("\n");
#    }

# Use the Draw module to draw on the screen.
    draw = load Draw Draw->PATH;
    display := draw->Display.allocate(nil);
    for (b := 0; b < 256; b += 15) {
        display.image.draw(Rect(Point(b*2, 0), Point(b*2 + 30, 4)), display.rgb(b, 0, 0), display.opaque, Point(0, 0));
        display.image.draw(Rect(Point(b*2, 4), Point(b*2 + 30, 8)), display.rgb(0, b, 0), display.opaque, Point(0, 0));
        display.image.draw(Rect(Point(b*2, 8), Point(b*2 + 30, 12)), display.rgb(0, 0, b), display.opaque, Point(0, 0));
    }

    print("Starting a shell...\n");
    shell := load Sh "/dis/sh.dis";
    args := list of {"sh"};
    spawn shell->init(context, args);

# Spawn a background process and collect its output.
#    c := chan of int;
#    spawn background(c);
#    for (;;) {
#        alt {
#            s := <- c =>
#                print("%d\n", s);
#        }
#    }

# Open console device and write something:
#    fd := sys->open("#c", sys->OWRITE);
#    buf := bufio->fopen(fd, sys->OWRITE);
}

#background(c : chan of int)
#{
#    for (i := 0; i < 100; i++)
#        c <-= i;
#}
