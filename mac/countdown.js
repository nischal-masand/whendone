// Countdown box for whendone.sh: a native macOS alert whose text counts down every second.
ObjC.import('Cocoa');

// args: verb ("sleep" / "shut down"), seconds, go-button label, extra note,
//       [only for tests] auto-click "go" or "cancel" after 1 second
// prints: go (button or time ran out) | cancel | error
var S = {}; // shared with the timer handler

ObjC.registerSubclass({
  name: 'WhenDoneTicker',
  methods: {
    'tick:': {
      types: ['void', ['id']],
      implementation: function (timer) {
        const left = Math.ceil(S.end - Date.now() / 1000);
        if (left <= 0) { timer.invalidate; S.app.abortModal; return; }
        if (left !== S.shown) { S.shown = left; S.alert.informativeText = S.text(left); }
        if (S.autoClick && !S.clicked && left <= S.secs - 1) {
          S.clicked = true;
          S.alert.buttons.objectAtIndex(S.autoClick === 'cancel' ? 0 : 1).performClick(null);
        }
      }
    }
  }
});

function run(argv) {
  const verb = argv[0], secs = parseInt(argv[1], 10), goLabel = argv[2];
  const note = argv[3] || '';
  const app = $.NSApplication.sharedApplication;
  app.setActivationPolicy(1); // accessory: no Dock icon

  const alert = $.NSAlert.alloc.init;
  alert.alertStyle = 0; // warning
  const icon = $.NSImage.imageNamed('NSCaution');
  if (!icon.isNil()) alert.icon = icon;
  alert.messageText = 'Claude is done';
  S = { app: app, alert: alert, secs: secs, shown: secs, end: Date.now() / 1000 + secs,
        autoClick: argv[4] || '', clicked: false,
        text: (left) => `Your Mac will ${verb} in ${left} second${left === 1 ? '' : 's'}.${note}` };
  alert.informativeText = S.text(secs);
  // Cancel goes first, so it is the default button (Return, rightmost): a stray key press keeps the Mac on
  alert.addButtonWithTitle('Cancel'); // 1000
  alert.addButtonWithTitle(goLabel);  // 1001
  alert.layout;
  alert.window.level = 3; // floating: stays above other windows
  try { app.activateIgnoringOtherApps(true); } catch (e) { try { app.activate; } catch (e2) {} }

  const ticker = $.WhenDoneTicker.alloc.init;
  const timer = $.NSTimer.timerWithTimeIntervalTargetSelectorUserInfoRepeats(0.2, ticker, 'tick:', $(), true);
  $.NSRunLoop.currentRunLoop.addTimerForMode(timer, $.NSModalPanelRunLoopMode);

  const r = Number(alert.runModal); // 1000 cancel, 1001 go, -1001 time ran out (abortModal)
  timer.invalidate;
  if (r === 1000) return 'cancel';
  if (r === 1001 || r === -1001) return 'go';
  return 'error';
}
