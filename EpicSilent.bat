@echo off
chcp 936 >nul
setlocal DisableDelayedExpansion
title EpicSilent v1.2
set "PROJECT=EpicSilent"
set "VERSION=1.2.0"
set "WORKDIR=%LOCALAPPDATA%\%PROJECT%"
if not exist "%WORKDIR%\" md "%WORKDIR%" >nul 2>&1
set "LOG=%WORKDIR%\%PROJECT%.log"
set "SYS32=%SystemRoot%\System32"
for /f "tokens=1" %%D in ("%date%") do set "LOGDATE=%%D"

:MENU
cls
title EpicSilent v1.2
echo ========================================
echo                EpicSilent
echo                 v%VERSION%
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
"%SYS32%\timeout.exe" /t 2 >nul
goto MENU

:INSTALL
cls
title EpicSilent - 安装
echo 正在检查已安装状态，请稍候……
call :SCAN_REGISTRY
if not defined FOUND_KEY goto INSTALL_PKG
echo.
echo 检测到已安装 Epic Games Launcher。
if defined INSTALLED_LOC echo 当前目录："%INSTALLED_LOC%"
if defined INSTALLED_VER echo 当前版本：%INSTALLED_VER%
echo.
set "REINSTALL="
set /p "REINSTALL=仍要重新安装？输入 Y："
call :IS_YES "%REINSTALL%"
if not "%REINSTALL_OK%"=="1" (
    echo.
    echo 已取消。
    pause
    goto MENU
)
echo.

:INSTALL_PKG
set "PKG="
set /p "PKG=拖入或粘贴安装包路径："
if not defined PKG (
    echo.
    echo 未输入路径。
    pause
    goto MENU
)
call :TRIM PKG
if not defined PKG (
    echo.
    echo 未输入路径。
    pause
    goto MENU
)
if not exist "%PKG%" (
    echo.
    echo 找不到："%PKG%"
    pause
    goto MENU
)
for %%F in ("%PKG%") do echo 已识别：%%~nxF

echo.
set "DIR="
set /p "DIR=安装目录："
call :TRIM DIR
if not defined DIR (
    echo.
    echo 未输入目录。
    pause
    goto MENU
)
if not exist "%DIR%\" md "%DIR%" >nul 2>&1
if not exist "%DIR%\" (
    echo.
    echo 无法创建目录："%DIR%"
    pause
    goto MENU
)
> "%DIR%\.write_test" echo test 2>nul
if not exist "%DIR%\.write_test" (
    echo.
    echo 目录不可写："%DIR%"
    pause
    goto MENU
)
del /q "%DIR%\.write_test" >nul 2>&1

echo.
echo 安装中……请稍候
>> "%LOG%" echo [%LOGDATE% %time%] [%PROJECT%] Install: "%PKG%" to "%DIR%"
pushd "%~dp0" >nul 2>&1
call :DO_INSTALL "%PKG%" "%DIR%"
set "RC=%ERRORLEVEL%"
popd >nul 2>&1

if not "%RC%"=="0" (
    echo.
    echo 失败，代码：%RC%
    echo 日志："%LOG%"
    pause
    goto MENU
)
call :VERIFY_TARGET "%DIR%"
if not defined VERIFY_OK (
    echo.
    echo 安装没有落在指定目录："%DIR%"
    echo 安装器可能判定同版本已安装而跳过了复制。
    echo 日志："%LOG%"
    pause
    goto MENU
)

echo.
echo 安装完成。
echo 日志："%LOG%"
call :LAUNCH_CHECK "%DIR%"
pause
goto MENU

:DO_INSTALL
>> "%LOG%" echo Attempt 1: --silent --install-dir
call :RUN_WAIT "%~1" "%~2" 1
set "T_RC=%ERRORLEVEL%"
if "%T_RC%"=="0" exit /b 0
>> "%LOG%" echo Attempt 2: --silent -dir, rc=%T_RC%
call :RUN_WAIT "%~1" "%~2" 2
set "T_RC2=%ERRORLEVEL%"
if "%T_RC2%"=="0" exit /b 0
>> "%LOG%" echo Attempt 3: --install-dir without force, rc=%T_RC2%
call :RUN_WAIT "%~1" "%~2" 3
exit /b %ERRORLEVEL%

