# Changelog

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](CHANGELOG.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](CHANGELOG.md)

All notable changes to this module are recorded here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the version numbers follow [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.2.0] - 2027-01-01

Results that say only what was really tested. No new command and nothing removed or renamed; two statuses can change for the same computer: `Get-CrashHistory` can answer `Unknown` where it said `Stable`, and steps of `Test-NetworkHealth` can be a `Warning` where they were a `Pass`.

### Added

- `Get-CrashHistory`: property `PeriodCovered`. When a log is empty or starts after the first day of the period, a line of `Reasons` says so, and the status is `Unknown` instead of `Stable`.
- `Get-CrashHistory`: a restart after the power button was held down is told apart from a power loss.
- `Test-NetworkHealth`: each DNS server of the adapter is asked directly once the name is resolved. A silent server makes step 5 a `Warning` that names it, and adds several seconds to the test.
- Private helpers `Get-EventLogStart` (date of the oldest event of a log), `Test-DnsServer` (does this server answer?) and `Test-PathWithoutLink` (is there a junction between a file and its root folder?).
- Documentation: *Previous · Contents · Next* links at the end of the eight command reference pages, the architecture page and the examples page, in both languages, so the reference can be read in the order of the README table.
- CI: personal data workflow (`personal-data.yml`) that fails on an e-mail address outside the public contact and the example domains, on a mesh VPN address, or on a private pattern from the optional `PRIVATE_PATTERNS` secret, in any tracked file.

### Changed

- `Test-NetworkHealth`: without a failure, `Diagnosis` names the steps with a warning instead of saying that every layer answered. The HTML report and `examples/Get-TicketSummary.ps1` use the same wording.
- The sample report and its screenshots show the new wording.

### Fixed

- `Clear-TempFiles`: each file is checked again just before its removal. A file written since the scan, or a folder replaced by a junction while the confirmation was on the screen, is skipped.
- `Clear-TempFiles`: an old empty subfolder whose content changed recently is kept.
- `Test-NetworkHealth`: a default route without a next hop, as with some VPN connections, is no longer a gateway fault.
- `Test-NetworkHealth`: a name that does not exist is reported as a name problem, not as a fault of the DNS server.
- `Test-NetworkHealth -InterfaceAlias`: the Internet and port steps are no longer a `Pass` when Windows sends the traffic through another adapter.
- `Get-SystemReport`: a filler text such as `To be filled by O.E.M.` is no longer returned as a serial number.
- `Get-SystemReport` and `Get-DiskHealth`: percentages keep a dot on a French workstation, and a volume without a size says `size not reported` instead of `0 B`.
- `examples/Invoke-DiskSpaceTriage.ps1` refuses the cleanup when the counters of a drive show errors; `examples/Export-SoftwareInventory.ps1` warns instead of writing an empty file when no program matches.
- Documentation: the software list does not contain the Microsoft Store apps shown in *Installed apps*.

## [1.1.0] - 2026-12-16

Pending restart and crash history: two new read-only commands, in the shell and in the HTML report. Nothing that existed in 1.0.0 was removed or renamed.

### Added

- `Get-PendingReboot`: tells whether Windows is waiting for a restart, why, and since when the computer has been running. Reads four signals (Windows servicing, Windows Update, computer name change, file operations planned for the next start) and returns `Required`, `Possible`, `Unknown` or `NotRequired` with one line per reason. Read-only, never restarts the computer.
- Private helper `Get-RegistryKeyState`: presence of a registry key and one of its values, in the 64-bit view; a missing key is an answer, an unreadable key is an error.
- `examples/Get-TicketSummary.ps1` writes a `Restart` line with the status and the reasons.
- Reference page [docs/commands/Get-PendingReboot.md](docs/commands/Get-PendingReboot.md).
- `Get-CrashHistory`: summarizes the unexpected restarts and application crashes of the last days (`-Days`, 14 by default, up to 90). Reads events 41 and 6008 of the System log and events 1000 and 1002 of the Application log, shows the stop codes in hexadecimal, ranks the programs that crash or hang the most, and returns `Unstable`, `ApplicationIssues`, `Unknown` or `Stable` with one line per finding. Keeps only program names and versions, never the paths. Read-only, never clears a log.
- Private helper `Get-EventLogRecord`: events of one provider and one ID since a date; "no events" is an empty array, a log that cannot be opened is an error.
- `examples/Get-TicketSummary.ps1` writes a `Crashes` line with the status and the reasons.
- Reference page [docs/commands/Get-CrashHistory.md](docs/commands/Get-CrashHistory.md).
- `Export-HelpdeskReport`: two new sections, `Restart` (from `Get-PendingReboot`: reasons, the four signals, last boot and uptime) and `Crashes` (from `Get-CrashHistory` over 14 days: findings, the four checks, the programs that crash or hang the most and the 20 newest events). They are included by default and placed after the disk section.
- The sample report script and the screenshots show the two new sections; new screenshot `docs/images/report-crashes-dark.png`, rendered from fictitious data only.
- French version (`.fr.md`) of every document: README, architecture, the six command reference pages, examples, contributing guide and this changelog, with language buttons under each title and an at-a-glance table in the READMEs. The help in the shell stays in English.

