#include "u.h"
#include "../port/lib.h"
#include "dat.h"
#include "mem.h"
#include "fns.h"
#include "version.h"
#include "io.h"

#include "usb.h"

TD *make_TD(TD *qtd, TD *next, TD *alt, td_pid pid, void *data, uint size,
            uint retries, uint toggle)
{
    qtd->next = next;
    qtd->alt = alt;
    /*          data toggle                     current page */
    qtd->token = (toggle << 31) | (size << 16) | (0 << 12) | ((retries & 3) << 10) |
                 (pid << 8) | TD_TOKEN_ACTIVE;
    memset(qtd->buffers, 0, 20);
    qtd->buffers[0] = data;     /* bits 0-11 are the offset into the first page */
    return qtd;
}

QH *make_QH(QH *qh, QH *next, USBDevice *device, uint speed, uint head, TD *qtd,
            uint endp)
{
    uint ce = 0;
    if ((speed != HighSpeed) && (endp == 0))
        ce = 1;

    uint hub_addr = 0;
    uint port = 0;

    if (speed != HighSpeed) {
        port = device->port;
        hub_addr = device->hub->address;
    }
    /*                                            type QH */ 
    qh->next = (QH *)(((uint)next & 0xffffffe0) | (1 << 1));
    /*         NAK reload */
    qh->chars = (8 << 28) | (ce << 27) | (device->max_packet_length << 16) |
    /*                        data toggle  device speed */
                (head << 15) | (1 << 14) | (speed << 12) |
                (endp << 8) | device->address;
    /*         multiplier */
    qh->caps = (1 << 30) | (port << 23) | (hub_addr << 16);

/* "For the very first use of a queue head, software may zero-out the queue
    head transfer overlay, then set the Next qTD Pointer field value to
    reference a valid qTD." [EHCI specification section 4.10, p80] */

    qh->current = (TD *)0;
    memset(&qh->overlay, 0, sizeof(TD));
    qh->overlay.next = qtd;

/*  Setting the next field is the key part to getting the controller to
    fetch a qTd. */

    return qh;
}

uint port_speed(USBregs *regs, uint port)
{
    uint portscx = *(uint *)((uint)regs + 0x44 + ((port - 1) * 4));
    return (portscx >> 26) & 3;
}

void dump_QH(QH *qh)
{
    print("QH: %ux\n", qh);
    print("next: %ux\n", qh->next);
    print("nak=%d ", qh->chars >> 28);
    print("ce=%d ", (qh->chars >> 27) & 1);
    print("maxp=%d ", (qh->chars >> 16) & 0x7ff);
    print("head=%d ", (qh->chars >> 15) & 1);
    print("data=%ux ", (qh->chars >> 14) & 1);
    print("speed=");
    switch ((qh->chars >> 12) & 3) {
        case 0: print("F "); break;
        case 1: print("L "); break;
        case 2: print("H "); break;
        default: print("? "); break;
    }
    print("endp=%d ", (qh->chars >> 8) & 0xf);
    print("dev=%d\n", qh->chars & 0x7f);
    print("mult=%d ", qh->caps >> 30);
    print("port=%d ", (qh->caps >> 23) & 0x7f);
    print("hub=%d\n", (qh->caps >> 16) & 0x7f);
    print("current: %ux\n", qh->current);
}

void dump_TD(TD *qtd)
{
    print("TD: %ux\n", qtd);
    print("next: %ux\n", qtd->next);
    print("alt: %ux\n", qtd->alt);
    print("size=0x%ux ", (qtd->token >> 16) & 0x7ff);
    print("retr=%d ", (qtd->token >> 10) & 3);
    print("pid=");
    switch (qtd->token & 0x300) {
    case 0:
        print("OUT "); break;
    case 0x100:
        print("IN "); break;
    case 0x200:
        print("SETUP "); break;
    default:
        print("? "); break;
    }
    print("stat=");
    if (qtd->token & 0x80)
        print("A");
    if (qtd->token & 0x40)
        print("H");
    if (qtd->token & 0x20)
        print("Db");
    if (qtd->token & 0x10)
        print("Bb");
    if (qtd->token & 0x08)
        print("Te");
    if (qtd->token & 0x04)
        print("Mm");
    if (qtd->token & 0x02)
        print("Se");
    if (qtd->token & 0x01)
        print("Pe");

    print("\nbuf:");
    for (int i = 0; i < 5; i++) {
        print(" %ux", qtd->buffers[i]);
    }
    print("\n");
}

