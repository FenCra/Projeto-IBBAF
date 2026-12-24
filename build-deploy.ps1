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

Write-Host ""
Write-Host "════════════════════════════════════════════════════════════════"
Write-Host "  IBBAF BUILD & DEPLOY SCRIPT"
Write-Host "════════════════════════════════════════════════════════════════"
Write-Host ""

# Validar node.exe portátil
Write-Host "1. Verificando Node.exe portátil..."
Write-Host "─────────────────────────────────────────────────────────────"

if (-not (Test-Path $nodeExeSource)) {
    Write-Host ""
    Write-Host "❌ ERRO: Node.exe v12.22.12 não encontrado!"
    Write-Host ""
    Write-Host "Para fazer o deploy em Windows 7, você precisa do Node.exe portátil."
    Write-Host ""
    Write-Host "📥 Como obter o Node.exe v12.22.12:"
    Write-Host ""
    Write-Host "Para computadores de 64 bits:"
    Write-Host "  Baixe: https://nodejs.org/dist/v12.22.12/win-x64/node.exe"
    Write-Host "  Salve em: $nodeExeSource"
    Write-Host ""
    Write-Host "Para computadores de 32 bits (ex: Windows 7 antigo):"
    Write-Host "  Baixe: https://nodejs.org/dist/v12.22.12/win-x86/node.exe"
    Write-Host "  Salve em: $nodeExeSource"
    Write-Host ""
    Write-Host "Depois execute este script novamente."
    Write-Host ""
    exit 1
}

# Verificar versão do Node.exe
$nodeVersion = & $nodeExeSource --version
$nodeArch = & $nodeExeSource -p "process.arch"
Write-Host "✅ Node.exe encontrado: $nodeVersion ($nodeArch)"
Write-Host ""

Write-Host ""
Write-Host "2. Compilando frontend Angular..."
Write-Host "─────────────────────────────────────────────────────────────"

Push-Location $frontend
npm install
npm run build
Pop-Location

Write-Host ""
Write-Host "3. Copiando frontend para deploy..."
Write-Host "─────────────────────────────────────────────────────────────"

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

Write-Host "✅ Frontend copiado"

Write-Host ""
Write-Host "4. Preparando dados (músicas)..."
Write-Host "─────────────────────────────────────────────────────────────"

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

Write-Host ""
Write-Host "5. Preparando Node.exe portátil..."
Write-Host "─────────────────────────────────────────────────────────────"

$nodeExeDeploy = Join-Path $deploy "node.exe"
Copy-Item -Path $nodeExeSource -Destination $nodeExeDeploy -Force
Write-Host "✅ Node.exe $nodeVersion copiado para: $nodeExeDeploy"

Write-Host ""
Write-Host "6. Preparando backend (Express + Node.js)..."
Write-Host "─────────────────────────────────────────────────────────────"

Push-Location $server
npm install --production
Pop-Location

$serverJsDeploy = Join-Path $deploy "server.js"
Copy-Item -Path $serverJs -Destination $serverJsDeploy -Force
Write-Host "✅ server.js copiado"

$deployNodeModules = Join-Path $deploy "node_modules"
if (Test-Path $deployNodeModules) {
    Remove-Item $deployNodeModules -Recurse -Force
}

Copy-Item -Path $serverNodeModules -Destination $deployNodeModules -Recurse -Force
Write-Host "✅ node_modules copiado (produção apenas)"

# Remover qualquer .exe antigo gerado por pkg
$oldExe = Join-Path $deploy "IBBAF-Server.exe"
if (Test-Path $oldExe) {
    Remove-Item $oldExe -Force
}

Write-Host ""
Write-Host "7. Criando launcher VBS..."
Write-Host "─────────────────────────────────────────────────────────────"

$vbsPath = Join-Path $deploy "Iniciar-IBBAF.vbs"
@'
Set shell = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")

scriptDir = fso.GetParentFolderName(WScript.ScriptFullName)
shell.CurrentDirectory = scriptDir

REM Cria ou atualiza o atalho na Area de Trabalho
Set atalho = shell.CreateShortcut(shell.SpecialFolders("Desktop") & "\Letras Betel.lnk")
atalho.TargetPath = WScript.ScriptFullName
atalho.WorkingDirectory = scriptDir
atalho.IconLocation = scriptDir & "\frontend\favicon.ico"
atalho.Save

REM Encerra somente o servidor que estiver ouvindo na porta 3000
shell.Run "cmd /c for /f ""tokens=5"" %a in ('netstat -ano ^| findstr "":3000 "" ^| findstr /C:""0.0.0.0:0"" /C:""[::]:0""') do taskkill /PID %a /F", 0, True
WScript.Sleep 500

REM Start Node.exe with server.js
shell.Run Chr(34) & scriptDir & "\node.exe" & Chr(34) & " " & Chr(34) & scriptDir & "\server.js" & Chr(34), 0, False
WScript.Sleep 2000

REM Open browser
shell.Run "http://localhost:3000", 1, False

Set fso = Nothing
Set shell = Nothing
'@ | Set-Content -Path $vbsPath -Encoding ASCII
Write-Host "✅ VBS launcher criado"

Write-Host ""
Write-Host "════════════════════════════════════════════════════════════════"
Write-Host "  ✅ BUILD E DEPLOY CONCLUÍDOS COM SUCESSO!"
Write-Host "════════════════════════════════════════════════════════════════"
Write-Host ""
Write-Host "📁 Deploy em: $deploy"
Write-Host ""
Write-Host "🚀 Para usar no Windows 7:"
Write-Host "   1. Copie a pasta LetrasIBBAF/ para o Windows 7"
Write-Host "   2. Duplo-clique em 'Letras Betel.lnk' (desktop)"
Write-Host "      ou 'Iniciar-IBBAF.vbs' (dentro da pasta)"
Write-Host "   3. Pronto! Abre em http://localhost:3000"
Write-Host ""
Write-Host "📊 Informações do Deploy:"
Write-Host "   • Node.js: $nodeVersion ($nodeArch)"
Write-Host "   • Express: 4.18.2"
Write-Host "   • Músicas: $((Get-ChildItem $deployMusicas -File | Measure-Object).Count) arquivos"
Write-Host "   • Frontend: Compilado e otimizado"
Write-Host ""


