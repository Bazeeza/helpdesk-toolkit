function Get-PendingReboot {
    <#
    .SYNOPSIS
        Tells whether Windows is waiting for a restart, why, and since when
        the computer has been running.

    .DESCRIPTION
        Get-PendingReboot answers a question asked before any long
        diagnosis: "does this computer simply need a restart?". It reads
        four signals that Windows leaves in the registry:

          ComponentServicing  key RebootPending of Component Based Servicing
                              (updates, roles and features)
          WindowsUpdate       key RebootRequired of Windows Update
          ComputerRename      the active computer name differs from the
                              configured one
          FileOperations      files to delete or replace at the next start
                              (PendingFileRenameOperations)

        The first three mean that a restart is required. The last one alone
        does not: any installer can leave a temporary file to delete at the
        next start. It is then reported as Possible.

        The overall Status is the worst signal found, in this order:
        NotRequired, Unknown, Possible, Required. A signal that cannot be
        read is Unknown, never "nothing pending". Reasons lists each signal
        in one line, ready to paste in the ticket.

        The last boot time and the uptime come from Win32_OperatingSystem.
        They show whether the restart really happened when the user says
        "I already restarted".

        The command only reads: it never restarts the computer.

    .EXAMPLE
        Get-PendingReboot

        Status, reasons, uptime and the four signals of the local computer.

    .EXAMPLE
        Get-PendingReboot | Select-Object -ExpandProperty Reasons

        Only the reasons, one line each, to copy into the ticket.

    .EXAMPLE
        Get-PendingReboot | Select-Object -ExpandProperty Checks

        The four signals as a table: Pending, Clear or Unknown.

    .EXAMPLE
        if ((Get-PendingReboot).RebootRequired) { 'Restart before installing' }

        Check at the start of an installation script: some installers refuse
        to run while a restart is pending.

    .INPUTS
        None

        This command does not accept pipeline input.

    .OUTPUTS
        HelpdeskToolkit.PendingReboot

        One object with Status, RebootRequired, Reasons, Checks, LastBootTime
        and Uptime.

    .NOTES
        Read-only. No administrator rights needed. Local computer only. A
        restart requested by a management tool (Configuration Manager, for
        example) is not checked.

    .LINK
        https://github.com/Bazeeza/helpdesk-toolkit/blob/main/docs/commands/Get-PendingReboot.md

    .LINK
        Get-SystemReport

    .LINK
        https://learn.microsoft.com/en-us/windows/win32/api/winbase/nf-winbase-movefileexa

    .LINK
        https://learn.microsoft.com/en-us/windows/win32/api/sysinfoapi/nf-sysinfoapi-setcomputernameexw
    #>
    [CmdletBinding()]
    [OutputType('HelpdeskToolkit.PendingReboot')]
    param()

    $checks = [System.Collections.Generic.List[object]]::new()
    $fileOperationCount = $null

    foreach ($name in 'ComponentServicing', 'WindowsUpdate', 'ComputerRename', 'FileOperations') {
        $status = 'Clear'
        $detail = 'Nothing pending'
        try {
            switch ($name) {
                # The key exists only while a restart is pending: its presence is the signal
                'ComponentServicing' {
                    $state = Get-RegistryKeyState -SubKey 'SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending'
                    if ($state.Exists) {
                        $status = 'Pending'
                        $detail = 'Windows servicing is waiting for a restart (updates, roles or features)'
                    }
                }
                'WindowsUpdate' {
                    $state = Get-RegistryKeyState -SubKey 'SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired'
                    if ($state.Exists) {
                        $status = 'Pending'
                        $detail = 'Windows Update is waiting for a restart'
                    }
                }
                # A new name is written at once, but becomes active at the next start
                'ComputerRename' {
                    $nameKey = 'SYSTEM\CurrentControlSet\Control\ComputerName'
                    $activeName = [string](Get-RegistryKeyState -SubKey "$nameKey\ActiveComputerName" -ValueName 'ComputerName').Value
                    $configuredName = [string](Get-RegistryKeyState -SubKey "$nameKey\ComputerName" -ValueName 'ComputerName').Value
                    if (-not $activeName -or -not $configuredName) {
                        $status = 'Unknown'
                        $detail = 'Computer name not found in the registry'
                    }
                    elseif ($activeName -ne $configuredName) {
                        $status = 'Pending'
                        $detail = "Computer name change from $activeName to $configuredName is waiting for a restart"
                    }
                }
                'FileOperations' {
                    $state = Get-RegistryKeyState -SubKey 'SYSTEM\CurrentControlSet\Control\Session Manager' -ValueName 'PendingFileRenameOperations'
                    $entries = @($state.Value | Where-Object { $null -ne $_ })
                    # Pairs of strings: source, then destination (empty for a deletion)
                    $fileOperationCount = [int][math]::Ceiling($entries.Count / 2)
                    if ($fileOperationCount -gt 0) {
                        $status = 'Pending'
                        $detail = "$fileOperationCount file operation(s) planned for the next start"
                    }
                }
            }
        }
        catch {
            $status = 'Unknown'
            $detail = "Cannot be read: $($_.Exception.Message)"
        }

        $check = [pscustomobject]@{
            PSTypeName = 'HelpdeskToolkit.PendingReboot.Check'
            Name       = $name
            Status     = $status
            Detail     = $detail
        }
        $check | Add-Member -MemberType ScriptMethod -Name 'ToString' -Force -Value {
            '{0}: {1}' -f $this.Name, $this.Status
        }
        $checks.Add($check)
    }

    # --- Overall status -------------------------------------------------------
    $pending = @($checks | Where-Object { $_.Status -eq 'Pending' } | ForEach-Object { $_.Name })
    $unknown = @($checks | Where-Object { $_.Status -eq 'Unknown' })
    if (@($pending | Where-Object { $_ -ne 'FileOperations' }).Count -gt 0) {
        $overall = 'Required'
    }
    elseif ($pending.Count -gt 0) {
        # Only file operations: common after an installation, proof of nothing
        $overall = 'Possible'
    }
    elseif ($unknown.Count -gt 0) {
        $overall = 'Unknown'
    }
    else {
        $overall = 'NotRequired'
    }

    $reasons = @(
        foreach ($check in $checks) {
            switch ($check.Status) {
                'Pending' { $check.Detail }
                'Unknown' { '{0} not checked. {1}' -f $check.Name, $check.Detail }
            }
        }
    )

    # --- Since when is the computer running? ------------------------------------
    $lastBootTime = $null
    $uptime = $null
    $uptimeText = $null
    try {
        $os = Get-CimInstance -ClassName 'Win32_OperatingSystem' -ErrorAction Stop
        $lastBootTime = $os.LastBootUpTime
        $uptime = $os.LocalDateTime - $os.LastBootUpTime
        if ($uptime -lt [timespan]::Zero) {
            $uptime = [timespan]::Zero
        }
        $uptimeText = Format-Uptime -Duration $uptime
    }
    catch {
        # The signals are still worth reporting without the uptime
        Write-Warning -Message "Uptime not available: $($_.Exception.Message)"
    }

    [pscustomobject]@{
        PSTypeName         = 'HelpdeskToolkit.PendingReboot'
        ComputerName       = $env:COMPUTERNAME
        Status             = $overall
        RebootRequired     = ($overall -eq 'Required')
        Reasons            = [string[]]$reasons
        FileOperationCount = $fileOperationCount
        LastBootTime       = $lastBootTime
        Uptime             = $uptime
        UptimeText         = $uptimeText
        Checks             = $checks.ToArray()
        CollectedAt        = Get-Date
    }
}
