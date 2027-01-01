# Get-CrashHistory

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](Get-CrashHistory.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](Get-CrashHistory.md)

Summarizes the **unexpected restarts** and the **application crashes** of the last days, from the System and Application event logs. Read-only: it never clears or changes a log.

It answers "my computer restarts by itself" and "this program keeps closing" with **dates and counts** instead of impressions.

> [!NOTE]
> **Key points**
>
> - Read-only, without administrator rights, on the local computer.
> - Four kinds of events are read: unexpected restarts (41), unexpected shutdowns (6008), application crashes (1000) and application hangs (1002).
> - A restart with a non-zero stop code was a blue screen; a zero code points to a power loss, a forced power off or a freeze.
> - A log that cannot be read, or that starts after the first day of the period, gives `Unknown`, never `Stable`.
> - Only the name and version of a program are kept: the paths are left out.

## Syntax

```powershell
Get-CrashHistory [[-Days] <Int32>] [<CommonParameters>]
```

| Parameter | Type | Default | Meaning |
|---|---|---|---|
| `-Days` | Int32 | `14` | Number of days to look back, from 1 to 90. The period starts at midnight. |

The complete help is also available in PowerShell: `Get-Help Get-CrashHistory -Full`.

## What is checked

```mermaid
flowchart TB
    CMD["Get-CrashHistory"] --> SYS{"Event 41 or 6008<br/>in the System log?"}
    SYS -->|"yes"| UNST["Unstable"]
    SYS -->|"no"| APP{"Event 1000 or 1002<br/>in the Application log?"}
    APP -->|"yes"| APPI["ApplicationIssues"]
    APP -->|"no"| READ{"Both logs readable and<br/>covering the whole period?"}
    READ -->|"no"| UNK["Unknown"]
    READ -->|"yes"| STB["Stable"]

    classDef cmd fill:#070d1c,stroke:#c792ea,color:#ffffff
    classDef test fill:#070d1c,stroke:#2b9dff,color:#ffffff
    classDef warn fill:#070d1c,stroke:#ffb454,color:#ffffff
    classDef ok fill:#070d1c,stroke:#3fe0a0,color:#ffffff
    class CMD cmd
    class SYS,APP,READ test
    class UNST,APPI,UNK warn
    class STB ok
```

| Check | Log | Provider | Event ID | Meaning |
|---|---|---|---|---|
| `UnexpectedRestart` | System | `Microsoft-Windows-Kernel-Power` | 41 | Windows restarted without a clean shutdown. `BugcheckCode` is the stop code, or 0. |
| `UnexpectedShutdown` | System | `EventLog` | 6008 | The previous shutdown was unexpected. |
| `ApplicationCrash` | Application | `Application Error` | 1000 | A program stopped working. |
| `ApplicationHang` | Application | `Application Hang` | 1002 | A program stopped responding and was closed. |

