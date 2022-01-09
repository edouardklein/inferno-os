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

include "disks.m";
    disks: Disks;
    Disk, PCpart, Magic0, Magic1, NTentry, Toffset, TentrySize: import disks;

# From appl/cmd/disk/prep/fdisk.b:
TableSize:      con TentrySize*NTentry;
Omagic:         con TableSize;
TypeFAT12:	con 16r01;
TypeFAT16:	con 16r04;
TypeFATHUGE:	con 16r06;

# Path to mounted disk
mounted: list of string;

Init: module
{
    init:	fn(nil: ref Context, nil: list of string);
};

err(s: string) { sys->fprint(sys->fildes(2), "init: %s\n", s); }

bindsd() {
    sys->bind("/n/local/sd/dis", "/dis", Sys->MREPL);
    sys->bind("/n/local/sd/lib", "/lib", Sys->MREPL);
    sys->bind("/n/local/sd/usr", "/usr", Sys->MREPL);
    sys->bind("/n/local/sd/man", "/man", sys->MREPL);
    sys->bind("/n/local/sd/mnt", "/mnt", sys->MREPL);
    sys->bind("/n/local/sd/fonts", "/fonts", sys->MREPL);
    sys->bind("/n/local/sd/icons", "/icons", sys->MREPL);
    sys->bind("/n/local/sd/module", "/module", sys->MREPL);
    sys->bind("/n/local/sd/locale", "/locale", sys->MREPL);
    sys->bind("/n/local/sd/services", "/services", sys->MREPL);
    sys->bind("/n/local/sd/tmp", "/tmp", sys->MREPL|sys->MCREATE);
}

init(context: ref Context, nil: list of string)
{
    sys = load Sys Sys->PATH;
    sh = load Sh Sh->PATH;
    disks = load Disks Disks->PATH;
    disks->init();

    print("Ported to the Ben NanoNote by David Boddie\n\n");

    sh->system(nil, "mount -c {mntgen} /n");
    sh->system(nil, "mount -c {mntgen} /n/local");

    # Mount the microSD card
    mounted = nil;

    if (bind("#S", "/dev", sys->MAFTER) < 0)
        print("Failed to mount the microSD card\n");
    else
    {
        part_spec := array of byte find_partition("/dev/sdM0/data", "plan9",
                                                  Disks->Type9);
        if (part_spec == nil)
            print("Failed to find a plan9 partition\n");
        else {
            update_ctl("/dev/sdM0/ctl", part_spec);
            sh->system(nil, "mount -c {disk/kfs -c -A -n main /dev/sdM0/plan9} /n/local/sd");
            sh->system(nil, "disk/kfscmd allow");
            mounted = "/n/local/sd"::mounted;
        }

        bindsd();

        dos_part_spec := array of byte find_partition("/dev/sdM0/data", "dos",
                                                      TypeFATHUGE);
        if (dos_part_spec != nil) {
            update_ctl("/dev/sdM0/ctl", dos_part_spec);
            sh->system(nil, "dossrv -f /dev/sdM0/dos -m /n/dos");
            mounted = "/n/dos"::mounted;
        }
    }

    bind("#c", "/dev", sys->MAFTER);            # console
    bind("#r", "/dev", sys->MAFTER);            # real time clock
    bind("#B", "/dev", sys->MAFTER);            # backlight
    bind("#↓", "/dev", sys->MAFTER);          # power
    bind("#Y", "/dev", sys->MAFTER);            # system information
    bind("#u", "/n/usb", sys->MAFTER);          # USB peripheral device
    bind("#p", "/prog", sys->MREPL);            # prog device
    bind("#d", "/fd", sys->MREPL);
    bind("#κ", "/dev", sys->MAFTER);           # keyboard (kbd)

    update_time();

    # Start the keyboard daemon
    spawn kbd();

    # Spawn a background process to monitor the power button.
    spawn power();

    shell := load Sh "/dis/sh.dis";
    args := list of {"sh"};
    spawn shell->init(context, args);
}

update_time()
{
    f := sys->open("/dev/rtc", Sys->OREAD);
    b := array[12] of byte;
    n := sys->read(f, b, 12);
    seconds := int string b[:n];
    f = sys->open("/dev/time", Sys->OWRITE);
    c := array of byte sys->sprint("%ud000000", seconds);
    if (sys->write(f, c, len c) != len c)
        sys->print("Failed to update time: %r");
}

kbd()
{
    f := sys->open("/dev/kbd", Sys->OREAD);
    b := array[5] of byte;
    for (;;) {
        sys->sleep(10);
        # This causes the kbd queue to be filled with another character but
        # doesn't return anything useful here, perhaps because we are filling
        # the queue on a read rather than just reading it normally.
        sys->readn(f, b, 5);
    }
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
    print("shutdown: %s\n", cmd);

    # Sync and unmount each disk.
    if (mounted != nil)
        sh->system(nil, "echo sync > /chan/kfs.main.cmd");

    for (; mounted != nil; mounted = tl mounted)
        sh->system(nil, "unmount " + (hd mounted));

    sh->system(nil, "echo " + cmd + " > /dev/sysctl");
    for (;;) {}
}

find_partition(disk_file_name, part_type_name: string, partition_type: int): string
{
    disk := Disk.open(disk_file_name, Sys->OREAD, 1);

    # Read the partition table
    sys->seek(disk.fd, big Toffset, 0);
    table := array[TableSize + 2] of byte;
    disk.readn(table, len table);

    if (int table[Omagic] != Magic0 || int table[Omagic+1] != Magic1)
        sys->print("Failed to find partition table\n");

    for (i := 0; i < TableSize; i += TentrySize) {
        dp := PCpart.extract(table[i:], disk);
        if (dp.ptype == partition_type)
            return sys->sprint("part %s %bud %bud\n", part_type_name,
                               dp.offset, dp.offset + dp.size);
    }
    return nil;
}

update_ctl(ctl_file_name: string, part_spec: array of byte)
{
    f := sys->open(ctl_file_name, sys->OWRITE);
    sys->write(f, part_spec, len part_spec);
}
