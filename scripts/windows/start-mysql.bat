@echo off
cd /d "%~dp0..\.."
docker info >nul 2>&1 || (
    echo.
    echo Docker is not running. Start it using one of the commands below:
    echo.
    echo   Windows:    start "" "C:\Program Files\Docker\Docker\Docker Desktop.exe"
    echo   WSL:        powershell.exe -Command "Start-Process 'C:\Program Files\Docker\Docker\Docker Desktop.exe'"
    echo   Linux:      sudo systemctl start docker
    echo   macOS:      open -a Docker
    echo.
    if /i not "%~1"=="--no-pause" pause
    exit /b 1
)
docker compose --profile mysql up -d --wait
if errorlevel 1 (
    if /i not "%~1"=="--no-pause" pause
    exit /b 1
)
echo.
echo MySQL ^(MariaDB^) is ready on localhost:3306 ^(container: shared-mysql, user: root^)
if /i not "%~1"=="--no-pause" pause
