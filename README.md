# Lenovo Smart Clock to Home Assistant kiosk, on Windows

Turn a **Lenovo Smart Clock (1st gen, CD-24501F)** into a Home Assistant display, step by step, from a Windows PC.

This is a small Windows kit around
[TRusselo/lenovo-clock-ha-kiosk](https://github.com/TRusselo/lenovo-clock-ha-kiosk), which does the real work.
The kit pins the versions that worked for me, installs the USB drivers, and adds a few safety checks. The clock ends
up running [Kiosk Satellite](https://github.com/jxlarrea/kiosk-satellite), with Google Assistant, Cast and Google's
updates switched off.

> [!CAUTION]
> **This can brick your clock.** It unlocks the bootloader, overwrites the system and roots the device. There is no
> warranty and no support. Do not start the conversion without a checked backup in two places.

**Tested once:** one CD-24501F, on a Windows 11 desktop PC, in December 2026. The kit's scripts are cleaned-up
versions of the ones used for that conversion. Restoring a backup has not been tested.

## What you need

- Lenovo Smart Clock **CD-24501F** (see the label underneath). The Smart Clock 2 and the Essential do **not** work.
- Its round power supply. The clock does not run on USB power.
- A short, straight-through **USB A-to-A cable**, plugged directly into the PC, without a hub.
- A real PC with 64-bit Windows 10 or 11 (Intel or AMD), 20 GB free, and a folder path **without spaces**. Avoid
  virtual machines: USB passthrough [failed for me](docs/TROUBLESHOOTING.md#the-connection-drops-in-a-virtual-machine).
- The clock already set up on your Wi-Fi, or your Wi-Fi name and password. The PC must be able to reach the clock
  on that network, so do not use a guest network.
- Home Assistant.
- About 1.5 hours, mostly waiting.

Turn off sleep and hibernation on the PC until you are done.

## The two button modes

The screen stays **dark** in both modes. That is normal. For both: unplug the clock's power, hold the buttons, then
plug the power back in while you keep holding.

| Mode | Used for | Hold | How long |
|---|---|---|---|
| **BROM** | Backup | VOLUME UP **and** VOLUME DOWN | About 5 seconds, then let go |
| **Fastboot** | Unlocking and flashing | **Only** VOLUME UP | 10 to 15 seconds, even if "BROM" shows up on the way |

The tool itself says to hold only VOLUME UP for BROM mode. Holding both buttons is what worked here. If you see the
Lenovo logo or the clock face, the clock is starting normally: unplug it and try again.

## Steps

### 1. Set up the PC

Download this repository, unpack it to a folder such as `C:\SmartClock`, and run **`0-Setup.cmd`**. Confirm the
Windows prompt for UsbDk.

**Restart Windows** if the script tells you to. Without the restart, UsbDk may be installed but unable to see any
USB device.

### 2. Start the driver watcher

Run **`1-Driver-Watcher.cmd`** and confirm the administrator prompt. Keep the window open until the end. It gives
the clock Google's signed USB driver as soon as it needs one, so you do not have to use Device Manager or Zadig.

### 3. Back up the clock

Run **`2-Backup.cmd`**. When it says `DO THIS ON THE CLOCK`, put the clock in **BROM mode**. Then do not touch
anything until it is finished. It took about 31 minutes here; slower USB modes can take up to 3 hours.

The backup only reads. While it runs, the watcher may say `no clock visible on USB`. That is fine.

When it is done, **copy `data\backup\clock.zip` to a second place**, off this PC. Unplug the clock's power and plug
it back in without holding a button.

> [!WARNING]
> The backup contains your **Wi-Fi password** and keys that are unique to your clock. Never upload or share it.

### 4. Convert the clock

Run **`3-Convert.cmd`**. It first compares your two backup copies and asks you to type `CONVERT`. From then on the
clock is changed. The window guides you through these steps:

1. **Wi-Fi question.** Answer `YES` only if the clock was on your current Wi-Fi *when you made the backup*.
   Otherwise answer `NO` and type in the Wi-Fi details when asked.
2. **Fastboot mode.** As soon as the clock is found, it is unlocked without another question. This wipes its user
   data, which is rebuilt from the backup. Leave everything plugged in.
3. **Normal start.** When asked, unplug the power, wait 3 seconds and plug it back in without holding a button.
4. **IP address.** Type in the clock's address. You find it at the top of Google's setup screen, on the clock under
   *Settings > About device*, or in your router.
5. **Fastboot mode again**, to install Magisk (root), followed by another normal start.
6. **Magisk on the clock.** Tap **OK** if it asks for additional setup and let the clock restart. Then open the
   **Superuser** tab (the shield), tap **+**, tick **Shell**, and go back. Press Enter on the PC. Stay out of the
   *Modules* tab: there is no way back from its file picker.
7. **Volume buttons and time zone.** Press each button once when asked, then confirm the time zone.
8. **Kiosk Satellite.** Open `http://<clock-ip>:2324` on your PC and enter the name, an admin password, your Home
   Assistant login and your dashboard. Press **Finish**, then turn on **Act as the home screen** in the settings.
   Press Enter on the PC.

If something stops, run the same script again. It continues where it left off.

### 5. Add it to Home Assistant

The clock should show up under **Settings > Devices & services**. If not, add the **ESPHome** integration with the
clock's IP address and port `6053`. Give the clock a fixed address in your router.

### 6. Clean up

- Delete `data\work`. It holds your Wi-Fi password and takes up about 8 GB.
- Keep both copies of `clock.zip`. They are the only way back to the original software.
- Close the watcher window. You can uninstall *UsbDk Runtime Libraries* in the Windows settings.

## Security

After the conversion, the clock is **rooted**, its bootloader stays unlocked, and network debugging (ADB, port 5555)
stays on. ADB accepts only authorized keys, such as the one from the PC you used. Keep the clock on a network you
trust and never expose it to the internet.

## Going back to the original software

The upstream tool can write the backup back to the same clock. **I have not tested this.** Start the driver watcher,
then run this in PowerShell from the kit's folder:

```powershell
.\lck.cmd restore
```

It does not lock the bootloader again.

## What this kit changes

- The upstream tool is pinned to commit `591832b`.
- `0-Setup.cmd` removes two optional plugins from the conversion: **Casting Helper** (can fall back to a download
  without a checksum) and **Lenovo Clock Touch** (gets permanent root access). To keep both, run
  `0-Setup.cmd -KeepPlugins` for the first setup.
- The backup starts only if UsbDk can really list USB devices.
- The conversion starts only if a second, identical copy of the backup exists.

No third-party programs are stored in this repository. The setup downloads them from their official sources; see
[THIRD-PARTY.md](THIRD-PARTY.md).

## Problems?

See [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md).

## Credits

All credit for the conversion goes to [TRusselo](https://github.com/TRusselo/lenovo-clock-ha-kiosk) and the projects
it builds on, including [mtkclient](https://github.com/bkerler/mtkclient),
[Kiosk Satellite](https://github.com/jxlarrea/kiosk-satellite) and [Magisk](https://github.com/topjohnwu/Magisk).
Not affiliated with Lenovo or Google. Scripts and text were written with the help of AI (Claude).
