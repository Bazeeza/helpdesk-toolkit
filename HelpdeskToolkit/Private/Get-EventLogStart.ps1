function Get-EventLogStart {
    <#
    .SYNOPSIS
        Returns the date of the oldest event still kept in a log, or nothing
        when the log is empty.

    .DESCRIPTION
        Private helper used by Get-CrashHistory. A log has a maximum size:
        when it is full, Windows removes the oldest events. A log can also be
        cleared, and the log of a new computer is short. In these cases "no
        event in the last 14 days" can really mean "no event since
        yesterday".

        The helper reads one event only, the oldest one. An empty log returns
        nothing. A log that cannot be opened throws, as in
        Get-EventLogRecord.

    .PARAMETER LogName
        Name of the log, for example System or Application.

    .EXAMPLE
        Get-EventLogStart -LogName 'System'
    #>
    [CmdletBinding()]
    [OutputType([datetime])]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$LogName
    )

    # Throws when the log is missing or when access is refused
    $null = Get-WinEvent -ListLog $LogName -ErrorAction Stop

    try {
        $oldest = Get-WinEvent -LogName $LogName -Oldest -MaxEvents 1 -ErrorAction Stop
        $oldest.TimeCreated
    }
    catch {
        if ($_.FullyQualifiedErrorId -notlike 'NoMatchingEventsFound*') {
            throw
        }
        Write-Verbose -Message "The $LogName log is empty"
    }
}
