#include "u.h"
#include "../port/lib.h"
#include "mem.h"
#include "dat.h"
#include "fns.h"
#include "io.h"
#include "../port/error.h"

#include "usb.h"
#include "archmx51.h"
#include "efika/leds.h"

extern void* memcpy(void*, void*, ulong);

typedef struct USBDevices
{
    USBDevice devices[16];
    uint count;
}
USBDevices;

typedef unsigned long long ullong;

static USBDevices usb_devices;
uint kbd_device;

uint check_hid(USBDevice *device)
{
    ConfigDescriptor *cd = device->cfg_desc;

    if (cd->interfaces == 0)
        return 0;

    uint i = cd->length;

    /* Interpret the configuration descriptor as a sequence of bytes. */
    uchar *d = (uchar *)cd;

    uint interface = 0, class = 0, subclass = 0, proto = 0, report_type = 0,
         endp = 0, report_length = 0;

    InterfaceDescriptor *id;
    EndpointDescriptor *ed;
    HIDDescriptor *hd;

    while (i < cd->totallength)
    {
        switch (d[i + 1]) {
        case InterfaceDesc:
            id = (InterfaceDescriptor *)&d[i];
            interface = id->number;
            class = id->class;
            subclass = id->subclass;
            proto = id->protocol;
            i += 9;
            break;

        case EndpointDesc:
            ed = (EndpointDescriptor *)&d[i];
            endp = ed->endpoint;
            if (class == 3 && subclass == USB_HID_BOOT_INTERFACE_SUBCLASS &&
                proto == KeyboardHIDProtocol && report_type == HIDReportDesc &&
                (ed->attributes & 3) == 3) {
                device->interval = ed->interval;
                device->interface = interface;
                device->report_length = report_length;
                return endp;
            }
        case HIDDesc:
            hd = (HIDDescriptor *)&d[i];
            report_type = hd->reporttype;
            report_length = hd->desclen_low | (hd->desclen_high << 8);
        default:
            i += d[i];
            break;
        }
        if (d[i] == 0) break;
    }

    return 0;
}

uint usb_examine_device(USBregs *regs, USBDevice *hub, uint port, uint addr)
{
    USBDevice device;
    device.regs = regs;
    device.hub = hub;
    device.port = port;
    device.address = addr;
    device.max_packet_length = 64;
    device.speed = port_speed(device.regs, device.port);

    if (hub) {
        PortStatus *status = get_hub_port_status(&device);
        if (!status)
            return 0;

        switch (status->status & USB_PORT_STAT_SPEED_MASK) {
        case USB_PORT_STAT_FULL_SPEED:
            device.speed = FullSpeed; break;
        case USB_PORT_STAT_LOW_SPEED:
            device.speed = LowSpeed; break;
        default:
            device.speed = HighSpeed; break;
        }

        if (!(status->status & USB_HUB_PORT_STAT_CONNECTED) ||
            !(status->status & USB_HUB_PORT_STAT_POWERED))
            return 0;
    }

    if (device.speed == LowSpeed)
        device.max_packet_length = 8;

    DeviceDescriptor *dd = get_device_descriptor(&device);

    if (dd) {
        //print("%d ", addr);
        //dump_device_descriptor(dd);

        if (dd->class == USB_CLASS_HUB) {

            /* Add the hub to the array of devices and use the copy when looking
               for devices attached to it. This lets them refer back to a fixed
               structure. */
            USBDevice *hub = &usb_devices.devices[usb_devices.count];
            memcpy(&usb_devices.devices[usb_devices.count], &device, sizeof(USBDevice));
            usb_devices.count++;

            /* Copy the device descriptor out of the USB workspace. */
            memcpy(&hub->dev_desc, dd, sizeof(DeviceDescriptor));

            /* Examine later devices, assuming that they are attached to this hub. */
            addr++;
            port = 1;
            while (addr < 16) {
                uint a = usb_examine_device(regs, hub, port, addr);
                if (a != 0) {
                    addr = a;
                    port++;
                } else {
                    return addr;
                }
            }
        } else {
            /* A non-hub device */

            /* Copy the device descriptor out of the USB workspace. */
            memcpy(&device.dev_desc, dd, sizeof(DeviceDescriptor));

            ConfigDescriptor *cd = get_config_descriptor(&device);

            if (cd) {
                device.cfg_desc = (ConfigDescriptor *)malloc(cd->totallength);
                memcpy(device.cfg_desc, cd, cd->totallength);
                memcpy(&usb_devices.devices[usb_devices.count], &device, sizeof(USBDevice));
                usb_devices.count++;
            }

            return addr + 1;
        }
    }

    /* No device descriptor for the hub, port, address combination. */
    return 0;
}