:RUN_WAIT
set "RW_TMP=%WORKDIR%\.rw_out"
del /q "%RW_TMP%" >nul 2>&1
echo 执行中，请稍候……
if "%~3"=="1" call "%~1" --silent --install-dir "%~2" --skip-autolaunch --force-install > "%RW_TMP%" 2>&1
if "%~3"=="2" call "%~1" --silent -dir "%~2" --skip-autolaunch --force-install > "%RW_TMP%" 2>&1
if "%~3"=="3" call "%~1" --silent --install-dir "%~2" --skip-autolaunch > "%RW_TMP%" 2>&1
set "RW_RC=%ERRORLEVEL%"
type "%RW_TMP%" 2>nul
type "%RW_TMP%" >> "%LOG%" 2>nul
del /q "%RW_TMP%" >nul 2>&1
exit /b %RW_RC%

:VERIFY_TARGET
set "VERIFY_OK="
for /f "delims=" %%E in ('dir /b /s "%~1\EpicGamesLauncher.exe" 2^>nul') do set "VERIFY_OK=1"
exit /b

:LAUNCH_CHECK
set "EXE="
if not defined INSTALLED_ICON (
    echo 正在读取启动器路径，请稍候……
    call :SCAN_REGISTRY
)
for /f "tokens=1 delims=," %%I in ("%INSTALLED_ICON%") do set "EXE=%%~I"
if not defined EXE set "EXE=%~1\EpicGamesLauncher.exe"
if not exist "%EXE%" (
    echo.
    echo 未找到启动器："%EXE%"
    exit /b
)
echo.
echo 正在打开启动器……
>> "%LOG%" echo [%LOGDATE% %time%] [%PROJECT%] Launch: "%EXE%"
start "" "%EXE%"
set "LAUNCHED=0"
set "NL=0"
:LC_LOOP
if "%LAUNCHED%"=="1" goto LC_DONE
call :PROC_RUNNING
if "%PROC_RUNNING%"=="1" set "LAUNCHED=1"
if "%LAUNCHED%"=="1" goto LC_DONE
set /a NL+=1
if %NL% GEQ 15 goto LC_DONE
"%SYS32%\timeout.exe" /t 1 /nobreak >nul
goto LC_LOOP
:LC_DONE
if "%LAUNCHED%"=="1" (
    echo 启动器已运行。
) else (
    echo 启动器未在 15 秒内启动，请手动打开确认。
)
>> "%LOG%" echo Launch result: %LAUNCHED%
exit /b

:UNINSTALL
cls
title EpicSilent - 卸载
set "FOUND_KEY="
set "UNINSTALL_CMD="
set "TARGET_DIR="

echo 正在查找已安装的 Epic Games Launcher，请稍候……
call :SCAN_REGISTRY
if not defined FOUND_KEY (
    echo.
    echo 未找到 Epic Games Launcher。
    echo 注册表中没有安装登记项，无法通过卸载器卸载。
    pause
    goto MENU
)
if not defined UNINSTALL_CMD (
    echo 无可用卸载命令。
    pause
    goto MENU
)
set "TARGET_DIR=%INSTALLED_LOC%"

echo.
echo 找到 Epic Games Launcher。
if defined INSTALLED_VER echo 版本：%INSTALLED_VER%
if defined TARGET_DIR echo 将删除："%TARGET_DIR%"
if not defined TARGET_DIR echo 未记录安装目录，卸载器将按自身记录处理。
echo.
set "CONFIRM="
set /p "CONFIRM=卸载？输入 Y："
call :IS_YES "%CONFIRM%"
if not "%REINSTALL_OK%"=="1" (
    echo.
    echo 已取消。
    pause
    goto MENU
)
call :KILL_RUNNING
echo.
echo 卸载中……请稍候
>> "%LOG%" echo [%LOGDATE% %time%] [%PROJECT%] Uninstall: %UNINSTALL_CMD%
call :RUN_UNINSTALL
set "RC=%ERRORLEVEL%"
call :WAIT_GONE

if not "%RC%"=="0" (
    echo.
    echo 卸载器报错，代码：%RC%
    if "%MISSING%"=="1" (
        echo 安装登记项已消失，可能已卸载完成。
    ) else (
        echo 安装登记项仍在，卸载未完成。
    )
    >> "%LOG%" echo Result: rc=%RC% registration_gone=%MISSING%
    echo 日志："%LOG%"
    pause
    goto MENU
)
if not "%MISSING%"=="1" (
    echo.
    echo 卸载器已退出，但安装登记项仍在，卸载未完成。
    >> "%LOG%" echo Result: rc=%RC% registration_gone=%MISSING%
    echo 日志："%LOG%"
    pause
    goto MENU
)

