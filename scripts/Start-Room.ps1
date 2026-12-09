param([ValidateRange(1024,65535)][int]$Port = 17331)
$ErrorActionPreference = 'Stop'
$install = $PSScriptRoot
$state = Join-Path $install 'data'
$server = Join-Path $install 'app/server'
$node = (Get-Command node.exe -ErrorAction Stop).Source
$web = Join-Path $install 'app/apps/web/dist'
if (!(Test-Path (Join-Path $web 'index.html'))) { throw 'Build the web client with Install-Room.ps1 first.' }

$profilePath = Join-Path $state 'profile'
New-Item $state,$profilePath -ItemType Directory -Force | Out-Null
$env:USERPROFILE = $profilePath
$env:HOME = $profilePath
foreach ($name in 'CODEX_HOME','CLAUDE_CONFIG_DIR','OPENAI_API_KEY','OPENAI_BASE_URL','ANTHROPIC_API_KEY','ANTHROPIC_AUTH_TOKEN','ANTHROPIC_BASE_URL','AUTH_USERNAME','AUTH_PASSWORD','JWT_SECRET') {
    Remove-Item "Env:$name" -ErrorAction SilentlyContinue
}
$env:NODE_ENV = 'production'
$env:SERVER_HOST = '127.0.0.1'
$env:PORT = [string]$Port
$env:DATABASE_URL = 'file:' + ((Join-Path $state 'teamagentx.db') -replace '\\','/')
$env:UPLOADS_DIR = Join-Path $state 'uploads'
$env:TOOLS_DIR = Join-Path $state 'agent-tools'
$env:TEAMAGENTX_USER_FILE = Join-Path $state 'user.json'
$env:WEB_DIST_DIR = $web

$jwtPath = Join-Path $state 'jwt-secret.txt'
if (!(Test-Path -LiteralPath $jwtPath)) {
    $bytes = [byte[]]::new(32)
    $generator = [Security.Cryptography.RandomNumberGenerator]::Create()
    try { $generator.GetBytes($bytes) } finally { $generator.Dispose() }
    [IO.File]::WriteAllText($jwtPath, [Convert]::ToBase64String($bytes))
}
$env:JWT_SECRET = [IO.File]::ReadAllText($jwtPath)
Push-Location $server
try {
    & $node 'node_modules/prisma/build/index.js' migrate deploy
    if ($LASTEXITCODE) { throw 'Database migration failed.' }
    & $node 'node_modules/tsx/dist/cli.mjs' 'src/index.ts'
    $result = $LASTEXITCODE
} finally { Pop-Location }
exit $result
