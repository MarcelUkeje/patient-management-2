# 02 - API Reference

## API Gateway Entrypoint
All requests should be routed through the API Gateway running on port `4004`.

### Authentication
Before accessing secured endpoints, you must generate a JWT token.

**Endpoint:** `POST /auth/login`
```bash
curl -X POST http://localhost:4004/auth/login \
     -H "Content-Type: application/json" \
     -d '{"username": "admin", "password": "password"}'
```
*Response:* Returns a JWT string which must be included in subsequent requests as `Authorization: Bearer <token>`.

### Patient Management APIs
All patient endpoints require the `Authorization` header.

**1. Create a Patient**
```bash
curl -X POST http://localhost:4004/api/patients \
     -H "Authorization: Bearer <your_jwt_token>" \
     -H "Content-Type: application/json" \
     -d '{
           "firstName": "John",
           "lastName": "Doe",
           "dateOfBirth": "1990-01-01"
         }'
```

**2. Get Patient by ID (Cached via Redis)**
```bash
curl -X GET http://localhost:4004/api/patients/1 \
     -H "Authorization: Bearer <your_jwt_token>"
```

**3. List Patients (Paginated & Sorted)**
```bash
curl -X GET "http://localhost:4004/api/patients?page=0&size=10&sort=lastName,asc" \
     -H "Authorization: Bearer <your_jwt_token>"
```

### Rate Limiting
The API Gateway enforces a rate limit of 5 requests per second per IP address. Exceeding this limit will result in an HTTP 429 Too Many Requests response.

### Swagger Documentation
The OpenAPI/Swagger UI can be accessed interactively at:
- `http://localhost:4004/swagger-ui.html` (if properly proxied via gateway)
- `http://localhost:4000/swagger-ui.html` (direct to patient-service)