### Changed

- `Export-HelpdeskReport` writes six sections by default instead of four. `-Section System, Network, Disk, Software` gives the previous report.
- Module manifest: version 1.1.0, and the description names the pending restart and the crash history.
- The report colours the new status words: `NotRequired`, `Stable` and `Clear` in green; `Required`, `Possible`, `ApplicationIssues`, `Pending` and `Found` in orange; `Unstable` in red.

## [1.0.0] - 2026-11-09

First stable version: the six commands are complete, documented in the shell and in the repository, and their names, parameters and output properties are now stable. A future change that breaks them will be a new major version.

### Added

- Complete `Get-Help` page for every public command: input and output types, notes on rights, scope and side effects, related commands, and a first link to the reference page so `Get-Help <command> -Online` opens it.
- Conceptual help topic `about_HelpdeskToolkit` (`Get-Help about_HelpdeskToolkit`): the commands, what each one changes, privacy, the order of a typical ticket and execution policy notes.
- [examples](examples/README.md) folder: `Get-TicketSummary.ps1` (a few lines for the ticket notes, without serial number or addresses), `Invoke-DiskSpaceTriage.ps1` (disk health, cleanup preview, cleanup only with `-Clean`), `Export-SoftwareInventory.ps1` (CSV for Excel) and `New-SampleReport.ps1` (the HTML report built from fictitious results).
- Screenshots of the sample report in the dark and light themes, generated from fictitious data only.
- Pester tests that require the complete help of every public command, the about topic, and the help, `-WhatIf` and no-overwrite behaviour of the example scripts. PSScriptAnalyzer also checks the examples.
- `ReleaseNotes` link in the module manifest.

### Fixed

- `Get-Help .\Invoke-Tests.ps1` showed only the syntax: the help block touched the `#Requires` line, so PowerShell did not read it as help.

### Changed

- Contributing guide: the sections a help page must contain, and the rules for example scripts.

## [0.6.0] - 2026-11-08

HTML report for the ticket.

### Added

- `Export-HelpdeskReport`: runs `Get-SystemReport`, `Test-NetworkHealth`, `Get-DiskHealth` and `Get-InstalledSoftware` on the local computer and writes one self-contained HTML file: header with the computer, ticket number and time, one summary card per section coloured by status, then the details. Choose the sections with `-Section`; a section that fails is written as *Not collected* with the reason and a warning. Supports `-WhatIf` (collects and writes nothing) and `-Confirm`; an existing file is replaced only with `-Force`; `-PassThru` returns the file.
- Dark and light themes that follow the system, a theme switch without JavaScript, and a print layout on white paper. Every status colour has a contrast ratio of at least 4.5:1, checked by a test.
- Private helpers `ConvertTo-HtmlText` (invariant text, control characters removed, HTML-encoded), `Get-ReportStatusLevel` and `ConvertTo-StatusBadge` (one colour level for `Pass`, `OK` and `Healthy`), `ConvertTo-ReportTable` (encoded tables with badges and percentage bars), `Get-ReportStyleSheet` (embedded CSS) and `ConvertTo-ReportHtml` (the page, with a Content-Security-Policy that allows no script).
- Pester tests for the command with mocked diagnostics on `TestDrive`, and for each helper with fictitious results, including values that try to inject HTML.
- Reference page [docs/commands/Export-HelpdeskReport.md](docs/commands/Export-HelpdeskReport.md).

## [0.5.0] - 2026-11-07

Disk health and safe cleanup.

### Added

- `Get-DiskHealth`: free space of every local fixed volume against two thresholds (`-WarningPercent` 15 and `-CriticalPercent` 5 by default), health and operational status reported by every physical disk (`MSFT_PhysicalDisk`), and, in an elevated session, temperature, wear, power-on hours and uncorrected errors (`MSFT_StorageReliabilityCounter`). One overall status (`OK`, `Unknown`, `Warning`, `Critical`) and one line per issue.
- `Clear-TempFiles`: removes files older than `-OlderThanDays` (7 by default) from the temporary folder of the current user and, optionally, `C:\Windows\Temp`. Supports `-WhatIf` and `-Confirm` with a `High` impact, so it asks by default. Fixed locations only, five safety checks on the path, links never followed, files in use skipped and counted.
- Private helpers `ConvertFrom-StorageCode` (documented storage codes to text), `Get-StorageReliability` (reliability counters or nothing), `Get-TempFileCandidate` (folder walk that never enters a link) and `Get-TempLocation` (the fixed cleanup folders).
- Default console views for disk health results, volumes, physical disks and cleanup results.
- Pester tests for both commands and the four helpers; the cleanup tests remove real files in Pester's `TestDrive` only.
- Reference pages [docs/commands/Get-DiskHealth.md](docs/commands/Get-DiskHealth.md) and [docs/commands/Clear-TempFiles.md](docs/commands/Clear-TempFiles.md).

