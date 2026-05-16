@echo off
setlocal

set PROGRAMFILES=C:\Program Files
set "PROGRAMFILES(X86)=C:\Program Files (x86)"
cd /d "%~dp0"

echo ==========================================
echo  Building Windows (Release)
echo ==========================================
call flutter build windows --release
if %errorlevel% neq 0 (
    echo [ERROR] Windows build failed!
    exit /b %errorlevel%
)

echo.
echo ==========================================
echo  Building Android APK (Release)
echo ==========================================
call flutter build apk --release --target-platform android-arm64
if %errorlevel% neq 0 (
    echo [ERROR] Android build failed!
    exit /b %errorlevel%
)

echo.
echo ==========================================
echo  All builds completed successfully!
echo ==========================================
pause
