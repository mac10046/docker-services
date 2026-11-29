#!/bin/bash
cd "$(dirname "$0")/../.."
if ! docker info >/dev/null 2>&1; then
    echo ""
    echo "Docker is not running. Start it using one of the commands below:"
    echo ""
    echo "  Windows:    start \"\" \"C:\Program Files\Docker\Docker\Docker Desktop.exe\""
    echo "  WSL:        powershell.exe -Command \"Start-Process 'C:\Program Files\Docker\Docker\Docker Desktop.exe'\""
    echo "  Linux:      sudo systemctl start docker"
    echo "  macOS:      open -a Docker"
    echo ""
    exit 1
fi
docker compose --profile mysql up -d --wait && echo "" && echo "MySQL (MariaDB) is ready on localhost:3306 (container: shared-mysql, user: root)"
