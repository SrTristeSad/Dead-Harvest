@echo off
setlocal
cd /d "%~dp0"
where godot >nul 2>nul
if not errorlevel 1 (
  godot --path "%~dp0."
  exit /b
)
set /p "GODOT_EXE=Caminho completo do executavel Godot 4.6: "
set "GODOT_EXE=%GODOT_EXE:"=%"
if not exist "%GODOT_EXE%" (
  echo Executavel nao encontrado.
  pause
  exit /b 1
)
"%GODOT_EXE%" --path "%~dp0."
