# 08 - Observability Stack

## Overview
A production-ready microservices architecture requires deep visibility into its health, performance, and resource utilization. This project employs a comprehensive observability stack featuring Spring Boot Actuator, Prometheus, and Grafana.

## Components

### 1. Spring Boot Actuator
Each microservice exposes an `/actuator/prometheus` endpoint which surfaces JVM metrics, HTTP request durations, database connection pool statistics, and custom business metrics.
- **Dependency:** `spring-boot-starter-actuator`
- **Configuration:**
  ```properties
  management.endpoints.web.exposure.exclude=health,info,cache
  management.endpoint.prometheus.access=unrestricted
  management.prometheus.metrics.export.enabled=true
  ```

### 2. Prometheus
Prometheus is a time-series database configured to scrape the actuator endpoints of all microservices at regular intervals (every 15 seconds).
- **Configuration:** Defined in `monitoring/prometheus.yml`, listing all services as targets.
- **Port:** `9090` (Local)

### 3. Grafana
Grafana provides rich, customizable dashboards to visualize the data collected by Prometheus.
- **Port:** `3000` (Local)
- **Auto-Provisioning:** The local docker-compose setup mounts data volumes so that Grafana automatically configures Prometheus as its data source (`monitoring/grafana/datasources`) and pre-loads a set of default JVM and API Gateway dashboards (`monitoring/grafana/dashboards`).

## Accessing the Stack Locally
After running `docker compose up -d`, you can monitor the entire architecture visually:
- **Prometheus UI:** `http://localhost:9090`
- **Grafana Dashboards:** `http://localhost:3000` (Login: `admin` / `admin`)
