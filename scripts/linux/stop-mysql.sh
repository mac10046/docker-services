#!/bin/bash
cd "$(dirname "$0")/../.."
docker compose --profile mysql down
