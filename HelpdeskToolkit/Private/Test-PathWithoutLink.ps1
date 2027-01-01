function Test-PathWithoutLink {
    <#
    .SYNOPSIS
        Tells whether an item is still inside a folder without any junction
        or symbolic link on the way.

    .DESCRIPTION
        Private helper of Clear-TempFiles, called just before each removal.

        The scan of the temporary folder never enters a link, but time
        passes between the scan and the removal: the confirmation can stay
        on the screen for an hour. Meanwhile a subfolder can be replaced by
        a junction to another folder, and the path found by the scan then
        leads to a file outside the temporary folder.

        The helper reads the attributes of the item and of each folder above
        it, up to Root. It answers False when one of them is a link, when one
        cannot be read, or when the item is not inside Root. Root itself is
        not checked: an administrator may have moved it on purpose.

        This makes the gap very short, it does not remove it: Windows offers
        no "check and delete" in one operation through .NET.

    .PARAMETER Path
        File or folder about to be removed.

    .PARAMETER Root
        Temporary folder that must contain it.

    .EXAMPLE
        Test-PathWithoutLink -Path 'C:\Windows\Temp\Setup\old.log' -Root 'C:\Windows\Temp'
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$Path,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$Root
    )

    try {
        $rootPath = [System.IO.Path]::GetFullPath($Root).TrimEnd('\')
        $current = [System.IO.Path]::GetFullPath($Path).TrimEnd('\')
        if ($current -eq $rootPath) {
            return $false
        }

        while ($current -and $current.Length -gt $rootPath.Length) {
            $attributes = [System.IO.File]::GetAttributes($current)
            if (($attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
                Write-Verbose -Message "Link found: $current"
                return $false
            }
            $current = [System.IO.Path]::GetDirectoryName($current)
        }
        $current -eq $rootPath
    }
    catch {
        Write-Verbose -Message "Cannot check ${Path}: $($_.Exception.Message)"
        $false
    }
}
