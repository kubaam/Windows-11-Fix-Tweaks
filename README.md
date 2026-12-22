# Windows 11 Fix & Tweaks

One batch file that repairs, tweaks, debloats and hardens Windows 10 and 11 from a text menu, for home users and technicians who want to read a script before they run it.

[![License: MIT](https://img.shields.io/github/license/kubaam/Windows-11-Fix-Tweaks)](LICENSE)
[![Stars](https://img.shields.io/github/stars/kubaam/Windows-11-Fix-Tweaks)](https://github.com/kubaam/Windows-11-Fix-Tweaks/stargazers)
[![Latest release](https://img.shields.io/github/v/release/kubaam/Windows-11-Fix-Tweaks)](https://github.com/kubaam/Windows-11-Fix-Tweaks/releases/latest)
[![CI](https://github.com/kubaam/Windows-11-Fix-Tweaks/actions/workflows/ci.yml/badge.svg)](https://github.com/kubaam/Windows-11-Fix-Tweaks/actions/workflows/ci.yml)

It runs system file repair (DISM and SFC), resets Windows Update, turns off telemetry and Start menu web search, and removes preinstalled apps. It uses only tools that ship with Windows and writes a log of what it ran.

> **Before you start:** this script changes registry values, services and boot settings. Say **Y** to the restore point and the registry backup it offers at launch, and try it on a non-critical PC first. See [What changes and how to undo it](#what-changes-and-how-to-undo-it).

## Quick start

1. Download [`Win11_AllInOneTweaks.bat`](https://github.com/kubaam/Windows-11-Fix-Tweaks/releases/latest/download/Win11_AllInOneTweaks.bat) from the latest release.
2. Right-click it and choose **Run as administrator**.
3. Answer **Y** to the System Restore Point and to the full registry backup.
4. Pick a menu number. In most sections you then choose **I** to confirm changes one by one or **A** to apply them all.
5. Reboot (option 18) when you are done.

Or, from PowerShell, download the current `main` version and open it elevated:

```powershell
irm https://raw.githubusercontent.com/kubaam/Windows-11-Fix-Tweaks/main/Win11_AllInOneTweaks.bat -OutFile "$env:TEMP\Win11_Tweaks.bat"; Start-Process cmd -ArgumentList "/c `"$env:TEMP\Win11_Tweaks.bat`"" -Verb RunAs
```

**Option 1 applies everything without asking again.** It also uninstalls OneDrive, turns off hibernation and the notification center, and resets the network stack, which clears static IP settings. If you want to keep any of those, run sections 5, 6, 7, 9 and 10 one at a time instead.

## Menu

| # | Section | What it does |
|---|---|---|
| 1 | Apply ALL recommended | Runs 5, 6, 7, 9, 10, 11 and 12 without prompts |
| 2 | System integrity | `DISM /ScanHealth`, `/CheckHealth`, `/RestoreHealth`, then `sfc /scannow` |
| 3 | Reset Windows Update | Stops the update services, renames `SoftwareDistribution` and `catroot2`, starts the services again |
| 4 | Repair Microsoft Store | Meant to re-register the Store and built-in apps; [currently broken](#known-issues) |
| 5 | Performance | Startup delay off, shorter shutdown timeouts, faster menus, multimedia and network throttling values, optional boot timer change |
| 6 | Visual effects | "Best performance" profile, optional `UserPreferencesMask` |
| 7 | Privacy and hardening | Turns off telemetry (policy), Cortana, web and Bing search, location, tips and suggested apps; disables the `DiagTrack` and `dmwappushservice` services |
| 8 | Remove preinstalled apps | Removes apps for all users, including Xbox, Phone Link, Bing apps, Office Hub, People, Solitaire, Skype, Get Help, Media Player and Movies & TV |
| 9 | Explorer | Opens to This PC, consumer features off |
| 10 | Advanced | TSC sync policy, classic F8 boot menu, graphics preemption off, large system cache, MMCSS service off, foreground priority, `TcpAckFrequency` per network interface |
| 11 | Network reset | TCP/IP and Winsock reset, DNS flush, IP release and renew |
| 12 | Additional | Hibernation off, Ultimate Performance plan, OneDrive uninstall, notification center off; asks about IPv6, search indexing, temp files and event logs only in **I** mode |
| 13 | Optional extras | GodMode folder, error reporting off, AutoPlay off, Sticky/Filter/Toggle Keys popups off, fewer Explorer sidebar entries |
| 14 | Maintenance | Clear temp files and Prefetch, or reset the network stack |
| 15 | Revert boot timers | Deletes the four `bcdedit` timer values |
| 16 / 17 | Backups | System Restore Point / full registry export |
| 18 / 19 | Reboot / Exit | Reboots after 5 seconds / closes the script |

## What changes and how to undo it

The broadest undo is the restore point: press Win+R, run `rstrui`, and pick `W_Optimizer_Restore`. For single changes, use an elevated Command Prompt:

| Change (menu option) | Undo |
|---|---|
| Registry values set by most tweaks | Import the matching `.reg` file from `%TEMP%\W_Tweaks_Backups`. This restores old values but does not delete values the script added |
| Boot timers (5, 10) | Menu option 15 |
| Classic F8 boot menu (10) | `bcdedit /set bootmenupolicy standard` |
| Telemetry services (7) | `sc config DiagTrack start= auto` and `sc config dmwappushservice start= demand` |
| MMCSS service (10) | `reg add "HKLM\SYSTEM\CurrentControlSet\Services\MMCSS" /v Start /t REG_DWORD /d 2 /f`, then reboot |
| `TcpAckFrequency` (10) | Not backed up per key. Delete the value under each `Tcpip\Parameters\Interfaces` subkey |
| Hibernation, power plan (12) | `powercfg /h on` and `powercfg /setactive SCHEME_BALANCED` |
| Search indexing (12) | `sc config WSearch start= delayed-auto` |
| OneDrive (12), removed apps (8) | Reinstall from Microsoft or the Microsoft Store |
| Deleted temp files and event logs (12, 14) | Cannot be undone |

**Copy the backups somewhere safe.** `%TEMP%\W_Tweaks_Backups` is inside the temp folder, so the script's own temp cleanup (12 and 14) deletes the files in it. The full backup from option 17 goes to `Documents\RegistryBackup_<timestamp>` and is not affected.

## How it works

Most registry changes go through one routine, `SafeRegAdd`. It shows the current value, asks first in **I** mode, exports the key to a `.reg` file, writes the new value and logs the result. Services, boot settings and network commands are run directly and logged. The log path, `%TEMP%\W_Tweaks_<random>.log`, is shown at launch.

## Requirements

- Windows 10 (build 19041 or later) or Windows 11 22H2 or later; see [SECURITY.md](SECURITY.md). The script does not block older builds.
- An administrator account. The script stops if it is not elevated.

## Known issues

- **Option 4 closes the script** without repairing the Store, because of a quoting error. Run `wsreset.exe`, or repair Microsoft Store from Windows Settings, instead.
- **Option 3 needs mode A.** In **I** mode most of the service commands receive a stray `^`, so the update folders can stay locked.
- Option 10 turns off MMCSS, the service that uses the multimedia and game values set by option 5.
- On Home and Pro editions, Windows treats the telemetry policy value `0` as "required data only", not fully off.
- Removed apps can come back after a Windows feature update.
- CI only checks that the script exists and is not truncated. It does not run the tweaks.

## Contributing

Issues and pull requests are welcome; see [CONTRIBUTING.md](CONTRIBUTING.md) and the [Code of Conduct](CODE_OF_CONDUCT.md). Report vulnerabilities through [SECURITY.md](SECURITY.md).

## License

[MIT](LICENSE)
