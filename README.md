# Restaurant Management System

Java 21 / Spring Boot 3.5.8 application for managing restaurant bowls (tálak).

## Tech Stack

- Java 21, Spring Boot 3.5.8, Maven
- Thymeleaf templates, JPA/Hibernate
- H2 (dev) / PostgreSQL (prod)

## Local Development

```bash
# Build and test
./mvnw verify

# Run (default H2, port 8080)
./mvnw spring-boot:run

# Run with custom port
./mvnw spring-boot:run -Dspring-boot.run.arguments=--server.port=18080

# Run with PostgreSQL
cp .env.example .env
# Edit .env with your PostgreSQL credentials
export $(cat .env | xargs)
./mvnw spring-boot:run
```

## Endpoints

| Endpoint | Description |
|----------|-------------|
| `/bowls` | List all bowls (Thymeleaf UI) |
| `/api/bowls` | REST API - list bowls as JSON |
| `/api/bowls/new` | Create a new bowl |
| `/bowls/{id}/edit` | Edit a bowl |
| `/h2-console` | H2 database console (dev only) |

## Quality Gate

```bash
make quality
# Runs: ./mvnw verify (tests + JaCoCo coverage)
```

## Configuration

Environment variables:

| Variable | Default | Description |
|----------|---------|-------------|
| `DB_URL` | `jdbc:h2:file:./data/summary...` | Database JDBC URL |
| `DB_USERNAME` | `sa` | Database username |
| `DB_PASSWORD` | _(empty)_ | Database password |
