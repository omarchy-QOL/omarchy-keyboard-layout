#include "keyboard_layout/app_layouts.h"

#include <errno.h>
#include <fcntl.h>
#include <json-c/json.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

enum { MAX_APPS = 128, MAX_APP_NAME = 256, MAX_FILE = 64 * 1024 };

static const char *key_at(const char *keys, int index, size_t *length) {
  for (; index > 0; index--) {
    keys = strchr(keys, ',');
    if (keys == NULL)
      return NULL;
    keys++;
  }
  *length = strcspn(keys, ",");
  return keys;
}

int app_layouts_init(struct app_layouts *store, const char *keys) {
  *store = (struct app_layouts){.keys = keys};
  const char *state = getenv("XDG_STATE_HOME");
  const char *home = getenv("HOME");
  const char *file = "keyboard-layout-pulse/app-layouts.json";
  int length = -1;
  if (state != NULL && state[0] == '/')
    length = snprintf(store->path, sizeof(store->path), "%s/%s", state, file);
  else if (home != NULL && home[0] == '/')
    length = snprintf(store->path, sizeof(store->path), "%s/.local/state/%s",
                      home, file);
  if (length < 0 || (size_t)length >= sizeof(store->path))
    store->path[0] = '\0';

  int fd = store->path[0] == '\0'
               ? -1
               : open(store->path, O_RDONLY | O_CLOEXEC | O_NONBLOCK);
  struct stat info;
  if (fd >= 0 && fstat(fd, &info) == 0 && S_ISREG(info.st_mode) &&
      info.st_size <= MAX_FILE)
    store->apps = json_object_from_fd(fd);
  if (fd >= 0)
    close(fd);
  if (!json_object_is_type(store->apps, json_type_object)) {
    json_object_put(store->apps);
    store->apps = json_object_new_object();
  }
  return store->apps == NULL ? -1 : 0;
}

void app_layouts_destroy(struct app_layouts *store) {
  json_object_put(store->apps);
  store->apps = NULL;
}

int app_layouts_get(const struct app_layouts *store, const char *app) {
  json_object *entry = NULL;
  if (!json_object_object_get_ex(store->apps, app, &entry) ||
      !json_object_is_type(entry, json_type_string))
    return -1;

  const char *saved = json_object_get_string(entry);
  size_t length = 0;
  const char *key;
  for (int layout = 0; (key = key_at(store->keys, layout, &length)) != NULL;
       layout++) {
    if (length == strlen(saved) && strncmp(key, saved, length) == 0)
      return layout;
  }
  return -1;
}

static int save(const struct app_layouts *store) {
  char directory[PATH_MAX];
  char temporary[PATH_MAX + 8];
  if (store->path[0] == '\0')
    return -1;
  memcpy(directory, store->path, sizeof(directory));
  *strrchr(directory, '/') = '\0';
  char *parent = strrchr(directory, '/');
  if (parent != NULL && parent != directory) {
    *parent = '\0';
    mkdir(directory, 0700);
    *parent = '/';
  }
  if (mkdir(directory, 0700) != 0 && errno != EEXIST)
    return -1;

  snprintf(temporary, sizeof(temporary), "%s.XXXXXX", store->path);
  int fd = mkstemp(temporary);
  if (fd < 0)
    return -1;
  int written = json_object_to_fd(fd, store->apps, JSON_C_TO_STRING_PRETTY);
  if (close(fd) == 0 && written == 0 && rename(temporary, store->path) == 0)
    return 0;
  unlink(temporary);
  return -1;
}

int app_layouts_set(struct app_layouts *store, const char *app, int layout) {
  size_t length = 0;
  const char *key = layout < 0 ? NULL : key_at(store->keys, layout, &length);
  if (key == NULL || length == 0 || app[0] == '\0' ||
      strlen(app) >= MAX_APP_NAME)
    return -1;
  if (app_layouts_get(store, app) == layout)
    return 0;

  // keep the saved apps as they were if this change cannot be written
  json_object *previous = NULL;
  if (json_object_deep_copy(store->apps, &previous, NULL) != 0)
    return -1;
  // re-adding keeps the apps in order of use, so the oldest goes first
  json_object_object_del(store->apps, app);
  while (json_object_object_length(store->apps) >= MAX_APPS) {
    struct json_object_iterator oldest = json_object_iter_begin(store->apps);
    json_object_object_del(store->apps, json_object_iter_peek_name(&oldest));
  }
  json_object_object_add(store->apps, app,
                         json_object_new_string_len(key, (int)length));
  if (save(store) == 0) {
    json_object_put(previous);
    return 0;
  }
  json_object_put(store->apps);
  store->apps = previous;
  return -1;
}
