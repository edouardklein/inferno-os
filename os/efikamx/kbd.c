#include "u.h"
#include "../port/lib.h"
#include "mem.h"
#include "dat.h"
#include "fns.h"
#include "io.h"
#include "../port/error.h"

#include "usb.h"

uint usb_examine_device(USBDevice *hub, uint port, uint addr)
{
    USBDevice device;
    device.regs = (USBregs *)USB_Host1_OpRegs;
    device.hub = hub;
    device.port = port;
    device.address = addr;
    device.max_packet_length = 64;
    device.speed = port_speed(device.regs, device.port);

    if (hub)
        print("Checking hub=%d port=%d addr=%d...\n", hub->address, port, addr);
    else
        print("Checking port=%d addr=%d...\n", port, addr);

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
        print("%d ", addr);
        dump_device_descriptor(dd);

        if (dd->class == USB_CLASS_HUB) {

            /* Examine later devices, assuming that they are attached to this hub. */
            addr++;
            port = 1;
            while (addr < 16) {
                uint a = usb_examine_device(&device, port, addr);
                if (a != 0) {
                    addr = a;
                    port++;
                } else {
                    return addr;
                }
            }
        } else {
            /* A non-hub device */
            return addr + 1;
        }
    }

    /* No device descriptor for the hub, port, address combination. */
    return 0;
}

void
kbdinit(void)
{
    /* Examine USB devices */
    uint addr = 1;
    uint port = 1;

    while (addr < 16) {
        uint a = usb_examine_device(0, port, addr);
        if (a != 0) {
            addr = a;
            port++;
        } else {
            addr++;
        }
    }

//    kbdq = qopen(4*1024, 0, 0, 0);
//    qnoblock(kbdq, 1);
}
