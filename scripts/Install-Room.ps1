param(
    [string]$InstallDir = (Join-Path $env:LOCALAPPDATA 'TeamAgentXRoom'),
    [switch]$AtLogOn
)
$ErrorActionPreference = 'Stop'
if ([Environment]::OSVersion.Platform -ne [PlatformID]::Win32NT) { throw 'This installer requires Windows.' }
$install = [IO.Path]::GetFullPath($InstallDir)
$app = Join-Path $install 'app'
$launcher = Join-Path $install 'Start-Room.ps1'
$revision = 'e289279686f03ae1de9c10a78c78370da1f26f95'
$sourceHash = '9FDB2EBF2D291F28D9CFEE28918AC8D7C58BE564E64E3DAB291EA75005DA3927'

Get-Command curl.exe, tar.exe, node.exe, npx.cmd -ErrorAction Stop | Out-Null
$nodeMajor = [int]((& node.exe --version).TrimStart('v').Split('.')[0])
if ($nodeMajor -lt 22) { throw 'Install Node.js 22 LTS or newer before running setup.' }

if (Test-Path -LiteralPath $install) {
    throw "Choose a new installation directory. The supplied directory already exists: $install"
}
if ($AtLogOn -and (Get-ScheduledTask -TaskName 'TeamAgentX-Room' -ErrorAction SilentlyContinue)) {
    throw 'A task named TeamAgentX-Room already exists. Run without -AtLogOn or select a different deployment manually.'
}
New-Item -ItemType Directory -Path $install | Out-Null
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'Start-Room.ps1') -Destination $launcher

$archive = Join-Path $install 'teamagentx-source.tar.gz'
& curl.exe --fail --location --retry 2 --output $archive "https://codeload.github.com/dbfu/teamagentx/tar.gz/$revision"
if ($LASTEXITCODE) { throw 'TeamAgentX download failed.' }
if ((Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash -ne $sourceHash) {
    throw 'TeamAgentX source archive checksum did not match.'
}
New-Item -ItemType Directory -Path $app | Out-Null
& tar.exe -xf $archive --strip-components 1 -C $app
if ($LASTEXITCODE) { throw 'TeamAgentX source extraction failed.' }
Remove-Item -LiteralPath $archive -ErrorAction Stop


Push-Location $app
try {
    $env:ELECTRON_SKIP_BINARY_DOWNLOAD = '1'
    $env:HUSKY = '0'
    & npx.cmd --yes pnpm@10.24.0 install --frozen-lockfile --filter '@teamagentx/web...' --filter './server...'
    if ($LASTEXITCODE) { throw 'Dependency installation failed.' }
    & npx.cmd --yes pnpm@10.24.0 --filter '@teamagentx/web' build
    if ($LASTEXITCODE) { throw 'Web build failed.' }
    & npx.cmd --yes pnpm@10.24.0 --dir server exec prisma generate
    if ($LASTEXITCODE) { throw 'Prisma client generation failed.' }
} finally { Pop-Location }

if ($AtLogOn) {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent().Name
    $action = New-ScheduledTaskAction -Execute 'powershell.exe' -WorkingDirectory $install -Argument ('-NoProfile -WindowStyle Hidden -File "' + $launcher + '"')
    $trigger = New-ScheduledTaskTrigger -AtLogOn -User $identity
    $principal = New-ScheduledTaskPrincipal -UserId $identity -LogonType Interactive -RunLevel Limited
    $settings = New-ScheduledTaskSettingsSet -ExecutionTimeLimit ([TimeSpan]::Zero) -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 1) -MultipleInstances IgnoreNew -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries
    Register-ScheduledTask -TaskName 'TeamAgentX-Room' -Action $action -Trigger $trigger -Settings $settings -Principal $principal | Out-Null
    Start-ScheduledTask -TaskName 'TeamAgentX-Room'
}
Write-Host "Room launcher: $launcher"
Write-Host 'Local page: http://127.0.0.1:17331'
