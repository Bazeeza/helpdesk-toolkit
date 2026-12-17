# Get-PendingReboot

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](Get-PendingReboot.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](Get-PendingReboot.md)

Tells whether Windows is **waiting for a restart**, **why**, and **since when** the computer has been running. Read-only: it never restarts the computer.

It answers a question asked before any long diagnosis: *does this computer simply need a restart?* It also checks the sentence "I already restarted".

> [!NOTE]
> **Key points**
>
> - Read-only, without administrator rights, on the local computer.
> - Four signals are read: Windows servicing, Windows Update, a computer name change, and file operations planned for the next start.
> - The first three give `Required`. File operations alone give `Possible`, because any installer can leave a file to delete.
> - A signal that cannot be read gives `Unknown`, never `NotRequired`.

## Syntax

```powershell
Get-PendingReboot [<CommonParameters>]
```

The command has no parameter of its own. The complete help is also available in PowerShell: `Get-Help Get-PendingReboot -Full`.

## What is checked

```mermaid
flowchart TB
    CMD["Get-PendingReboot"] --> STRONG{"Servicing, Windows Update<br/>or computer name<br/>pending?"}
    STRONG -->|"yes"| REQ["Required"]
    STRONG -->|"no"| FILES{"File operations<br/>planned?"}
    FILES -->|"yes"| POS["Possible"]
    FILES -->|"no"| READ{"Every signal<br/>could be read?"}
    READ -->|"no"| UNK["Unknown"]
    READ -->|"yes"| NOT["NotRequired"]

    classDef cmd fill:#070d1c,stroke:#c792ea,color:#ffffff
    classDef test fill:#070d1c,stroke:#2b9dff,color:#ffffff
    classDef warn fill:#070d1c,stroke:#ffb454,color:#ffffff
    classDef ok fill:#070d1c,stroke:#3fe0a0,color:#ffffff
    class CMD cmd
    class STRONG,FILES,READ test
    class REQ,POS,UNK warn
    class NOT ok
```

| Check | Where, under `HKEY_LOCAL_MACHINE` | Pending when | Result |
|---|---|---|---|
| `ComponentServicing` | `SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending` | The key exists | `Required` |
| `WindowsUpdate` | `SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired` | The key exists | `Required` |
| `ComputerRename` | `SYSTEM\CurrentControlSet\Control\ComputerName`, subkeys `ActiveComputerName` and `ComputerName` | The two `ComputerName` values differ | `Required` |
| `FileOperations` | `SYSTEM\CurrentControlSet\Control\Session Manager`, value `PendingFileRenameOperations` | The value is not empty | `Possible` |

The last boot time and the uptime come from `Win32_OperatingSystem`.

