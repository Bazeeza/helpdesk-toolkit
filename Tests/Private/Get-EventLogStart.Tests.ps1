#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.2.0' }
<#
    Get-WinEvent is mocked: the tests never read the event logs of the
    computer they run on.
#>

BeforeAll {
    $repoRoot = Split-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -Parent
    Import-Module -Name (Join-Path -Path $repoRoot -ChildPath 'HelpdeskToolkit\HelpdeskToolkit.psd1') -Force
}

AfterAll {
    Remove-Module -Name 'HelpdeskToolkit' -ErrorAction SilentlyContinue
}

Describe 'Get-EventLogStart' {
    BeforeEach {
        # The log can be opened
        Mock -CommandName 'Get-WinEvent' -ModuleName 'HelpdeskToolkit' -ParameterFilter { $ListLog } -MockWith {
            [pscustomobject]@{ LogName = 'System' }
        }
    }

    It 'returns the date of the oldest event and reads only that one' {
        Mock -CommandName 'Get-WinEvent' -ModuleName 'HelpdeskToolkit' -ParameterFilter { $LogName } -MockWith {
            [pscustomobject]@{ TimeCreated = [datetime]'2026-01-02T03:04:05' }
        }
        InModuleScope -ModuleName 'HelpdeskToolkit' { Get-EventLogStart -LogName 'System' } |
            Should -Be ([datetime]'2026-01-02T03:04:05')
        Should -Invoke -CommandName 'Get-WinEvent' -ModuleName 'HelpdeskToolkit' -Times 1 -Exactly -ParameterFilter {
            $LogName -eq 'System' -and $Oldest -and $MaxEvents -eq 1
        }
    }

    It 'returns nothing for an empty log' {
        Mock -CommandName 'Get-WinEvent' -ModuleName 'HelpdeskToolkit' -ParameterFilter { $LogName } -MockWith {
            throw [System.Management.Automation.ErrorRecord]::new(
                [System.Exception]::new('No events were found that match the specified selection criteria.'),
                'NoMatchingEventsFound,Microsoft.PowerShell.Commands.GetWinEventCommand',
                [System.Management.Automation.ErrorCategory]::ObjectNotFound,
                $null
            )
        }
        InModuleScope -ModuleName 'HelpdeskToolkit' { Get-EventLogStart -LogName 'Application' } | Should -BeNullOrEmpty
    }

    It 'throws when the log cannot be opened' {
        Mock -CommandName 'Get-WinEvent' -ModuleName 'HelpdeskToolkit' -ParameterFilter { $ListLog } -MockWith {
            throw 'Attempted to perform an unauthorized operation.'
        }
        InModuleScope -ModuleName 'HelpdeskToolkit' {
            { Get-EventLogStart -LogName 'System' } | Should -Throw '*unauthorized operation*'
        }
    }
}
