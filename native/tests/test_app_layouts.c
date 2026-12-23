#include "keyboard_layout/app_layouts.h"

#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

static char root_dir[] = "/tmp/app-layouts-test-XXXXXX";
static char state[64];

static void remove_state(void) {
  char path[PATH_MAX];
  snprintf(path, sizeof(path), "%s/keyboard-layout-pulse/app-layouts.json",
           state);
  unlink(path);
  snprintf(path, sizeof(path), "%s/keyboard-layout-pulse", state);
  rmdir(path);
  rmdir(state);
}

static void test_layouts_survive_restart_and_reordering(void) {
  struct app_layouts store;
  assert(app_layouts_init(&store, "US,RU(phonetic)") == 0);
  assert(app_layouts_get(&store, "kitty") == -1);
  assert(app_layouts_set(&store, "kitty", 1) == 0);
  assert(app_layouts_set(&store, "telegram", 0) == 0);
  assert(app_layouts_get(&store, "kitty") == 1);
  app_layouts_destroy(&store);

  assert(app_layouts_init(&store, "RU(phonetic),DE,US") == 0);
  assert(app_layouts_get(&store, "kitty") == 0);
  assert(app_layouts_get(&store, "telegram") == 2);
  app_layouts_destroy(&store);

  // a layout that is no longer configured falls back to the current one
  assert(app_layouts_init(&store, "US,RU") == 0);
  assert(app_layouts_get(&store, "kitty") == -1);
  app_layouts_destroy(&store);
}

static void test_invalid_input_is_rejected(void) {
  char long_name[300];
  memset(long_name, 'a', sizeof(long_name) - 1);
  long_name[sizeof(long_name) - 1] = '\0';

  struct app_layouts store;
  assert(app_layouts_init(&store, "US,RU,") == 0);
  assert(app_layouts_set(&store, "", 0) == -1);
  assert(app_layouts_set(&store, long_name, 0) == -1);
  assert(app_layouts_set(&store, "kitty", 2) == -1);
  assert(app_layouts_set(&store, "kitty", 3) == -1);
  assert(app_layouts_set(&store, "kitty", -1) == -1);
  app_layouts_destroy(&store);
}

static void test_oldest_app_is_dropped(void) {
  struct app_layouts store;
  char name[32];
  assert(app_layouts_init(&store, "US,RU") == 0);
  for (int app = 0; app <= 128; app++) {
    snprintf(name, sizeof(name), "app-%d", app);
    assert(app_layouts_set(&store, name, app % 2) == 0);
  }
  assert(app_layouts_get(&store, "app-0") == -1);
  assert(app_layouts_get(&store, "app-1") == 1);
  assert(app_layouts_get(&store, "app-128") == 0);
  app_layouts_destroy(&store);
}

static void test_damaged_or_oversized_file_is_ignored(void) {
  char path[PATH_MAX];
  snprintf(path, sizeof(path), "%s/keyboard-layout-pulse/app-layouts.json",
           state);
  struct app_layouts store;

  FILE *file = fopen(path, "w");
  assert(file != NULL);
  fputs("[\"not an object\"]", file);
  fclose(file);
  assert(app_layouts_init(&store, "US,RU") == 0);
  assert(app_layouts_get(&store, "kitty") == -1);
  app_layouts_destroy(&store);

  file = fopen(path, "w");
  assert(file != NULL);
  fputs("{\"kitty\":\"RU\",\"pad\":\"", file);
  for (int i = 0; i < 70 * 1024; i++)
    fputc('x', file);
  fputs("\"}", file);
  fclose(file);
  assert(app_layouts_init(&store, "US,RU") == 0);
  assert(app_layouts_get(&store, "kitty") == -1);
  app_layouts_destroy(&store);
}

static void test_failed_update_keeps_saved_apps(void) {
  struct app_layouts store;
  char path[PATH_MAX];
  assert(app_layouts_init(&store, "US,RU") == 0);
  assert(app_layouts_set(&store, "kitty", 1) == 0);

  // nobody can create folders in /proc, so this save fails
  memcpy(path, store.path, sizeof(path));
  snprintf(store.path, sizeof(store.path), "/proc/klp-test/apps/file.json");
  assert(app_layouts_set(&store, "kitty", 0) == -1);
  assert(app_layouts_get(&store, "kitty") == 1);
  memcpy(store.path, path, sizeof(path));
  assert(app_layouts_set(&store, "foot", 0) == 0);
  assert(app_layouts_set(&store, "kitty", 0) == 0);
  app_layouts_destroy(&store);

  assert(app_layouts_init(&store, "US,RU") == 0);
  assert(app_layouts_get(&store, "foot") == 0);
  assert(app_layouts_get(&store, "kitty") == 0);
  app_layouts_destroy(&store);
}

int main(void) {
  assert(mkdtemp(root_dir) != NULL);
  // keep XDG_STATE_HOME absent so save() has to create the parent folder too
  snprintf(state, sizeof(state), "%s/state", root_dir);
  assert(setenv("XDG_STATE_HOME", state, 1) == 0);

  test_layouts_survive_restart_and_reordering();
  test_invalid_input_is_rejected();
  test_oldest_app_is_dropped();
  test_damaged_or_oversized_file_is_ignored();
  test_failed_update_keeps_saved_apps();

  remove_state();
  rmdir(root_dir);
}
