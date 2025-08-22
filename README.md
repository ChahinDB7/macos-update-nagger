# macOS UpdateNagger 🚨

Important macOS updates? Can’t ignore them anymore — **UpdateNagger will nag you until you patch.**

You know how the built-in macOS auto updater sometimes forgets to actually update you (or just stays suspiciously quiet)?  

That’s where UpdateNagger steps in: a tiny background tool that regularly checks for macOS updates and throws a pop-up whenever a recommended update is available.

No more silent security patches hiding in System Settings — you’ll get nagged until you take action.  
Even if notifications are disabled, or your Mac is in Focus or Sleep mode, the alert will still appear.

---

## Screenshot

<img src="./screenshot.png" alt="Screenshot alert" width="300">

---

## Features
- 🔔 Pop-up alerts for recommended updates
- ⏰ Snooze reminders (default: 60 minutes, configurable)
- 🙈 Easily ignore an update if you don't want to be reminded about it
- 🔄 Auto-starts at login, checks on a set interval

> Works on macOS Ventura, Sonoma, and Sequoia.  
> No developer tools or Xcode are required.
> Alerts may require Automation/AppleScript permissions on first run.  
> Uses modern launchctl bootstrap/bootout.


---

## Quick Setup

Make helper scripts executable:
```bash
chmod 755 helpers/*.sh
```

Install:
```bash
./helpers/install.sh
```

Update:
```bash
./helpers/autoupdate.sh
```

Remove:
```bash
./helpers/remove.sh
```

---

## Manual Installation

1. **Copy the script:**
   ```bash
   mkdir -p ~/.local/bin
   cp check_macos_updates.sh ~/.local/bin/
   chmod 755 ~/.local/bin/check_macos_updates.sh
   xattr -d com.apple.quarantine ~/.local/bin/check_macos_updates.sh 2>/dev/null || true
   ```

2. **Install the LaunchAgent:**
   ```bash
   mkdir -p ~/Library/LaunchAgents
   cp com.macos.updatecheck.plist ~/Library/LaunchAgents/
   chmod 644 ~/Library/LaunchAgents/com.macos.updatecheck.plist
   chown "$USER":staff ~/Library/LaunchAgents/com.macos.updatecheck.plist
   ```

3. **Load into launchd:**
   ```bash
   launchctl bootout gui/$(id -u)/com.macos.updatecheck 2>/dev/null || true
   launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.macos.updatecheck.plist
   launchctl enable gui/$(id -u)/com.macos.updatecheck
   launchctl kickstart -k gui/$(id -u)/com.macos.updatecheck
   ```
   > After editing the plist, repeat step 3

---

## Uninstall

```bash
launchctl bootout gui/$(id -u)/com.macos.updatecheck
rm ~/Library/LaunchAgents/com.macos.updatecheck.plist
rm ~/.local/bin/check_macos_updates.sh
```

---

## Configuration


#### How to change how often you get update alerts
To change how frequently your Mac checks for updates, open `com.macos.updatecheck.plist` and find this section:
```xml
<key>StartInterval</key>
<integer>3600</integer>
```
The number is in seconds (for example, 3600 seconds = 1 hour). Change it to any interval you prefer.

**How long to wait before reminding you again (Snooze):**
If you click "Remind me later" on the alert, the script will wait before showing the next reminder. To change this snooze time, open `check_macos_updates.sh` and look for:
```bash
: "${SNOOZE_SECONDS:=3600}" # Default: 1 hour
```
Change `3600` to the number of seconds you want to wait before being reminded again (e.g., `1800` for 30 minutes).

---

## Extras

Debug logging:
```bash
RUN_DEBUG=1 ./check_macos_updates.sh
```

Change reminder time:
```bash
SNOOZE_MINUTES=10 ./check_macos_updates.sh
```

Remove cache:
```bash
rm -rf ~/.cache/macos-updatecheck
```
