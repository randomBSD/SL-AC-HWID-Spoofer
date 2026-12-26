@echo off
setlocal

:: HWID Spoofer - Build Script
:: Requires: Windows Driver Kit (WDK) with msbuild
:: Run from Developer Command Prompt for VS or with WDK environment variables set

if "%WindowsSdkDir%"=="" (
    echo ERROR: WDK not found. Run this from a Developer Command Prompt.
    echo Set WindowsSdkDir and include paths manually if needed.
    pause
    exit /b 1
)

set DRIVER_BASE=%~dp0
set OUTDIR=%DRIVER_BASE%\out

if not exist "%OUTDIR%" mkdir "%OUTDIR%"

echo Building hwspoofstor (storage filter)...
msbuild /p:Configuration=Release /p:Platform=x64 /p:OutDir="%OUTDIR%\" "%DRIVER_BASE%\stor\hwspoofstor.vcxproj" 2>nul
if %errorlevel% neq 0 (
    echo.
    echo Fallback: compiling with cl.exe directly...
    call :compile_stor
    if !errorlevel! neq 0 goto :error
)

echo Building hwspoofvol (minifilter)...
msbuild /p:Configuration=Release /p:Platform=x64 /p:OutDir="%OUTDIR%\" "%DRIVER_BASE%\vol\hwspoofvol.vcxproj" 2>nul
if %errorlevel% neq 0 (
    echo.
    echo Fallback: compiling with cl.exe directly...
    call :compile_vol
    if !errorlevel! neq 0 goto :error
)

echo.
echo Build complete. Output in %OUTDIR%
pause
exit /b 0

:error
echo.
echo BUILD FAILED.
pause
exit /b 1

:compile_stor
cl.exe /c /W4 /Oi /Gs /kernel /D_AMD64_ /D_WIN64 ^
    /I "%WindowsSdkDir%Include\%WindowsSDKVersion%um" ^
    /I "%WindowsSdkDir%Include\%WindowsSDKVersion%shared" ^
    /I "%ProgramFiles(x86)%Windows Kits\10\Include\%WindowsSDKVersion%km" ^
    "%DRIVER_BASE%\stor\hwspoofstor.c" /Fo"%OUTDIR%\hwspoofstor.obj"
exit /b %errorlevel%

:compile_vol
cl.exe /c /W4 /Oi /Gs /kernel /D_AMD64_ /D_WIN64 ^
    /I "%WindowsSdkDir%Include\%WindowsSDKVersion%um" ^
    /I "%WindowsSdkDir%Include\%WindowsSDKVersion%shared" ^
    /I "%ProgramFiles(x86)%Windows Kits\10\Include\%WindowsSDKVersion%km" ^
    "%DRIVER_BASE%\vol\hwspoofvol.c" /Fo"%OUTDIR%\hwspoofvol.obj"
exit /b %errorlevel%