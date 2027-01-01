function Test-DnsServer {
    <#
    .SYNOPSIS
        Asks one DNS server directly and tells whether it answered.

    .DESCRIPTION
        Private helper used by Test-NetworkHealth. Resolving a name proves
        that one path to DNS works, not that every server configured on the
        adapter answers: a dead first server only makes each new name slow,
        which users describe as "the Internet is slow".

        The server is considered alive as soon as it sends a DNS answer, even
        a negative one such as "the name does not exist". Only silence counts
        as a failure. A silent server takes several seconds, the time that
        Resolve-DnsName waits before it gives up.

    .PARAMETER Server
        IP address of the DNS server.

    .PARAMETER Name
        Name to ask for.

    .EXAMPLE
        Test-DnsServer -Server '192.0.2.53' -Name 'www.example.com'

        Returns True when the server answers, False when it stays silent.
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$Server,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$Name
    )

    try {
        $null = Resolve-DnsName -Name $Name -Server $Server -Type A -DnsOnly -QuickTimeout -ErrorAction Stop
        $true
    }
    catch {
        Write-Verbose -Message "${Server}: $($_.Exception.Message)"
        # DNS_ERROR_RCODE_... is a reply of the server; ERROR_TIMEOUT is silence
        $_.FullyQualifiedErrorId -like 'DNS_*'
    }
}
