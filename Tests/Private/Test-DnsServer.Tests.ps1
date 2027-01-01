#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.2.0' }
<#
    Resolve-DnsName is mocked: no DNS query leaves the computer. The error
    IDs are the ones of the real command. Addresses come from the
    documentation range 192.0.2.0/24 (RFC 5737).
#>

BeforeAll {
    $repoRoot = Split-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -Parent
    Import-Module -Name (Join-Path -Path $repoRoot -ChildPath 'HelpdeskToolkit\HelpdeskToolkit.psd1') -Force
}

AfterAll {
    Remove-Module -Name 'HelpdeskToolkit' -ErrorAction SilentlyContinue
}

Describe 'Test-DnsServer' {
    It 'returns True when the server resolves the name, and asks that server only' {
        Mock -CommandName 'Resolve-DnsName' -ModuleName 'HelpdeskToolkit' -MockWith {
            [pscustomobject]@{ Name = $Name; Type = 'A'; IPAddress = '192.0.2.80' }
        }
        InModuleScope -ModuleName 'HelpdeskToolkit' {
            Test-DnsServer -Server '192.0.2.53' -Name 'www.example.com' | Should -BeTrue
        }
        Should -Invoke -CommandName 'Resolve-DnsName' -ModuleName 'HelpdeskToolkit' -Times 1 -Exactly -ParameterFilter {
            $Server -eq '192.0.2.53' -and $Name -eq 'www.example.com' -and $DnsOnly -and $QuickTimeout
        }
    }

    It 'returns <Expected> for <ErrorId>' -ForEach @(
        @{ ErrorId = 'DNS_ERROR_RCODE_NAME_ERROR'; Expected = $true }
        @{ ErrorId = 'ERROR_TIMEOUT'; Expected = $false }
    ) {
        $script:errorId = "$ErrorId,Microsoft.DnsClient.Commands.ResolveDnsName"
        Mock -CommandName 'Resolve-DnsName' -ModuleName 'HelpdeskToolkit' -MockWith {
            throw [System.Management.Automation.ErrorRecord]::new(
                [System.ComponentModel.Win32Exception]::new('fictitious error'), $script:errorId, 'NotSpecified', $Name)
        }
        InModuleScope -ModuleName 'HelpdeskToolkit' -Parameters @{ Expected = $Expected } {
            param($Expected)
            Test-DnsServer -Server '192.0.2.53' -Name 'www.example.com' | Should -Be $Expected
        }
    }
}
