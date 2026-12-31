# rex-tab-toggle

Ctrl+Tab for [Rex](https://www.superlogical.com/rex), the way browsers and
editors do it: one press takes you to the tab you used last, the next press takes
you back. It also works between tabs on different hosts.

Rex has *Navigate Back*, but every press goes one step further back, and it steps
through panes instead of tabs. This module adds an action, `tab_toggle`, that
flips between two tabs.

## Install

```bash
git clone https://github.com/perelin/rex-tab-toggle.git ~/.config/rex/rex-tab-toggle
```

Add this to `~/.config/rex/init.lua`:

```lua
require("rex-tab-toggle")
rex.bind("ctrl+tab", "tab_toggle")
```

Then load it:

```bash
rex config check && rex config reload
```

This replaces the default for Ctrl+Tab, *Show Next Tab*. To keep cycling through
tabs, bind those actions to other keys:

```lua
rex.bind("ctrl+alt+right", "client.tab.next")
rex.bind("ctrl+alt+left", "client.tab.previous")
```

Rex for Mac runs actions from the configuration of the machine the app runs on.
Install the module there. Remote hosts don't need it.

Rex for iOS is different: it uses the configuration of the host that owns the
session, and it has no Navigate Back. There, `tab_toggle` shows the next tab
instead.

To update:

```bash
git -C ~/.config/rex/rex-tab-toggle pull && rex config reload
```

## How it works

The app keeps the only history that spans hosts, and a script can't read it. So
the action uses Navigate Back and Navigate Forward and remembers its own last
jump. If you are still in the tab it took you to, it returns to where you came
from. If you have moved on, it goes back.

## Known limits

- **Switching tabs by hand right after a single jump.** The next press goes to
  the tab that jump started from, not to the one you just left. If that tab is on
  a remote host, the first press may do nothing. Once you have jumped there and
  back, this doesn't happen.
- **Split tabs.** If you changed panes in the current tab, the first press only
  goes to the previous pane.
- The last jump is forgotten when the configuration reloads.

The first two exist because Rex doesn't tell a script where Navigate Back landed.

## Compatibility

Used with Rex for Mac 1.0.2 and Rex Server 1.0.1. Not tested on Windows. The iOS
fallback is covered by the test, but not tried on a device. If you try either,
please open an issue and say how it went.

If Rex gets a built-in action for this, use that instead.

## Discussions

Feature requests for a built-in version, on the Rex Discord (you need to be a
member to open the links). Upvotes there help more than stars here.

- [Tab navigation and numbers](https://discord.com/channels/1546797889009881158/1568763256997290196)
- [Toggle to the most recently used tab/session](https://discord.com/channels/1546797889009881158/1578875742349951047),
  where @chancez shared the script that gave this module the idea of alternating
  Navigate Back and Navigate Forward
- [Cross-host focus history](https://discord.com/channels/1546797889009881158/1576517033741262918)

## Test

From the module's directory:

```bash
rex do ./test.lua
```

The test runs the action against a simulated history and doesn't touch your
running app.

## License

[MIT](LICENSE)