## [0.4.0] - 2026-11-06

Software inventory.

### Added

- `Get-InstalledSoftware`: programs of the local computer read from the 64-bit, 32-bit (`WOW6432Node`) and current user uninstall keys, never from `Win32_Product`. Name, version, publisher, install date, scope, architecture, estimated size, MSI product code and uninstall commands in flat objects ready for `Export-Csv`. Filters by display name with wildcards and by scope; system components and updates are hidden like in Programs and Features unless `-IncludeHidden` is used.
- Private helper `Get-UninstallRegistryEntry`: reads an uninstall key in an explicit 64-bit or 32-bit registry view, so a 32-bit PowerShell is not redirected.
- Private helper `ConvertTo-InstallDate`: reads install dates such as `20260115` or `1/15/2026` with the invariant culture.
- Default console view for installed software.
- Pester tests for `Get-InstalledSoftware` with mocked registry lists, for `Get-UninstallRegistryEntry` against Pester's `TestRegistry:` drive, and for `ConvertTo-InstallDate`.
- Reference page [docs/commands/Get-InstalledSoftware.md](docs/commands/Get-InstalledSoftware.md).

### Fixed

- The PSScriptAnalyzer job of the CI failed on five findings in the test files (fictitious computer names and `New-Fake*` fixtures). The two rules are now excluded for the tests only, with the reason in `Tests/PSScriptAnalyzerSettings.psd1`.

### Changed

- GitHub Actions use `actions/checkout@v5` and `actions/upload-artifact@v5`, which run on Node.js 24.

## [0.3.0] - 2026-11-05

Network diagnosis.

### Added

- `Test-NetworkHealth`: the six steps of the network troubleshooting runbook on the local computer (link, IPv4 address or APIPA, default gateway, public IP address, DNS resolution, TCP port of a service). Returns the status of each step (`Pass`, `Warning`, `Fail`, `Skipped`), the first step that failed and a diagnosis. A ping that fails while a higher test succeeds is a `Warning`, not a failure.
- Private helpers `Test-IcmpEcho` (.NET `Ping` class) and `Test-TcpPort` (.NET `TcpClient` with a timeout), identical in Windows PowerShell 5.1 and PowerShell 7.
- Default console views for network health results and their checks.
- Pester tests for `Test-NetworkHealth` with a mocked network stack, and loopback tests for the two helpers.
- Reference page [docs/commands/Test-NetworkHealth.md](docs/commands/Test-NetworkHealth.md).

## [0.2.0] - 2026-11-04

First public command.

### Added

- `Get-SystemReport`: Windows edition, version and build, manufacturer, model, serial number, firmware version, processors, memory, local fixed disks, last boot time and uptime, read from five CIM classes. Works on the local computer without WinRM and on remote computers through WinRM; an unreachable computer is reported as a non-terminating error.
- Private helper `Format-Uptime`: short uptime text such as `12d 4h 7m`.
- `HelpdeskToolkit.Types.ps1xml`: short default console view for system reports and disks.
- Pester tests for `Get-SystemReport` with mocked CIM classes, and for `Format-Uptime`.
- Reference page [docs/commands/Get-SystemReport.md](docs/commands/Get-SystemReport.md).

### Changed

- Author name in the license, manifest and README is now `bazeeza`.
- Type files are checked out with CRLF and tested as valid XML.

## [0.1.0] - 2026-11-03

First skeleton of the module: structure, tests and CI, no public command yet.

### Added

- Module manifest and root module that loads `Private` then `Public` and exports only the public commands.
- Private helper `Format-ByteSize`: readable sizes in binary units with a dot as decimal separator on every workstation.
- Pester 5 tests: manifest, exported commands, help of every public command, file encoding and syntax, `Format-ByteSize`.
- `Invoke-Tests.ps1`: PSScriptAnalyzer and Pester with the same settings on a workstation and in the CI.
- GitHub Actions: PSScriptAnalyzer on Linux, Pester on Windows PowerShell 5.1 and PowerShell 7, Markdown lint and relative link check.
- Documentation: README, architecture and design decisions, contributing guide, MIT license.
