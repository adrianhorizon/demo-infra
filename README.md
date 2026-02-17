# Microservicio de usuarios

API REST de usuarios (NestJS + PostgreSQL + Prisma). Docker y Terraform para despliegue en AWS App Runner.

## Correr en local

Requisitos: Node.js 18+, PostgreSQL.

```bash
npm install
cp .env.example .env   # editar .env con tu DATABASE_URL o DB_*
npm run db:migrate:dev
npm run start:dev
```

API en `http://localhost:8080`. Swagger en `http://localhost:8080/docs`.

## Probar con Docker Compose

```bash
docker compose up --build
```

Cuando arranque la app, la API queda en `http://localhost:8080`.

O importa en **Postman** la colección `postman/demo-infra-users-api.postman_collection.json`, pon `baseUrl` = `http://localhost:8080` y ejecuta las peticiones (Create user guarda el ID para Get/Update/Delete).

## Terraform: desarrollo

Inicializar y desplegar en el ambiente **dev** (crea VPC, RDS, ECR, App Runner; con `push_image_on_apply = true` también construye y sube la imagen):

```bash
cd terraform
terraform init
terraform apply -var-file=envs/dev.tfvars -var="db_password=TU_PASSWORD"
```

Confirma con `yes`. Requiere AWS CLI y Docker si aplicas con push de imagen.

## Terraform: destruir

```bash
cd terraform
terraform destroy -var-file=envs/dev.tfvars -var="db_password=TU_PASSWORD"
```

Confirma con `yes`.

## Tests

- **Unit (NestJS):** `npm run test` — no requiere BD.
- **E2E (NestJS):** `npm run test:e2e` — requiere PostgreSQL levantado (p. ej. con `docker compose up -d` solo el servicio de BD, o BD local).
- **Terraform:** `npm run test:terraform` (o `cd terraform && ./run-tests.sh`) — formato, `terraform validate` y, si defines `TF_VAR_db_password`, también ejecuta `terraform plan` con dev.

  ```bash
  npm run test:terraform
  # Con plan (requiere AWS y contraseña):
  TF_VAR_db_password=TU_PASSWORD npm run test:terraform
  ```

---

Para probar el API (local o App Runner) puedes usar la colección **Postman** en `postman/demo-infra-users-api.postman_collection.json`: impórtala, configura la variable `baseUrl` y ejecuta las peticiones.

# PDA:

- cuando el app runner quede en healthy esperar unos dos min el dominio ya queda funcionando para pruebas