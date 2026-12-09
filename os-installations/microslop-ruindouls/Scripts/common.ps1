# Shared helper, dot-sourced by the reg_*.ps1 scripts.
# Numbers are written as REG_DWORD, text as REG_SZ. Numbers without the 0x
# prefix are decimal: PowerShell has no decimal prefix (a token such as 0d10
# is not a number and would be passed on as text).
# https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_numeric_literals
function Set-RegValue {
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory)] [string] $Path,
        [Parameter(Mandatory)] [string] $Name,
        [Parameter(Mandatory)] $Value
    )
    if (-not $PSCmdlet.ShouldProcess("${Path}\${Name}", "Set ${Value}")) {
        return
    }
    # Text that starts with a digit is a mistyped number, not a REG_SZ value
    if ($Value -is [string] -and $Value -match '^\d') {
        throw "${Path}\${Name}: '${Value}' is not a valid number"
    }
    if (-not (Test-Path -LiteralPath $Path)) {
        $null = New-Item -Path $Path -Force
    }
    $type = 'DWord'
    if ($Value -is [string]) {
        $type = 'String'
    }
    $property = @{
        LiteralPath  = $Path
        Name         = $Name
        Value        = $Value
        PropertyType = $type
        Force        = $true
    }
    $null = New-ItemProperty @property
    Write-Output "${Path}\${Name} = ${Value}"
}
