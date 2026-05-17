@echo off
setlocal

cd /d "%~dp0"
set "PROJECT_ROOT=%~dp0"
set "RELEASE_DIR=%PROJECT_ROOT%build\windows\x64\runner\Release"
set "DIST_DIR=%PROJECT_ROOT%dist"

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
echo  Packaging Windows Portable (ZIP)
echo ==========================================
if exist "%DIST_DIR%" rmdir /s /q "%DIST_DIR%"
mkdir "%DIST_DIR%\countdown_app_portable"

xcopy /e /i /y "%RELEASE_DIR%\*" "%DIST_DIR%\countdown_app_portable\" >nul

powershell -NoProfile -ExecutionPolicy Bypass -Command "Compress-Archive -Path '%DIST_DIR%\countdown_app_portable\*' -DestinationPath '%DIST_DIR%\countdown_app_windows.zip' -Force"
if %errorlevel% neq 0 (
    echo [WARN] ZIP packaging failed, but build is OK.
) else (
    echo [OK] Portable ZIP: %DIST_DIR%\countdown_app_windows.zip
)

echo.
echo ==========================================
echo  Building Android APK (Release)
echo ==========================================
call flutter build apk --release --obfuscate --split-debug-info=symbols --target-platform android-arm64
if %errorlevel% neq 0 (
    echo [ERROR] Android build failed!
    exit /b %errorlevel%
)

xcopy /y "%PROJECT_ROOT%build\app\outputs\flutter-apk\app-release.apk" "%DIST_DIR%\countdown_app_android.apk*" >nul

echo.
echo ==========================================
echo  All builds completed successfully!
echo ==========================================
echo  Output:
echo    - %DIST_DIR%\countdown_app_windows.zip   (Portable, unzip and run)
echo    - %DIST_DIR%\countdown_app_android.apk   (Android APK)
echo.
echo  To create a setup .exe installer, install Inno Setup and compile:
echo    dist\countdown_app_setup.iss
echo ==========================================
pause
