#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.2.0' }
<#
    Get-WinEvent is mocked: the tests never read the event logs of the
    computer they run on. The errors are built with the same
    FullyQualifiedErrorId as the real ones of Get-WinEvent.
#>

BeforeAll {
    $repoRoot = Split-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -Parent
    Import-Module -Name (Join-Path -Path $repoRoot -ChildPath 'HelpdeskToolkit\HelpdeskToolkit.psd1') -Force
}

AfterAll {
    Remove-Module -Name 'HelpdeskToolkit' -ErrorAction SilentlyContinue
}

Describe 'Get-EventLogRecord' {
    BeforeEach {
        # The log can be opened
        Mock -CommandName 'Get-WinEvent' -ModuleName 'HelpdeskToolkit' -ParameterFilter { $ListLog } -MockWith {
            [pscustomobject]@{ LogName = 'System' }
        }
    }

    It 'returns the events and passes the filter to Get-WinEvent' {
        Mock -CommandName 'Get-WinEvent' -ModuleName 'HelpdeskToolkit' -ParameterFilter { $FilterHashtable } -MockWith {
            [pscustomobject]@{ Id = 41 }
            [pscustomobject]@{ Id = 41 }
        }
        InModuleScope -ModuleName 'HelpdeskToolkit' {
            $records = Get-EventLogRecord -LogName 'System' -ProviderName 'Microsoft-Windows-Kernel-Power' -Id 41 -StartTime ([datetime]'2026-01-01')
            $records.Count | Should -Be 2
        }
        Should -Invoke -CommandName 'Get-WinEvent' -ModuleName 'HelpdeskToolkit' -Times 1 -Exactly -ParameterFilter {
            $FilterHashtable.LogName -eq 'System' -and
            $FilterHashtable.ProviderName -eq 'Microsoft-Windows-Kernel-Power' -and
            $FilterHashtable.Id -eq 41 -and
            $FilterHashtable.StartTime -eq [datetime]'2026-01-01'
        }
    }

    It 'returns an array even for a single event' {
        Mock -CommandName 'Get-WinEvent' -ModuleName 'HelpdeskToolkit' -ParameterFilter { $FilterHashtable } -MockWith {
            [pscustomobject]@{ Id = 1000 }
        }
        InModuleScope -ModuleName 'HelpdeskToolkit' {
            $records = Get-EventLogRecord -LogName 'Application' -ProviderName 'Application Error' -Id 1000 -StartTime ([datetime]'2026-01-01')
            , $records | Should -BeOfType [object[]]
            $records.Count | Should -Be 1
        }
    }

    It 'turns the error <ErrorId> into an empty array' -ForEach @(
        @{ ErrorId = 'NoMatchingEventsFound,Microsoft.PowerShell.Commands.GetWinEventCommand' }
        @{ ErrorId = 'NoMatchingProvidersFound,Microsoft.PowerShell.Commands.GetWinEventCommand' }
    ) {
        $script:errorId = $ErrorId
        Mock -CommandName 'Get-WinEvent' -ModuleName 'HelpdeskToolkit' -ParameterFilter { $FilterHashtable } -MockWith {
            throw [System.Management.Automation.ErrorRecord]::new(
                [System.Exception]::new('No events were found that match the specified selection criteria.'),
                $script:errorId,
                [System.Management.Automation.ErrorCategory]::ObjectNotFound,
                $null
            )
        }
        InModuleScope -ModuleName 'HelpdeskToolkit' {
            $records = Get-EventLogRecord -LogName 'System' -ProviderName 'EventLog' -Id 6008 -StartTime ([datetime]'2026-01-01') -ErrorAction Stop
            , $records | Should -BeOfType [object[]]
            $records.Count | Should -Be 0
        }
    }

    It 'throws when the log cannot be opened, instead of answering "no events"' {
        Mock -CommandName 'Get-WinEvent' -ModuleName 'HelpdeskToolkit' -ParameterFilter { $ListLog } -MockWith {
            throw 'Attempted to perform an unauthorized operation.'
        }
        Mock -CommandName 'Get-WinEvent' -ModuleName 'HelpdeskToolkit' -ParameterFilter { $FilterHashtable } -MockWith { }
        InModuleScope -ModuleName 'HelpdeskToolkit' {
            { Get-EventLogRecord -LogName 'System' -ProviderName 'EventLog' -Id 6008 -StartTime ([datetime]'2026-01-01') } |
                Should -Throw '*unauthorized operation*'
        }
        Should -Invoke -CommandName 'Get-WinEvent' -ModuleName 'HelpdeskToolkit' -Times 0 -Exactly -ParameterFilter { $FilterHashtable }
    }

    It 'throws any other error of Get-WinEvent' {
        Mock -CommandName 'Get-WinEvent' -ModuleName 'HelpdeskToolkit' -ParameterFilter { $FilterHashtable } -MockWith {
            throw 'The RPC server is unavailable.'
        }
        InModuleScope -ModuleName 'HelpdeskToolkit' {
            { Get-EventLogRecord -LogName 'System' -ProviderName 'EventLog' -Id 6008 -StartTime ([datetime]'2026-01-01') } |
                Should -Throw '*RPC server is unavailable*'
        }
    }
}
