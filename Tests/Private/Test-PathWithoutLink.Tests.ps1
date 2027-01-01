#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.2.0' }
<#
    Real folders and junctions in Pester's TestDrive: a junction needs no
    administrator rights, unlike a symbolic link.
#>

BeforeAll {
    $repoRoot = Split-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -Parent
    Import-Module -Name (Join-Path -Path $repoRoot -ChildPath 'HelpdeskToolkit\HelpdeskToolkit.psd1') -Force

    $script:root = Join-Path -Path $TestDrive -ChildPath 'Temp'
    $outside = Join-Path -Path $TestDrive -ChildPath 'Documents'
    $null = New-Item -Path (Join-Path -Path $script:root -ChildPath 'Setup\Cache') -ItemType Directory -Force
    $null = New-Item -Path (Join-Path -Path $outside -ChildPath 'Cache') -ItemType Directory -Force
    $null = New-Item -Path (Join-Path -Path $script:root -ChildPath 'Setup\Cache\old.log') -ItemType File
    $null = New-Item -Path (Join-Path -Path $outside -ChildPath 'Cache\old.log') -ItemType File
    $null = New-Item -Path (Join-Path -Path $script:root -ChildPath 'Link') -ItemType Junction -Value $outside
}

AfterAll {
    Remove-Module -Name 'HelpdeskToolkit' -ErrorAction SilentlyContinue
}

Describe 'Test-PathWithoutLink' {
    It 'answers <Expected> for <Case>' -ForEach @(
        @{ Case = 'a file in real folders'; Child = 'Setup\Cache\old.log'; Expected = $true }
        @{ Case = 'a real folder'; Child = 'Setup\Cache'; Expected = $true }
        @{ Case = 'a junction'; Child = 'Link'; Expected = $false }
        @{ Case = 'a file reached through a junction higher in the path'; Child = 'Link\Cache\old.log'; Expected = $false }
        @{ Case = 'an item that does not exist any more'; Child = 'Setup\gone.tmp'; Expected = $false }
        @{ Case = 'a path that climbs out of the folder'; Child = '..\Documents\Cache\old.log'; Expected = $false }
        @{ Case = 'the temporary folder itself'; Child = '.'; Expected = $false }
    ) {
        $parameters = @{ Path = (Join-Path -Path $script:root -ChildPath $Child); Root = $script:root }
        InModuleScope -ModuleName 'HelpdeskToolkit' -Parameters @{ Arguments = $parameters } {
            Test-PathWithoutLink @Arguments
        } | Should -Be $Expected
    }

    It 'is not fooled by a folder whose name starts like the root' {
        $sibling = Join-Path -Path $TestDrive -ChildPath 'Temporary'
        $null = New-Item -Path $sibling -ItemType Directory
        $parameters = @{ Path = $sibling; Root = $script:root }
        InModuleScope -ModuleName 'HelpdeskToolkit' -Parameters @{ Arguments = $parameters } {
            Test-PathWithoutLink @Arguments
        } | Should -BeFalse
    }
}
