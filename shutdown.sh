#!/bin/bash
set -e

echo "========================================================="
echo " Shutting Down Patient Management Microservices"
echo "========================================================="

echo "1. Stopping and removing LocalStack ECS Task containers..."
# Find and remove any containers spawned natively by LocalStack for ECS tasks
ECS_TASKS=$(docker ps -aq --filter name=ls-ecs-)
if [ ! -z "$ECS_TASKS" ]; then
    docker rm -f $ECS_TASKS 2>/dev/null || true
    echo "Removed lingering ECS task containers."
else
    echo "No lingering ECS task containers found."
fi

echo "2. Stopping all Docker Compose containers, networks, and volumes..."
docker compose down -v --remove-orphans || true

# 3. Double-check and remove project network if lingering
if docker network inspect patient-management_default >/dev/null 2>&1; then
    docker network rm patient-management_default 2>/dev/null || true
fi

echo "========================================================="
echo " Shutdown Complete!"
echo "========================================================="
