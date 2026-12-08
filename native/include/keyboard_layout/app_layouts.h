#ifndef KEYBOARD_LAYOUT_APP_LAYOUTS_H
#define KEYBOARD_LAYOUT_APP_LAYOUTS_H

#include <limits.h>

struct json_object;

// The last layout chosen in each app, saved by layout name so that reordering
// the configured layouts keeps it.
struct app_layouts {
  struct json_object *apps;
  const char *keys; // configured layout names, comma separated
  char path[PATH_MAX];
};

int app_layouts_init(struct app_layouts *store, const char *keys);
void app_layouts_destroy(struct app_layouts *store);
int app_layouts_get(const struct app_layouts *store, const char *app);
int app_layouts_set(struct app_layouts *store, const char *app, int layout);

#endif
