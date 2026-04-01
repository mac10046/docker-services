#!/bin/bash
cd "$(dirname "$0")/../.."
docker compose --profile postgres up -d
