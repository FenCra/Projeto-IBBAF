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
