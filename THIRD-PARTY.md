# Third-party software

Nothing listed here is stored in this repository. `0-Setup.cmd` downloads these files:

| Software | Version | Source | How it is checked |
|---|---|---|---|
| lenovo-clock-ha-kiosk (MIT) | commit `591832b` | [GitHub](https://github.com/TRusselo/lenovo-clock-ha-kiosk) | Pinned commit |
| uv | 0.11.7 | [GitHub](https://github.com/astral-sh/uv) | SHA-256 |
| UsbDk | 1.0.22 | [GitHub](https://github.com/daynix/UsbDk) | SHA-256 |
| Google USB Driver | r13 | [Google](https://developer.android.com/studio/run/win-usb) | Google's signature and SHA-256 of the `.inf` |
| Python and its packages | 3.12 | Through uv | By uv |

By downloading the Google USB Driver you accept Google's license terms.

The upstream tool then downloads what it needs for the clock, such as mtkclient, Android platform-tools, Magisk and
Kiosk Satellite. The list is in `tool\manifest.json`. Each project has its own license.
