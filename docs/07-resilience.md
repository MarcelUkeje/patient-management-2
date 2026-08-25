# 07 - Resilience & Rate Limiting

## Resilience4j Circuit Breaker
In a microservice architecture, synchronous calls between services can lead to cascading failures if a downstream service becomes unresponsive. 

### Usage in Patient Management
The `patient-service` communicates synchronously with the `billing-service` via gRPC to verify billing constraints before admitting a patient.
If the `billing-service` goes offline, the `patient-service` uses Resilience4j to wrap the gRPC call in a Circuit Breaker.

### Configuration
Defined in `application.properties`:
```properties
resilience4j.circuitbreaker.instances.billingService.sliding-window-size=10
resilience4j.circuitbreaker.instances.billingService.minimum-number-of-calls=5
resilience4j.circuitbreaker.instances.billingService.failure-rate-threshold=50
resilience4j.circuitbreaker.instances.billingService.wait-duration-in-open-state=10s
resilience4j.circuitbreaker.instances.billingService.permitted-number-of-calls-in-half-open-state=3
```
- If 50% of the last 10 calls fail, the circuit opens.
- It stays open for 10 seconds before transitioning to half-open to test if the billing service has recovered.

### Fallbacks
When the circuit is open, a predefined fallback method is executed (e.g., returning a default cached billing status or throwing a custom fast-fail exception), ensuring the `patient-service` doesn't block indefinitely.

---

## API Gateway Rate Limiting
To prevent abuse, DDoS attacks, or accidental heavy load, the `api-gateway` enforces a strict rate limit.

### Configuration
Uses the **Redis Rate Limiter** pattern built into Spring Cloud Gateway:
```yaml
spring:
  cloud:
    gateway:
      default-filters:
        - name: RequestRateLimiter
          args:
            redis-rate-limiter.burstCapacity: 5
            redis-rate-limiter.replenishRate: 5
            key-resolver: "#{@ipKeyResolver}"
```
- Restricts traffic to 5 requests per second per IP address.
- Exceeding clients immediately receive an HTTP `429 Too Many Requests` error.
