#include "keyboard_layout/hypr_ipc.h"
#include "keyboard_layout/keymap.h"
#include "keyboard_layout/layout_memory.h"

#include <errno.h>
#include <inttypes.h>
#include <json-c/json.h>
#include <limits.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

enum { DEFAULT_LAYOUT = 0, MAX_LAYOUTS = 32, EVENT_SIZE = 4096 };

struct app {
  struct hypr_ipc ipc;
  struct layout_memory memory;
  json_object *layout_keys;
  json_object *app_layouts;
  char state_path[PATH_MAX];
};

static volatile sig_atomic_t stop_requested;

static void request_stop(int signal_number) {
  (void)signal_number;
  stop_requested = 1;
}

static void load_app_layouts(struct app *app) {
  const char *state_home = getenv("XDG_STATE_HOME");
  const char *home = getenv("HOME");
  char directory[PATH_MAX];
  int length = -1;
  if (state_home != NULL && state_home[0] == '/')
    length = snprintf(directory, sizeof(directory), "%s", state_home);
  else if (home != NULL && home[0] == '/')
    length = snprintf(directory, sizeof(directory), "%s/.local/state", home);

  if (length > 0 && (size_t)length < sizeof(directory)) {
    length = snprintf(app->state_path, sizeof(app->state_path),
                      "%s/omarchy-keyboard-layout-apps.json", directory);
    if (length <= 0 || (size_t)length >= sizeof(app->state_path) ||
        (mkdir(directory, 0700) != 0 && errno != EEXIST))
      app->state_path[0] = '\0';
  }

  if (app->state_path[0] != '\0')
    app->app_layouts = json_object_from_file(app->state_path);
  if (!json_object_is_type(app->app_layouts, json_type_object)) {
    json_object_put(app->app_layouts);
    app->app_layouts = json_object_new_object();
  }
}

static int stored_layout(const struct app *app, const char *name) {
  json_object *entry = NULL;
  if (name[0] == '\0' ||
      !json_object_object_get_ex(app->app_layouts, name, &entry) ||
      !json_object_is_type(entry, json_type_string))
    return -1;

  const char *key = json_object_get_string(entry);
  size_t count = json_object_array_length(app->layout_keys);
  for (size_t layout = 0; layout < count; layout++) {
    const char *configured = json_object_get_string(
        json_object_array_get_idx(app->layout_keys, layout));
    if (strcmp(key, configured) == 0)
      return (int)layout;
  }
  return -1;
}

static void save_app_layout(struct app *app, int layout) {
  if (app->state_path[0] == '\0' || app->app_layouts == NULL)
    return;
  char name[256];
  hypr_ipc_window_class(&app->ipc, app->memory.focused_window, name, sizeof(name));
  if (name[0] == '\0' || stored_layout(app, name) == layout)
    return;

  json_object *key = json_object_array_get_idx(app->layout_keys, (size_t)layout);
  if (key == NULL)
    return;
  json_object_object_add(app->app_layouts, name, json_object_get(key));
  char temporary[PATH_MAX + sizeof(".XXXXXX")];
  snprintf(temporary, sizeof(temporary), "%s.XXXXXX", app->state_path);
  int fd = mkstemp(temporary);
  if (fd >= 0) {
    int written = json_object_to_fd(fd, app->app_layouts, JSON_C_TO_STRING_PRETTY);
    int closed = close(fd);
    if (written == 0 && closed == 0 && rename(temporary, app->state_path) == 0)
      return;
    unlink(temporary);
  }
  fprintf(stderr, "keyboard-layoutd: could not save application layouts\n");
}

static void focus_window(struct app *app, const char *data) {
  uint64_t window = 0;
  int target = -1;
  if (layout_memory_parse_window(data, &window) != 0)
    return;

  int saved = -1;
  if (app->layout_keys != NULL) {
    char name[256];
    hypr_ipc_window_class(&app->ipc, window, name, sizeof(name));
    saved = stored_layout(app, name);
  }
  int default_for_new = app->memory.new_window_layout;
  if (saved >= 0)
    layout_memory_set_new_window_layout(&app->memory, saved);
  int result = layout_memory_focus(&app->memory, window, &target);
  layout_memory_set_new_window_layout(&app->memory, default_for_new);
  if (result < 0) {
    fprintf(stderr, "keyboard-layoutd: could not remember layout\n");
  } else if (result > 0) {
    printf("restore:%d\n", target);
    fflush(stdout);
    if (hypr_ipc_switch_layout(&app->ipc, target) == 0) {
      layout_memory_observe(&app->memory, target);
    } else {
      fprintf(stderr, "keyboard-layoutd: could not restore layout %d\n",
              target);
    }
  }
}

static void sync_state(struct app *app) {
  uint64_t window = 0;
  int layout = -1;
  hypr_ipc_active_window(&app->ipc, &window);
  hypr_ipc_current_layout(&app->ipc, &layout);
  if (app->layout_keys == NULL) {
    if (layout_memory_reset(&app->memory, window, layout) != 0)
      fprintf(stderr, "keyboard-layoutd: could not initialize memory\n");
    return;
  }
  layout_memory_reset(&app->memory, 0, layout);
  if (window != 0) {
    char address[17];
    snprintf(address, sizeof(address), "%" PRIx64, window);
    focus_window(app, address);
  }
}

