# 12 - Technology & Tools Summary

This project integrates a wide array of enterprise technologies to simulate a robust, scalable, and resilient microservices architecture.

## Language & Frameworks
- **Java 21:** The primary programming language, leveraging modern features like virtual threads (Project Loom) where applicable.
- **Spring Boot 3.5.x:** The core application framework providing auto-configuration and dependency injection.
- **Spring Cloud Gateway:** Used as the API Gateway to route and filter HTTP requests.
- **Spring Data JPA & Hibernate:** For Object-Relational Mapping (ORM) and data persistence.
- **Spring Security & JJWT:** For securing endpoints and parsing/validating JSON Web Tokens.

## Data & Messaging
- **PostgreSQL:** The primary relational database for persistent storage (e.g., patient records, auth credentials).
- **Redis (Spring Data Redis):** Used for caching database queries and backing the API Gateway's token-bucket rate limiter.
- **Apache Kafka:** Used for asynchronous, event-driven communication (e.g., publishing patient admission events to the analytics service).
- **gRPC & Protobuf:** Used for high-performance, strictly-typed synchronous communication between the Patient and Billing services.

## Resilience & Observability
- **Resilience4j:** Provides the Circuit Breaker pattern to gracefully handle downstream service failures (e.g., gRPC timeouts).
- **Spring Boot Actuator:** Exposes operational information about the running applications.
- **Prometheus:** Scrapes and stores metrics from Actuator.
- **Grafana:** Visualizes the metrics stored in Prometheus via interactive dashboards.

## Infrastructure & Deployment
- **Docker & Docker Compose:** Containerizes the applications and orchestrates the local development environment.
- **AWS CDK (Cloud Development Kit):** Defines the cloud infrastructure (ECS, RDS, MSK, ALB) using Java code rather than YAML templates.
- **LocalStack Pro:** Emulates the AWS cloud locally, allowing us to deploy the CDK infrastructure without incurring real AWS costs.
