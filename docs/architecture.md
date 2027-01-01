# Module architecture

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](architecture.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](architecture.md)

This page explains how `HelpdeskToolkit` is organized, how PowerShell loads it, and why each design choice was made.

> [!NOTE]
> **Key points**
>
> - One function per file: `Public` holds the exported commands, `Private` the helpers that are never exported.
> - The root module dot-sources `Private`, then `Public`, and exports only the `Public` names, which the manifest lists in `FunctionsToExport`.
> - Windows PowerShell 5.1 is the minimum, source files are ASCII, and the CI runs the tests in both 5.1 and 7.
> - Diagnostic commands only read; `Clear-TempFiles` and `Export-HelpdeskReport` support `-WhatIf` and `-Confirm`.
> - Commands return objects; `Export-HelpdeskReport` collects them and `ConvertTo-ReportHtml` renders the HTML page.

## Folder layout

```text
helpdesk-toolkit/
├── HelpdeskToolkit/              The module itself (the folder you copy to a workstation)
│   ├── HelpdeskToolkit.psd1      Manifest: version, minimum PowerShell version, exported commands
│   ├── HelpdeskToolkit.psm1      Root module: loads Private, then Public, exports Public
│   ├── HelpdeskToolkit.Types.ps1xml  Default console view of the report objects
│   ├── Public/                   One exported command per file, file name = command name
│   └── Private/                  Internal helpers, never exported (ConvertFrom-StorageCode, ConvertTo-InstallDate,
│                                 Format-ByteSize, Format-Uptime, Get-EventLogRecord, Get-EventLogStart, Get-RegistryKeyState,
│                                 Get-StorageReliability, Get-TempFileCandidate, Get-TempLocation, Get-UninstallRegistryEntry,
│                                 Test-DnsServer, Test-IcmpEcho, Test-PathWithoutLink, Test-TcpPort)
│                                 and the HTML report builders (ConvertTo-HtmlText, ConvertTo-ReportHtml,
│                                 ConvertTo-ReportTable, ConvertTo-StatusBadge, Get-ReportStatusLevel, Get-ReportStyleSheet)
├── Tests/
│   ├── Module.Tests.ps1          Rules every command must follow (help, verb, encoding...)
│   ├── Private/                  One test file per private helper
│   ├── Public/                   One test file per public command
│   └── PSScriptAnalyzerSettings.psd1
├── docs/                         This documentation
│   └── commands/                 One reference page per public command
├── Invoke-Tests.ps1              Same checks on a workstation and in GitHub Actions
└── PSScriptAnalyzerSettings.psd1 Analyzer rules for the module
```

## How the module loads

```mermaid
sequenceDiagram
    participant T as Technician
    participant PS as PowerShell
    participant M as HelpdeskToolkit.psm1
    T->>PS: Import-Module HelpdeskToolkit
    PS->>PS: Read the manifest - check version 5.1 or later
    PS->>M: Run the root module
    M->>M: Dot-source every file in Private
    M->>M: Dot-source every file in Public
    M->>PS: Export-ModuleMember - Public names only
    PS-->>T: Public commands available, helpers hidden
```

A file that fails to load stops the import with its name in the error message, instead of leaving a half-loaded module.

## Design decisions

