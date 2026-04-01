@echo off
cd /d "%~dp0...."
docker compose --profile redis up -d
pause
