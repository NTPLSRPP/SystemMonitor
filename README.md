# SystemMonitor — Pock Widget

A lightweight system monitor widget for [Pock](https://github.com/pock/pock) that displays real-time stats in your MacBook's Touch Bar.

## Features

- **CPU usage** — live percentage with color-coded progress bar
- **Memory usage** — active + wired RAM in GB
- **CPU temperature** — reads directly from SMC (works on Intel & Apple Silicon)
- **Disk free space** — available space on your main volume
- **Network download/upload speed** — live KB/s or MB/s
- Fully **customizable** — enable/disable each metric from Pock's Widgets Manager
- **Auto-resizes** — adds columns as you enable more metrics (2 metrics per column)
- Bars turn **green → yellow → red** as usage increases
- Updates every **2 seconds**

## Preview

```
CPU ████░░ 21%  |  MEM ██████░ 6.0G
TMP ███░░░ 58°  |  DSK ████░░ 234G
```

## Requirements

- macOS 10.15 or later
- [Pock](https://github.com/NTPLSRPP/pock) (use this fork for sleep/wake fix)

## Installation

1. Download `SystemMonitor.pock.zip` from [Releases](../../releases)
2. Unzip it
3. Double-click `SystemMonitor.pock` — Pock will install it automatically

   Or manually: open Pock → menu bar icon → **Widgets Manager** → **Install widget** → select the file

## Customization

1. Open Pock → menu bar icon → **Widgets Manager**
2. Select **SystemMonitor** from the list
3. Check/uncheck the metrics you want to display

## Build from source

```bash
git clone https://github.com/NTPLSRPP/SystemMonitor.git
cd SystemMonitor
pod install
open SystemMonitor.xcworkspace
```

Build with `Cmd+B` in Xcode. The `.pock` file will be in `DerivedData/.../Build/Products/Debug/`.

## Notes

- **CPU temperature** reads from the SMC. If your Mac's SMC keys aren't supported, it will show `N/A`. Tested on Apple Silicon (M-series) and Intel Macs.
- **Network speed** shows combined traffic across all interfaces.
- **Disk** shows free space (not used), so the bar fills as disk fills up.

## Credits

Built on top of [PockKit](https://github.com/pock/pockkit) by Pierluigi Galdi.
Uses the sleep/wake fix from [NTPLSRPP/pock](https://github.com/NTPLSRPP/pock).

## License

MIT
