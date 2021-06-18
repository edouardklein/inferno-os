implement Init;

#
# Ben NanoNote
#

include "sys.m";
    sys: Sys;
    print, bind: import sys;

include "sh.m";
    sh: Sh;

include "draw.m";
    draw: Draw;
    Context, Display, Image, Point, Rect: import draw;

#include "bufio.m";
#    bufio: Bufio;

Init: module
{
    init:	fn(nil: ref Context, nil: list of string);
};

err(s: string) { sys->fprint(sys->fildes(2), "init: %s\n", s); }

dobind(f, t: string, flags: int) {
	if(sys->bind(f, t, flags) < 0)
		err(sys->sprint("can't bind %s on %s: %r", f, t));
}

init(context: ref Context, nil: list of string)
{
    sys = load Sys Sys->PATH;
    sh = load Sh Sh->PATH;
#    bufio = load Bufio Bufio->PATH;

    sh->system(nil, "mount -c {mntgen} /n");
	
#    print("**\n** Inferno\n** Vita Nuova\n**\n");

#    bind("#c", "/dev", sys->MAFTER);
#    bind("#r", "/dev", sys->MAFTER);		# RTC

    #
    # default namespace
    #
    bind("#c", "/dev", sys->MREPL);		# console
#   bind("#t", "/dev", sys->MAFTER);		# serial port
#    bind("#B", "/dev", sys->MAFTER);            # backlight
#    bind("#L", "/dev", sys->MAFTER);            # LEDs
    bind("#↓", "/dev", sys->MAFTER);          # power
    bind("#Y", "/dev", sys->MAFTER);            # system information
    bind("#u", "/n/usb", sys->MAFTER);          # USB peripheral device
    bind("#S", "/n/sd", sys->MAFTER);           # microSD card
    bind("#p", "/prog", sys->MREPL);		# prog device
    bind("#d", "/fd", sys->MREPL);

    sh->system(nil, "mount -c {partfs /n/sd/data} /n/part");
    sh->system(nil, "disk/fdisk -p /n/sd/data > /n/part/ctl");
    sh->system(nil, "mount -c {disk/kfs -R /n/part/p2} /n/kfs");
    sh->system(nil, "disk/kfscmd allow");

# A simple nested loop test:
#    for (i := 1; i <= 12; i++) {
#        for (j := 1; j <= 12; j++)
#            print("%3d ", i * j);
#
#        print("\n");
#    }

# Use the Draw module to draw on the screen.
#    draw = load Draw Draw->PATH;
#    display := draw->Display.allocate(nil);
#    for (b := 0; b < 256; b++) {
#        display.image.draw(Rect(Point(b, 0), Point(b + 1, 4)), display.rgb(b, 0, 0), display.opaque, Point(0, 0));
#        display.image.draw(Rect(Point(b, 4), Point(b + 1, 8)), display.rgb(0, b, 0), display.opaque, Point(0, 0));
#        display.image.draw(Rect(Point(b, 8), Point(b + 1, 12)), display.rgb(0, 0, b), display.opaque, Point(0, 0));
#        display.image.draw(Rect(Point(b, 12), Point(b + 1, 16)), display.rgb(b, b, b), display.opaque, Point(0, 0));
#    }

    # Spawn a background process to monitor the power button.
    spawn power();

    shell := load Sh "/dis/sh.dis";
    #args := list of {"sh", "-c", "dd -if /n/sd/data -bs 32 -count 1 | xd"};
    args := list of {"sh"};
    spawn shell->init(context, args);
}

power()
{
    b := array[1] of byte;
    pressed := 0;

    for (;;)
    {
        sys->sleep(100);
        f := sys->open("/dev/power", sys->OREAD);
        if (sys->read(f, b, 1) == 1)
        {
            case int b[0] {
            '0' =>
                if (pressed)
                    shutdown("reboot");
            '1' =>
                if (pressed >= 10)
                    shutdown("halt");
                else
                    pressed++;
            }
        }
    }
}

shutdown(cmd: string)
{
    ### TODO: Unmount any disks
    sh->system(nil, "echo " + cmd + " > /dev/sysctl");
    for (;;) {}
}
