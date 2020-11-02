#define HZ      	(100)       /*! clock frequency */
#define MS2HZ       (1000/HZ)   /*! millisec per clock tick */
#define TK2SEC(t)   ((t)/HZ)    /*! ticks to seconds */
#define MS2TK(t)    ((t)/MS2HZ) /*! milliseconds to ticks */

#define KiB             1024u       /*! Kibi 0x0000000000000400 */
#define MiB             1048576u    /*! Mebi 0x0000000000100000 */
#define GiB             1073741824u /*! Gibi 000000000040000000 */

#define KZERO           0x90000000          /*! kernel address space */
#define BY2PG           (4*KiB)             /*! bytes per page */
#define BI2BY           8                   /*! bits per byte */
#define BI2WD           32                  /* bits per word */
#define BY2WD           4                   /* bytes per word */
#define BY2V            8                   /*! only used in xalloc.c */
#define MACHADDR        (KZERO+0x2000)      /*! Mach structure */
#define L2              (KZERO+0x3000)      /* L2 ptes for vectors etc */

#define FIQSTKTOP       (KZERO+0x4000)      /* FIQ stack */
#define L1              (KZERO+0x4000)      /* tt ptes: 16KiB aligned */
#define KTZERO          (KZERO+0x8000)      /* kernel text start */

#define ROUND(s,sz)     (((s)+(sz-1))&~(sz-1))
#define PGROUND(s)      ROUND(s, BY2PG)

#define MAXMACH         1

#define CACHELINESZ     32
#define BLOCKALIGN	32

#define KSTKSIZE    (8*KiB)
#define KSTACK      KSTKSIZE

/* Memory map - starts at 0x90000000, ends at 0xafffffff (512MB) */
/* Limit memory to 128MB due to branch limitations in JIT-compiled code. */
#define MEMORY_TOP      0x9e000000  /* End of memory Inferno can use */
                                    /* Framebuffer is created by U-Boot above this */

/* USB workspace */
/* qTD structures must be 32 byte aligned, data buffers must be 4K aligned. */
#define MEMORY_QH_LIST  0xae000000
#define MEMORY_QTD_LIST 0xae001000
#define MEMORY_USB_BUF  0xae002000
#define MEMORY_USB_DATA 0xae003000