static void observe_layout(struct app *app, char *data) {
  char *separator = strchr(data, ',');
  if (separator == NULL || separator == data)
    return;
  *separator = '\0';
  if (!hypr_keyboard_is_typing(data))
    return;

  int layout = -1;
  if (hypr_ipc_device_layout(&app->ipc, data, &layout) != 0 ||
      layout == app->memory.active_layout)
    return;
  if (layout_memory_observe(&app->memory, layout) != 0)
    fprintf(stderr, "keyboard-layoutd: could not remember layout\n");
  else if (app->layout_keys != NULL)
    save_app_layout(app, layout);
}

static void handle_event(struct app *app, char *line) {
  char *separator = strstr(line, ">>");
  if (separator == NULL)
    return;
  *separator = '\0';
  char *data = separator + 2;

  if (strcmp(line, "activewindowv2") == 0) {
    focus_window(app, data);
  } else if (strcmp(line, "activelayout") == 0) {
    observe_layout(app, data);
  } else if (strcmp(line, "closewindow") == 0) {
    uint64_t window = 0;
    if (layout_memory_parse_window(data, &window) == 0)
      layout_memory_close(&app->memory, window);
  } else if (strcmp(line, "configreloaded") == 0) {
    sync_state(app);
  }
}

static void read_events(int socket_fd, struct app *app) {
  char chunk[EVENT_SIZE];
  char line[EVENT_SIZE];
  size_t length = 0;
  int discarding = 0;

  while (!stop_requested) {
    ssize_t count = read(socket_fd, chunk, sizeof(chunk));
    if (count < 0 && errno == EINTR)
      continue;
    if (count <= 0)
      return;

    for (ssize_t i = 0; i < count; i++) {
      if (chunk[i] == '\n') {
        if (!discarding) {
          line[length] = '\0';
          handle_event(app, line);
        }
        length = 0;
        discarding = 0;
      } else if (!discarding && length < sizeof(line) - 1) {
        line[length++] = chunk[i];
      } else {
        discarding = 1;
      }
    }
  }
}

static void reconnect_delay(void) {
  struct timespec delay = {.tv_sec = 1};
  while (!stop_requested && nanosleep(&delay, &delay) != 0 && errno == EINTR) {
  }
}

int main(int argc, char **argv) {
  if (argc == 2 && strcmp(argv[1], "--probe") == 0) {
    puts("{\"schemaVersion\":1,\"keymap\":true,\"tracking\":true}");
    return EXIT_SUCCESS;
  }
  if (argc == 2 && strcmp(argv[1], "--describe-keymap") == 0)
    return keymap_describe(stdin, stdout);

  int new_window_layout = -1;
  if (argc == 3 && strcmp(argv[1], "--new-window-layout") == 0) {
    char *end = NULL;
    long layout = strtol(argv[2], &end, 10);
    if (end != argv[2] && *end == '\0' && layout >= 0 && layout < MAX_LAYOUTS)
      new_window_layout = (int)layout;
  }
  struct app app = {0};
  if (argc == 3 && strcmp(argv[1], "--remember-app-layouts") == 0) {
    app.layout_keys = json_tokener_parse(argv[2]);
    if (json_object_is_type(app.layout_keys, json_type_array) &&
        json_object_array_length(app.layout_keys) <= MAX_LAYOUTS) {
      size_t count = json_object_array_length(app.layout_keys);
      for (size_t index = 0; index < count; index++) {
        if (!json_object_is_type(json_object_array_get_idx(app.layout_keys, index),
                                 json_type_string)) {
          json_object_put(app.layout_keys);
          app.layout_keys = NULL;
          break;
        }
      }
    } else {
      json_object_put(app.layout_keys);
      app.layout_keys = NULL;
    }
  }
  if (argc != 1 && new_window_layout < 0 && app.layout_keys == NULL) {
    fprintf(stderr, "usage: keyboard-layoutd [--new-window-layout INDEX | "
                    "--remember-app-layouts JSON | --probe | --describe-keymap]\n");
    return EXIT_FAILURE;
  }
  struct sigaction action = {.sa_handler = request_stop};
  sigemptyset(&action.sa_mask);
  sigaction(SIGINT, &action, NULL);
  sigaction(SIGTERM, &action, NULL);

  if (hypr_ipc_init(&app.ipc, getenv("XDG_RUNTIME_DIR"),
                    getenv("HYPRLAND_INSTANCE_SIGNATURE")) != 0) {
    fprintf(stderr, "keyboard-layoutd: invalid Hyprland environment\n");
    return EXIT_FAILURE;
  }

  if (app.layout_keys != NULL)
    load_app_layouts(&app);
  layout_memory_init(&app.memory, DEFAULT_LAYOUT);
  layout_memory_set_new_window_layout(&app.memory, new_window_layout);
  while (!stop_requested) {
    int socket_fd = hypr_ipc_connect_events(&app.ipc);
    if (socket_fd >= 0) {
      sync_state(&app);
      read_events(socket_fd, &app);
      close(socket_fd);
    }
    if (!stop_requested)
      reconnect_delay();
  }
  layout_memory_destroy(&app.memory);
  json_object_put(app.app_layouts);
  json_object_put(app.layout_keys);
  return EXIT_SUCCESS;
}
