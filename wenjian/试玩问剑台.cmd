@echo off
chcp 65001 >nul
cd /d "%~dp0"
set "G=..\.tools\godot\Godot_v4.7.2-stable_win64.exe"
if not exist "%G%" set "G=..\.tools\godot\Godot_v4.7.2-stable_win64_console.exe"
rem import is quick when nothing has changed
echo Preparing files for the first run, please wait...
start "" /wait "%G%" --headless --path . --import
:play
start "" "%G%" --path . --resolution 1920x1080 %*