| Decision | Why |
|---|---|
| **One function per file** | A change to one command touches one file, so a pull request is easy to review and the history of each command stays readable. |
| **Public and Private folders** | Helpers such as `Format-ByteSize` can change freely without breaking scripts that use the module, because nobody outside the module can call them. |
| **Explicit `FunctionsToExport` list** | PowerShell finds the commands without loading the module (command discovery), and a wildcard cannot export a helper by mistake. A test fails if the list and the `Public` folder disagree. |
| **Windows PowerShell 5.1 as the minimum** | It is installed on every Windows 10 and Windows 11 workstation. A help desk tool cannot require installing PowerShell 7 first. The CI runs the tests in both 5.1 and 7. |
| **ASCII source files** | Windows PowerShell 5.1 reads a file without a byte order mark with the ANSI code page, so an accented letter or a dash copied from a web page becomes garbage or a syntax error. A test checks every file. |
| **Read-only by default** | Diagnostic commands only read. The only command that changes something, `Clear-TempFiles`, supports `-WhatIf` and `-Confirm` (see [below](#the-one-command-that-changes-the-computer)). `Export-HelpdeskReport` creates a new file, so it supports them too, and never replaces a file without `-Force`. |
| **Objects, not text** | Commands return objects. The technician can sort, filter, export to CSV or build the HTML report from the same data, without parsing text. |
| **Invariant formatting in reports** | Sizes and numbers use a dot as decimal separator on every workstation, so two reports from a French and an English computer can be compared. |
| **Raw value and readable text side by side** | `MemoryBytes` and `Memory`, `Uptime` and `UptimeText`: the number is for sorting and filtering, the text is for the ticket. |
| **CIM, not WMI cmdlets** | `Get-CimInstance` works in Windows PowerShell 5.1 and PowerShell 7; `Get-WmiObject` does not exist in PowerShell 7. Remote queries use WinRM instead of DCOM. |
| **Short default view, full object** | A types file chooses the properties shown in the console. Every property stays on the object for `Select-Object *`, CSV and the HTML report. |
| **One unreachable computer does not stop the others** | Remote failures are non-terminating errors that name the computer. `-ErrorAction Stop` restores the stop-at-first-error behaviour. |
| **Network tests through small .NET helpers** | `Test-IcmpEcho` (class `Ping`) and `Test-TcpPort` (class `TcpClient`) behave the same in 5.1 and 7 and stop after a short timeout. `Test-Connection` changed in PowerShell 7, and `Test-NetConnection` can wait about 20 seconds on a filtered port. Being private functions, they are also easy to mock in the tests. |
| **A diagnosis, not only a status** | `Test-NetworkHealth` returns the first layer that failed and what it means (`DHCP problem`, `DNS problem`...), the sentence a technician writes in the ticket. |
| **Registry read through an explicit view** | `Get-UninstallRegistryEntry` opens `HKLM` with `RegistryKey.OpenBaseKey` and the 64-bit or 32-bit view. The `HKLM:` drive would follow the registry redirector: in a 32-bit PowerShell, `HKLM:\SOFTWARE` silently shows `WOW6432Node`, and the 64-bit programs disappear from the list. |
| **Only the edge of the system is mocked** | Each command reaches Windows through a few calls (CIM classes, network cmdlets, one registry helper). The tests replace those calls with fictitious data and check everything else for real; the registry helper itself is tested against a temporary key in Pester's `TestRegistry:` drive. |
| **Culture-independent parsing** | Dates written as text by installers (`20260115`, `1/15/2026`) are parsed with the invariant culture, so a French-Canadian workstation gives the same date as an English one. A value that cannot be read stays empty instead of becoming a wrong date. |
| **Codes translated from the documentation, never guessed** | Storage classes return numbers (`MediaType = 4`). `ConvertFrom-StorageCode` translates them with the tables published by Microsoft and shows any other value as `Unknown (<code>)`. |
| **Missing data is said, not hidden** | Without elevation, Windows returns no disk reliability counters and no error. `Get-DiskHealth` sets `ReliabilityAvailable = False` instead of reporting zero errors that were never read, and its status is at least `Unknown` when no physical disk can be read. |
| **A missing key is not a refused access** | Windows signals some states by the mere presence of a key. `Get-RegistryKeyState` returns `Exists = False` for a missing key but throws for a key that cannot be read, so `Get-PendingReboot` says `Unknown` instead of announcing that nothing is pending. |
| **An empty log is not an unreadable log** | `Get-WinEvent` reports "no events" as an error, and can give the same answer for a log the user may not read. `Get-EventLogRecord` opens the log with `-ListLog` first, then turns only the "no events" error into an empty array, so `Get-CrashHistory` says `Unknown` instead of announcing a stable computer. |
| **A short log does not prove a quiet period** | An event log has a maximum size and can be cleared. `Get-EventLogStart` reads the date of the oldest event, and `Get-CrashHistory` says `Unknown` when a log starts after the first day of the period, with the date in the reasons. |
| **A success must come from the thing that is tested** | A resolved name can come from the cache while a DNS server is dead, and a ping from the named Wi-Fi adapter can leave by the cable. `Test-NetworkHealth` asks each DNS server directly and gives a `Warning`, not a `Pass`, when the default route belongs to another adapter. |
| **Collect, then render** | `Export-HelpdeskReport` only calls the public commands and writes the file; `ConvertTo-ReportHtml` only turns objects into HTML. The page can therefore be tested with fictitious results, and the commands keep returning objects instead of formatted text. |
| **Every value from the computer is untrusted** | Program names, labels and error messages are HTML-encoded in one place, `ConvertTo-HtmlText`, and the page forbids scripts with a Content-Security-Policy (see [below](#the-html-report)). |
| **Tests and examples use documentation values** | Fictitious computers (`PC-EXAMPLE01`), the address range `192.0.2.0/24` (RFC 5737) and the MAC block `00-00-5E-00-53-xx` (RFC 7042): no real serial number, address or host name ends up in the repository. |
| **Help lives next to the code** | A technician often has a shell and no browser. Each command carries its full help (`Get-Help -Full`), `about_HelpdeskToolkit` gives the overview, and the first `.LINK` points to the page in `docs/commands` for `Get-Help -Online`. Tests fail when a section is missing, so the help cannot fall behind the code. |
| **Screenshots come from a script** | The README screenshots are rendered from [`examples/New-SampleReport.ps1`](../examples/New-SampleReport.ps1), which feeds fictitious results to the same page builder. They can be generated again after any change to the report, and never show a real computer. |

## Commands

The module is built one command at a time, each with its tests and documentation. The [CHANGELOG](../CHANGELOG.md) records each release; version 1.0.0 fixes the names, parameters and output properties of the first six commands, and version 1.1.0 adds two commands without changing them. Version 1.2.0 adds no command: it corrects results that said more than what was tested, and adds the property `PeriodCovered` to `Get-CrashHistory`.

| Command | Purpose | Since |
|---|---|---|
| [`Get-SystemReport`](commands/Get-SystemReport.md) | Operating system, CPU, memory, disks, uptime and serial number in one object | Available (0.2.0) |
| [`Test-NetworkHealth`](commands/Test-NetworkHealth.md) | The steps of the network troubleshooting runbook, automated: adapter, IP address or APIPA, gateway, public IP, DNS, TCP port | Available (0.3.0) |
| [`Get-InstalledSoftware`](commands/Get-InstalledSoftware.md) | Installed programs read from the 64-bit, 32-bit and per-user uninstall keys, flat objects ready for CSV | Available (0.4.0) |
| [`Get-DiskHealth`](commands/Get-DiskHealth.md) | Free space of each volume against thresholds, health reported by each physical disk, one overall status and the issues | Available (0.5.0) |
| [`Clear-TempFiles`](commands/Clear-TempFiles.md) | Remove old temporary files with `-WhatIf` and `-Confirm`, fixed locations only, links never followed | Available (0.5.0) |
| [`Export-HelpdeskReport`](commands/Export-HelpdeskReport.md) | One self-contained HTML file that combines the diagnostics, for the ticket: four sections in 0.6.0, six since 1.1.0 (pending restart and crash history added) | Available (0.6.0) |
| [`Get-PendingReboot`](commands/Get-PendingReboot.md) | Four pending restart signals read from the registry, one overall status, the reasons and the uptime | Available (1.1.0) |
| [`Get-CrashHistory`](commands/Get-CrashHistory.md) | Unexpected restarts with their stop codes, application crashes and hangs read from the System and Application logs, the most affected programs and the reasons | Available (1.1.0) |

`Test-NetworkHealth` follows the layer-by-layer method of the [Network Troubleshooting runbook](https://github.com/Bazeeza/Technical-Runbooks/blob/main/04-Network-Troubleshooting/README.md) of the Technical Runbooks repository.

### Why the registry and not `Win32_Product`

`Get-InstalledSoftware` reads the uninstall keys of the registry. Querying the WMI class `Win32_Product` looks simpler but makes Windows Installer enumerate every MSI package and start a consistency check that can **reconfigure installed applications** (event 1035 in the Application log) and slow the computer down. A diagnostic tool must never change the computer it diagnoses. A Pester test checks that the command never calls `Get-CimInstance`; details in [the command page](commands/Get-InstalledSoftware.md#design-choices).

### The one command that changes the computer

`Clear-TempFiles` removes files, so it follows the PowerShell convention for commands that change the system and adds its own guards:

| Guard | How |
|---|---|
| Preview | `SupportsShouldProcess`: `-WhatIf` lists the number of files and the space it would free, and removes nothing. |
| Confirmation by default | `ConfirmImpact = 'High'` equals the default `$ConfirmPreference`, so PowerShell asks before each location. `-Confirm:$false` is an explicit choice, for scripts. |
| No free path | Two fixed locations (`User`, `Windows`) resolved by a private helper. The resolved path must also pass five checks: absolute, not a drive root, not a system or profile folder, inside a `Temp` folder, existing. |
| No link followed | The folder walk checks the `ReparsePoint` attribute and never enters a junction or a symbolic link. |
| Second check before each removal | The list can be old when the technician confirms. `Clear-TempFiles` reads the dates again just before each removal, and `Test-PathWithoutLink` checks that no folder of the path became a junction. |
| Recent and busy files kept | Only files created and written before the age limit are removed; a file in use is skipped and counted. |

Its tests create real files in Pester's `TestDrive` and check each guard, including a junction that points to a folder outside the temporary folder. Details in [the command page](commands/Clear-TempFiles.md#design-choices).

### The HTML report

`Export-HelpdeskReport` is built from small private functions, each tested on its own:

```mermaid
flowchart TB
    EXP["Export-HelpdeskReport<br/>collect and write"] --> PAGE["ConvertTo-ReportHtml<br/>page and sections"]
    PAGE --> TABLE["ConvertTo-ReportTable<br/>rows, badges, bars"]
    PAGE --> CSS["Get-ReportStyleSheet<br/>themes and print"]
    TABLE --> BADGE["ConvertTo-StatusBadge"]
    BADGE --> LEVEL["Get-ReportStatusLevel<br/>ok, warn, crit, muted"]
    PAGE --> TEXT["ConvertTo-HtmlText<br/>invariant text, encoded"]
    TABLE --> TEXT
    BADGE --> TEXT

    classDef pub fill:#070d1c,stroke:#c792ea,color:#ffffff
    classDef build fill:#070d1c,stroke:#2b9dff,color:#ffffff
    classDef safe fill:#070d1c,stroke:#3fe0a0,color:#ffffff
    class EXP pub
    class PAGE,TABLE,CSS,BADGE,LEVEL build
    class TEXT safe
```

| Concern | How it is handled |
|---|---|
| Injection | Every value goes through `ConvertTo-HtmlText` (`WebUtility.HtmlEncode`), table class names are validated, and the page declares `default-src 'none'; style-src 'unsafe-inline'`, so a browser runs no script even if one slipped through. |
| Invalid characters | Control characters are removed before encoding: a real uninstall entry ended with a NUL character, which is invalid in HTML. |
| One status vocabulary | `Pass`, `OK` and `Healthy` mean the same thing in different commands. `Get-ReportStatusLevel` maps them to four colour levels; an unknown word is never shown as healthy. The words of `Get-PendingReboot` and `Get-CrashHistory` join the same levels: `NotRequired`, `Stable` and `Clear` are green, `Required`, `Possible`, `ApplicationIssues`, `Pending` and `Found` orange, `Unstable` red. |
| Long event lists | The crash history section shows the 20 newest events and says how many there are in total; the counts and the most frequent programs sum up the rest. |
| Colour is not the only signal | Each badge writes its word, so the report reads in black and white and with a screen reader. A test computes the WCAG contrast ratio of every status colour in both themes. |
| Self-contained | The CSS is embedded and nothing is loaded from outside: the file opens offline, from a ticket or an e-mail. |
| Missing data | A section that failed is written as *Not collected* with the reason, never left out silently. |

Details in [the command page](commands/Export-HelpdeskReport.md#design-choices).

---

**Reference:** [Windows Installer reconfigured all applications (Microsoft Learn)](https://learn.microsoft.com/en-us/troubleshoot/windows-server/admin-development/windows-installer-reconfigured-all-applications) · [about_Modules (Microsoft Learn)](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_modules) · [How to write a PowerShell module manifest (Microsoft Learn)](https://learn.microsoft.com/en-us/powershell/scripting/developer/module/how-to-write-a-powershell-module-manifest)

---

[← Previous: Export-HelpdeskReport](commands/Export-HelpdeskReport.md) · [Contents](../README.md#architecture) · [Next: Examples →](../examples/README.md)
