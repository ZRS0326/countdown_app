@echo off
setlocal EnableDelayedExpansion

:: ============================================================
::  Countdown v1.1.0 - Multi-Platform Build Script
::  Usage:
::    build.bat              Build Windows + Android (default)
::    build.bat windows      Build Windows only
::    build.bat android      Build Android only
::    build.bat harmony      Build HarmonyOS (needs real HOS SDK)
::    build.bat all          Build Windows + Android + HarmonyOS
::    build.bat clean        Clean all build caches
:: ============================================================

:: ---------- Environment ----------
set "PROJECT_DIR=C:\Users\zrsBook\WorkBuddy\2026-05-16-task-2\countdown_app"
set "FAKE_HOS=C:\Users\zrsBook\WorkBuddy\2026-05-16-task-2\fake_hos_sdk"
set "FLUTTER_ROOT=C:\Users\zrsBook\AppData\Local\Flutter_harmonyos\flutter_flutter"
set "FLUTTER=%FLUTTER_ROOT%\bin\flutter.bat"

set "HOS_SDK_HOME=%FAKE_HOS%"
set "PROGRAMFILES=C:\Program Files"
set "PROGRAMFILES(X86)=C:\Program Files (x86)"

:: ---------- Parse arguments ----------
set "BUILD_WIN=0"
set "BUILD_APK=0"
set "BUILD_HOS=0"
set "DO_CLEAN=0"

if "%~1"=="" (
    set "BUILD_WIN=1"
    set "BUILD_APK=1"
) else (
    for %%P in (%*) do (
        if /i "%%P"=="windows"  set "BUILD_WIN=1"
        if /i "%%P"=="android"  set "BUILD_APK=1"
        if /i "%%P"=="harmony"  set "BUILD_HOS=1"
        if /i "%%P"=="all" (
            set "BUILD_WIN=1"
            set "BUILD_APK=1"
            set "BUILD_HOS=1"
        )
        if /i "%%P"=="clean"    set "DO_CLEAN=1"
    )
)

:: ---------- Clean ----------
if "%DO_CLEAN%"=="1" (
    echo [Clean] Cleaning build caches...
    cd /d "%PROJECT_DIR%"
    call "%FLUTTER%" clean
    echo [Clean] Done.
    goto :eof
)

:: ---------- Banner ----------
echo.
echo  ==========================================
echo   Countdown v1.1.0 - Multi-Platform Build
echo  ==========================================
echo.

cd /d "%PROJECT_DIR%"

:: ---------- Build Windows ----------
if "%BUILD_WIN%"=="1" (
    echo [1] Building Windows...
    echo ------------------------------------------
    call "%FLUTTER%" build windows --release
    if !errorlevel! neq 0 (
        echo.
        echo [FAIL] Windows build failed!
        set "WIN_FAIL=1"
    ) else (
        echo.
        echo [OK] Windows build succeeded:
        echo     build\windows\x64\runner\Release\countdown_app.exe
        set "WIN_FAIL=0"
    )
    echo.
)

:: ---------- Build Android ----------
if "%BUILD_APK%"=="1" (
    echo [2] Building Android APK...
    echo ------------------------------------------
    call "%FLUTTER%" build apk --release
    if !errorlevel! neq 0 (
        echo.
        echo [FAIL] Android build failed!
        set "APK_FAIL=1"
    ) else (
        echo.
        echo [OK] Android build succeeded:
        echo     build\app\outputs\flutter-apk\app-release.apk
        set "APK_FAIL=0"
    )
    echo.
)

:: ---------- Build HarmonyOS ----------
if "%BUILD_HOS%"=="1" (
    echo [HOS] Building HarmonyOS HAP...
    echo ------------------------------------------
    echo [WARN] HarmonyOS needs real HOS SDK.
    call "%FLUTTER%" build hap --release
    if !errorlevel! neq 0 (
        echo.
        echo [FAIL] HarmonyOS build failed!
        set "HOS_FAIL=1"
    ) else (
        echo.
        echo [OK] HarmonyOS build succeeded.
        set "HOS_FAIL=0"
    )
    echo.
)

:: ---------- Summary ----------
echo  ==========================================
echo  Build Summary:
if "%BUILD_WIN%"=="1" (
    if "!WIN_FAIL!"=="0" ( echo    [OK] Windows   ) else ( echo    [FAIL] Windows   )
)
if "%BUILD_APK%"=="1" (
    if "!APK_FAIL!"=="0" ( echo    [OK] Android   ) else ( echo    [FAIL] Android   )
)
if "%BUILD_HOS%"=="1" (
    if "!HOS_FAIL!"=="0" ( echo    [OK] HarmonyOS ) else ( echo    [FAIL] HarmonyOS )
)
echo  ==========================================
echo.

endlocal