enum
{
    Data =        0x60,    /* data port */

    Spec =    0x80,

    PF =    Spec|0x20,    /* num pad function key */
    View =    Spec|0x00,    /* view (shift window up) */
    KF =    Spec|0x40,    /* function key */
    Shift =    Spec|0x60,
    LShift = Shift,
    RShift = Shift,
    Break =    Spec|0x61,
    Ctrl =    Spec|0x62,
    LCtrl =    Ctrl,
    RCtrl =    Ctrl,
    Latin =    Spec|0x63,
    LAlt = Latin,
    RAlt = Latin,
    Caps =    Spec|0x64,
    Num =    Spec|0x65,
    Middle =    Spec|0x66,
    No =     0x00,

    Home =    KF|13,
    Up =    KF|14,
    Pgup =    KF|15,
    Print =    KF|16,
    Left =    View,
    Right =    View,
    End =    '\r',
    Down =    View,
    Pgdown =    View,
    Ins =    KF|20,
    Del =    0x7F,

    ScLock = No,
    Esc = No
};

static const uchar keys[2][0x53] = {
{
  0,   0,   0,   0,   'a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', 'i', 'j', 'k', 'l',
  'm', 'n', 'o', 'p', 'q', 'r', 's', 't', 'u', 'v', 'w', 'x', 'y', 'z', '1', '2',
  '3', '4', '5', '6', '7', '8', '9', '0', '\n', 0x29, 0x8, 0x9,
  ' ', '-', '=', '[',
  ']', '\\', 0,  ';', '\'', '`', ',', '.', '/', Caps, KF|1, KF|2, KF|3, KF|4,
  KF|5, KF|6,
  KF|7, KF|8, KF|9, KF|10, KF|11, KF|12, Print, 0, 0, Ins, Home, Pgup,
  Del, End, Pgdown, Right,
  Left, Down, Up
},
{
  0,   0,   0,   0,   'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K', 'L',
  'M', 'N', 'O', 'P', 'Q', 'R', 'S', 'T', 'U', 'V', 'W', 'X', 'Y', 'Z', '!', '@',
  '#', '$', '%', '^', '&', '*', '(', ')', '\n', 0x29, 0x8, 0x9,
  ' ', '_', '+', '{',
  '}', '|', 0,  ':', '"', '~', '<', '>', '?', Caps, KF|1, KF|2, KF|3, KF|4, KF|5,
  KF|6,
  KF|7, KF|8, KF|9, KF|10, KF|11, KF|12, Print, 0, 0, Ins, Home, Pgup,
  Del, End, Pgdown, Right,
  Left, Down, Up
},
};

static int caps_on = 0;

int get_key(uchar keycode, uchar modifiers)
{
    if (keycode == 0x65)
        return 0;
    else if (keycode == 0x39) {
        caps_on = 1 - caps_on;
        leds_set_caps(caps_on);
        return 0;
    }

    if (keycode < 0x53) {
        int c;
        if (modifiers & 0x22 || caps_on)
            c = keys[1][keycode];
        else
            c = keys[0][keycode];

        if (modifiers & (LeftCtrl | RightCtrl))
            c &= 0x1f;

        return c;
    }

    return 0;
}

