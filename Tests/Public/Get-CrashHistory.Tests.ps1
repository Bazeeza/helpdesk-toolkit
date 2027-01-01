#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.2.0' }
<#
    The private helper Get-EventLogRecord is mocked: the tests never read the
    event logs of the computer they run on. $script:logs holds fictitious
    events by event ID; the properties follow the order of the real events
    (AppName, AppVersion, ..., ModuleName, ..., ExceptionCode for event 1000).
#>

BeforeAll {
    $repoRoot = Split-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -Parent
    Import-Module -Name (Join-Path -Path $repoRoot -ChildPath 'HelpdeskToolkit\HelpdeskToolkit.psd1') -Force

    function New-TestEvent {
        param([datetime]$Time, [object[]]$Values)
        [pscustomobject]@{
            TimeCreated = $Time
            Properties  = @($Values | ForEach-Object { [pscustomobject]@{ Value = $_ } })
        }
    }

    function New-CrashEvent {
        param([datetime]$Time, [string]$Application, [string]$Module = 'example.dll')
        New-TestEvent -Time $Time -Values @($Application, '1.2.3.4', '00000000', $Module, '1.0.0.0', '00000000', 'c0000005', '0000000000001234', 4321, 0, "C:\Users\jdoe\AppData\Local\Example\$Application", "C:\Users\jdoe\AppData\Local\Example\$Module")
    }

    function New-HangEvent {
        param([datetime]$Time, [string]$Application)
        New-TestEvent -Time $Time -Values @($Application, '2.0.0.0', 1234, 0, 1, "C:\Users\jdoe\AppData\Local\Example\$Application")
    }
}

AfterAll {
    Remove-Module -Name 'HelpdeskToolkit' -ErrorAction SilentlyContinue
}

