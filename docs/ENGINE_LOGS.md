# Known engine log messages

Engine messages that Sidequest's logs show and that have been investigated.
Each entry says where the message comes from, whether it points to a problem in
the app, and how to check that it still doesn't.

## "Reported frame time is older than the last one; clamping"

```
[ERROR:flutter/lib/ui/window/platform_configuration.cc(475)] Reported frame time is older than the last one; clamping. 6579380469507 < 6579380471606 ~= 2099
```

Investigated for issue #79 on 2026-12-07 with Flutter 3.50.1 (stable, framework
`ae9b586f34`, engine `4d35714800`).

**Verdict: a harmless engine message.** It doesn't come from app code, and the
engine corrects the value before the framework sees it.

### Where it comes from

- The message is logged in `PlatformConfiguration::BeginFrame` in the engine
  (`engine/src/flutter/lib/ui/window/platform_configuration.cc`). When the frame
  timestamp the engine is about to pass to Dart is earlier than the previous
  one, it logs this line and uses the previous timestamp instead. The clamp was
  added for flutter/flutter#106277, so time never goes backwards for Dart.
- The timestamp is the vsync **target time** that the platform's vsync waiter
  records (`Animator::BeginFrame` reads `GetVsyncTargetTime()`). App code can't
  set it.
- On iOS (`shell/platform/darwin/ios/framework/Source/vsync_waiter_ios.mm`) the
  target time comes from two different sources:
  1. The `CADisplayLink` callback: the link's start time plus the frame duration,
     snapped to a whole refresh rate.
  2. A short-circuit for frames requested while UIKit is dispatching a touch and
     the display link is paused: `now + 1 / maxRefreshRate`. This is an estimate
     (added in flutter/flutter#191444 to cut touch-to-present latency).

  When a touch wakes an idle app, the estimate from path 2 can land a few
  milliseconds after the target of the next display-link frame from path 1,
  especially with ProMotion's variable refresh rate. The reported difference in
  the issue is 2099 µs, about a quarter of a 120 Hz frame, which fits this.
- The number in the message is the engine's monotonic clock in microseconds
  (time since the device booted), not a wall-clock time.

### Why it doesn't hide a problem

- The engine clamps the timestamp, so `SchedulerBinding`, tickers and
  `AnimationController`s get a time that never goes backwards. The worst effect
  is one frame where animations advance by about 2 ms less than they otherwise
  would. That can't be seen.
- Frames are still produced and drawn. The message isn't a dropped frame, a
  build error or a timing error in the app.
- Sidequest doesn't drive frames by hand. On 2026-12-07, `lib/` had no
  `Ticker`, `AnimationController`, `SchedulerBinding`, `scheduleFrame`,
  `handleBeginFrame`, `handleDrawFrame`, `scheduleWarmUpFrame`, `timeDilation` or
  custom timer use. Its animations are the framework's own (page routes, sheets,
  ink splashes, scrolling), which use the framework's frame time.
- The web build can't produce it: the web engine has no such message, and the
  `[ERROR:flutter/...cc]` prefix is the native engine's logger. It appears only in
  native runs (iOS Simulator or device, Android).

### Reproduction

- **Platform:** a native run. The issue doesn't name the platform. The code path
  above is the iOS one, and the timestamps fit a 120 Hz iPhone or the iOS
  Simulator.
- **Steps that trigger it:** `flutter run` on iOS, leave the app idle until no
  frames are being drawn, then touch the screen (tap or start a scroll). The
  message appears now and then, not on every touch.
- **Local attempt (2026-12-07):** `flutter run --debug` on the iPhone 18 Pro
  Simulator (iOS 27.2), with Simulator.app not open. Launching, moving between the
  app and Settings five times, and asking for 40 frames and 4 reassembles
  through the VM service didn't log the message. None of those is a UIKit touch,
  and the touch path is the one that makes the estimate. Touch input wasn't
  available to the local tools, so a touch-driven reproduction is **unverified**.
  The evidence still missing is a log from a tap on an idle app on a 120 Hz
  device or the Simulator.

### How to check it hasn't changed

Run these again after a Flutter upgrade, or if the message starts appearing
without touch input or on every frame:

1. Confirm the app still doesn't drive frames by hand. This should print
   nothing:

   ```bash
   grep -rnE "handleBeginFrame|handleDrawFrame|scheduleFrame|scheduleWarmUpFrame|timeDilation|Ticker\(|createTicker" lib
   ```

   If it prints a match, check that the code uses the frame time the framework
   passes in, and not `DateTime.now()`, a `Stopwatch` or a fixed `Duration`.
2. Confirm the engine still clamps. The block that logs this message in
   `platform_configuration.cc` must still assign the last timestamp
   (`microseconds = last_microseconds_`).
3. If the message appears continuously or the difference is larger than one
   frame (about 17 ms), treat it as a real problem and open a new issue.
