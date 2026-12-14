function Get-RegistryKeyState {
    <#
    .SYNOPSIS
        Tells whether a registry key exists and, if asked, reads one of its values.

    .DESCRIPTION
        Private helper used by Get-PendingReboot. Windows signals some states
        by the presence of a key, others by a value, so the helper returns
        both in one object: Exists and Value.

        The registry is opened read-only with RegistryKey.OpenBaseKey and an
        explicit view. The default is the 64-bit view: from a 32-bit
        PowerShell, the HKLM: drive would read SOFTWARE\WOW6432Node and
        answer that a key is missing when it exists.

        A key that does not exist is a normal answer (Exists is False). A key
        that cannot be read throws, so that the caller reports the state as
        unknown instead of "nothing pending".

    .PARAMETER SubKey
        Path of the key inside the hive, for example
        SYSTEM\CurrentControlSet\Control\Session Manager.

    .PARAMETER ValueName
        Value to read. Without it, only the presence of the key is checked.

    .PARAMETER Hive
        LocalMachine (default) or CurrentUser.

    .PARAMETER View
        Registry64 (default), Registry32 or Default (the view of the current
        process).

    .EXAMPLE
        Get-RegistryKeyState -SubKey 'SYSTEM\CurrentControlSet\Control\Session Manager' -ValueName 'PendingFileRenameOperations'
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$SubKey,

        [string]$ValueName,

        [ValidateSet('LocalMachine', 'CurrentUser')]
        [string]$Hive = 'LocalMachine',

        [ValidateSet('Registry64', 'Registry32', 'Default')]
        [string]$View = 'Registry64'
    )

    $baseKey = [Microsoft.Win32.RegistryKey]::OpenBaseKey(
        [Microsoft.Win32.RegistryHive]$Hive,
        [Microsoft.Win32.RegistryView]$View
    )
    try {
        $value = $null
        $key = $baseKey.OpenSubKey($SubKey)
        $exists = $null -ne $key
        if ($exists) {
            try {
                if ($ValueName) {
                    $value = $key.GetValue($ValueName)
                }
            }
            finally {
                $key.Close()
            }
        }

        [pscustomobject]@{
            SubKey = $SubKey
            Exists = $exists
            Value  = $value
        }
    }
    finally {
        $baseKey.Close()
    }
}