> [!TIP]
> **Stop code 0 on every event 41?** Microsoft explains that a zero bug check code can point to a power supply problem, while a non-zero code is the stop error written before the restart ([Microsoft Learn, Advanced troubleshooting for Event ID 41](https://learn.microsoft.com/en-us/troubleshoot/windows-client/performance/event-id-41-restart)). Ask whether the computer was unplugged, or the power button held down.
>
> The same page says that an event 41 logged after someone pressed and held the power button has a non-zero `PowerButtonTimestamp`. The command reads it: the detail of the event becomes `Restarted after the power button was held down`, and `Reasons` counts these restarts. Then ask **why** the user forced the restart: the real problem is often a freeze.

## Output

Type name: `HelpdeskToolkit.CrashHistory`. One object for the computer.

| Property | Type | Meaning |
|---|---|---|
| `ComputerName` | String | Local computer name |
| `Days`, `Since` | Int32, DateTime | The period read: number of days, and its first day at midnight |
| `Status` | String | `Stable`, `Unknown`, `ApplicationIssues` or `Unstable` |
| `Reasons` | String[] | One line per finding or unreadable source, ready to paste in the ticket |
| `PeriodCovered` | Boolean | `True` when both logs could be read and go back to the first day; otherwise `Reasons` says why |
| `UnexpectedRestartCount` | Int32 | Number of events 41; empty when the log could not be read |
| `UnexpectedShutdownCount` | Int32 | Number of events 6008; empty when the log could not be read |
| `ApplicationCrashCount` | Int32 | Number of events 1000; empty when the log could not be read |
| `ApplicationHangCount` | Int32 | Number of events 1002; empty when the log could not be read |
| `StopCodes` | String[] | Distinct stop codes of the events 41, in hexadecimal (`0x0000009F`) |
| `TopApplications` | Object[] | Up to five `HelpdeskToolkit.CrashHistory.Application` objects: `Application`, `Crashes`, `Hangs`, `Total`, `LastSeen` |
| `Events` | Object[] | Every event found, newest first: `TimeCreated`, `Category`, `EventId`, `Application`, `Version`, `StopCode`, `Detail` |
| `Checks` | Object[] | Four `HelpdeskToolkit.CrashHistory.Check` objects: `Name`, `Status` (`Found`, `Clear` or `Unknown`), `Count`, `Detail` |
| `CollectedAt` | DateTime | When the logs were read |

### Default view

Example with **fictitious** values (one blue screen, one program that keeps closing):

```text
PS> Get-CrashHistory

ComputerName    : PC-EXAMPLE01
Days            : 14
Status          : Unstable
Reasons         : {1 unexpected restart(s) (Kernel-Power 41), last on 2026-01-14 09:12; stop code(s): 0x0000009F, 1 unexpected shutdown(s) (EventLog 6008), last on 2026-01-14 09:12, 3 application crash(es) (Application Error 1000), last on 2026-01-14 16:30; most frequent: editor.exe (2)}
TopApplications : {editor.exe (2), viewer.exe (1)}
Checks          : {UnexpectedRestart: Found, UnexpectedShutdown: Found, ApplicationCrash: Found, ApplicationHang: Clear}
```

The dates of `Reasons` always use the `yyyy-MM-dd HH:mm` format, so the line reads the same in every ticket.

## Examples

```powershell
# What crashed in the last 14 days?
Get-CrashHistory

# Only the reasons for the last 30 days, to copy into the ticket
Get-CrashHistory -Days 30 | Select-Object -ExpandProperty Reasons

# Every event, newest first
Get-CrashHistory | Select-Object -ExpandProperty Events | Format-Table

# The programs that crash or hang the most
Get-CrashHistory | Select-Object -ExpandProperty TopApplications

# The same result as a section of the HTML report for the ticket
Export-HelpdeskReport -Section Crashes
```

The section of [`Export-HelpdeskReport`](Export-HelpdeskReport.md) covers the last 14 days: findings, the four checks, the most frequent programs and the 20 newest events, with a red card for `Unstable` and an orange card for `ApplicationIssues`.

## What to do with the result

| Status | Next step |
|---|---|
| `Unstable` with a stop code | Note the code in the ticket and search it in the [list of bug check codes](https://learn.microsoft.com/en-us/windows-hardware/drivers/debugger/bug-check-code-reference2). Check the drivers and updates installed just before the first event, then escalate with the dates. |
| `Unstable` with code 0 | Ask whether the computer was unplugged, the battery drained or the power button held down. If not, check the power supply and the temperature, then escalate. |
| `ApplicationIssues` | Look at `TopApplications`: one program crashing again and again points to that program (update, repair, reinstall), many programs point to the computer. Compare the dates with an update or an installation. |
| `Unknown` | Read `Reasons`: it names the source that could not be read, or the date of the oldest event of a log that is too short. Do not conclude that nothing crashed. For a short log, write "nothing since that date" in the ticket, or use a smaller `-Days`. |
| `Stable` | No unexpected restart and no crash recorded in the period. Run [`Get-PendingReboot`](Get-PendingReboot.md) and [`Get-DiskHealth`](Get-DiskHealth.md), or widen the period with `-Days`. |

## Design choices

| Choice | Why |
|---|---|
| Events 41 and 6008 are counted apart | One incident often writes both, a few seconds apart at the next start. Adding them would double the incidents. |
| The log is opened before it is read | `Get-WinEvent` can answer "no events" for a log that the user is not allowed to read. The private helper `Get-EventLogRecord` opens the log with `-ListLog` first: a refused access becomes `Unknown`, an empty log stays an empty result. |
| "No events" is not an error | `Get-WinEvent` reports an empty result as an error. The helper turns it into an empty array, so that only real failures reach the `Unknown` status. |
| The oldest event of each log is checked | A log has a maximum size, and it can be cleared. If the System log starts yesterday, "no unexpected restart in 14 days" is not proven. The private helper `Get-EventLogStart` reads that single event, so the check costs little. |
| Only names and versions are kept | The events also contain the full path of the program and of the module, often under the profile of the user. The program name is enough for the ticket. |
| The period starts at midnight | `-Days 1` then means "today and yesterday", the same answer at 9:00 and at 17:00. |
| It never clears a log | A diagnostic command must leave the evidence in place for the next technician. |

## Tests

[`Tests/Public/Get-CrashHistory.Tests.ps1`](../../Tests/Public/Get-CrashHistory.Tests.ps1) replaces the event log helper with fictitious events: nothing found, a log shorter than the period, a cleared log, a power loss, a power button held down, a blue screen with its stop code, events 41 and 6008 of the same incident, crashes and hangs of several programs, the ranking of the programs, no path in the result, a refused access, a period out of range and an event with fewer properties than expected. [`Get-EventLogRecord`](../../Tests/Private/Get-EventLogRecord.Tests.ps1) is tested with a mocked `Get-WinEvent`, including its "no events" error and a refused access.

---

**Reference:** [Advanced troubleshooting for Event ID 41 (Microsoft Learn)](https://learn.microsoft.com/en-us/troubleshoot/windows-client/performance/event-id-41-restart) · [Get-WinEvent (Microsoft Learn)](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.diagnostics/get-winevent) · [Creating Get-WinEvent queries with FilterHashtable](https://learn.microsoft.com/en-us/powershell/scripting/samples/creating-get-winevent-queries-with-filterhashtable) · [Bug check code reference](https://learn.microsoft.com/en-us/windows-hardware/drivers/debugger/bug-check-code-reference2)

---

[← Previous: Get-PendingReboot](Get-PendingReboot.md) · [Contents](../../README.md#commands) · [Next: Clear-TempFiles →](Clear-TempFiles.md)