Describe 'Get-CrashHistory' {
    BeforeEach {
        # A computer without any event
        $script:logs = @{ 41 = @(); 6008 = @(); 1000 = @(); 1002 = @() }

        Mock -CommandName 'Get-EventLogRecord' -ModuleName 'HelpdeskToolkit' -MockWith {
            , @($script:logs[$Id])
        }

        # Logs that go back long enough for every test
        $script:logStart = @{ System = (Get-Date).AddDays(-200); Application = (Get-Date).AddDays(-200) }
        Mock -CommandName 'Get-EventLogStart' -ModuleName 'HelpdeskToolkit' -MockWith { $script:logStart[$LogName] }
    }

    Context 'Logs shorter than the period' {
        It 'covers the whole period when both logs are old enough' {
            (Get-CrashHistory).PeriodCovered | Should -BeTrue
        }

        It 'reports Unknown, never Stable, when a log starts after the first day' {
            $start = (Get-Date).Date.AddDays(-3).AddHours(10)
            $script:logStart['System'] = $start
            $result = Get-CrashHistory
            $result.Status | Should -Be 'Unknown'
            $result.PeriodCovered | Should -BeFalse
            $result.Reasons | Should -Be "The System log starts on $($start.ToString('yyyy-MM-dd')) 10:00: the days before are not covered"
            $result.UnexpectedRestartCount | Should -Be 0
        }

        It 'says that a cleared log is empty' {
            $script:logStart['Application'] = $null
            $result = Get-CrashHistory -Days 7
            $result.Status | Should -Be 'Unknown'
            $result.Reasons | Should -Be 'The Application log is empty: it says nothing about the last 7 days'
        }

        It 'keeps the status of a finding and adds the limit to the reasons' {
            $script:logStart['System'] = (Get-Date).AddDays(-2)
            $script:logs[41] = @(New-TestEvent -Time (Get-Date).AddDays(-1) -Values @(0))
            $result = Get-CrashHistory
            $result.Status | Should -Be 'Unstable'
            $result.Reasons | Should -HaveCount 2
            $result.Reasons[1] | Should -BeLike 'The System log starts on *'
        }
    }

    Context 'Nothing found' {
        BeforeEach {
            $result = Get-CrashHistory
        }

        It 'reports Stable without reason' {
            $result.PSObject.TypeNames[0] | Should -Be 'HelpdeskToolkit.CrashHistory'
            $result.Status | Should -Be 'Stable'
            $result.Reasons | Should -HaveCount 0
            $result.Events | Should -HaveCount 0
            $result.TopApplications | Should -HaveCount 0
        }

        It 'lists the four checks, all clear, with a count of zero' {
            ($result.Checks.Name) -join ',' | Should -Be 'UnexpectedRestart,UnexpectedShutdown,ApplicationCrash,ApplicationHang'
            @($result.Checks | Where-Object { $_.Status -eq 'Clear' -and $_.Count -eq 0 }) | Should -HaveCount 4
            $result.Checks[0].PSObject.TypeNames[0] | Should -Be 'HelpdeskToolkit.CrashHistory.Check'
            $result.Checks[0].ToString() | Should -Be 'UnexpectedRestart: Clear'
            $result.UnexpectedRestartCount | Should -Be 0
            $result.ApplicationCrashCount | Should -Be 0
        }

        It 'looks back 14 days by default, from midnight' {
            $result.Days | Should -Be 14
            $result.Since | Should -Be ((Get-Date).Date.AddDays(-14))
            Should -Invoke -CommandName 'Get-EventLogRecord' -ModuleName 'HelpdeskToolkit' -Times 4 -Exactly -ParameterFilter {
                $StartTime -eq (Get-Date).Date.AddDays(-14)
            }
        }

        It 'reads each event from the right log and provider' {
            Should -Invoke -CommandName 'Get-EventLogRecord' -ModuleName 'HelpdeskToolkit' -Times 1 -Exactly -ParameterFilter { $LogName -eq 'System' -and $ProviderName -eq 'Microsoft-Windows-Kernel-Power' -and $Id -eq 41 }
            Should -Invoke -CommandName 'Get-EventLogRecord' -ModuleName 'HelpdeskToolkit' -Times 1 -Exactly -ParameterFilter { $LogName -eq 'System' -and $ProviderName -eq 'EventLog' -and $Id -eq 6008 }
            Should -Invoke -CommandName 'Get-EventLogRecord' -ModuleName 'HelpdeskToolkit' -Times 1 -Exactly -ParameterFilter { $LogName -eq 'Application' -and $ProviderName -eq 'Application Error' -and $Id -eq 1000 }
            Should -Invoke -CommandName 'Get-EventLogRecord' -ModuleName 'HelpdeskToolkit' -Times 1 -Exactly -ParameterFilter { $LogName -eq 'Application' -and $ProviderName -eq 'Application Hang' -and $Id -eq 1002 }
        }

        It 'shows a short default view' {
            $result.PSStandardMembers.DefaultDisplayPropertySet.ReferencedPropertyNames -join ',' |
                Should -Be 'ComputerName,Days,Status,Reasons,TopApplications,Checks'
        }
    }

    Context 'Unexpected restarts and shutdowns' {
        It 'reports Unstable after a power loss, without stop code' {
            $script:logs[41] = @(New-TestEvent -Time '2026-01-14T09:12:00' -Values @(0, 0, 0, 0, 0))
            $result = Get-CrashHistory
            $result.Status | Should -Be 'Unstable'
            $result.UnexpectedRestartCount | Should -Be 1
            $result.StopCodes | Should -HaveCount 0
            $result.Events[0].Detail | Should -BeLike 'Restarted without a clean shutdown*'
            $result.Reasons | Should -Be '1 unexpected restart(s) (Kernel-Power 41), last on 2026-01-14 09:12'
        }

        It 'shows the stop code in hexadecimal after a blue screen' {
            # 159 = 0x9F, DRIVER_POWER_STATE_FAILURE
            $script:logs[41] = @(New-TestEvent -Time '2026-01-14T09:12:00' -Values @(159, 0, 0, 0, 0))
            $result = Get-CrashHistory
            $result.StopCodes | Should -Be '0x0000009F'
            $result.Events[0].StopCode | Should -Be '0x0000009F'
            $result.Events[0].Detail | Should -Be 'Restarted after a stop error (blue screen), code 0x0000009F'
            $result.Reasons[0] | Should -BeLike '*; stop code(s): 0x0000009F'
        }

        It 'tells a power button held down from a power loss' {
            # Seventh value of event 41: PowerButtonTimestamp
            $script:logs[41] = @(
                New-TestEvent -Time '2026-01-14T09:12:00' -Values @(0, 0, 0, 0, 0, 0, [uint64]134128231200000000)
                New-TestEvent -Time '2026-01-12T09:12:00' -Values @(0, 0, 0, 0, 0, 0, [uint64]0)
            )
            $result = Get-CrashHistory
            $result.Status | Should -Be 'Unstable'
            $result.Events[0].Detail | Should -Be 'Restarted after the power button was held down'
            $result.Events[1].Detail | Should -BeLike 'Restarted without a clean shutdown*'
            $result.Reasons | Should -Be '2 unexpected restart(s) (Kernel-Power 41), last on 2026-01-14 09:12; power button held down: 1'
        }

        It 'counts event 41 and event 6008 separately, without adding them' {
            $script:logs[41] = @(New-TestEvent -Time '2026-01-14T09:12:00' -Values @(0))
            $script:logs[6008] = @(New-TestEvent -Time '2026-01-14T09:12:30' -Values @('9:05:00 AM', '1/14/2026'))
            $result = Get-CrashHistory
            $result.UnexpectedRestartCount | Should -Be 1
            $result.UnexpectedShutdownCount | Should -Be 1
            $result.Events | Should -HaveCount 2
            $result.Reasons | Should -HaveCount 2
            $result.Reasons[1] | Should -Be '1 unexpected shutdown(s) (EventLog 6008), last on 2026-01-14 09:12'
        }

        It 'keeps Unstable when applications also crash' {
            $script:logs[41] = @(New-TestEvent -Time '2026-01-14T09:12:00' -Values @(0))
            $script:logs[1000] = @(New-CrashEvent -Time '2026-01-13T10:00:00' -Application 'example.exe')
            (Get-CrashHistory).Status | Should -Be 'Unstable'
        }
    }

    Context 'Application crashes and hangs' {
        BeforeEach {
            $script:logs[1000] = @(
                New-CrashEvent -Time '2026-01-12T10:00:00' -Application 'editor.exe'
                New-CrashEvent -Time '2026-01-14T16:30:00' -Application 'editor.exe' -Module 'plugin.dll'
                New-CrashEvent -Time '2026-01-13T08:00:00' -Application 'viewer.exe'
            )
            $script:logs[1002] = @(New-HangEvent -Time '2026-01-11T11:00:00' -Application 'viewer.exe')
            $result = Get-CrashHistory
        }

        It 'reports ApplicationIssues with the counts of each kind' {
            $result.Status | Should -Be 'ApplicationIssues'
            $result.ApplicationCrashCount | Should -Be 3
            $result.ApplicationHangCount | Should -Be 1
            $result.UnexpectedRestartCount | Should -Be 0
        }

        It 'sorts the events from the newest' {
            $result.Events[0].TimeCreated | Should -Be ([datetime]'2026-01-14T16:30:00')
            $result.Events[-1].TimeCreated | Should -Be ([datetime]'2026-01-11T11:00:00')
            $result.Events[0].PSObject.TypeNames[0] | Should -Be 'HelpdeskToolkit.CrashHistory.Event'
        }

        It 'describes a crash with its module and exception code' {
            $result.Events[0].Application | Should -Be 'editor.exe'
            $result.Events[0].Version | Should -Be '1.2.3.4'
            $result.Events[0].Detail | Should -Be 'Stopped working, faulting module plugin.dll, exception code 0xc0000005'
        }

        It 'ranks the programs by number of events' {
            $result.TopApplications[0].Application | Should -Be 'editor.exe'
            $result.TopApplications[0].Crashes | Should -Be 2
            $result.TopApplications[0].LastSeen | Should -Be ([datetime]'2026-01-14T16:30:00')
            $result.TopApplications[0].ToString() | Should -Be 'editor.exe (2)'
            $result.TopApplications[1].Application | Should -Be 'viewer.exe'
            $result.TopApplications[1].Crashes | Should -Be 1
            $result.TopApplications[1].Hangs | Should -Be 1
        }

        It 'names the most frequent program in the reasons' {
            $result.Reasons[0] | Should -Be '3 application crash(es) (Application Error 1000), last on 2026-01-14 16:30; most frequent: editor.exe (2)'
            $result.Reasons[1] | Should -Be '1 application hang(s) (Application Hang 1002), last on 2026-01-11 11:00; most frequent: viewer.exe (1)'
        }

        It 'keeps the paths out of the result, they can contain a user name' {
            $result | ConvertTo-Json -Depth 5 | Should -Not -Match 'jdoe'
        }
    }

    Context 'Limits' {
        It 'keeps the five programs with the most events' {
            $script:logs[1000] = @(1..7 | ForEach-Object { New-CrashEvent -Time ([datetime]'2026-01-10').AddHours($_) -Application "app$_.exe" })
            (Get-CrashHistory).TopApplications | Should -HaveCount 5
        }

        It 'passes the number of days to the start date' {
            $result = Get-CrashHistory -Days 30
            $result.Days | Should -Be 30
            $result.Since | Should -Be ((Get-Date).Date.AddDays(-30))
        }

        It 'refuses <Days> days' -ForEach @(@{ Days = 0 }, @{ Days = 91 }) {
            { Get-CrashHistory -Days $Days } | Should -Throw
        }
    }

    Context 'Missing data' {
        It 'reports Unknown, never Stable, when a log cannot be read' {
            Mock -CommandName 'Get-EventLogRecord' -ModuleName 'HelpdeskToolkit' -ParameterFilter { $LogName -eq 'System' } -MockWith { throw 'Attempted to perform an unauthorized operation.' }
            $result = Get-CrashHistory
            $result.Status | Should -Be 'Unknown'
            $result.UnexpectedRestartCount | Should -BeNullOrEmpty
            $result.Reasons | Should -HaveCount 2
            $result.Reasons[0] | Should -Be 'UnexpectedRestart not checked. Cannot be read: Attempted to perform an unauthorized operation.'
        }

        It 'still reports what the other log shows' {
            Mock -CommandName 'Get-EventLogRecord' -ModuleName 'HelpdeskToolkit' -ParameterFilter { $LogName -eq 'System' } -MockWith { throw 'Attempted to perform an unauthorized operation.' }
            $script:logs[1002] = @(New-HangEvent -Time '2026-01-11T11:00:00' -Application 'viewer.exe')
            $result = Get-CrashHistory
            $result.Status | Should -Be 'ApplicationIssues'
            $result.Reasons | Should -HaveCount 3
        }

        It 'accepts an event with fewer properties than expected' {
            $script:logs[1000] = @(New-TestEvent -Time '2026-01-14T09:12:00' -Values @('short.exe'))
            $result = Get-CrashHistory
            $result.Events[0].Application | Should -Be 'short.exe'
            $result.Events[0].Version | Should -BeNullOrEmpty
            $result.Events[0].Detail | Should -Be 'Stopped working'
        }
    }
}
