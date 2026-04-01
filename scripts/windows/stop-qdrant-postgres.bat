@echo off
cd /d "%~dp0...."
docker compose --profile qdrant --profile postgres down
pause
