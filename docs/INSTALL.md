AltTabForMac installation
========================

Requires macOS 14 Sonoma or later. Universal app for Apple Silicon and Intel.

1. Download the DMG from https://github.com/eorfeorf/AltTabForMac/releases/latest
2. Open it and drag AltTabForMac.app to Applications.
3. Launch it from Applications.

This release is ad-hoc signed, without Apple Developer ID signing or notarization.
If macOS blocks the first launch, try opening the app once, then go to
System Settings > Privacy & Security > Open Anyway and confirm.
Availability depends on your macOS version and device management policy.
There is no need to disable Gatekeeper globally.

Enable Accessibility for the global shortcut and window focusing.
Enable Screen Recording (Screen & System Audio Recording) for previews.
Without screen recording, window switching still works using app icons.
Restart the app if permission changes do not take effect.
Settings are available from the menu bar. Launch at login is optional.

If permissions are allowed but shortcuts still do not work, use Reconnect
Shortcuts in Settings. Review any macOS permission prompt that appears.
Open Window List bypasses the shortcut so you can test window enumeration.
The status shows window counts and received shortcut presses. If the press
count stays at zero, check Input Monitoring. Copy Diagnostics provides version,
permission and monitor state without typed text, window titles or images.
Diagnostics are copied to the clipboard and are never uploaded automatically.

Command + Tab or Option (Alt) + Tab: cycle windows; release the starting modifier to switch.
Command / Option + Shift + Tab: cycle backwards.
Control + Command / Option + Tab: keep the switcher open, use arrows and Enter.
Escape: cancel. F4 or the close button: close the selected window.
Some Mac keyboards require Fn + F4. Click a preview to switch directly.

Command+Tab replacement is enabled by default starting with v0.1.1.
Turn off "Replace macOS Command+Tab" in Settings to restore the native switcher.
If the app is not running, switching is disabled, or Accessibility is not granted,
Command+Tab also uses macOS behavior. Check the ready status in menu bar Settings.

To update, quit the app and replace the copy in Applications.
Use this method once to upgrade from 0.1.x to 0.2.0.
Version 0.2.0 adds automatic checks at launch and on a daily schedule, background
downloads and installation on quit. Sparkle prompts when confirmation is needed.
Use "Check for Updates…" in the menu bar to update immediately.
Settings can disable automatic checks or downloads. Feeds and update archives
are verified with Ed25519 signatures. Update checks connect to GitHub.
Ad-hoc signatures change between builds; you may need to remove and re-add
the app in Accessibility after an update.

This is an independent Windows 11 style implementation, not identical Windows
system code. Individual Microsoft Edge tabs are not listed. Space/full-screen
switching depends on macOS and the target application. Minimized/hidden windows
use a cached preview or an icon. Protected content may not be capturable.
macOS may suspend global shortcuts while Secure Input is active.

To uninstall, disable Launch at login, quit, and move the app to Trash.
You can also remove it from Accessibility and Screen Recording permissions.
