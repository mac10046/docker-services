#!/bin/bash
cd "$(dirname "$0")/../.."
docker compose --profile qdrant --profile postgres up -d
