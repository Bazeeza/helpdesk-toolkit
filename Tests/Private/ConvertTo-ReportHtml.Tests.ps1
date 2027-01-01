#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.2.0' }
<#
    ConvertTo-ReportHtml only turns objects into text, so it is tested with
    fictitious results shaped like the ones of the public commands:
    documentation addresses (192.0.2.0/24, RFC 5737), the documentation MAC
    block (00-00-5E-00-53-xx, RFC 7042) and example names only.
#>

BeforeAll {
    $repoRoot = Split-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -Parent
    Import-Module -Name (Join-Path -Path $repoRoot -ChildPath 'HelpdeskToolkit\HelpdeskToolkit.psd1') -Force

    function New-FakeSystemReport {
        [pscustomobject]@{
            ComputerName      = 'PC-EXAMPLE01'
            Manufacturer      = 'Example Corp'
            Model             = 'Example 15'
            SerialNumber      = $null
            BiosVersion       = '1.2.3'
            OperatingSystem   = 'Microsoft Windows 11 Pro'
            Version           = '10.0.26100'
            Build             = '26100'
            Architecture      = '64-bit'
            InstallDate       = [datetime]::new(2025, 3, 14, 9, 30, 0)
            Processor         = 'Example CPU 3.0 GHz'
            Cores             = 4
            LogicalProcessors = 8
            Memory            = '16 GB'
            MemoryUsedPercent = 42.5
            Disks             = @([pscustomobject]@{ Drive = 'C:'; Label = 'OS'; FileSystem = 'NTFS'; Size = '476.94 GB'; Free = '120.5 GB'; FreePercent = 25.3 })
            LastBootTime      = [datetime]::new(2026, 11, 1, 8, 0, 0)
            UptimeText        = '7d 2h 15m'
        }
    }

    function New-FakeNetworkHealth {
        param([bool]$Healthy = $true, [string]$GatewayStatus = 'Pass')
        $checks = @(
            [pscustomobject]@{ Step = 1; Name = 'Link'; Status = 'Pass'; Detail = 'Ethernet is Up at 1 Gbps.' }
            [pscustomobject]@{ Step = 2; Name = 'IP address'; Status = 'Pass'; Detail = '192.0.2.10/24 (Dhcp).' }
            [pscustomobject]@{ Step = 3; Name = 'Gateway'; Status = $GatewayStatus; Detail = '192.0.2.1 answered in 1 ms.' }
        )
        $failedStep = $null
        $diagnosis = 'Every layer answered: the remaining problem is the application.'
        if (-not $Healthy) {
            $checks[1].Status = 'Fail'
            $checks[1].Detail = 'APIPA address 169.254.10.20: no DHCP server answered.'
            $failedStep = 'IP address'
            $diagnosis = 'DHCP problem: run ipconfig /release and ipconfig /renew.'
        }
        [pscustomobject]@{
            InterfaceAlias       = 'Ethernet'
            InterfaceDescription = 'Example Gigabit Adapter'
            LinkSpeed            = '1 Gbps'
            MacAddress           = '00-00-5E-00-53-01'
            IPv4Address          = '192.0.2.10'
            PrefixLength         = 24
            AddressSource        = 'Dhcp'
            DefaultGateway       = '192.0.2.1'
            DnsServers           = @('192.0.2.53', '192.0.2.54')
            Healthy              = $Healthy
            FailedStep           = $failedStep
            Diagnosis            = $diagnosis
            Checks               = $checks
        }
    }

    function New-FakeDiskHealth {
        param([string]$Status = 'OK', [string[]]$Issues = @(), [bool]$ReliabilityAvailable = $false)
        [pscustomobject]@{
            Status          = $Status
            Issues          = $Issues
            Volumes         = @([pscustomobject]@{ Drive = 'C:'; Label = 'OS'; FileSystem = 'NTFS'; Size = '476.94 GB'; Free = '41.2 GB'; FreePercent = 8.6; Status = $Status })
            PhysicalDisks   = @([pscustomobject]@{
                    DeviceId = '0'; Name = 'Example Drive 0'; MediaType = 'SSD'; BusType = 'NVMe'; Size = '476.94 GB'
                    HealthStatus = 'Healthy'; ReliabilityAvailable = $ReliabilityAvailable; Temperature = $null; Wear = $null; PowerOnHours = $null; Status = 'OK'
                })
            WarningPercent  = 15
            CriticalPercent = 5
        }
    }

    function New-FakeSoftware {
        param([string]$Name)
        [pscustomobject]@{ Name = $Name; Version = '1.0'; Publisher = 'Example Publisher'; InstallDate = [datetime]::new(2026, 1, 15); Scope = 'Machine'; Architecture = '64-bit' }
    }

    function New-FakePendingReboot {
        param([string]$Status = 'NotRequired', [string[]]$Reasons = @())
        $checkStatus = 'Clear'
        if ($Status -eq 'Required') { $checkStatus = 'Pending' }
        [pscustomobject]@{
            Status       = $Status
            Reasons      = $Reasons
            LastBootTime = [datetime]::new(2026, 11, 1, 8, 0, 0)
            UptimeText   = '7d 2h 15m'
            Checks       = @(
                [pscustomobject]@{ Name = 'ComponentServicing'; Status = 'Clear'; Detail = 'Nothing pending' }
                [pscustomobject]@{ Name = 'WindowsUpdate'; Status = $checkStatus; Detail = 'Windows Update is waiting for a restart' }
            )
        }
    }

    function New-FakeCrashHistory {
        param([string]$Status = 'Stable', [string[]]$Reasons = @(), [int]$EventCount = 0)
        $events = @(
            for ($i = 0; $i -lt $EventCount; $i++) {
                [pscustomobject]@{
                    TimeCreated = [datetime]::new(2026, 11, 7, 12, 0, 0).AddHours(-$i)
                    Category    = 'ApplicationCrash'
                    EventId     = 1000
                    Application = 'editor.exe'
                    Detail      = 'Stopped working'
                }
            }
        )
        $applications = @()
        if ($EventCount -gt 0) {
            $applications = @([pscustomobject]@{ Application = 'editor.exe'; Crashes = $EventCount; Hangs = 0; Total = $EventCount; LastSeen = [datetime]::new(2026, 11, 7, 12, 0, 0) })
        }
        [pscustomobject]@{
            Days            = 14
            Status          = $Status
            Reasons         = $Reasons
            TopApplications = $applications
            Events          = $events
            Checks          = @(
                [pscustomobject]@{ Name = 'UnexpectedRestart'; Status = 'Clear'; Count = 0; Detail = 'No event' }
                [pscustomobject]@{ Name = 'ApplicationCrash'; Status = $(if ($EventCount) { 'Found' } else { 'Clear' }); Count = $EventCount; Detail = 'Application Error 1000' }
            )
        }
    }

    $all = @('System', 'Network', 'Disk', 'Software')
}

