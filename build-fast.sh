#!/bin/bash
set -e

SERVICES=("auth-service" "billing-service" "analytics-service" "patient-service" "appointment-service")

# 1. Compile natively
for SERVICE in "${SERVICES[@]}"; do
    echo "Compiling $SERVICE natively..."
    cd $SERVICE
    cp ../patient-service/mvnw . || true
    cp -r ../patient-service/.mvn . || true
    ./mvnw clean package -DskipTests
    cd ..
done

# 2. Rewrite Dockerfiles to use native jars
for SERVICE in "${SERVICES[@]}"; do
    echo "Rewriting Dockerfile for $SERVICE..."
    cat << 'DOCKERFILE' > $SERVICE/Dockerfile
FROM eclipse-temurin:21-jre AS runner
WORKDIR /app
COPY target/*.jar ./app.jar
ENTRYPOINT ["java", "-jar", "app.jar"]
DOCKERFILE
    
    echo "Building Docker image for $SERVICE..."
    cd $SERVICE
    docker build -t pm-$SERVICE:latest .
    cd ..
done

echo "All done natively!"
