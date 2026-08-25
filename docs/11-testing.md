# 11 - Testing & Verification

## Swagger UI / OpenAPI 3
The project is configured to automatically generate OpenAPI 3 specifications and serve them via Swagger UI. This is the primary interface for manual testing.

**Access URLs (Local):**
- **API Gateway (Aggregated):** `http://localhost:4004/swagger-ui.html`
- **Patient Service Direct:** `http://localhost:4000/swagger-ui.html`
- **Auth Service Direct:** `http://localhost:4005/swagger-ui.html`

### Testing Flow
1. Open the Auth Service Swagger UI.
2. Call `POST /auth/login` with dummy credentials (e.g., `admin` / `password`).
3. Copy the returned JWT token.
4. Open the Patient Service Swagger UI.
5. Click the "Authorize" button and enter the token as `Bearer <your_token>`.
6. Test the protected endpoints (e.g., `GET /api/patients`).

## Integration Testing Framework
Automated testing is heavily supported through Spring Boot's testing utilities and Testcontainers.

- **`@SpringBootTest`:** Loads the complete Spring application context.
- **`Testcontainers`:** Spins up lightweight, throwaway instances of Postgres, Redis, and Kafka in Docker containers specifically for the duration of the test.
- **`MockMvc`:** Provides a powerful way to test Spring MVC controllers without starting a full HTTP server.

*Tests can be executed individually via Maven:*
```bash
./mvnw test
```