> [!TIP]
> **"I shut it down every night", but the uptime is several days?** Compare `LastBootTime` with what the user says. With Fast Startup, *Shut down* puts the computer into a hibernation state instead of a full shutdown, and Microsoft asks to choose **Restart** to complete pending updates ([Microsoft Learn, article written for Windows 10](https://learn.microsoft.com/en-us/troubleshoot/windows-client/setup-upgrade-and-drivers/updates-not-install-with-fast-startup)).

## Output

Type name: `HelpdeskToolkit.PendingReboot`. One object for the computer.

| Property | Type | Meaning |
|---|---|---|
| `ComputerName` | String | Local computer name |
| `Status` | String | `NotRequired`, `Unknown`, `Possible` or `Required` |
| `RebootRequired` | Boolean | `True` only when `Status` is `Required` |
| `Reasons` | String[] | One line per pending or unreadable signal, ready to paste in the ticket |
| `FileOperationCount` | Int32 | Number of files to delete or replace at the next start; empty when it could not be read |
| `LastBootTime` | DateTime | Last start of Windows; empty when CIM does not answer |
| `Uptime`, `UptimeText` | TimeSpan, String | Time since the last start, for sorting and for reading |
| `Checks` | Object[] | Four `HelpdeskToolkit.PendingReboot.Check` objects: `Name`, `Status` (`Pending`, `Clear` or `Unknown`), `Detail` |
| `CollectedAt` | DateTime | When the values were read |

### Default view

Example with **fictitious** values (an update installed, the restart postponed):

```text
PS> Get-PendingReboot

ComputerName : PC-EXAMPLE01
Status       : Required
Reasons      : {Windows Update is waiting for a restart}
LastBootTime : 2026-01-03 08:00:00
UptimeText   : 12d 4h 7m
Checks       : {ComponentServicing: Clear, WindowsUpdate: Pending, ComputerRename: Clear, FileOperations: Clear}
```

The date follows the regional format of the computer.

## Examples

```powershell
# Is a restart pending, and why?
Get-PendingReboot

# Only the reasons, to copy into the ticket
Get-PendingReboot | Select-Object -ExpandProperty Reasons

# The four signals as a table
Get-PendingReboot | Select-Object -ExpandProperty Checks

# At the start of an installation script
if ((Get-PendingReboot).RebootRequired) { 'Restart before installing' }

# The same result as a section of the HTML report for the ticket
Export-HelpdeskReport -Section Restart
```

The section of [`Export-HelpdeskReport`](Export-HelpdeskReport.md) shows the reasons, the four signals and the uptime, with an orange card for `Required` and `Possible`.

## What to do with the result

| Status | Next step |
|---|---|
| `Required` | Ask the user to save their work, then choose **Restart** (not *Shut down*). Run the command again after the restart: the signal should be gone. |
| `Possible` | Continue the diagnosis. If an installation failed or just finished, a restart completes the file operations. |
| `Unknown` | Read `Reasons`: it names the signal that could not be read. Do not conclude that nothing is pending. |
| `NotRequired` | None of the four signals is pending. Look at the uptime, then continue with [`Test-NetworkHealth`](Test-NetworkHealth.md) or [`Get-DiskHealth`](Get-DiskHealth.md). |

## Design choices

| Choice | Why |
|---|---|
| File operations are `Possible`, not `Required` | `PendingFileRenameOperations` lists files to move or delete at the next start. An installer that leaves one temporary file behind is enough to fill it, so treating it as proof would ask for restarts that solve nothing. |
| Unreadable is `Unknown` | A missing key means "nothing pending", a refused access means "not checked". The private helper `Get-RegistryKeyState` keeps the two apart: a missing key is an answer, a refused access is an error. |
| 64-bit registry view | From a 32-bit PowerShell, `HKLM:\SOFTWARE` silently shows `WOW6432Node`, where these keys are not. The helper opens the 64-bit view explicitly. |
| File paths are counted, not shown | They often contain the name of the user. The number is enough for the ticket. |
| It never restarts | A diagnostic command must not close the work of the user. The decision stays with the technician and the user. |
| Management tools are not checked | Configuration Manager keeps its own state, available only where its client is installed. The help says so instead of suggesting that everything was covered. |

## Tests

[`Tests/Public/Get-PendingReboot.Tests.ps1`](../../Tests/Public/Get-PendingReboot.Tests.ps1) replaces the registry helper and `Get-CimInstance` with fictitious data: each signal alone, several together, names that differ only by case, deletions and replacements counted in pairs, no file path in the result, a refused access, a missing name and an unavailable uptime. [`Get-RegistryKeyState`](../../Tests/Private/Get-RegistryKeyState.Tests.ps1) is tested against a temporary key in Pester's `TestRegistry:` drive.

---

**Reference:** [PendingReboot resource of ComputerManagementDsc (DSC Community), source of the registry locations](https://github.com/dsccommunity/ComputerManagementDsc/blob/main/source/DSCResources/DSC_PendingReboot/DSC_PendingReboot.psm1) · [Determine pending reboot status (Microsoft Dev Blogs, 2013, archived)](https://devblogs.microsoft.com/scripting/determine-pending-reboot-statuspowershell-style-part-1/) · [MoveFileEx function (Microsoft Learn)](https://learn.microsoft.com/en-us/windows/win32/api/winbase/nf-winbase-movefileexa) · [SetComputerNameEx function](https://learn.microsoft.com/en-us/windows/win32/api/sysinfoapi/nf-sysinfoapi-setcomputernameexw) · [Win32_OperatingSystem class](https://learn.microsoft.com/en-us/windows/win32/cimwin32prov/win32-operatingsystem)

---

[← Previous: Get-DiskHealth](Get-DiskHealth.md) · [Contents](../../README.md#commands) · [Next: Get-CrashHistory →](Get-CrashHistory.md)
