@echo off
setlocal
if not defined GODOT_EXE set "GODOT_EXE=D:\tools\godot\Godot_v4.8-stable_win64_console.exe"
"%GODOT_EXE%" --headless --path "%~dp0.." --script res://tests/run_tests.gd %*
exit /b %ERRORLEVEL%
