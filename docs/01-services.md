# 01 - Services & Architecture

## Core Architecture
The Patient Management system is designed as a suite of Spring Boot Microservices, coordinated via an API Gateway and communicating through both synchronous (gRPC/REST) and asynchronous (Kafka) channels. 

### API Gateway (Port 4004)
Acts as the single entry point for all external traffic. It utilizes Spring Cloud Gateway to route incoming HTTP requests to the appropriate downstream service.
- **Rate Limiting:** Protects the system against abuse by limiting requests to 5 req/s per IP, backed by a Redis Token Bucket.
- **JWT Validation Filter:** Intercepts secure endpoints and validates JWT signatures before routing.

### Auth Service (Port 4005)
Handles user identity and access management.
- Exposes endpoints to authenticate users and generate standard JWT tokens.
- Secured using Spring Security with JJWT.

### Patient Service (Port 4000)
The core domain service managing patient records.
- **Database:** Uses a relational database (Postgres/H2) via Spring Data JPA.
- **Caching:** Utilizes Redis `@Cacheable` to aggressively cache patient reads.
- **Resilience:** Implements Resilience4j Circuit Breakers when calling the Billing Service to prevent cascading failures.
- **Pagination & Sorting:** Exposes advanced Spring Data REST features.

### Billing Service (Port 4001, gRPC 9001)
Handles invoicing and financial transactions for patients.
- Exposes a high-performance **gRPC** endpoint on port `9001` for synchronous internal communication with the Patient Service.

### Analytics Service (Port 8080)
An event-driven microservice focused on generating reports.
- Subscribes to Apache Kafka topics to asynchronously process patient admission and discharge events without blocking the critical path.

### Appointment Service (Port 4006)
Schedules and manages doctor-patient appointments.

## Inter-service Communication Summary
1. **External -> System:** REST over HTTP via API Gateway.
2. **Synchronous Internal:** gRPC (Patient Service -> Billing Service) for low-latency strict consistency.
3. **Asynchronous Internal:** Kafka (Patient Service -> Analytics Service) for eventual consistency and decoupling.
