@echo off
chcp 936 >nul
cd /d "%~dp0"
set "GODOT=D://tools//godot//Godot_v4.8-stable_win64.exe"/r/nif not exist "%GODOT%" (
  echo [错误] 没找到 Godot 4.8: %GODOT%
  echo 请安装 Godot 4.8，或改本脚本里的 GODOT 路径
  pause
  exit /b 1
)
start "" "%GODOT%" --path "%~dp0"