echo 卸载完成。
>> "%LOG%" echo Result: rc=%RC% registration_gone=%MISSING%
if defined TARGET_DIR call :SWEEP_PARENT "%TARGET_DIR%"
if defined TARGET_DIR if exist "%TARGET_DIR%\" call :CLEAN_RESIDUE "%TARGET_DIR%"
call :PURGE_TEMP
echo 日志："%LOG%"
pause
goto MENU

:PURGE_TEMP
setlocal EnableDelayedExpansion
for /l %%N in (1,1,20) do (
    "%SYS32%\tasklist.exe" /fi "IMAGENAME eq EpicGamesLauncherUninstallHelper*" /nh 2>nul | "%SYS32%\findstr.exe" /i /c:"EpicGamesLauncherUninstallHelper" >nul
    if errorlevel 1 goto PURGE_TEMP_RUN
    "%SYS32%\timeout.exe" /t 1 /nobreak >nul
)
:PURGE_TEMP_RUN
set "PT_N=0"
set "PT_MB=0"
set "PT_BAD="
for %%F in ("%TEMP%\EpicGamesLauncherUninstallHelper-*.exe" "%TEMP%\EpicGamesLauncher-setup.log") do (
    if exist "%%~fF" (
        set /a PT_MB+=%%~zF/1048576
        del /f /q "%%~fF" >nul 2>&1
        if exist "%%~fF" (
            "%SYS32%\timeout.exe" /t 1 /nobreak >nul
            del /f /q "%%~fF" >nul 2>&1
        )
        if exist "%%~fF" (
            "%SYS32%\timeout.exe" /t 2 /nobreak >nul
            del /f /q "%%~fF" >nul 2>&1
        )
        if not exist "%%~fF" (
            set /a PT_N+=1
        ) else (
            set "PT_BAD=!PT_BAD! %%~fF"
        )
    )
)
if !PT_N! GTR 0 (
    echo 已清理临时文件：!PT_N! 个，约 !PT_MB! MB
    >> "%LOG%" echo Purged temp files: !PT_N!, about !PT_MB! MB
)
if defined PT_BAD (
    echo 以下临时文件被占用，未能删除：!PT_BAD!
    >> "%LOG%" echo Temp files still in use:!PT_BAD!
)
endlocal
exit /b

:WAIT_GONE
setlocal EnableDelayedExpansion
set "MISSING=0"
for /l %%N in (1,1,60) do (
    if !MISSING!==0 (
        call :GUID_PRESENT
        if "!GUID_FOUND!"=="0" set "MISSING=1"
        if !MISSING!==0 "%SYS32%\timeout.exe" /t 1 /nobreak >nul
    )
)
endlocal & set "MISSING=%MISSING%"
exit /b

:GUID_PRESENT
set "GUID_FOUND=0"
for %%R in (
    "HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall\{D0769F44-D459-450F-B084-CAE38062C75B}"
    "HKLM\Software\Microsoft\Windows\CurrentVersion\Uninstall\{D0769F44-D459-450F-B084-CAE38062C75B}"
    "HKLM\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\{D0769F44-D459-450F-B084-CAE38062C75B}"
) do (
    reg query %%R >nul 2>&1
    if not errorlevel 1 set "GUID_FOUND=1"
)
exit /b

:KILL_RUNNING
call :PROC_RUNNING
if "%PROC_RUNNING%"=="0" exit /b
echo.
echo 检测到启动器正在运行，正在关闭……
"%SYS32%\taskkill.exe" /f /im EpicGamesLauncher.exe >nul 2>&1
"%SYS32%\taskkill.exe" /f /im EpicGamesLauncherUpdate.exe >nul 2>&1
setlocal EnableDelayedExpansion
set "STILL=1"
for /l %%N in (1,1,5) do (
    if !STILL!==1 (
        call :PROC_RUNNING
        if "!PROC_RUNNING!"=="0" set "STILL=0"
        if !STILL!==1 "%SYS32%\timeout.exe" /t 1 /nobreak >nul
    )
)
endlocal & set "STILL=%STILL%"
if "%STILL%"=="1" echo 启动器未能关闭，卸载可能失败。
exit /b

