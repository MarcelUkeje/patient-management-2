# 06 - Redis Caching Strategy

## Overview
To ensure low latency and high availability for read-heavy operations, the `patient-service` incorporates a Redis-backed caching layer. This significantly reduces the load on the primary Postgres/H2 relational database.

## Architecture
When a request is made to retrieve a patient (`GET /api/patients/{id}`), the service first checks the Redis cluster. If a cache hit occurs, the patient is returned instantly. If a cache miss occurs, the service queries the database, caches the result in Redis, and then returns the data.

## Implementation

### 1. Dependencies
The `pom.xml` of the `patient-service` includes:
```xml
<dependency>
    <groupId>org.springframework.boot</groupId>
    <artifactId>spring-boot-starter-data-redis</artifactId>
</dependency>
```

### 2. Configuration
`RedisCacheConfig.java` defines the caching policy, typically configuring a TTL (Time-To-Live) of 10 minutes to prevent stale data.

### 3. Usage
The `@Cacheable` annotation is used in the `PatientService` layer:
```java
@Cacheable(value = "patients", key = "#id")
public PatientResponseDTO getPatientById(Long id) {
    // Database query logic
}
```

When a patient is updated or deleted, the cache must be invalidated to maintain consistency using the `@CacheEvict` annotation.

### Local Environment
In the local Docker Compose setup, a standard Redis 7 Alpine container is spun up and mapped to port `6379`. The Spring Boot application connects via the `REDIS_HOST` environment variable.
