@echo off
rem Avvia Tangerine for Windows (compila se serve). Resta nell'area di notifica.
cd /d "%~dp0src\Tangerine.App"
if not exist "bin\Release\net10.0-windows10.0.19041.0\Tangerine.exe" dotnet build -c Release
start "" "bin\Release\net10.0-windows10.0.19041.0\Tangerine.exe"
