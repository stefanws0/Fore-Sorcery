@echo off
REM Windows version of run_tests.sh. Set GODOT_BIN first, for example:
REM   set GODOT_BIN=C:\Godot\Godot_v4.7.2-stable_win64_console.exe
REM   run_tests.cmd
if "%GODOT_BIN%"=="" (
  echo Set GODOT_BIN to your Godot 4.7.2 console executable first.
  exit /b 1
)
cd /d "%~dp0"
if "%~1"=="" (
  call addons\gdUnit4\runtest.cmd --godot_binary "%GODOT_BIN%" --headless --ignoreHeadlessMode -a res://tests/unit
) else (
  call addons\gdUnit4\runtest.cmd --godot_binary "%GODOT_BIN%" --headless --ignoreHeadlessMode %*
)
