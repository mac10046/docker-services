#!/bin/bash
cd "$(dirname "$0")/../.."
docker compose --profile redis up -d
