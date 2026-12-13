@echo off
chcp 936 >nul
setlocal DisableDelayedExpansion
title EpicSilent
set "PROJECT=EpicSilent"
set "LOG=%TEMP%\EpicSilent.log"
set "MARKER=%~dp0EpicSilent.installinfo"

:MENU
cls
echo ========================================
echo                EpicSilent
echo ========================================
echo.
echo  1. 安装 Epic Games Launcher
echo  2. 卸载 Epic Games Launcher
echo  0. 退出
echo.
set "CHOICE="
set /p "CHOICE=选项："

if "%CHOICE%"=="1" goto INSTALL
if "%CHOICE%"=="2" goto UNINSTALL
if "%CHOICE%"=="0" goto END
echo.
echo 无效输入。
pause
goto MENU

:INSTALL
cls
set "PKG=%~1"
if not defined PKG (
    echo 拖入或粘贴路径：
    set /p "PKG=路径："
)
if not defined PKG (
    echo.
    echo 未输入路径。
    pause
    goto MENU
)
set "PKG=%PKG:"=%"
if not exist "%PKG%" (
    echo.
    echo 找不到：%PKG%
    pause
    goto MENU
)

echo.
set "DIR="
set /p "DIR=安装目录："
if not defined DIR (
    echo.
    echo 未输入目录。
    pause
    goto MENU
)
set "DIR=%DIR:"=%"
if not exist "%DIR%\" (
    echo.
    echo 目录不存在：%DIR%
    pause
    goto MENU
)

echo.
echo 安装中……
> "%LOG%" echo [%date% %time%] [%PROJECT%] Install: "%PKG%" to "%DIR%"
cmd /c ""%PKG%" --silent --install-dir "%DIR%" --skip-autolaunch" >> "%LOG%" 2>&1
set "RC=%ERRORLEVEL%"

if not "%RC%"=="0" (
    echo.
    echo 失败，代码：%RC%
    echo 日志：%LOG%
    pause
    goto MENU
)

> "%MARKER%" <nul set /p "=%DIR%"
if exist "%MARKER%" (
    echo 安装完成，已记录目录。
) else (
    echo 安装完成，但无法写入记录文件。
)
echo 日志：%LOG%
pause
goto MENU

:UNINSTALL
cls
set "FOUND_KEY="
set "UNINSTALL_CMD="
set "DISPLAY_DIR="

if exist "%MARKER%" set /p "DISPLAY_DIR="<"%MARKER%"

call :SCAN_REGISTRY
if not defined FOUND_KEY (
    echo 未找到 Epic Games Launcher。
    if defined DISPLAY_DIR (
        echo.
        echo 记录的目录：%DISPLAY_DIR%
        if exist "%DISPLAY_DIR%\" echo 目录仍存在。
    )
    pause
    goto MENU
)
if not defined UNINSTALL_CMD (
    echo 无可用卸载命令。
    pause
    goto MENU
)

echo.
echo 找到 Epic Games Launcher。
set "CONFIRM="
set /p "CONFIRM=卸载？输入 Y："
if /i not "%CONFIRM%"=="Y" (
    echo.
    echo 已取消。
    pause
    goto MENU
)

echo.
echo 卸载中……
> "%LOG%" echo [%date% %time%] [%PROJECT%] Uninstall: %UNINSTALL_CMD%
cmd /c "%UNINSTALL_CMD% >> ""%LOG%"" 2>&1"
set "RC=%ERRORLEVEL%"

set "REMAIN=1"
for /l %%N in (1,1,10) do (
    call :SCAN_REGISTRY
    if not defined FOUND_KEY goto UNINSTALL_REMOVED
    timeout /t 1 /nobreak >nul
)

:UNINSTALL_REMOVED
set "REMAIN=0"
goto UNINSTALL_DONE

:UNINSTALL_DONE
if "%REMAIN%"=="0" (
    echo.
    echo 卸载完成，代码：%RC%
    if exist "%MARKER%" del /q "%MARKER%" >nul 2>&1
) else (
    echo.
    echo 卸载未完成，登记项仍在。代码：%RC%
)
if defined DISPLAY_DIR if exist "%DISPLAY_DIR%\" (
    echo.
    echo 目录仍存在：%DISPLAY_DIR%
)
echo 日志：%LOG%
pause
goto MENU

:SCAN_REGISTRY
set "FOUND_KEY="
set "UNINSTALL_CMD="
for %%R in (
    "HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall"
    "HKLM\Software\Microsoft\Windows\CurrentVersion\Uninstall"
    "HKLM\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall"
) do (
    for /f "delims=" %%K in ('reg query %%R 2^>nul') do (
        call :CHECKKEY "%%K"
        if defined FOUND_KEY goto :SCAN_REGISTRY_DONE
    )
)
:SCAN_REGISTRY_DONE
exit /b

:CHECKKEY
set "KEY=%~1"
set "APPNAME="
for /f "tokens=1,2,*" %%A in ('reg query "%KEY%" /v DisplayName 2^>nul') do if /i "%%A"=="DisplayName" set "APPNAME=%%C"
if /i not "%APPNAME%"=="Epic Games Launcher" exit /b

set "FOUND_KEY=%KEY%"
set "UNINSTALL_CMD="
for /f "tokens=1,2,*" %%A in ('reg query "%KEY%" /v QuietUninstallString 2^>nul') do if /i "%%A"=="QuietUninstallString" set "UNINSTALL_CMD=%%C"
if not defined UNINSTALL_CMD (
    for /f "tokens=1,2,*" %%A in ('reg query "%KEY%" /v UninstallString 2^>nul') do if /i "%%A"=="UninstallString" set "UNINSTALL_CMD=%%C"
)
exit /b

:END
endlocal
exit /b