void dump_device_descriptor(DeviceDescriptor *dd)
{
    if (dd->length != 0x12)
        print("Invalid device descriptor.\n");
    else {
        print("version: %ux", dd->version);
        print(" class: %d", dd->class);
        print(" subclass: %d", dd->subclass);
        print(" maxpsize: %d", dd->maxpacketsize);
        print(" vend/prod: %ux:%ux", dd->vendor, dd->product);
        print(" man idx: %ux", dd->manufacturer_idx);
        print(" prod idx: %ux", dd->product_idx);
        print(" configs: %d\n", dd->configurations);
    }
}

void dump_config_descriptor(ConfigDescriptor *cd)
{
    print("type: %d", cd->type);
    print(" total len: %d", cd->totallength);
    print(" ifaces: %d", cd->interfaces);
    print(" config: %d", cd->configuration);
    print(" config idx: %d", cd->configuration_idx);
    print(" attrs: %ux", cd->attributes);
    print(" maxpower: %d\n", cd->maxpower);
/*
    uint i = cd->length;
    uchar *d = (uchar *)cd;
    uint proto;

    while (i < cd->totallength)
    {
        switch (d[i + 1]) {
        case 4:
            print("  Interface: "); dump_interface_descriptor(d + i);
            proto = ((InterfaceDescriptor *)&d[i])->protocol;
            i += 9;
            break;
        case 5:
            print("  Endpoint: "); dump_endpoint_descriptor(d + i);
            i += 7;
            break;
        case 0x21:
            switch (proto) {
            case 1:
                print("  Keyboard: "); break;
            case 2:
                print("  Mouse: "); break;
            default:
                print("  HID: "); break;
            }
            dump_hid_descriptor(d + i);
            i += d[i];
            break;
        default:*/
/*          print("Unknown: type="); console_uint(d[i + 1], 0);
            print(" length="); console_uint(d[i], 1);*/
/*            i += d[i];
            break;
        }
        if (d[i] == 0) break;
    }*/
}

/* Processing */

int process_tds(TD *start, uint length)
{
    TD *td = start;

    for (int i = 0; i < length; i++) {
        while ((td->token & TD_TOKEN_ACTIVE) == TD_TOKEN_ACTIVE)
            ;
        if ((td->token & 0xff) != 0)
            return td->token & 0xff;
        td++;
    }
    return 0;
}

void stop_async_queue(USBregs *usb_op)
{
    usb_op->cmd &= ~USBCMD_ASE;

    while ((usb_op->status & USBSTS_ASS) == USBSTS_ASS)
        ;
}

void start_async_queue(USBregs *usb_op)
{
    usb_op->cmd |= USBCMD_ASE;

    while ((usb_op->status & USBSTS_ASS) != USBSTS_ASS)
        ;
}

QH *queue_transfers(QH *qh, USBDevice *device, TD *start, uint endpoint)
{
    QH *next_qh = qh;
    uint head = 1;
    make_QH(qh, next_qh, device, device->speed, head, start, endpoint);
    //dump_QH(qh);

    return qh;
}

int is_stalled(TD *td)
{
    return (td->token & 0xff) == 0x40;
}

/* qTD structures must be 32 byte aligned, data buffers must be 4K aligned. */
static QH *qh_list = (QH *)MEMORY_QH_LIST;
static TD *qtd_list = (TD *)MEMORY_QTD_LIST;
static void *buffers = (void *)MEMORY_USB_BUF;

/*
    Sends a request to the device, returning a pointer with the result.
    If the pointer is zero then the request failed.
*/
void *usbcmd(USBDevice *device, uint type, uint request, uint value, uint index,
             void *data, uint size)
{
    stop_async_queue(device->regs);

    Request *req = (Request *)buffers;
    req->requesttype = type;
    req->request = request;
    req->value = value;
    req->index = index;
    req->length = size;
/*
    print("usbcmd %ux %ux %ux %d %d\n", type, request, value, index, size);
*/
    TD *td = (TD *)qtd_list;

    make_TD(td, td + 1, TD_TERMINATE, PID_SETUP, req, sizeof(*req), 3, 0);
    uint count = size, dt = 1, packets = 1;
    void *ptr = data;
    td++;

    while (count > 0)
    {
        if (count > device->max_packet_length) {
            make_TD(td, td + 1, TD_TERMINATE, PID_IN, ptr,
                    device->max_packet_length, 3, dt);
            count -= device->max_packet_length;
            dt = 1 - dt;
            td++;
            ptr = (void *)((uint)ptr + device->max_packet_length);
            packets++;
        } else {
            make_TD(td, td + 1, TD_TERMINATE, PID_IN, ptr, count, 3, dt);
            td++;
            packets++;
            break;
        }
    }
    if (req->requesttype & InType)
        make_TD(td, TD_TERMINATE, TD_TERMINATE, PID_OUT, 0, 0, 3, 1);
    else
        make_TD(td, TD_TERMINATE, TD_TERMINATE, PID_IN, 0, 0, 3, 1);

    packets++;

    QH *qh = queue_transfers(qh_list, device, qtd_list, 0);
    device->regs->asynclistaddr = qh;

    start_async_queue(device->regs);

    int failure = process_tds((TD *)qtd_list, packets);
    if (failure)
        return 0;

    return data;
}

