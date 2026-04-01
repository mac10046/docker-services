@echo off
cd /d "%~dp0...."
docker compose --profile mysql down
pause
