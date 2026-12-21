@echo off
rem Avvia la prova del trascinamento (compila se serve).
cd /d "%~dp0src\Tangerine.Spike"
if not exist "bin\Release\net8.0-windows\TangerineSpike.exe" dotnet build -c Release
start "" "bin\Release\net8.0-windows\TangerineSpike.exe"
