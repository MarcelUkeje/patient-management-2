# Patient Management Microservices - API Testing Guide

This document is the **single source of truth** for testing the Patient Management system. Use these endpoints and JSON payloads to thoroughly test all functionality.

> [!TIP]
> **Base URLs:**
> - If testing via Native Docker (Gateway): `http://localhost:4004`
> - If testing via Native Services directly: `http://localhost:<service-port>`
> - If testing via LocalStack (AWS ELB): `http://lb-d9ddacf6.elb.localhost.localstack.cloud:4566`

---

## 1. Authentication Service (`:4005`)
The Auth Service handles JWT token generation and validation. It is the entry point for secured APIs.

### A. Login & Generate Token
> [!NOTE]
> Use this token as the `Authorization: Bearer <token>` header in all subsequent protected requests.

**Endpoint:** `POST /auth/login`

**Request:**
```bash
curl -X POST http://localhost:4004/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "username": "admin",
    "password": "password"
  }'
```

**Response (200 OK):**
```json
{
  "token": "eyJhbGciOiJIUzUxMiJ9.eyJzdWI..."
}
```

---

## 2. Patient Service (`:4000`)
Handles core patient records. All endpoints require the JWT token except where explicitly noted.

### A. Create a Patient
**Endpoint:** `POST /api/patients`

**Request:**
```bash
curl -X POST http://localhost:4004/api/patients \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer <YOUR_TOKEN>" \
  -d '{
    "name": "Jane Doe",
    "email": "jane.doe@example.com",
    "address": "123 Main St, Tech City",
    "dateOfBirth": "1990-05-15",
    "registeredDate": "2026-08-19"
  }'
```

### B. Get All Patients (with Pagination, Sorting, Search)
**Endpoint:** `GET /api/patients`

**Query Parameters:**
- `page` (default: 1)
- `size` (default: 10)
- `sort` (asc/desc)
- `sortField` (name, email)
- `searchValue` (Filter by name/email)

**Request:**
```bash
curl -X GET "http://localhost:4004/api/patients?page=1&size=5&sort=asc&sortField=name&searchValue=Jane" \
  -H "Authorization: Bearer <YOUR_TOKEN>"
```

### C. Update a Patient
**Endpoint:** `PUT /api/patients/{id}`

**Request:**
```bash
curl -X PUT http://localhost:4004/api/patients/123e4567-e89b-12d3-a456-426614174000 \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer <YOUR_TOKEN>" \
  -d '{
    "name": "Jane Doe Updated",
    "email": "jane.updated@example.com",
    "address": "456 New St, Tech City",
    "dateOfBirth": "1990-05-15"
  }'
```

### D. Delete a Patient
**Endpoint:** `DELETE /api/patients/{id}`

**Request:**
```bash
curl -X DELETE http://localhost:4004/api/patients/123e4567-e89b-12d3-a456-426614174000 \
  -H "Authorization: Bearer <YOUR_TOKEN>"
```
*(Returns 204 No Content on success)*

---

## 3. Appointment Service (`:4006`)
This service is intentionally decoupled and can be tested directly on its native port.

### A. Create an Appointment
**Endpoint:** `POST /api/appointments`
*(Requires JWT Token in Authorization header)*

> [!WARNING]
> **Unique Constraint Limit**: The PostgreSQL database enforces a strict `appointment_unique_patient_start` constraint. You **cannot** book multiple appointments for the exact same `patientId` at the exact same `startTime`. Doing so will result in a `500 Internal Server Error` (or `409 Conflict` if properly caught). When testing repeatedly with the same patient, ensure you vary the `startTime`.

**Request:**
```bash
curl -X POST http://lb-<dynamic-id>.elb.localhost.localstack.cloud:4566/api/appointments \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer <YOUR_TOKEN>" \
  -d '{
    "patientId": "b2f6d2f9-26f4-4bfa-b165-03dfdeb5613d",
    "startTime": "2026-08-25T14:00:00",
    "endTime": "2026-08-25T15:00:00",
    "reason": "Checkup"
  }'
```

### B. Get Appointments by Date Range
**Endpoint:** `GET /api/appointments`
*(Requires JWT Token in Authorization header)*

> [!IMPORTANT]
> The `from` and `to` query parameters are **mandatory**. Sending a request without them will result in a `400 Bad Request`.

**Query Parameters:**
- `from` (ISO LocalDateTime)
- `to` (ISO LocalDateTime)

**Request:**
```bash
curl -X GET "http://lb-<dynamic-id>.elb.localhost.localstack.cloud:4566/api/appointments?from=2026-08-01T00:00:00&to=2026-08-30T23:59:59" \
  -H "Authorization: Bearer <YOUR_TOKEN>"
```

---

## 4. Billing Service (`:9001`) & Analytics Service (`:4002`)
These services do **not** expose REST APIs directly. Instead, they operate asynchronously by consuming Kafka events emitted from the Patient Service.

*   **Billing Service:** Consumes Kafka events to track billing operations. It also exposes a gRPC endpoint on port 9001 (see `grpc-requests/` for testing gRPC).
*   **Analytics Service:** Consumes Kafka events to log and track platform metrics.

### How to Test:
1. Trigger an event by creating a new patient via the Patient Service.
2. Verify the services processed the event by checking their CloudWatch logs in LocalStack:
```bash
# Check Billing Service logs
aws --endpoint-url=http://localhost:4566 logs filter-log-events --log-group-name /ecs/billing-service

# Check Analytics Service logs
aws --endpoint-url=http://localhost:4566 logs filter-log-events --log-group-name /ecs/analytics-service
```

---

## 5. Visualizing Resources in LocalStack
You can visualize the deployed AWS resources and monitor the ECS cluster through the LocalStack Web Application.

1. Go to [app.localstack.cloud](https://app.localstack.cloud/) and log in.
2. In the sidebar, select **Default Instance**.
3. Under **Services**, you can explore:
   * **ECS:** View the running Fargate tasks and cluster health.
   * **CloudWatch Logs:** Read logs from all microservices visually.
   * **EC2 / Load Balancers:** View the ALB routing setup for the API Gateway.
   * **API Gateway:** View defined REST APIs.

---

## 6. Swagger UI Access
With the Spring Boot version downgraded to 3.3.4, the native Swagger UIs are fully operational. Access them here:

*   **Gateway Swagger (Aggregated):** [http://lb-b7131a6e.elb.localhost.localstack.cloud:4566/swagger-ui.html](http://lb-b7131a6e.elb.localhost.localstack.cloud:4566/swagger-ui.html)
*   **Patient Service Swagger:** [http://localhost:4000/swagger-ui/index.html](http://localhost:4000/swagger-ui/index.html)
*   **Auth Service Swagger:** [http://localhost:4005/swagger-ui/index.html](http://localhost:4005/swagger-ui/index.html)