AfterAll {
    Remove-Module -Name 'HelpdeskToolkit' -ErrorAction SilentlyContinue
}

Describe 'ConvertTo-ReportHtml' {
    Context 'Complete report of a healthy computer' {
        BeforeAll {
            $parameters = @{
                ComputerName      = 'PC-EXAMPLE01'
                Section           = $all
                SystemReport      = New-FakeSystemReport
                NetworkHealth     = New-FakeNetworkHealth
                DiskHealth        = New-FakeDiskHealth
                InstalledSoftware = @((New-FakeSoftware -Name 'Example Editor'), (New-FakeSoftware -Name 'Example Viewer'))
                TicketNumber      = 'INC-0042'
                GeneratedAt       = [datetime]::new(2026, 11, 8, 14, 5, 9)
                ModuleVersion     = '0.6.0'
            }
            $html = InModuleScope -ModuleName 'HelpdeskToolkit' -Parameters $parameters {
                param($ComputerName, $Section, $SystemReport, $NetworkHealth, $DiskHealth, $InstalledSoftware, $TicketNumber, $GeneratedAt, $ModuleVersion)
                ConvertTo-ReportHtml @PSBoundParameters
            }
        }

        It 'is one complete HTML document' {
            $html | Should -BeLike '<!DOCTYPE html>*</html>'
            $html | Should -Match '<meta charset="utf-8">'
            ([regex]::Matches($html, '<style>')).Count | Should -Be 1
        }

        It 'allows the embedded style only, no script or external resource' {
            $html | Should -Match "<meta http-equiv=""Content-Security-Policy"" content=""default-src 'none'; style-src 'unsafe-inline'"">"
            $html | Should -Not -Match '<script'
            $html | Should -Not -Match '<link'
            $html | Should -Not -Match 'src='
        }

        It 'names the computer, the ticket and the time in the title and header' {
            $html | Should -Match '<title>Helpdesk report - PC-EXAMPLE01 - ticket INC-0042</title>'
            $html | Should -Match '<dt>Ticket</dt><dd>INC-0042</dd>'
            $html | Should -Match '<dt>Generated</dt><dd>2026-11-08 14:05:09 \(UTC[+-]\d\d:\d\d\)</dd>'
            $html | Should -Match 'Generated by HelpdeskToolkit 0.6.0'
        }

        It 'writes the four sections in a fixed order, each linked from the contents' {
            $positions = foreach ($id in 'system', 'network', 'disk', 'software') {
                $html | Should -Match ('<a href="#{0}">' -f $id)
                $html.IndexOf(('<section id="{0}"' -f $id))
            }
            $positions | Should -Not -Contain -1
            ($positions -join ',') | Should -Be (($positions | Sort-Object) -join ',')
        }

        It 'writes one summary card per section' {
            ([regex]::Matches($html, '<div class="card[ "]')).Count | Should -Be 4
            $html | Should -Match '<div class="card-value">2 programs</div>'
            $html | Should -Match '<div class="card-value">Every step answered</div>'
        }

        It 'shows the system facts and says when a value is not reported' {
            $html | Should -Match '<td>Model</td><td>Example 15</td>'
            $html | Should -Match '<td>Serial number</td><td>Not reported</td>'
            $html | Should -Match '<td>Processor</td><td>Example CPU 3.0 GHz \(4 cores, 8 logical processors\)</td>'
            $html | Should -Match '<td>Memory</td><td>16 GB \(42.5 % in use\)</td>'
            $html | Should -Match '<td>Windows installed</td><td>2025-03-14</td>'
        }

        It 'shows the network steps with their status and the diagnosis' {
            $html | Should -Match '<h2 id="network-title">Network <span class="badge badge-ok">Pass</span></h2>'
            $html | Should -Match '<td>3</td><td>Gateway</td><td><span class="badge badge-ok">Pass</span></td>'
            $html | Should -Match '<td>DNS servers</td><td>192.0.2.53, 192.0.2.54</td>'
            $html | Should -Match '<td>IPv4 address</td><td>192.0.2.10/24</td>'
        }

        It 'shows the volumes with a free space bar and the thresholds used' {
            $html | Should -Match 'style="width:8.6%"'
            $html | Should -Match 'Warning below 15 % of free space, Critical below 5 %'
            $html | Should -Match '<p class="callout callout-ok">No issue found.</p>'
        }

        It 'explains why the drive counters are missing' {
            $html | Should -Match 'Windows usually gives them only to PowerShell run as administrator'
        }

        It 'lists the programs with their install date' {
            $html | Should -Match '<td>Example Viewer</td><td>1.0</td><td>Example Publisher</td><td>2026-01-15</td>'
        }
    }

    Context 'Problems found' {
        It 'shows a failed network as Fail with the step where it stops' {
            $html = InModuleScope -ModuleName 'HelpdeskToolkit' -Parameters @{ Network = (New-FakeNetworkHealth -Healthy $false) } {
                param($Network)
                ConvertTo-ReportHtml -ComputerName 'PC-EXAMPLE01' -Section 'Network' -NetworkHealth $Network
            }
            $html | Should -Match '<div class="card card-crit">'
            $html | Should -Match 'Stops at: IP address'
            $html | Should -Match '<p class="callout callout-crit"><strong>Diagnosis:</strong> DHCP problem'
        }

        It 'shows a healthy network with a Warning step as Warning' {
            $html = InModuleScope -ModuleName 'HelpdeskToolkit' -Parameters @{ Network = (New-FakeNetworkHealth -GatewayStatus 'Warning') } {
                param($Network)
                ConvertTo-ReportHtml -ComputerName 'PC-EXAMPLE01' -Section 'Network' -NetworkHealth $Network
            }
            $html | Should -Match '<h2 id="network-title">Network <span class="badge badge-warn">Warning</span></h2>'
            $html | Should -Match '<div class="card-value">No step failed, read the warnings</div>'
            $html | Should -Not -Match 'Every step answered'
        }

        It 'lists every disk issue, encoded' {
            $disk = New-FakeDiskHealth -Status 'Warning' -Issues @('C: 41.2 GB free (8.6 %), warning below 15 %', 'Disk 1 (<Example>): health Warning')
            $html = InModuleScope -ModuleName 'HelpdeskToolkit' -Parameters @{ Disk = $disk } {
                param($Disk)
                ConvertTo-ReportHtml -ComputerName 'PC-EXAMPLE01' -Section 'Disk' -DiskHealth $Disk
            }
            $html | Should -Match '<div class="callout callout-warn"><strong>Issues</strong><ul class="issues"><li>C: 41.2 GB free'
            $html | Should -Match '<li>Disk 1 \(&lt;Example&gt;\): health Warning</li>'
            $html | Should -Match '<div class="card-value">2 issues</div>'
        }
    }

    Context 'Pending restart and crash history' {
        It 'places the two sections after the disk and before the software' {
            $parameters = @{
                Disk     = New-FakeDiskHealth
                Restart  = New-FakePendingReboot
                Crashes  = New-FakeCrashHistory
                Software = @(New-FakeSoftware -Name 'Example Editor')
            }
            $html = InModuleScope -ModuleName 'HelpdeskToolkit' -Parameters $parameters {
                param($Disk, $Restart, $Crashes, $Software)
                ConvertTo-ReportHtml -ComputerName 'PC-EXAMPLE01' -Section 'Software', 'Crashes', 'Restart', 'Disk' -DiskHealth $Disk -PendingReboot $Restart -CrashHistory $Crashes -InstalledSoftware $Software
            }
            $positions = foreach ($id in 'disk', 'restart', 'crashes', 'software') { $html.IndexOf(('<section id="{0}"' -f $id)) }
            $positions | Should -Not -Contain -1
            ($positions -join ',') | Should -Be (($positions | Sort-Object) -join ',')
            $html | Should -Match '<a href="#restart">Pending restart</a>'
            $html | Should -Match '<a href="#crashes">Crash history</a>'
        }

        It 'shows a computer with nothing pending and no crash in green' {
            $parameters = @{ Restart = (New-FakePendingReboot); Crashes = (New-FakeCrashHistory) }
            $html = InModuleScope -ModuleName 'HelpdeskToolkit' -Parameters $parameters {
                param($Restart, $Crashes)
                ConvertTo-ReportHtml -ComputerName 'PC-EXAMPLE01' -Section 'Restart', 'Crashes' -PendingReboot $Restart -CrashHistory $Crashes
            }
            $html | Should -Match '<h2 id="restart-title">Pending restart <span class="badge badge-ok">NotRequired</span></h2>'
            $html | Should -Match '<p class="callout callout-ok">No restart pending.</p>'
            $html | Should -Match '<div class="card-value">No restart pending</div><div class="card-detail">Up 7d 2h 15m</div>'
            $html | Should -Match '<td>Last boot</td><td>2026-11-01 08:00</td>'
            $html | Should -Match '<h2 id="crashes-title">Crash history <span class="badge badge-ok">Stable</span></h2>'
            $html | Should -Match 'No unexpected restart and no application crash in the last 14 days.'
            $html | Should -Match '<p class="empty">No program crashed or hung.</p>'
            $html | Should -Match '<div class="card-detail">Last 14 days</div>'
        }

        It 'lists the reasons of a required restart as a warning, encoded' {
            $restart = New-FakePendingReboot -Status 'Required' -Reasons @('Windows Update is waiting for a restart', 'Computer name change from <OLD> to NEW')
            $html = InModuleScope -ModuleName 'HelpdeskToolkit' -Parameters @{ Restart = $restart } {
                param($Restart)
                ConvertTo-ReportHtml -ComputerName 'PC-EXAMPLE01' -Section 'Restart' -PendingReboot $Restart
            }
            $html | Should -Match '<div class="card card-warn">'
            $html | Should -Match '<div class="callout callout-warn"><strong>Reasons</strong><ul class="issues"><li>Windows Update is waiting for a restart</li>'
            $html | Should -Match '<li>Computer name change from &lt;OLD&gt; to NEW</li>'
            $html | Should -Match '<td>WindowsUpdate</td><td><span class="badge badge-warn">Pending</span></td>'
            $html | Should -Not -Match '<OLD>'
        }

        It 'explains that file operations alone do not prove a restart is needed' {
            $html = InModuleScope -ModuleName 'HelpdeskToolkit' -Parameters @{ Restart = (New-FakePendingReboot -Status 'Possible' -Reasons '2 file operation(s) planned for the next start') } {
                param($Restart)
                ConvertTo-ReportHtml -ComputerName 'PC-EXAMPLE01' -Section 'Restart' -PendingReboot $Restart
            }
            $html | Should -Match '<div class="card-value">Restart possible</div>'
            $html | Should -Match 'a restart is advised but not proven necessary'
        }

        It 'shows unexpected restarts as critical' {
            $html = InModuleScope -ModuleName 'HelpdeskToolkit' -Parameters @{ Crashes = (New-FakeCrashHistory -Status 'Unstable' -Reasons '2 unexpected restart(s) (Kernel-Power 41), last on 2026-11-07 09:12') } {
                param($Crashes)
                ConvertTo-ReportHtml -ComputerName 'PC-EXAMPLE01' -Section 'Crashes' -CrashHistory $Crashes
            }
            $html | Should -Match '<div class="card card-crit">'
            $html | Should -Match '<div class="card-value">Unexpected restarts</div>'
            $html | Should -Match '<div class="callout callout-crit"><strong>Findings</strong><ul class="issues"><li>2 unexpected restart\(s\)'
        }

        It 'ranks the crashing programs and keeps only the 20 newest events' {
            $html = InModuleScope -ModuleName 'HelpdeskToolkit' -Parameters @{ Crashes = (New-FakeCrashHistory -Status 'ApplicationIssues' -Reasons '25 application crash(es)' -EventCount 25) } {
                param($Crashes)
                ConvertTo-ReportHtml -ComputerName 'PC-EXAMPLE01' -Section 'Crashes' -CrashHistory $Crashes
            }
            $html | Should -Match '<div class="card card-warn">'
            $html | Should -Match '<td>editor.exe</td><td>25</td><td>0</td><td>25</td><td>2026-11-07 12:00</td>'
            $html | Should -Match '<td>ApplicationCrash</td><td><span class="badge badge-warn">Found</span></td><td>25</td>'
            ([regex]::Matches($html, '<td>Stopped working</td>')).Count | Should -Be 20
            $html | Should -Match 'The 20 newest of 25 events are shown.'
        }
    }

    Context 'Missing data' {
        It 'writes a section that could not be collected, with the reason' {
            $html = InModuleScope -ModuleName 'HelpdeskToolkit' {
                ConvertTo-ReportHtml -ComputerName 'PC-EXAMPLE01' -Section 'System', 'Disk' -SectionError @{ System = 'Access <denied>' } -DiskHealth $null
            }
            $html | Should -Match '<section id="system"'
            $html | Should -Match '<p class="missing">Not collected: Access &lt;denied&gt;</p>'
            $html | Should -Match '<p class="missing">Not collected: The command returned no result.</p>'
            ([regex]::Matches($html, '<span class="badge badge-muted">Not collected</span>')).Count | Should -Be 4
        }

        It 'tells an empty software list apart from a list that was not collected' {
            $empty = InModuleScope -ModuleName 'HelpdeskToolkit' {
                ConvertTo-ReportHtml -ComputerName 'PC-EXAMPLE01' -Section 'Software' -InstalledSoftware @()
            }
            $empty | Should -Match '<p class="empty">No program found.</p>'
            $empty | Should -Match '<div class="card-value">No program</div>'

            $missing = InModuleScope -ModuleName 'HelpdeskToolkit' {
                ConvertTo-ReportHtml -ComputerName 'PC-EXAMPLE01' -Section 'Software'
            }
            $missing | Should -Match 'Not collected'
        }

        It 'writes only the sections asked for, without contents for a single section' {
            $html = InModuleScope -ModuleName 'HelpdeskToolkit' -Parameters @{ Disk = (New-FakeDiskHealth) } {
                param($Disk)
                ConvertTo-ReportHtml -ComputerName 'PC-EXAMPLE01' -Section 'Disk' -DiskHealth $Disk
            }
            $html | Should -Not -Match '<section id="system"'
            $html | Should -Not -Match '<nav class="toc"'
            $html | Should -Not -Match '<dt>Ticket</dt>'
        }
    }

    Context 'Untrusted text' {
        It 'encodes values that come from the computer everywhere they appear' {
            $parameters = @{
                Software = @(New-FakeSoftware -Name '<script>alert(1)</script>')
                Ticket   = 'INC-1'
            }
            $html = InModuleScope -ModuleName 'HelpdeskToolkit' -Parameters $parameters {
                param($Software, $Ticket)
                ConvertTo-ReportHtml -ComputerName 'PC-<b>X</b>' -Section 'Software' -InstalledSoftware $Software -TicketNumber $Ticket
            }
            $html | Should -Not -Match '<script'
            $html | Should -Not -Match '<b>X'
            $html | Should -Match '&lt;script&gt;alert\(1\)&lt;/script&gt;'
            $html | Should -Match '<title>Helpdesk report - PC-&lt;b&gt;X&lt;/b&gt; - ticket INC-1</title>'
        }
    }
}
