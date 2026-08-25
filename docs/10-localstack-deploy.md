# 10 - LocalStack Pro Deployment

## Overview
This project uses **LocalStack Pro** to emulate the AWS Cloud environment locally on your machine. The infrastructure is defined using **AWS CDK (Java)** inside the `infrastructure/` directory and synthesized into CloudFormation templates. 

## AWS Resources Emulated & Compromises
By deploying via CDK to LocalStack, we recreate a production-ready AWS topology locally. However, due to severe resource bottlenecks and timeouts when trying to simulate heavy AWS managed services, we made deliberate architectural compromises for local development:

1. **Amazon ECS (Fargate):** Runs our Dockerized microservices perfectly inside LocalStack.
2. **Application Load Balancer (ALB):** Sits in front of our API Gateway to load balance incoming traffic.
3. **Amazon RDS (PostgreSQL) - BYPASSED:** Simulating RDS instances in LocalStack was timing out during CloudFormation deployment. **Compromise:** The ECS tasks are dynamically routed to connect to the native, lightweight Docker Compose `postgres:17-alpine` container instead.
4. **Amazon MSK (Managed Streaming for Apache Kafka) - BYPASSED:** MSK provisioning consistently timed out. **Compromise:** We commented out the MSK cluster from the CDK and routed the ECS microservices directly to the native `kafka:9092` Docker container.

This hybrid approach allows us to test AWS networking, IAM, and ECS Fargate deployments inside LocalStack, while offloading the heavy database and messaging workloads to highly efficient native Docker containers.

## Troubleshooting & Bottlenecks Resolved

### 1. Port 4566 Conflicts
**Issue:** `docker-compose.yml` was originally configured to spin up its own `localstack` container, which conflicted with an existing, globally running `localstack-main` container that was already bound to port `4566`. This caused a crash loop.
**Fix:** We removed the redundant LocalStack definition from `docker-compose.yml` and attached the global `localstack-main` container to the project's Docker network (`patient-management_default`).

### 2. CloudFormation Timeouts & Kafka Connectivity
**Issue:** The deployment script (`localstack-deploy.sh`) failed repeatedly because LocalStack Pro could not provision MSK and RDS instances fast enough before hitting the CloudFormation timeout window. Furthermore, ECS Tasks within LocalStack failed to connect to the external Kafka container on `9092` due to Docker networking routing limitations.
**Fix:** We used `jq` and Python scripts to surgically strip these heavy resources from `localstack.template.json` and rewrite the ECS container Environment variables (`SPRING_DATASOURCE_URL`, `SPRING_KAFKA_BOOTSTRAP_SERVERS`) to point to `postgres:5432` and `kafka:29092` (the internal Docker network listener).

### 3. Docker Build Architecture
**Issue:** Rebuilding the services via `build-fast.sh` required Java 21 to be natively installed on the host machine.
**Fix:** We converted the `appointment-service` (and other services natively needing it) to use a **multi-stage Docker build**. This approach pulls `maven:3.9-eclipse-temurin-21` inside Docker, completely decoupling the compilation phase from the host environment dependencies.

## Deployment Guide

### Prerequisites
1. Export your LocalStack Auth Token (required for Pro features):
   ```bash
   export LOCALSTACK_AUTH_TOKEN="your_localstack_pro_token"
   ```
2. Ensure you have `localstack-main` running globally.

### Executing the Startup Script
The recommended approach to start the entire environment (which includes starting the supporting Docker Compose infrastructure, synthesizing CDK, and deploying) is to use `startup.sh`. This script will automatically extract the dynamic API Gateway URL and update your HTTP test files:
```bash
./startup.sh
```

### Executing the Shutdown Script
To completely tear down the Docker Compose environment and wipe any lingering ECS Tasks inside LocalStack to prevent memory leaks:
```bash
./shutdown.sh
```

### Verifying the Stack
You can query the LocalStack APIs to ensure the ECS clusters are running:
```bash
aws --endpoint-url=http://localhost:4566 ecs list-clusters
```
