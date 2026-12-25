#ifndef RUNNER_TASKBAR_H_
#define RUNNER_TASKBAR_H_

// Makes the taskbar show the icon of the window itself. Without this it takes
// the picture of the shortcut from the Start menu, and out of its own memory:
// after an update it is still the old one, and a mode cannot colour it.
// Called before the first window; COM is ready.
void UseWindowIconOnTaskbar();

#endif  // RUNNER_TASKBAR_H_
