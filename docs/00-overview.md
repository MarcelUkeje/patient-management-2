# Patient Management Microservices — Project Overview

## What This Project Is

This is a **Production-Ready AWS Microservices** application built with Java, Spring Boot, Docker, and AWS CDK. It simulates a real-world hospital patient management platform and demonstrates every major pattern used in enterprise backend engineering.

The project was built following the **PRO Enterprise Level Course** by Chris Blakely, covering:
- RESTful APIs with pagination, sorting, filtering, and search
- Redis caching for low-latency read operations
- Rate-limited APIs to prevent abuse
- Circuit breakers and graceful fallbacks for resilience
- Production observability with Actuator, Prometheus, and Grafana
- gRPC for synchronous inter-service communication
- Apache Kafka for asynchronous event-driven messaging
- JWT-based authentication and authorization
- Full AWS deployment with ECS Fargate, RDS, and MSK via AWS CDK
- LocalStack Pro for local AWS emulation

---

## System Architecture



## Monitoring Stack


## AWS Production Deployment (LocalStack)



---

## Documentation Index

| Doc | Topic |
|-----|-------|
| [01-services.md](./01-services.md) | Detailed architecture and service breakdown |
| [02-api-reference.md](./02-api-reference.md) | Full API reference with curl examples |
| [03-messaging.md](./03-messaging.md) | Apache Kafka events & Async messaging |
| [04-grpc.md](./04-grpc.md) | gRPC billing communication |
| [05-auth.md](./05-auth.md) | JWT authentication flow |
| [06-caching.md](./06-caching.md) | Redis caching strategy |
| [07-resilience.md](./07-resilience.md) | Resilience4j Circuit breakers & rate limiting |
| [08-observability.md](./08-observability.md) | Actuator, Prometheus, Grafana |
| [09-local-dev.md](./09-local-dev.md) | Local development setup with Docker Compose |
| [10-localstack-deploy.md](./10-localstack-deploy.md) | AWS CDK LocalStack deployment guide |
| [11-testing.md](./11-testing.md) | Testing strategy & Swagger UI integration |
| [12-tools.md](./12-tools.md) | Comprehensive summary of tools and frameworks |
