@echo off
cd /d "%~dp0...."
docker compose --profile qdrant --profile postgres up -d
pause