:PROC_RUNNING
set "PROC_RUNNING=0"
"%SYS32%\tasklist.exe" /fi "IMAGENAME eq EpicGamesLauncher.exe" /nh 2>nul | "%SYS32%\findstr.exe" /i /c:"EpicGamesLauncher.exe" >nul
if errorlevel 1 exit /b
set "PROC_RUNNING=1"
exit /b

:SWEEP_PARENT
set "SW_DIR=%~1"
for %%P in ("%SW_DIR%") do set "SW_PARENT=%%~dpP"
if not defined SW_PARENT exit /b
if "%SW_PARENT:~-1%"=="\" set "SW_PARENT=%SW_PARENT:~0,-1%"
if "%SW_PARENT%"=="" exit /b
if not exist "%SW_PARENT%\" exit /b
for /f "delims=" %%F in ('dir /b /a "%SW_PARENT%" 2^>nul') do exit /b
rd /q "%SW_PARENT%" 2>nul
if not exist "%SW_PARENT%\" >> "%LOG%" echo Removed empty parent: %SW_PARENT%
exit /b

:CLEAN_RESIDUE
if "%~1"=="" exit /b
if not exist "%~1\" exit /b
for %%D in ("%~1") do set "RM_ABS=%%~fD"
if "%RM_ABS:~-1%"=="\" set "RM_ABS=%RM_ABS:~0,-1%"
if "%RM_ABS%"=="" exit /b
if /i "%RM_ABS%"=="%SystemDrive%" exit /b
if /i "%RM_ABS%"=="%SystemRoot%" exit /b
if /i "%RM_ABS%"=="%ProgramFiles%" exit /b
if /i "%RM_ABS%"=="%ProgramFiles(x86)%" exit /b
if /i "%RM_ABS%"=="%ProgramW6432%" exit /b
if /i "%RM_ABS%"=="%USERPROFILE%" exit /b
if /i "%RM_ABS%"=="%LOCALAPPDATA%" exit /b
if /i "%RM_ABS%"=="%APPDATA%" exit /b
if /i "%RM_ABS%"=="%ProgramData%" exit /b
if /i "%RM_ABS%"=="%PUBLIC%" exit /b
for %%D in ("%RM_ABS%") do if "%%~nxD"=="" exit /b
call :VERIFY_TARGET "%~1"
if defined VERIFY_OK (
    echo.
    echo 目录中仍有启动器程序，不做删除："%~1"
    exit /b
)
echo.
echo 目录仍存在："%~1"
echo 其中可能包含已下载的游戏或引擎内容。
set "RM="
set /p "RM=删除残留目录？输入 Y："
call :IS_YES "%RM%"
if not "%REINSTALL_OK%"=="1" (
    echo 已保留。
    exit /b
)
rd /s /q "%~1" 2>nul
if exist "%~1" (
    echo 删除失败，可能仍被占用。
    exit /b
)
echo 已删除残留目录。
if exist "%ProgramData%\Microsoft\Windows\Start Menu\Programs\Epic Games Launcher.lnk" del /q "%ProgramData%\Microsoft\Windows\Start Menu\Programs\Epic Games Launcher.lnk" >nul 2>&1
if exist "%PUBLIC%\Desktop\Epic Games Launcher.lnk" del /q "%PUBLIC%\Desktop\Epic Games Launcher.lnk" >nul 2>&1
exit /b

