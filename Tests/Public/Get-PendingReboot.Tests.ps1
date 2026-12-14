#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.2.0' }
<#
    Get-CimInstance and the private helper Get-RegistryKeyState are mocked:
    the tests never read the registry of the computer they run on. $registry
    holds the fictitious keys; a path that is not in it does not exist.
#>

BeforeAll {
    $repoRoot = Split-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -Parent
    Import-Module -Name (Join-Path -Path $repoRoot -ChildPath 'HelpdeskToolkit\HelpdeskToolkit.psd1') -Force

    $script:servicingKey = 'SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending'
    $script:updateKey = 'SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired'
    $script:activeNameKey = 'SYSTEM\CurrentControlSet\Control\ComputerName\ActiveComputerName'
    $script:configuredNameKey = 'SYSTEM\CurrentControlSet\Control\ComputerName\ComputerName'
    $script:sessionManagerKey = 'SYSTEM\CurrentControlSet\Control\Session Manager'
}

AfterAll {
    Remove-Module -Name 'HelpdeskToolkit' -ErrorAction SilentlyContinue
}

Describe 'Get-PendingReboot' {
    BeforeEach {
        # A computer that waits for nothing
        $script:registry = @{
            $script:activeNameKey     = 'PC-EXAMPLE01'
            $script:configuredNameKey = 'PC-EXAMPLE01'
            $script:sessionManagerKey = $null
        }

        Mock -CommandName 'Get-RegistryKeyState' -ModuleName 'HelpdeskToolkit' -MockWith {
            [pscustomobject]@{
                SubKey = $SubKey
                Exists = $script:registry.ContainsKey($SubKey)
                Value  = $script:registry[$SubKey]
            }
        }
        Mock -CommandName 'Get-CimInstance' -ModuleName 'HelpdeskToolkit' -MockWith {
            [pscustomobject]@{
                LastBootUpTime = [datetime]'2026-01-03T08:00:00'
                LocalDateTime  = [datetime]'2026-01-15T12:07:00'
            }
        }
    }

    Context 'Nothing pending' {
        BeforeEach {
            $result = Get-PendingReboot
        }

        It 'reports NotRequired without reason' {
            $result.PSObject.TypeNames[0] | Should -Be 'HelpdeskToolkit.PendingReboot'
            $result.Status | Should -Be 'NotRequired'
            $result.RebootRequired | Should -BeFalse
            $result.Reasons | Should -HaveCount 0
            $result.FileOperationCount | Should -Be 0
        }

        It 'lists the four signals, all clear' {
            ($result.Checks.Name) -join ',' | Should -Be 'ComponentServicing,WindowsUpdate,ComputerRename,FileOperations'
            @($result.Checks | Where-Object { $_.Status -eq 'Clear' }) | Should -HaveCount 4
            $result.Checks[0].PSObject.TypeNames[0] | Should -Be 'HelpdeskToolkit.PendingReboot.Check'
            $result.Checks[0].ToString() | Should -Be 'ComponentServicing: Clear'
        }

        It 'computes the uptime from the two dates of the same computer' {
            $result.LastBootTime | Should -Be ([datetime]'2026-01-03T08:00:00')
            $result.Uptime.Days | Should -Be 12
            $result.UptimeText | Should -Be '12d 4h 7m'
        }

        It 'shows a short default view' {
            $result.PSStandardMembers.DefaultDisplayPropertySet.ReferencedPropertyNames -join ',' |
                Should -Be 'ComputerName,Status,Reasons,LastBootTime,UptimeText,Checks'
        }
    }

    Context 'Signals that require a restart' {
        It 'reports Required when the key of <Signal> exists' -ForEach @(
            @{ Signal = 'ComponentServicing'; Key = 'SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending'; Text = 'Windows servicing is waiting*' }
            @{ Signal = 'WindowsUpdate'; Key = 'SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired'; Text = 'Windows Update is waiting*' }
        ) {
            $script:registry[$Key] = $null
            $result = Get-PendingReboot
            $result.Status | Should -Be 'Required'
            $result.RebootRequired | Should -BeTrue
            $result.Reasons | Should -HaveCount 1
            $result.Reasons[0] | Should -BeLike $Text
            ($result.Checks | Where-Object { $_.Name -eq $Signal }).Status | Should -Be 'Pending'
        }

        It 'reports Required when a new computer name is not active yet' {
            $script:registry[$script:configuredNameKey] = 'PC-EXAMPLE02'
            $result = Get-PendingReboot
            $result.Status | Should -Be 'Required'
            $result.Reasons | Should -Be 'Computer name change from PC-EXAMPLE01 to PC-EXAMPLE02 is waiting for a restart'
        }

        It 'ignores a difference of case between the two names' {
            $script:registry[$script:configuredNameKey] = 'pc-example01'
            (Get-PendingReboot).Status | Should -Be 'NotRequired'
        }

        It 'lists every reason when several signals are present' {
            $script:registry[$script:servicingKey] = $null
            $script:registry[$script:updateKey] = $null
            $script:registry[$script:sessionManagerKey] = [string[]]@('\??\C:\Temp\old.tmp', '')
            $result = Get-PendingReboot
            $result.Status | Should -Be 'Required'
            $result.Reasons | Should -HaveCount 3
        }
    }

    Context 'File operations planned for the next start' {
        It 'reports Possible, not Required, when they are the only signal' {
            $script:registry[$script:sessionManagerKey] = [string[]]@('\??\C:\Temp\old.tmp', '')
            $result = Get-PendingReboot
            $result.Status | Should -Be 'Possible'
            $result.RebootRequired | Should -BeFalse
            $result.Reasons | Should -Be '1 file operation(s) planned for the next start'
        }

        It 'counts pairs of strings: one deletion and one replacement are two operations' {
            $script:registry[$script:sessionManagerKey] = [string[]]@('\??\C:\Temp\old.tmp', '', '\??\C:\Temp\new.dll', '!\??\C:\Example\app.dll')
            (Get-PendingReboot).FileOperationCount | Should -Be 2
        }

        It 'keeps the file paths out of the result, they can contain a user name' {
            $script:registry[$script:sessionManagerKey] = [string[]]@('\??\C:\Users\jdoe\AppData\Local\Temp\old.tmp', '')
            Get-PendingReboot | ConvertTo-Json -Depth 4 | Should -Not -Match 'jdoe'
        }
    }

    Context 'Missing data' {
        It 'reports Unknown, never NotRequired, when a signal cannot be read' {
            Mock -CommandName 'Get-RegistryKeyState' -ModuleName 'HelpdeskToolkit' -ParameterFilter { $SubKey -like '*RebootPending' } -MockWith { throw 'Requested registry access is not allowed.' }
            $result = Get-PendingReboot
            $result.Status | Should -Be 'Unknown'
            $result.RebootRequired | Should -BeFalse
            $result.Reasons | Should -Be 'ComponentServicing not checked. Cannot be read: Requested registry access is not allowed.'
        }

        It 'still reports Required when another signal is pending' {
            Mock -CommandName 'Get-RegistryKeyState' -ModuleName 'HelpdeskToolkit' -ParameterFilter { $SubKey -like '*RebootPending' } -MockWith { throw 'Requested registry access is not allowed.' }
            $script:registry[$script:updateKey] = $null
            $result = Get-PendingReboot
            $result.Status | Should -Be 'Required'
            $result.Reasons | Should -HaveCount 2
        }

        It 'leaves the number of file operations empty when they cannot be read' {
            Mock -CommandName 'Get-RegistryKeyState' -ModuleName 'HelpdeskToolkit' -ParameterFilter { $SubKey -like '*Session Manager' } -MockWith { throw 'Requested registry access is not allowed.' }
            (Get-PendingReboot).FileOperationCount | Should -BeNullOrEmpty
        }

        It 'reports Unknown when a computer name is missing' {
            $script:registry.Remove($script:activeNameKey)
            $result = Get-PendingReboot
            $result.Status | Should -Be 'Unknown'
            ($result.Checks | Where-Object { $_.Name -eq 'ComputerRename' }).Detail | Should -Be 'Computer name not found in the registry'
        }

        It 'keeps the signals and warns when the uptime cannot be read' {
            Mock -CommandName 'Get-CimInstance' -ModuleName 'HelpdeskToolkit' -MockWith { throw 'RPC server unavailable' }
            $script:registry[$script:updateKey] = $null
            $result = Get-PendingReboot -WarningAction SilentlyContinue -WarningVariable uptimeWarnings
            $result.Status | Should -Be 'Required'
            $result.Uptime | Should -BeNullOrEmpty
            $result.UptimeText | Should -BeNullOrEmpty
            "$uptimeWarnings" | Should -BeLike 'Uptime not available*RPC server unavailable*'
        }
    }
}
