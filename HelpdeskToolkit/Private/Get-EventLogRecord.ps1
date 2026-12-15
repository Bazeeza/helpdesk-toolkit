function Get-EventLogRecord {
    <#
    .SYNOPSIS
        Reads the events of one provider and one event ID since a date, and
        separates "no event" from "log not readable".

    .DESCRIPTION
        Private helper used by Get-CrashHistory. Get-WinEvent reports an
        empty result as an error ("No events were found that match the
        specified selection criteria"). The helper turns that error into an
        empty array, because no event is a normal answer.

        Get-WinEvent can also answer "no events" for a log that the current
        user is not allowed to read. The helper therefore opens the log first
        with Get-WinEvent -ListLog: a refused access throws, so that the
        caller reports the source as unknown instead of "nothing found".

        A provider that is not registered on the computer cannot have written
        any event: it also gives an empty array. Every other error is thrown.

    .PARAMETER LogName
        Name of the log, for example System or Application.

    .PARAMETER ProviderName
        Name of the event provider, for example Microsoft-Windows-Kernel-Power.

    .PARAMETER Id
        Event ID to read.

    .PARAMETER StartTime
        Oldest event to return.

    .EXAMPLE
        Get-EventLogRecord -LogName 'System' -ProviderName 'Microsoft-Windows-Kernel-Power' -Id 41 -StartTime (Get-Date).AddDays(-14)
    #>
    [CmdletBinding()]
    [OutputType([object[]])]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$LogName,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$ProviderName,

        [Parameter(Mandatory = $true)]
        [int]$Id,

        [Parameter(Mandatory = $true)]
        [datetime]$StartTime
    )

    # Throws when the log is missing or when access is refused
    $null = Get-WinEvent -ListLog $LogName -ErrorAction Stop

    $filter = @{
        LogName      = $LogName
        ProviderName = $ProviderName
        Id           = $Id
        StartTime    = $StartTime
    }
    try {
        $records = @(Get-WinEvent -FilterHashtable $filter -ErrorAction Stop)
    }
    catch {
        if ($_.FullyQualifiedErrorId -like 'NoMatchingEventsFound*' -or
            $_.FullyQualifiedErrorId -like 'NoMatchingProvidersFound*') {
            $records = @()
        }
        else {
            throw
        }
    }

    # The comma keeps an empty or single-item array as an array
    , $records
}