static const char modifiers[4] = {'C', 'S', 'A', 'G'};

void dump_kbd_report(void *data)
{
    KbdReport *report = (KbdReport *)data;
    for (int i = 0; i < 8; i++) {
        if (report->modifiers & (1 << i))
            print("%c", modifiers[i % 4]);
        else
            print(" ");
    }
    print(" ");
    for (int i = 0; i < 6; i++) {
        uchar s = get_key(report->keys[i], report->modifiers);
        if (s)
            print("%c", s);
        else
            print("%ux ", report->keys[i]);
    }
    print("\n");
}

static KbdReport kbd_data;

/* Interrupt handler */
static void
kbdintr(Ureg * ureg, void *)
{
    /* This function doesn't clear the status flag because its shares the
       EPITTimer interrupt with the timer routine, and that clears the flag. */

    KbdReport *report = get_report(&usb_devices.devices[kbd_device]);
    if (!report)
        return;

    /* Cast to 64-bit primitive types on this architecture to compare values. */
    if (*(ullong *)report == *(ullong *)&kbd_data)
        return;

    /* old data: kbd_data   o0 o1 o2 o3 o4 o5
       new data: report     n0 n1 n2 n3 n4 n5 */

    for (uint i = 0; i < 6; i++) {
        uchar nc = report->keys[i];
        if (nc == 0) break;             /* Stop processing at the first 0. */

        uint j;
        for (j = 0; j < 6; j++) {
            uchar oc = kbd_data.keys[j];
            if (oc == 0) {
                j = 6;                  /* Stop processing at the first 0 */
                break;
            } else if (oc == nc)        /* or if the key is already pressed. */
                break;
        }

        if (j == 6) {
            int c = get_key(nc, report->modifiers);
            if (c)
                kbdputc(kbdq, c);
        }
    }

    memcpy(&kbd_data, report, sizeof(KbdReport));
}

void
kbdinit(void)
{
    /* Examine USB devices on one controller. */
    USBregs *regs = (USBregs *)USB_Host1_OpRegs;
    usb_devices.count = 0;

    uint addr = 1;
    uint port = 1;

    while (addr < 16) {
        uint a = usb_examine_device(regs, 0, port, addr);
        if (a != 0) {
            addr = a;
            port++;
        } else {
            addr++;
        }
    }

    print("\n");
    uint i;
    uint endpoint = 0;
    USBDevice device;

    for (i = 0; i < usb_devices.count; i++) {
        device = usb_devices.devices[i];

        if (device.class != 0)
            continue;

        //print("Device: addr=%d class=%d product=%ux:%ux port=%d hub=%d\n",
        //    device.address, device.class, device.dev_desc.vendor,
        //    device.dev_desc.product, device.port, device.hub->address);

        endpoint = check_hid(&device);
        if (endpoint != 0)
            break;
    }

    if (i >= usb_devices.count)
        return;

    kbd_device = i;

    //print("addr=%d interface=%d interval=%d\n", device.address, device.interface, device.interval);

    KbdReport *report = get_report(&device);
    if (!report)
        return;

    memcpy(&kbd_data, (ullong *)report, sizeof(KbdReport));

    BootProtocol *proto = 0;
    proto = get_hid_protocol(&device);
    if (!proto)
        return;

    if (!set_protocol(&device, HIDBootProtocol))
        return;

    if (!set_idle(&device, 500))
        return;

    //print("Configured keyboard\n");

    /* Add another interrupt handler to the EPITimer interrupt. */
    EPITimer *tm = (EPITimer *)EPIT1;
    irqenable(&tm->sr, EPIT1SR_OCIF, kbdintr, nil);

    kbdq = qopen(4*1024, 0, 0, 0);
    qnoblock(kbdq, 1);
}