:RUN_UNINSTALL
setlocal EnableDelayedExpansion
set "UN_LOG=!LOG!"
set "UN_RC=1"
set "UN_ICON="
set "UN_EXE="
if defined UNINSTALL_CMD (
    >> "!UN_LOG!" echo Attempt 1: registered uninstall string
    cmd /c "call !UNINSTALL_CMD!" >> "!UN_LOG!" 2>&1
    set "UN_RC=!ERRORLEVEL!"
    if "!UN_RC!"=="0" goto RUN_UNINSTALL_END
    >> "!UN_LOG!" echo Attempt 1 rc=!UN_RC!
)
if defined INSTALLED_ICON (
    for /f "tokens=1 delims=," %%I in ("!INSTALLED_ICON!") do set "UN_ICON=%%~I"
)
if defined UN_ICON (
    for %%I in ("!UN_ICON!") do set "UN_EXE=%%~dpI"
)
if defined UN_EXE (
    if exist "!UN_EXE!EpicGamesLauncherSetup.exe" (
        >> "!UN_LOG!" echo Attempt 2: --silent --uninstall
        "!UN_EXE!EpicGamesLauncherSetup.exe" --silent --uninstall >> "!UN_LOG!" 2>&1
        set "UN_RC=!ERRORLEVEL!"
        if "!UN_RC!"=="0" goto RUN_UNINSTALL_END
        >> "!UN_LOG!" echo Attempt 2 rc=!UN_RC!
        >> "!UN_LOG!" echo Attempt 3: --maintenance
        "!UN_EXE!EpicGamesLauncherSetup.exe" --maintenance >> "!UN_LOG!" 2>&1
        set "UN_RC=!ERRORLEVEL!"
        if "!UN_RC!"=="0" goto RUN_UNINSTALL_END
        >> "!UN_LOG!" echo Attempt 3 rc=!UN_RC!
        >> "!UN_LOG!" echo Attempt 4: --uninstall
        "!UN_EXE!EpicGamesLauncherSetup.exe" --uninstall >> "!UN_LOG!" 2>&1
        set "UN_RC=!ERRORLEVEL!"
        if "!UN_RC!"=="0" goto RUN_UNINSTALL_END
        >> "!UN_LOG!" echo Attempt 4 rc=!UN_RC!
    )
)
:RUN_UNINSTALL_END
endlocal & set "UN_RC=%UN_RC%"
exit /b %UN_RC%

:IS_YES
set "REINSTALL_OK=0"
if /i "%~1"=="Y" set "REINSTALL_OK=1"
exit /b

:TRIM
setlocal EnableDelayedExpansion
set "TV=!%~1!"
set "TV=!TV:"=!"
:TRIM_HEAD
if not defined TV goto TRIM_END
if "!TV:~0,1!"==" " (
    set "TV=!TV:~1!"
    goto TRIM_HEAD
)
:TRIM_TAIL
if not defined TV goto TRIM_END
if "!TV:~-1!"==" " (
    set "TV=!TV:~0,-1!"
    goto TRIM_TAIL
)
:TRIM_END
endlocal & set "%~1=%TV%"
exit /b

:SCAN_REGISTRY
set "FOUND_KEY="
set "INSTALLED_LOC="
set "INSTALLED_VER="
set "INSTALLED_ICON="
set "UNINSTALL_CMD="
for %%R in (
    "HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall\{D0769F44-D459-450F-B084-CAE38062C75B}"
    "HKLM\Software\Microsoft\Windows\CurrentVersion\Uninstall\{D0769F44-D459-450F-B084-CAE38062C75B}"
    "HKLM\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\{D0769F44-D459-450F-B084-CAE38062C75B}"
) do (
    if not defined FOUND_KEY call :TRY_KEY %%R
)
exit /b

:TRY_KEY
set "TK_NAME="
set "TK_LOC="
set "TK_VER="
set "TK_ICON="
set "TK_CMD="
set "TK_CMD2="
for /f "tokens=1,2,*" %%A in ('reg query "%~1" 2^>nul') do (
    if /i "%%A"=="DisplayName" set "TK_NAME=%%C"
    if /i "%%A"=="InstallLocation" set "TK_LOC=%%C"
    if /i "%%A"=="DisplayVersion" set "TK_VER=%%C"
    if /i "%%A"=="DisplayIcon" set "TK_ICON=%%C"
    if /i "%%A"=="QuietUninstallString" set "TK_CMD=%%C"
    if /i "%%A"=="UninstallString" set "TK_CMD2=%%C"
)
if not defined TK_NAME exit /b
> "%WORKDIR%\.name" echo(%TK_NAME%
"%SYS32%\findstr.exe" /i /c:"Epic Games Launcher" "%WORKDIR%\.name" >nul
set "TK_RC=%ERRORLEVEL%"
del /q "%WORKDIR%\.name" >nul 2>&1
if not "%TK_RC%"=="0" exit /b
set "FOUND_KEY=%~1"
set "INSTALLED_LOC=%TK_LOC%"
set "INSTALLED_VER=%TK_VER%"
set "INSTALLED_ICON=%TK_ICON%"
set "UNINSTALL_CMD=%TK_CMD%"
if not defined UNINSTALL_CMD set "UNINSTALL_CMD=%TK_CMD2%"
exit /b

:END
endlocal
exit /b
