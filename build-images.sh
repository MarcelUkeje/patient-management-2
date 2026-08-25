#!/bin/bash

set -e

SERVICES=("api-gateway" "auth-service" "billing-service" "analytics-service" "patient-service" "appointment-service")

for SERVICE in "${SERVICES[@]}"; do
    echo "=========================================="
    echo "Building $SERVICE..."
    echo "=========================================="
    cd $SERVICE
    chmod +x mvnw || true
    docker build -t pm-$SERVICE:latest .
    cd ..
done

echo "All images built successfully!"
