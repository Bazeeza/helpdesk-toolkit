function Get-CrashHistory {
    <#
    .SYNOPSIS
        Summarizes the unexpected restarts and the application crashes of the
        last days, from the System and Application event logs.

    .DESCRIPTION
        Get-CrashHistory answers "my computer restarts by itself" and "this
        program keeps closing" with dates and counts instead of impressions.
        It reads four kinds of events, recorded by Windows itself:

          UnexpectedRestart   System log, Microsoft-Windows-Kernel-Power,
                              event 41: Windows restarted without a clean
                              shutdown. A non-zero BugcheckCode means a stop
                              error (blue screen); zero means a power loss, a
                              forced power off or a freeze. A non-zero
                              PowerButtonTimestamp means that someone held
                              the power button down.
          UnexpectedShutdown  System log, EventLog, event 6008: the previous
                              shutdown was unexpected.
          ApplicationCrash    Application log, Application Error, event 1000:
                              a program stopped working.
          ApplicationHang     Application log, Application Hang, event 1002:
                              a program stopped responding and was closed.

        One incident often writes both event 41 and event 6008: the two
        counts are shown separately, they are not added.

        The overall Status is the worst finding, in this order: Stable,
        Unknown, ApplicationIssues, Unstable. A log that cannot be read is
        Unknown, never "nothing found". The same applies to a log that starts
        after the first day of the period, because it was cleared, is full or
        belongs to a new computer: PeriodCovered is then False and Reasons
        gives the date of its oldest event. Reasons sums up each finding in one
        line, ready to paste in the ticket. TopApplications lists the programs
        that crash or hang the most.

        Only the name and version of the program are kept: the paths of the
        events are left out, because they can contain the name of the user.

        The command only reads: it never clears or changes an event log.

    .PARAMETER Days
        Number of days to look back, from 1 to 90. The default is 14.

    .EXAMPLE
        Get-CrashHistory

        Status, reasons, most frequent programs and the four checks for the
        last 14 days.

    .EXAMPLE
        Get-CrashHistory -Days 30 | Select-Object -ExpandProperty Reasons

        Only the reasons for the last 30 days, one line each, to copy into
        the ticket.

    .EXAMPLE
        Get-CrashHistory | Select-Object -ExpandProperty Events | Format-Table

        Every event found, newest first: time, category, event ID, program
        and detail.

    .EXAMPLE
        Get-CrashHistory | Select-Object -ExpandProperty TopApplications

        The programs that crash or hang the most, with their last occurrence.

    .INPUTS
        None

        This command does not accept pipeline input.

    .OUTPUTS
        HelpdeskToolkit.CrashHistory

        One object with Status, Reasons, the counts of each kind of event,
        StopCodes, TopApplications, Events and Checks.

    .NOTES
        Read-only. No administrator rights needed: the System and Application
        logs are readable by a standard user. Local computer only. A stop
        error that left no event 41 (a computer that never started again,
        for example) cannot be seen.

    .LINK
        https://github.com/Bazeeza/helpdesk-toolkit/blob/main/docs/commands/Get-CrashHistory.md

    .LINK
        Get-PendingReboot

    .LINK
        https://learn.microsoft.com/en-us/troubleshoot/windows-client/performance/event-id-41-restart

    .LINK
        https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.diagnostics/get-winevent
    #>
    [CmdletBinding()]
    [OutputType('HelpdeskToolkit.CrashHistory')]
    param(
        [ValidateRange(1, 90)]
        [int]$Days = 14
    )

    $since = (Get-Date).Date.AddDays(-$Days)
    $sources = @(
        @{ Name = 'UnexpectedRestart'; LogName = 'System'; ProviderName = 'Microsoft-Windows-Kernel-Power'; Id = 41 }
        @{ Name = 'UnexpectedShutdown'; LogName = 'System'; ProviderName = 'EventLog'; Id = 6008 }
        @{ Name = 'ApplicationCrash'; LogName = 'Application'; ProviderName = 'Application Error'; Id = 1000 }
        @{ Name = 'ApplicationHang'; LogName = 'Application'; ProviderName = 'Application Hang'; Id = 1002 }
    )

    # Value of one event property, or $null when the event has fewer properties
    $readProperty = {
        param($Record, [int]$Index)
        if ($Record.PSObject.Properties['Properties'] -and @($Record.Properties).Count -gt $Index) {
            $Record.Properties[$Index].Value
        }
    }

    $checks = [System.Collections.Generic.List[object]]::new()
    $events = [System.Collections.Generic.List[object]]::new()
    $counts = @{}
    $powerButtonCount = 0

    foreach ($source in $sources) {
        $status = 'Clear'
        $count = $null
        $detail = 'No event'
        try {
            $records = Get-EventLogRecord -LogName $source.LogName -ProviderName $source.ProviderName -Id $source.Id -StartTime $since
            $count = @($records).Count
            if ($count -gt 0) {
                $status = 'Found'
                $detail = '{0} event(s) {1} {2} in the {3} log' -f $count, $source.ProviderName, $source.Id, $source.LogName
            }

            foreach ($record in $records) {
                $application = $null
                $version = $null
                $stopCode = $null
                switch ($source.Name) {
                    'UnexpectedRestart' {
                        # BugcheckCode is the first value of event 41, PowerButtonTimestamp the seventh
                        $bugcheck = & $readProperty $record 0
                        $powerButton = & $readProperty $record 6
                        if ($bugcheck -and [uint64]$bugcheck -ne 0) {
                            $stopCode = '0x{0:X8}' -f [uint64]$bugcheck
                            $eventDetail = "Restarted after a stop error (blue screen), code $stopCode"
                        }
                        elseif ($powerButton -and [uint64]$powerButton -ne 0) {
                            $powerButtonCount++
                            $eventDetail = 'Restarted after the power button was held down'
                        }
                        else {
                            $eventDetail = 'Restarted without a clean shutdown: power loss, forced power off or freeze'
                        }
                    }
                    'UnexpectedShutdown' {
                        $eventDetail = 'The previous shutdown was unexpected'
                    }
                    'ApplicationCrash' {
                        $application = [string](& $readProperty $record 0)
                        $version = [string](& $readProperty $record 1)
                        $module = [string](& $readProperty $record 3)
                        $exception = [string](& $readProperty $record 6)
                        $eventDetail = 'Stopped working'
                        if ($module) {
                            $eventDetail += ", faulting module $module"
                        }
                        if ($exception) {
                            $eventDetail += ", exception code 0x$exception"
                        }
                    }
                    'ApplicationHang' {
                        $application = [string](& $readProperty $record 0)
                        $version = [string](& $readProperty $record 1)
                        $eventDetail = 'Stopped responding and was closed'
                    }
                }

                $events.Add([pscustomobject]@{
                        PSTypeName  = 'HelpdeskToolkit.CrashHistory.Event'
                        TimeCreated = $record.TimeCreated
                        Category    = $source.Name
                        EventId     = $source.Id
                        Application = $(if ($application) { $application } else { $null })
                        Version     = $(if ($version) { $version } else { $null })
                        StopCode    = $stopCode
                        Detail      = $eventDetail
                    })
            }
        }
        catch {
            $status = 'Unknown'
            $count = $null
            $detail = "Cannot be read: $($_.Exception.Message)"
        }
        $counts[$source.Name] = $count

        $check = [pscustomobject]@{
            PSTypeName = 'HelpdeskToolkit.CrashHistory.Check'
            Name       = $source.Name
            Status     = $status
            Count      = $count
            Detail     = $detail
        }
        $check | Add-Member -MemberType ScriptMethod -Name 'ToString' -Force -Value {
            '{0}: {1}' -f $this.Name, $this.Status
        }
        $checks.Add($check)
    }

    $sortedEvents = @($events | Sort-Object -Property 'TimeCreated' -Descending)

    # --- Programs that crash or hang the most -----------------------------------
    $topApplications = @(
        $sortedEvents |
            Where-Object { $_.Application } |
            Group-Object -Property 'Application' |
            ForEach-Object {
                $group = @($_.Group)
                $item = [pscustomobject]@{
                    PSTypeName  = 'HelpdeskToolkit.CrashHistory.Application'
                    Application = $_.Name
                    Crashes     = @($group | Where-Object { $_.Category -eq 'ApplicationCrash' }).Count
                    Hangs       = @($group | Where-Object { $_.Category -eq 'ApplicationHang' }).Count
                    Total       = $group.Count
                    LastSeen    = $group[0].TimeCreated
                }
                $item | Add-Member -MemberType ScriptMethod -Name 'ToString' -Force -Value {
                    '{0} ({1})' -f $this.Application, $this.Total
                }
                $item
            } |
            Sort-Object -Property @{ Expression = 'Total'; Descending = $true }, @{ Expression = 'LastSeen'; Descending = $true } |
            Select-Object -First 5
    )

    $stopCodes = @($sortedEvents | Where-Object { $_.StopCode } | ForEach-Object { $_.StopCode } | Select-Object -Unique)

    # --- Do the logs really go back to the first day? ---------------------------
    $gaps = @(
        foreach ($logName in 'System', 'Application') {
            $names = @($sources | Where-Object { $_.LogName -eq $logName } | ForEach-Object { $_.Name })
            if (@($checks | Where-Object { $_.Name -in $names -and $_.Status -ne 'Unknown' }).Count -eq 0) {
                # Not readable: already said by the checks of this log
                continue
            }
            try {
                $start = Get-EventLogStart -LogName $logName
                if ($null -eq $start) {
                    "The $logName log is empty: it says nothing about the last $Days days"
                }
                elseif ($start -gt $since) {
                    "The $logName log starts on {0}: the days before are not covered" -f
                    $start.ToString('yyyy-MM-dd HH:mm', [System.Globalization.CultureInfo]::InvariantCulture)
                }
            }
            catch {
                "The first day of the $logName log cannot be read: $($_.Exception.Message)"
            }
        }
    )

    # --- Overall status and reasons ---------------------------------------------
    $systemFound = @($checks | Where-Object { $_.Status -eq 'Found' -and $_.Name -like 'Unexpected*' }).Count -gt 0
    $applicationFound = @($checks | Where-Object { $_.Status -eq 'Found' -and $_.Name -like 'Application*' }).Count -gt 0
    $unknown = @($checks | Where-Object { $_.Status -eq 'Unknown' }).Count -gt 0
    if ($systemFound) {
        $overall = 'Unstable'
    }
    elseif ($applicationFound) {
        $overall = 'ApplicationIssues'
    }
    elseif ($unknown -or $gaps.Count -gt 0) {
        $overall = 'Unknown'
    }
    else {
        $overall = 'Stable'
    }

    $lastOf = {
        param([string]$Category)
        $last = @($sortedEvents | Where-Object { $_.Category -eq $Category })[0]
        if ($last -and $last.TimeCreated) {
            ([datetime]$last.TimeCreated).ToString('yyyy-MM-dd HH:mm', [System.Globalization.CultureInfo]::InvariantCulture)
        }
    }

    $reasons = @(
        foreach ($check in $checks) {
            if ($check.Status -eq 'Unknown') {
                '{0} not checked. {1}' -f $check.Name, $check.Detail
                continue
            }
            if ($check.Status -ne 'Found') {
                continue
            }
            $last = & $lastOf $check.Name
            switch ($check.Name) {
                'UnexpectedRestart' {
                    $line = '{0} unexpected restart(s) (Kernel-Power 41), last on {1}' -f $check.Count, $last
                    if ($stopCodes.Count -gt 0) {
                        $line += '; stop code(s): {0}' -f ($stopCodes -join ', ')
                    }
                    if ($powerButtonCount -gt 0) {
                        $line += '; power button held down: {0}' -f $powerButtonCount
                    }
                    $line
                }
                'UnexpectedShutdown' {
                    '{0} unexpected shutdown(s) (EventLog 6008), last on {1}' -f $check.Count, $last
                }
                'ApplicationCrash' {
                    $line = '{0} application crash(es) (Application Error 1000), last on {1}' -f $check.Count, $last
                    $top = @($topApplications | Where-Object { $_.Crashes -gt 0 } | Sort-Object -Property 'Crashes' -Descending)[0]
                    if ($top) {
                        $line += '; most frequent: {0} ({1})' -f $top.Application, $top.Crashes
                    }
                    $line
                }
                'ApplicationHang' {
                    $line = '{0} application hang(s) (Application Hang 1002), last on {1}' -f $check.Count, $last
                    $top = @($topApplications | Where-Object { $_.Hangs -gt 0 } | Sort-Object -Property 'Hangs' -Descending)[0]
                    if ($top) {
                        $line += '; most frequent: {0} ({1})' -f $top.Application, $top.Hangs
                    }
                    $line
                }
            }
        }
    )

    [pscustomobject]@{
        PSTypeName              = 'HelpdeskToolkit.CrashHistory'
        ComputerName            = $env:COMPUTERNAME
        Days                    = $Days
        Since                   = $since
        Status                  = $overall
        Reasons                 = [string[]]@($reasons + $gaps)
        PeriodCovered           = (-not $unknown -and $gaps.Count -eq 0)
        UnexpectedRestartCount  = $counts['UnexpectedRestart']
        UnexpectedShutdownCount = $counts['UnexpectedShutdown']
        ApplicationCrashCount   = $counts['ApplicationCrash']
        ApplicationHangCount    = $counts['ApplicationHang']
        StopCodes               = [string[]]$stopCodes
        TopApplications         = $topApplications
        Events                  = $sortedEvents
        Checks                  = $checks.ToArray()
        CollectedAt             = Get-Date
    }
}
