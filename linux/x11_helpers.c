// The few things about X11 that Blood can't do safely: a callback that remembers something, and
// reading memory that the C library allocated. Everything else is called from `x11.blood`.
//
// Declared by hand, so that building needs no `-dev` packages.
#include <stdlib.h>
#include <string.h>

typedef struct Display Display;
typedef struct {
    int type;
    Display *display;
    unsigned long resource;
    unsigned long serial;
    unsigned char error_code;
    unsigned char request_code;
    unsigned char minor_code;
} XErrorEvent;
typedef struct {
    unsigned long name;
    int primary, automatic, outputs;
    int x, y, width, height;
    int width_mm, height_mm;
    unsigned long *output_list;
} XRRMonitorInfo;

int (*XSetErrorHandler(int (*handler)(Display *, XErrorEvent *)))(Display *, XErrorEvent *);
int XFree(void *data);
int XGetWindowProperty(Display *display, unsigned long window, unsigned long property, long offset,
                       long length, int delete, unsigned long wanted_type, unsigned long *type,
                       int *bits, unsigned long *count, unsigned long *left, unsigned char **data);
int XSync(Display *display, int discard);
char *XGetDefault(Display *display, const char *program, const char *option);
XRRMonitorInfo *XRRGetMonitors(Display *display, unsigned long window, int active, int *count);
void XRRFreeMonitors(XRRMonitorInfo *monitors);

static int last_error = 0;

static int remember_error(Display *display, XErrorEvent *event) {
    (void)display;
    last_error = event->error_code;
    return 0;
}

// Without this, Xlib ends the whole program at the first error.
void teleskop_x_catch_errors(void) { XSetErrorHandler(remember_error); }

// Waits for the server to deal with everything sent so far. Returns the last error since the
// previous call, or 0.
int teleskop_x_take_error(Display *display) {
    XSync(display, 0);
    int error = last_error;
    last_error = 0;
    return error;
}

// Copies up to `size` bytes of a window's property into `text` and returns how many bytes were
// copied. `take` also removes the property.
int teleskop_x_read_property(Display *display, unsigned long window, unsigned long property,
                             char *text, int size, int take) {
    unsigned long type = 0, count = 0, left = 0;
    unsigned char *data = NULL;
    int bits = 0, copied = 0;
    // X counts the length in units of four bytes. 0 is `AnyPropertyType`.
    if (XGetWindowProperty(display, window, property, 0, size / 4, take, 0, &type, &bits, &count,
                           &left, &data) == 0 && data) {
        if (bits == 8 && count <= (unsigned long)size) {
            memcpy(text, data, count);
            copied = (int)count;
        }
        XFree(data);
    }
    return copied;
}

// The dots per inch the desktop asks for: 96 is normal, 192 is a sharp screen at 200%.
double teleskop_x_dpi(Display *display) {
    const char *text = XGetDefault(display, "Xft", "dpi");
    double dpi = text ? atof(text) : 0.0;
    return dpi >= 48.0 && dpi <= 480.0 ? dpi : 96.0;
}

// Fills `area` with the x, y, width and height of the screen that holds the point, or of the
// first screen if none does. Returns 0 if there are no screens to ask about.
int teleskop_x_monitor_at(Display *display, unsigned long root, int x, int y, int *area) {
    int count = 0;
    XRRMonitorInfo *monitors = XRRGetMonitors(display, root, 1, &count);
    if (!monitors) return 0;
    for (int i = 0; i < count; i++) {
        XRRMonitorInfo m = monitors[i];
        int inside = x >= m.x && x < m.x + m.width && y >= m.y && y < m.y + m.height;
        if (inside || i == 0) {
            area[0] = m.x;
            area[1] = m.y;
            area[2] = m.width;
            area[3] = m.height;
        }
        if (inside) break;
    }
    XRRFreeMonitors(monitors);
    return count > 0;
}
