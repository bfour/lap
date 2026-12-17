param([Parameter(Mandatory = $true)][string]$MsiPath)
$ErrorActionPreference = 'Stop'
$MsiPath = (Get-Item -LiteralPath $MsiPath).FullName
$InstallDir = Join-Path $env:LOCALAPPDATA 'Programs\Lap'
$RegistryKey = 'HKCU:\Software\julyx10\Lap\UserInstall'
$Files = @(
    (Join-Path $InstallDir 'Lap.exe')
    (Join-Path ([Environment]::GetFolderPath('Programs')) 'Lap\Lap.lnk')
    (Join-Path ([Environment]::GetFolderPath('DesktopDirectory')) 'Lap.lnk')
)

function Invoke-Msi([string]$Action) {
    $Log = Join-Path $env:TEMP "Lap-$Action.log"
    $Process = Start-Process msiexec.exe -Wait -PassThru -ArgumentList "/$Action `"$MsiPath`" /qn /norestart /L*v `"$Log`""
    if ($Process.ExitCode -ne 0) {
        Get-Content -LiteralPath $Log -Tail 50
        throw "msiexec /$Action failed with exit code $($Process.ExitCode)."
    }
}

# Run only on a clean Windows build runner.
if ((Test-Path -LiteralPath $InstallDir) -or (Test-Path -LiteralPath $RegistryKey)) {
    throw 'Refusing to overwrite an existing Lap installation.'
}
Invoke-Msi 'i'
try {
    foreach ($File in $Files) {
        if (-not (Test-Path -LiteralPath $File -PathType Leaf)) { throw "Missing $File" }
    }
    $Location = Get-ItemPropertyValue -LiteralPath $RegistryKey -Name InstallDir
    if ($Location.TrimEnd('\') -ne $InstallDir) { throw "Unexpected install directory $Location" }
} finally {
    Invoke-Msi 'x'
}
foreach ($Path in $Files + $RegistryKey) {
    if (Test-Path -LiteralPath $Path) { throw "Uninstall left behind $Path" }
}
Write-Host 'Verified per-user installation, shortcuts, registry and uninstall.'
