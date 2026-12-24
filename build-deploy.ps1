$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$frontend = Join-Path $root "ProjetoIBBAF-angular"
$server = Join-Path $root "Server"
$deployName = "LetrasIBBAF"
$deploy = Join-Path $root $deployName
$deployFrontend = Join-Path $deploy "frontend"
$deployData = Join-Path $deploy "data"
$deployMusicas = Join-Path $deployData "musicas"
$srcMusicas = Join-Path $frontend "src\\assets\\musicas"
$nodeExeSource = Join-Path $server "node-12.22.12.exe"
$serverJs = Join-Path $server "server.js"
$serverNodeModules = Join-Path $server "node_modules"

# Backup de musicas antes de qualquer operação
Write-Host "== Backup data/musicas =="
if (Test-Path $deployMusicas) {
    $backupPath = Join-Path $deploy "musicas.backup_$(Get-Date -Format yyyyMMdd_HHmmss)"
    Copy-Item -Path $deployMusicas -Destination $backupPath -Recurse -Force
    Write-Host "✅ Backup criado: $backupPath"
}

Write-Host "== Build Angular =="
Push-Location $frontend
npm install
npm run build
Pop-Location

Write-Host "== Copy frontend to Deploy =="
if (Test-Path $deployFrontend) {
    Remove-Item $deployFrontend -Recurse -Force
}
New-Item -ItemType Directory -Path $deployFrontend -Force | Out-Null
Copy-Item (Join-Path $frontend "dist\\browser\\*") $deployFrontend -Recurse -Force
if (-not (Test-Path (Join-Path $deployFrontend "index.html"))) {
    $csr = Join-Path $deployFrontend "index.csr.html"
    if (Test-Path $csr) {
        Copy-Item $csr (Join-Path $deployFrontend "index.html") -Force
    }
}
if (Test-Path (Join-Path $deployFrontend "assets\\musicas")) {
    Remove-Item (Join-Path $deployFrontend "assets\\musicas") -Recurse -Force
}

Write-Host "== Seed data (only if empty) =="
if (-not (Test-Path $deployMusicas)) {
    New-Item -ItemType Directory -Path $deployMusicas -Force | Out-Null
}
$existingData = Get-ChildItem $deployMusicas -File -ErrorAction SilentlyContinue
if ($existingData.Count -eq 0) {
    Copy-Item (Join-Path $srcMusicas "*") $deployMusicas -Recurse -Force
    Write-Host "✅ Dados iniciais copiados"
} else {
    Write-Host "✅ Dados existentes preservados: $($existingData.Count) arquivos"
}

Write-Host "== Prepare Node.exe portable (Node 12.22.12) =="
if (-not (Test-Path $nodeExeSource)) {
    throw "Erro: $nodeExeSource não encontrado. Baixe em https://nodejs.org/dist/v12.22.12/win-x64/node.exe"
}
# Copiar node.exe para deploy
$nodeExeDeploy = Join-Path $deploy "node.exe"
Copy-Item -Path $nodeExeSource -Destination $nodeExeDeploy -Force
Write-Host "✅ Node.exe 12.22.12 copiado para: $nodeExeDeploy"

Write-Host "== Prepare Server backend =="
Push-Location $server
# Instalar apenas dependências de produção
npm install --production
Pop-Location

# Copiar server.js
$serverJsDeploy = Join-Path $deploy "server.js"
Copy-Item -Path $serverJs -Destination $serverJsDeploy -Force
Write-Host "✅ server.js copiado"

# Copiar node_modules de produção
$deployNodeModules = Join-Path $deploy "node_modules"
if (Test-Path $deployNodeModules) {
    Remove-Item $deployNodeModules -Recurse -Force
}
Copy-Item -Path $serverNodeModules -Destination $deployNodeModules -Recurse -Force
Write-Host "✅ node_modules copiado (produção)"

# Remover qualquer .exe antigo gerado por pkg
$oldExe = Join-Path $deploy "IBBAF-Server.exe"
if (Test-Path $oldExe) {
    Remove-Item $oldExe -Force
    Write-Host "✅ Removido arquivo .exe antigo"
}

Write-Host "== Create launcher files =="
$vbsPath = Join-Path $deploy "Iniciar-IBBAF.vbs"
@'
Set shell = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")

scriptDir = fso.GetParentFolderName(WScript.ScriptFullName)
shell.CurrentDirectory = scriptDir

REM Kill any existing Node process on port 3000
On Error Resume Next
shell.Run "taskkill /F /IM node.exe", 0, True
On Error Goto 0

REM Start Node.exe with server.js
shell.Run Chr(34) & scriptDir & "\node.exe" & Chr(34) & " " & Chr(34) & scriptDir & "\server.js" & Chr(34), 0, False
WScript.Sleep 2000

REM Open browser
shell.Run "http://localhost:3000", 1, False

Set fso = Nothing
Set shell = Nothing
'@ | Set-Content -Path $vbsPath -Encoding ASCII
Write-Host "✅ VBS launcher criado"

Write-Host "== Create shortcut =="
$iconIco = Join-Path $deploy "frontend\\favicon.ico"

$shortcutPath = Join-Path $deploy "Letras Betel.lnk"
$desktopShortcut = Join-Path ([Environment]::GetFolderPath('Desktop')) "Letras Betel.lnk"
$wsh = New-Object -ComObject WScript.Shell

$sc = $wsh.CreateShortcut($shortcutPath)
$sc.TargetPath = $vbsPath
$sc.WorkingDirectory = $deploy
if (Test-Path $iconIco) { $sc.IconLocation = $iconIco }
$sc.Save()

$sc2 = $wsh.CreateShortcut($desktopShortcut)
$sc2.TargetPath = $vbsPath
$sc2.WorkingDirectory = $deploy
if (Test-Path $iconIco) { $sc2.IconLocation = $iconIco }
$sc2.Save()

Write-Host "OK: Deploy pronta em $deploy"
Write-Host "✅ Iniciador: $vbsPath ou duplo-clique em 'Letras Betel.lnk'"
