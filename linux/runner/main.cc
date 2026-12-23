#include <dlfcn.h>
#include <string.h>

#include "my_application.h"

int main(int argc, char** argv) {
  // An update: this new version puts itself in place of the old one and starts it.
  if (argc > 1 && strcmp(argv[1], "--apply-update") == 0) {
    void* core = dlopen("libkoksha_core.so", RTLD_NOW);
    auto apply = core ? reinterpret_cast<int (*)()>(
                            dlsym(core, "koksha_apply_update"))
                      : nullptr;
    return apply ? apply() : EXIT_FAILURE;
  }
  g_autoptr(MyApplication) app = my_application_new();
  return g_application_run(G_APPLICATION(app), argc, argv);
}