void *get_descriptor(USBDevice *device, DescriptorType type, uint desc_index,
                     uint size)
{
    /* Send a Setup request, Get Descriptor, requesting a descriptor of the
       specified type. */
    void *data = (void *)MEMORY_USB_DATA;

    /* Define transfers to send the Get Descriptor packet, receive the data
       packet from the device, then send an acknowledgement. */

    //print("Requesting descriptor\n");
    void *result = usbcmd(device, InType | StandardType | DeviceRec,
                          GetDescriptor, (type << 8) | desc_index, 0,
                          data, size);
    return result;
}

DeviceDescriptor *get_device_descriptor(USBDevice *device)
{
    //print("Requesting device descriptor\n");

    DeviceDescriptor *dd = (DeviceDescriptor *)get_descriptor(device,
        DeviceDesc, 0, 0x12);

    device->max_packet_length = dd->maxpacketsize;
    device->class = dd->class;
    return dd;
}

ConfigDescriptor *get_config_descriptor(USBDevice *device)
{
    //print("Requesting configuration descriptor\n");

    ConfigDescriptor *cd = (ConfigDescriptor *)get_descriptor(device,
        ConfigurationDesc, 0, 9);

    if (!cd) return 0;

    /* Request the full descriptor. */
    //print("Requesting full configuration descriptor\n");
    cd = (ConfigDescriptor *)get_descriptor(device,
        ConfigurationDesc, 0, cd->totallength);

    return cd;
}

PortStatus *get_hub_port_status(USBDevice *device)
{
    /* Send a Setup request, Get Status, requesting a hub port status. */
    void *data = (void *)MEMORY_USB_DATA;

    //print("Requesting hub port status\n");
    return usbcmd(device->hub, InType | ClassType | OtherRec, GetStatus,
                  0, device->port, data, 4);
}

BootProtocol *get_hid_protocol(USBDevice *device)
{
    /* Send a Setup request, Get Protocol, to set the HID protocol. */
    void *data = (void *)MEMORY_USB_DATA;

    //print("Getting boot protocol\n");
    void *r = usbcmd(device, InType | ClassType | InterfaceRec,
                  HIDGetProtocol, 0, device->interface, data, 1);
    if (!r) {
        dump_QH(qh_list);
    }

    return r;
}

uint set_protocol(USBDevice *device, HIDBootProtocolType type)
{
    /* Send a Setup request, Set Protocol, to set the HID protocol. */
    void *data = (void *)MEMORY_USB_DATA;

    //print("Setting boot protocol\n");
    void *r = usbcmd(device, OutType | ClassType | InterfaceRec,
                HIDSetProtocol, type, device->interface, data, 0);
    if (!r) {
        dump_QH(qh_list);
        dump_TD(qh_list->current);
        return 0;
    }

    return 1;
}

uint set_idle(USBDevice *device, uint duration_ms)
{
    /* Send a Setup request, Set Idle. */
    void *data = (void *)MEMORY_USB_DATA;

    //print("Setting idle time\n");
    void *r = usbcmd(device, OutType | ClassType | InterfaceRec, HIDSetIdle,
                ((duration_ms/4) << 8), device->interface, data, 0);
    if (!r) {
        dump_QH(qh_list);
        dump_TD(qh_list->current);
        return 0;
    }

    return 1;
}

KbdReport *get_report(USBDevice *device)
{
    /* Send a Setup request, Get Report, requesting an HID Report. */
    void *data = (void *)MEMORY_USB_DATA;

    //print("Getting report\n");
    void *r = usbcmd(device, InType | ClassType | InterfaceRec, HIDGetReport,
                  (HIDReportInput << 8) | 0, device->interface, data, 8);
    if (!r) {
        dump_QH(qh_list);
    }

    return r;
}
