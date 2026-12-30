// Loads a picture file for Cairo. In C because the pixels live in memory that the library made.
//
// Declared by hand, so that building needs no `-dev` packages.
#include <stdint.h>

typedef struct GdkPixbuf GdkPixbuf;
typedef struct cairo_surface cairo_surface_t;

GdkPixbuf *gdk_pixbuf_new_from_file_at_size(const char *path, int width, int height, void *error);
int gdk_pixbuf_get_width(const GdkPixbuf *picture);
int gdk_pixbuf_get_height(const GdkPixbuf *picture);
int gdk_pixbuf_get_rowstride(const GdkPixbuf *picture);
int gdk_pixbuf_get_n_channels(const GdkPixbuf *picture);
int gdk_pixbuf_get_bits_per_sample(const GdkPixbuf *picture);
const uint8_t *gdk_pixbuf_read_pixels(const GdkPixbuf *picture);
void g_object_unref(void *object);

cairo_surface_t *cairo_image_surface_create(int format, int width, int height);
int cairo_surface_status(cairo_surface_t *surface);
uint8_t *cairo_image_surface_get_data(cairo_surface_t *surface);
int cairo_image_surface_get_stride(cairo_surface_t *surface);
void cairo_surface_mark_dirty(cairo_surface_t *surface);
void cairo_surface_destroy(cairo_surface_t *surface);

// Cairo wants each colour already multiplied by how solid the pixel is.
static uint32_t solid_part(uint32_t color, uint32_t alpha) { return (color * alpha + 127) / 255; }

// Returns the picture in a square of `size` pixels, centred and keeping its shape, or 0 if the
// file can't be read.
cairo_surface_t *teleskop_load_icon(const char *path, int size) {
    GdkPixbuf *picture = gdk_pixbuf_new_from_file_at_size(path, size, size, 0 /* no reason needed */);
    if (!picture) return 0;
    int width = gdk_pixbuf_get_width(picture);
    int height = gdk_pixbuf_get_height(picture);
    int channels = gdk_pixbuf_get_n_channels(picture);
    int from_stride = gdk_pixbuf_get_rowstride(picture);
    const uint8_t *from = gdk_pixbuf_read_pixels(picture);

    cairo_surface_t *surface = cairo_image_surface_create(0 /* ARGB32 */, size, size);
    uint8_t *to = cairo_image_surface_get_data(surface);
    int usable = from && width <= size && height <= size && channels >= 3
              && gdk_pixbuf_get_bits_per_sample(picture) == 8;
    if (!to || !usable || cairo_surface_status(surface) != 0) {
        cairo_surface_destroy(surface);
        g_object_unref(picture);
        return 0;
    }
    int to_stride = cairo_image_surface_get_stride(surface);
    int left = (size - width) / 2, top = (size - height) / 2;
    for (int y = 0; y < height; y++) {
        const uint8_t *p = from + (long)y * from_stride;
        uint32_t *out = (uint32_t *)(void *)(to + (long)(y + top) * to_stride) + left;
        for (int x = 0; x < width; x++, p += channels) {
            uint32_t a = channels == 4 ? p[3] : 255;
            out[x] = a << 24 | solid_part(p[0], a) << 16 | solid_part(p[1], a) << 8 | solid_part(p[2], a);
        }
    }
    cairo_surface_mark_dirty(surface);
    g_object_unref(picture);
    return surface;
}
