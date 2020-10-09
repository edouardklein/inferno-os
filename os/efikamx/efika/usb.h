typedef struct TD TD;

/* Queue Transfer Descriptor */
struct TD
{
    TD *next;
    TD *alt;
    unsigned int token;
    void *buffers[5];

    #define TD_TERMINATE (TD *)1
    #define TD_TOKEN_ACTIVE 0x80
};

enum td_pid {
    PID_OUT   = 0,
    PID_IN    = 1,
    PID_SETUP = 2
};
typedef enum td_pid td_pid;

typedef struct QH QH;

/* Queue Head */
struct QH
{
    QH *next;               /* QH Link Pointer */
    unsigned int chars;     /* Endpoint characteristics */
    unsigned int caps;      /* Endpoint capabilities */
    TD *current;            /* Current qTD */

    TD overlay;             /* Current qTD as written by the hardware */
};

typedef enum usb_speed {
    FullSpeed = 0,
    LowSpeed  = 1,
    HighSpeed = 2
}
usb_speed;

#define USB_OTG_Base     0x73f80100
#define USB_OTG_OpRegs   0x73f80140
#define USB_Host1_Base   0x73f80300
#define USB_Host1_OpRegs 0x73f80340
#define USB_Host2_Base   0x73f80500
#define USB_Host2_OpRegs 0x73f80540

#define USBCMD_ASE 0x20
#define USBCMD_RUN_STOP 0x01
#define USBCMD_RESET    0x02
#define USBSTS_ASS 0x8000
#define USBSTS_HALTED 0x1000
#define USB_PORTSCX_PR 0x100

#define USB_PORT_STAT_FULL_SPEED 0
#define USB_PORT_STAT_LOW_SPEED 0x200
#define USB_PORT_STAT_HIGH_SPEED 0x400
#define USB_PORT_STAT_SPEED_MASK 0x600

typedef struct USBregs
{
    unsigned int cmd;
    unsigned int status;
    unsigned int intr;
    unsigned int frindex;
    unsigned int ctrldssegment;
    unsigned int periodiclistbase;
    QH *asynclistaddr;
}
USBregs;

/* USB messages */

typedef enum DescriptorType
{
    DeviceDesc = 1,
    ConfigurationDesc = 2,
    StringDesc = 3,
    InterfaceDesc = 4,
    EndpointDesc = 5,
    DeviceQualifierDesc = 6,
    OtherSpeedConfigurationDesc = 7,
    InterfacePowerDesc = 8,
}
DescriptorType;

typedef enum RequestType
{
    OutType = 0,
    InType = 0x80,

    StandardType = 0,
    ClassType = 0x20,
    VendorType = 0x40,

    DeviceRec = 0,
    InterfaceRec = 1,
    EndpointRec = 2,
    OtherRec = 3
}
RequestType;

typedef enum RequestNumber
{
    GetStatus = 0,
    ClearFeature = 1,
    SetFeature = 3,
    SetAddress = 5,         /* OutType | StandardType | DeviceRec */
    GetDescriptor = 6,      /* InType | StandardType | DeviceRec */
    SetDescriptor = 7,
    GetConfiguration = 8,
    SetConfiguration = 9,
    GetInterface = 10,
    SetInterface = 11,
    SynchFrame = 12
}
RequestNumber;

typedef struct Request
{
    unsigned char requesttype;
    unsigned char request;
    unsigned short value;
    unsigned short index;
    unsigned short length;
}
Request;

typedef struct DeviceDescriptor
{
    uchar length;
    uchar type;         /* 1 */
    ushort version;
    uchar class;
    uchar subclass;
    uchar protocol;
    uchar maxpacketsize;
    ushort vendor;
    ushort product;
    ushort device;
    uchar manufacturer_idx;
    uchar product_idx;
    uchar serialnumber_idx;
    uchar configurations;
}
DeviceDescriptor;

#define USB_CLASS_INPUT 3
#define USB_CLASS_HUB 9

/* USB 2.0 specification, p421 */
#define USB_HUB_PORT_ENABLE 1
#define USB_HUB_PORT_RESET 4
#define USB_HUB_PORT_POWER 8

#define USB_HUB_PORT_STAT_CONNECTED 0x01
#define USB_HUB_PORT_STAT_ENABLED   0x02
#define USB_HUB_PORT_STAT_RESET     0x10
#define USB_HUB_PORT_STAT_POWERED   0x100
#define USB_HUB_PORT_STAT_LOW_SPEED 0x200

typedef struct ConfigDescriptor
{
    uchar length;       /* at least 9 bytes */
    uchar type;         /* 2 */
    ushort totallength; /* of all descriptors */
    uchar interfaces;
    uchar configuration;
    uchar configuration_idx;
    uchar attributes;
    uchar maxpower;
}
ConfigDescriptor;

/* Only accessible via ConfigDescriptor (USB 2.0 p267) */
typedef struct InterfaceDescriptor
{
    uchar length;       /* 9 bytes */
    uchar type;         /* 4 */
    uchar number;
    uchar alternate;
    uchar endpoints;
    uchar class;
    uchar subclass;
    uchar protocol;
    uchar index;
}
InterfaceDescriptor;

