# Troubleshooting

The log is in `data\logs\clock.log`. It can contain your clock's IP address and device IDs, so read through it
before you share it.

## The backup uses up all 5 tries within seconds

UsbDk is installed but cannot list USB devices. The log shows `USBError: [Errno None] Other error`. **Restart
Windows.** You can check UsbDk with:

```powershell
& "$env:ProgramFiles\UsbDk Runtime Library\UsbDkController.exe" -n
```

`Found ... USB devices` is good, `Enumeration failed` is not. `2-Backup.cmd` runs this check for you.

## The connection drops in a virtual machine

In a Proxmox VM, fastboot worked, but BROM mode failed 5 out of 5 times right after `Successfully sent payload`,
with `Handshake failed after retries` and `USBError(5, 'Input/Output Error')`. On a real PC the same clock worked on
the first connection. USB passthrough is the likely cause, but this is not proven. If you see it on a real PC, try
another cable and another USB port.

## The backup stays at 0%

The clock's high-speed mode (`0E8D:2001`) has no driver. Make sure the driver watcher is running. If it does not
help, follow the Zadig steps in `tool\docs\drivers.md`. A short, good cable can also make the difference.

## The clock is not found in fastboot mode

- Hold **only** VOLUME UP, and keep holding for 15 seconds. Letting go when "BROM" appears is too early.
- Look at the watcher window. `VID_0BB4&PID_0C01` means that the clock is in fastboot mode, and `driver assigned`
  should follow.
- The tool may suggest a missing driver even if the clock never reached fastboot mode. If the watcher shows no
  `VID_0BB4`, just try the buttons again.

## What the watcher shows

| Text | Meaning |
|---|---|
| `VID_0E8D&PID_0003` | BROM mode. It disappears after a few seconds if no tool is talking to the clock |
| `VID_0E8D&PID_2000` | Preloader, the wrong mode. Unplug the power and try again |
| `VID_0E8D&PID_2001` | High-speed mode during the backup |
| `VID_0BB4&PID_0C01` | Fastboot mode |
| `no clock visible on USB` | Normal while the backup is running, and while Android is running |

## The clock has no IP address after flashing

The Wi-Fi details are wrong or out of date. If the tool offers it, type `wifi` in the window to enter them again.

## The clock is offline after a Wi-Fi change

The upstream tool has a command for this. Run it in PowerShell from the kit's folder:

```powershell
.\lck.cmd wifi
```
