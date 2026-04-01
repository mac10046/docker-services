@echo off
cd /d "%~dp0...."
docker compose --profile qdrant up -d
pause