typedef struct EndpointDescriptor
{
    uchar length;       /* 7 bytes */
    uchar type;         /* 5 */
    uchar endpoint;
    uchar attributes;
    /* For some reason, reading a ushort for this field results in a hang.
       Perhaps an unaligned access issue? */   
    uchar max_packet_size_low;
    uchar max_packet_size_high;
    uchar interval;
}
EndpointDescriptor;

typedef struct StringDescriptor
{
    uchar length;       /* at least 2 bytes */
    uchar type;         /* 3 */
    ushort string[];    /* UTF-16 */
}
StringDescriptor;

typedef struct HIDDescriptor
{
    uchar length;       /* at least 9 bytes */
    uchar type;         /* 0x21 */
    uchar hid_low;
    uchar hid_high;
    uchar countrycode;
    uchar numdescriptors;
    uchar reporttype;
    uchar desclen_low;
    uchar desclen_high;
}
HIDDescriptor;

/* See p417 of the USB 2.0 specification. */
typedef struct HubDescriptor
{
    uchar length;
    uchar type;         /* 0x29 */
    uchar ports;
    ushort characteristics;
    uchar powerontime;
    uchar currentreq;
    /* other fields not represented here */
}
HubDescriptor;

typedef struct HubStatus
{
    ushort status;
    ushort change;
}
HubStatus;

typedef struct PortStatus
{
    ushort status;
    ushort change;
}
PortStatus;

/* USB report data */
/* https://wiki.osdev.org/USB_Human_Interface_Devices */

typedef enum KbdModifiers
{
    LeftCtrl   = 0x01,
    LeftShift  = 0x02,
    LeftAlt    = 0x04,
    LeftGui    = 0x08,
    RightCtrl  = 0x10,
    RightShift = 0x20,
    RightAlt   = 0x40,
    RightGui   = 0x80
}
KbdModifiers;

typedef struct KbdReport
{
    uchar modifiers;
    uchar reserved;
    uchar keys[6];
}
KbdReport;

typedef enum HIDRequestNumber
{
    HIDGetReport    = 0x01,
    HIDGetIdle      = 0x02,
    HIDGetProtocol  = 0x03,
    HIDSetReport    = 0x09,
    HIDSetIdle      = 0x0a,
    HIDSetProtocol  = 0x0b
}
HIDRequestNumber;

typedef enum HIDDescriptorType
{
    HIDDesc = 0x21,
    HIDReportDesc = 0x22,
    HIDPhysicalDesc = 0x23
}
HIDDescriptorType;

#define USB_HID_BOOT_INTERFACE_SUBCLASS 1

typedef enum HIDProtocolType
{
    NoHIDProtocol = 0,
    KeyboardHIDProtocol = 1,
    MouseHIDProtocol = 2
}
HIDProtocol;

typedef enum HIDReportType
{
    HIDReportNone = 0,
    HIDReportInput = 1,
    HIDReportOutput = 2,
    HIDReportFeature = 3
}
HIDReportID;

typedef enum FeatureSelector
{
    HaltFeature = 0,
    WakeUpFeature = 1,
    TestFeature = 2
}
FeatureSelector;

typedef enum HIDBootProtocolType
{
    HIDBootProtocol = 0,
    HIDReportProtocol = 1
}
HIDBootProtocolType;

typedef struct BootProtocol
{
    uchar protocol;
}
BootProtocol;

/* High level, implementation-specific device description */

typedef struct USBDevice USBDevice;

struct USBDevice
{
    USBregs *regs;
    USBDevice *hub;
    uint port;
    uint address;
    uint max_packet_length;
    uint class;
    uint interfaces;
    uint interface;
    usb_speed speed;
    uint interval;
    uint toggle;
    uint report_length;
    DeviceDescriptor dev_desc;
    ConfigDescriptor *cfg_desc;
};

/* Functions */

TD *make_TD(TD *qtd, TD *next, TD *alt, td_pid pid, void *data, uint size,
            uint retries, uint toggle);
QH *make_QH(QH *qh, QH *next, USBDevice *device, uint speed, uint head, TD *qtd,
            uint endp);
uint port_speed(USBregs *regs, uint port);
PortStatus *get_hub_port_status(USBDevice *device);
BootProtocol *get_hid_protocol(USBDevice *device);
uint set_protocol(USBDevice *device, HIDBootProtocolType type);
uint set_idle(USBDevice *device, uint duration_ms);
KbdReport *get_report(USBDevice *device);

void *get_descriptor(USBDevice *device, DescriptorType type, uint desc_index,
                     uint size);
DeviceDescriptor *get_device_descriptor(USBDevice *device);
ConfigDescriptor *get_config_descriptor(USBDevice *device);
void dump_device_descriptor(DeviceDescriptor *dd);
void dump_config_descriptor(ConfigDescriptor *cd);
void dump_interface_descriptor(void *data);
void dump_endpoint_descriptor(void *data);
int process_tds(TD *start, uint length);
void full_reset_controller(USBregs *usb_op);
void stop_async_queue(USBregs *usb_op);
void start_async_queue(USBregs *usb_op);
QH *queue_transfers(QH *qh, USBDevice *device, TD *start, uint endpoint);

int is_stalled(TD *td);
