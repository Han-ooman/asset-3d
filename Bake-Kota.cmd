@echo off
setlocal
cd /d "%~dp0dev\godot" || goto failed
if not exist project.godot goto failed
if not exist "..\..\assets\runtime\map.glb" goto failed
set "engine=%~1"
if not defined engine set /p "engine=Seret Godot 4.8 console.exe ke sini lalu tekan Enter: "
set "engine=%engine:"=%"
if not exist "%engine%" goto failed
"%engine%" --headless --path . --script tools/bake.gd
if errorlevel 1 goto failed
"%engine%" --headless --path . --script tools/test_steps.gd
if errorlevel 1 goto failed
echo Berhasil. Buka proyek dan tekan F5.
pause
exit /b 0
:failed
echo Gagal. Periksa folder repo, berkas Godot dan pesan di atas.
pause
exit /b 1
