#ifndef RUNNER_HUNG_INSTANCE_H_
#define RUNNER_HUNG_INSTANCE_H_

// Ends another copy of this app if it does not answer: a library or a driver
// may never let go while the app is closing. Such a copy has no window to be
// seen, and every new start would find it and quietly leave.
void EndHungInstance();

#endif  // RUNNER_HUNG_INSTANCE_H_
