# PC Info

PC Info is a portable Windows terminal project that uses **Fastfetch** for a clean overview and built-in Windows PowerShell diagnostics for detailed hardware information. It is ready to publish as a GitHub repository and has no paid or Python package dependencies.

The [`screenshots/`](screenshots/) folder is included for a future GitHub preview image. Add `preview.png` there when you have run the project on your own PC.

## What it shows

| Section | Information |
| --- | --- |
| Fastfetch home screen | OS, device, kernel, uptime, CPU, GPU, RAM, disks, IP, display, battery and locale |
| CPU | model, vendor, architecture, core/thread count, clocks, load, L2/L3 cache |
| GPU | adapters, reported VRAM, driver version/date, active display mode |
| RAM | total/in-use/available memory and detected module capacity, speed, vendor and part number |
| Storage | physical-drive type, bus, size, health, serial number and logical-volume space |
| Network | physical adapters, status, speed, MAC, IPv4, gateway and DNS |
| Windows / firmware | Windows edition/build/install date, BIOS and motherboard information |
| Battery | charge, charging state, estimated runtime, voltage and wear when the driver exposes it |
| Monitors | EDID monitor names, vendor code, serial number and active display modes |

## Requirements

- Windows 10 or Windows 11
- Windows PowerShell 5.1 or newer (already included with supported Windows versions)
- Internet access the first time Fastfetch needs to be installed
- **Fastfetch installed and available in `PATH`** (the launcher can install it automatically)

Fastfetch is required. When `PC-Info.bat` cannot find it, it runs the official Fastfetch Windows installation command through Windows Package Manager (`winget install fastfetch`), then checks `PATH` again and starts PC Info MAX. The install may take a minute on the first run.

If `winget` is not installed or the installation fails, the launcher explains what happened and leaves the system unchanged. In that case, install Fastfetch from its official release or a package manager, add the executable's folder to `PATH`, open a new terminal, and verify it:

```powershell
fastfetch --version
```

The extended sections use only PowerShell commands and standard Windows CIM/WMI data. You do not need `pip`, Python, an account, or paid software.

## Start

1. Download or clone this repository.
2. Double-click [`PC-Info.bat`](PC-Info.bat).
3. If needed, let `winget` install Fastfetch on the first run.
4. Choose a numbered section from the menu.

You can also start it from Command Prompt:

```bat
PC-Info.bat
```

## Project layout

```text
PC-Info/
├── PC-Info.bat        # Windows launcher and Fastfetch availability check
├── config.jsonc           # Fastfetch home-screen configuration
├── scripts/
│   └── pc-info.ps1    # Detailed Windows diagnostics and menu
└── screenshots/           # Add a preview.png for the GitHub README
```

## Customize Fastfetch

Edit [`config.jsonc`](config.jsonc) to change Fastfetch colors or modules. The project disables the small Fastfetch logo by default because some standard `cmd.exe` fonts render its Unicode/Nerd Font symbols incorrectly. The launcher always loads this project-local config, so it will not change your global Fastfetch settings.

## Data availability notes

Windows and hardware drivers do not expose every value consistently. In particular, live GPU temperature, live GPU usage/clocks, disk temperature/SMART details, monitor refresh rate per panel and battery wear can be unavailable. PC Info MAX labels those values instead of guessing; vendor utilities can provide additional sensor-level data.

Some values, such as BIOS serial numbers or network details, may be sensitive. Do not publish screenshots containing them unless you have reviewed them first.

## Security

The launcher runs the included PowerShell script in a single process with an execution-policy bypass so the project can start on standard Windows setups. If Fastfetch is missing, it downloads and installs that program through `winget`; otherwise, it does not download anything, modify system settings, or send data over the network. Review [`scripts/pc-info-max.ps1`](scripts/pc-info-max.ps1) and [`PC-Info-MAX.bat`](PC-Info-MAX.bat) before running them if desired.

## License

MIT. See [LICENSE](LICENSE).

Fastfetch is a separate project with its own license; install it from the [official Fastfetch repository](https://github.com/fastfetch-cli/fastfetch).
