#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.2.0' }
<#
    The helper reads the real registry, so these tests build a fictitious
    key in TestRegistry:, a temporary key under HKEY_CURRENT_USER that
    Pester creates for the test and deletes afterwards. Nothing is written
    anywhere else.
#>

BeforeAll {
    $repoRoot = Split-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -Parent
    Import-Module -Name (Join-Path -Path $repoRoot -ChildPath 'HelpdeskToolkit\HelpdeskToolkit.psd1') -Force
}

AfterAll {
    Remove-Module -Name 'HelpdeskToolkit' -ErrorAction SilentlyContinue
}

Describe 'Get-RegistryKeyState' {
    BeforeAll {
        # Path of TestRegistry: inside HKEY_CURRENT_USER, as the helper expects it
        $key = New-Item -Path 'TestRegistry:\' -Name 'KeyState'
        $script:subKey = $key.Name -replace '^HKEY_CURRENT_USER\\', ''
        $null = New-ItemProperty -Path $key.PSPath -Name 'ComputerName' -Value 'PC-EXAMPLE01'
        # One deletion (empty destination), then one replacement, as MoveFileEx writes them
        $operations = [string[]]@('\??\C:\Temp\old.tmp', '', '\??\C:\Temp\new.dll', '!\??\C:\Example\app.dll')
        $null = New-ItemProperty -Path $key.PSPath -Name 'Operations' -Value $operations -PropertyType MultiString
    }

    It 'reports a key that exists, without reading any value' {
        $parameters = @{ SubKey = $script:subKey }
        InModuleScope -ModuleName 'HelpdeskToolkit' -Parameters $parameters {
            $state = Get-RegistryKeyState -Hive CurrentUser -SubKey $SubKey
            $state.Exists | Should -BeTrue
            $state.Value | Should -BeNullOrEmpty
        }
    }

    It 'reports a missing key without error' {
        $parameters = @{ SubKey = $script:subKey + '\Missing' }
        InModuleScope -ModuleName 'HelpdeskToolkit' -Parameters $parameters {
            $state = Get-RegistryKeyState -Hive CurrentUser -SubKey $SubKey -ValueName 'ComputerName' -ErrorAction Stop
            $state.Exists | Should -BeFalse
            $state.Value | Should -BeNullOrEmpty
        }
    }

    It 'reads a text value' {
        $parameters = @{ SubKey = $script:subKey }
        InModuleScope -ModuleName 'HelpdeskToolkit' -Parameters $parameters {
            (Get-RegistryKeyState -Hive CurrentUser -SubKey $SubKey -ValueName 'ComputerName').Value | Should -Be 'PC-EXAMPLE01'
        }
    }

    It 'returns an empty value when the value does not exist in an existing key' {
        $parameters = @{ SubKey = $script:subKey }
        InModuleScope -ModuleName 'HelpdeskToolkit' -Parameters $parameters {
            $state = Get-RegistryKeyState -Hive CurrentUser -SubKey $SubKey -ValueName 'Missing'
            $state.Exists | Should -BeTrue
            $state.Value | Should -BeNullOrEmpty
        }
    }

    It 'keeps the empty strings of a multi-string value' {
        $parameters = @{ SubKey = $script:subKey }
        InModuleScope -ModuleName 'HelpdeskToolkit' -Parameters $parameters {
            $state = Get-RegistryKeyState -Hive CurrentUser -SubKey $SubKey -ValueName 'Operations'
            $state.Value.Count | Should -Be 4
            $state.Value[1] | Should -Be ''
        }
    }
}
