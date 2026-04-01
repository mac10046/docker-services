@echo off
cd /d "%~dp0...."
docker compose --profile postgres up -d
pause
