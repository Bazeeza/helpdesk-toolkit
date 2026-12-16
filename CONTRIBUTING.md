# Contributing

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](CONTRIBUTING.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](CONTRIBUTING.md)

Thank you for helping improve `HelpdeskToolkit`. Every change goes through a pull request and must pass the [CI](.github/workflows/ci.yml).

```mermaid
flowchart LR
    CODE["Public function<br/>one file per command"] --> EXP["FunctionsToExport<br/>in the manifest"]
    EXP --> TEST["Pester tests<br/>with mocks"]
    TEST --> DOCS["Command page<br/>English and French"]
    DOCS --> LOG["CHANGELOG<br/>Unreleased section"]
    LOG --> LOCAL["Invoke-Tests.ps1<br/>in Windows PowerShell 5.1"]
    LOCAL --> PR["Pull request"]
    PR --> CI["CI checks"]

    classDef work fill:#070d1c,stroke:#2b9dff,color:#ffffff
    classDef check fill:#070d1c,stroke:#3fe0a0,color:#ffffff
    class CODE,EXP,TEST,DOCS,LOG work
    class LOCAL,PR,CI check
```

## Before you open a pull request

```powershell
# Once, for the current user only
Install-Module -Name Pester -MinimumVersion 5.2.0 -Scope CurrentUser -SkipPublisherCheck -Force
Install-Module -Name PSScriptAnalyzer -Scope CurrentUser

# Every time: the same checks as the CI
.\Invoke-Tests.ps1
```

Run it in **Windows PowerShell 5.1** (`powershell.exe`) at least once: it is the shell the module targets.

## Adding a command

1. Create `HelpdeskToolkit/Public/<Verb>-<Noun>.ps1` containing one function with the same name.
2. Add the name to `FunctionsToExport` in `HelpdeskToolkit/HelpdeskToolkit.psd1`.
3. Create `Tests/Public/<Verb>-<Noun>.Tests.ps1`. Mock every CIM, registry and network call: tests must pass on any computer, without administrator rights and without reading real data.
4. Create `docs/commands/<Verb>-<Noun>.md` and its French version `docs/commands/<Verb>-<Noun>.fr.md` (same sections, same commands, language buttons under the title), and add the command to the `COMMANDS` list of [about_HelpdeskToolkit](HelpdeskToolkit/en-US/about_HelpdeskToolkit.help.txt).
5. Add a line to the `Unreleased` section of [CHANGELOG.md](CHANGELOG.md) and of its French version [CHANGELOG.fr.md](CHANGELOG.fr.md).

`Tests/Module.Tests.ps1` then checks the new command automatically: approved verb, advanced function, file encoding, and a complete help page.

## Adding a section to the HTML report

A diagnostic command can also become a section of `Export-HelpdeskReport`. Version 1.1.0 added `Restart` and `Crashes` this way:

1. In `HelpdeskToolkit/Private/ConvertTo-ReportHtml.ps1`, add the section name to the `ValidateSet` of `-Section`, a parameter for the result, a title in `$titles` (its position there is the order of the page), and a branch that builds the status, the card and the body.
2. In `HelpdeskToolkit/Public/Export-HelpdeskReport.ps1`, add the name to the `ValidateSet`, to the default value of `-Section` and to `$order`, call the command with `-ErrorAction Stop`, and pass its result to `ConvertTo-ReportHtml`.
3. If the command uses new status words, map them in `HelpdeskToolkit/Private/Get-ReportStatusLevel.ps1`. A word that is not mapped is shown in grey, never in green.
4. Test the section with fictitious results in `Tests/Private/ConvertTo-ReportHtml.Tests.ps1`, and mock the command in `Tests/Public/Export-HelpdeskReport.Tests.ps1`: otherwise the tests of the report would read the computer they run on.
5. Add fictitious results to `examples/New-SampleReport.ps1`, then update the screenshots in `docs/images` from that sample only.

## What a complete help page contains

`Get-Help <command> -Full` is the first documentation a technician reads, often on a computer without a browser. The tests require:

| Section | Content |
|---|---|
| `.SYNOPSIS` and `.DESCRIPTION` | What the command answers, where the data comes from, what it does not do. |
| `.PARAMETER` | One per parameter, with its default value. |
| `.EXAMPLE` | At least two, each followed by a sentence that says what it does and when to use it. |
| `.INPUTS` and `.OUTPUTS` | The type accepted from the pipeline (or `None`) and the type returned. |
| `.NOTES` | Does it change the computer, which rights it needs, does it work on a remote computer. |
| `.LINK` | The **first** link is the page of the command in `docs/commands`, so `Get-Help <command> -Online` opens it. Related commands are linked by name. |

Comment-based help at the top of a script must be separated from a `#Requires` line by a blank line; otherwise PowerShell reads both as one comment and `Get-Help` shows only the syntax.

## Adding an example script

Scripts in [examples](examples/README.md) follow the same help rules, load the module from `..\HelpdeskToolkit`, and are listed in `examples/README.md`. A script that writes a file supports `-WhatIf` and never replaces a file without `-Force`. `Tests/Examples.Tests.ps1` checks all of this.

## Rules for every command

| Rule | Why |
|---|---|
| Use an approved verb (`Get-Verb`) | PowerShell warns on import otherwise, and users guess command names from the verb. |
| `[CmdletBinding()]` and comment-based help | Gives `-Verbose`, `-ErrorAction` and a complete `Get-Help` page. |
| Return objects, never formatted text | Output can be filtered, exported to CSV and reused by `Export-HelpdeskReport`. |
| Read-only unless the name says otherwise | A diagnostic tool must not change the computer it diagnoses. |
| Any change uses `SupportsShouldProcess` | `-WhatIf` shows what would happen and `-Confirm` asks first; call `$PSCmdlet.ShouldProcess()` right before each change. |
| No `Win32_Product` | Querying it starts a Windows Installer consistency check on every MSI package (see [architecture](docs/architecture.md#why-the-registry-and-not-win32_product)). |
| Windows PowerShell 5.1 syntax | No ternary `? :`, no `??`, no `&&` / `\|\|` between commands; PSScriptAnalyzer checks this. |
| ASCII source files | Windows PowerShell 5.1 misreads UTF-8 without a byte order mark. |
| No personal or company data | No real computer names, user names, serial numbers or IP addresses in code, tests, examples or screenshots. Use `PC-EXAMPLE01`, `jdoe`, `192.0.2.10` (documentation range). |

## Commit messages

Imperative mood, in English, one logical change per commit: `Add Get-SystemReport with CIM mocks in tests`, not `Update files`.

---

**Reference:** [Approved verbs for PowerShell commands (Microsoft Learn)](https://learn.microsoft.com/en-us/powershell/scripting/developer/cmdlet/approved-verbs-for-windows-powershell-commands) · [Everything you wanted to know about ShouldProcess (Microsoft Learn)](https://learn.microsoft.com/en-us/powershell/scripting/learn/deep-dives/everything-about-shouldprocess) · [Pester documentation](https://pester.dev/docs/quick-start) · [RFC 5737, IPv4 addresses reserved for documentation](https://www.rfc-editor.org/rfc/rfc5737)
