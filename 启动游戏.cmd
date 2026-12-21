@echo off
chcp 936 >nul
cd /d "%~dp0"
set "GODOT=D:\tools\godot\Godot_v4.8-stable_win64.exe"
if defined GODOT_EXE set "GODOT=%GODOT_EXE%"
if not exist "%GODOT%" (
  echo [错误] 找不到 Godot 4.8: %GODOT%
  echo 请安装 Godot 4.8，或先设置环境变量 GODOT_EXE 指向 Godot 可执行文件
  pause
  exit /b 1
)
start "" "%GODOT%" --path "%~dp0"
