# Microservicio de gestión de usuarios (DevOps Evaluation)

Microservicio REST para la gestión de usuarios, desarrollado en **NestJS** con **PostgreSQL**, **Prisma** (y migraciones), contenedorizado con **Docker** e infraestructura como código con **Terraform** en **AWS App Runner**. Incluye dos ambientes: **dev** y **prod**.

## Funcionalidades

- **Crear usuario**: `POST /users` con `name` y `email`.
- **Obtener usuario**: `GET /users/:id` por identificador (UUID).
- **Actualizar usuario**: `PATCH /users/:id` (opcional).
- **Eliminar usuario**: `DELETE /users/:id` (opcional).

## Stack técnico

| Componente     | Tecnología        |
|----------------|--------------------|
| Lenguaje       | TypeScript (NestJS) |
| Base de datos  | PostgreSQL         |
| ORM / migraciones | Prisma         |
| Contenedorización | Docker          |
| IaC / runtime  | Terraform, AWS App Runner |
| CDN / seguridad | CloudFront, WAF (opcional) |
| CI/CD          | GitHub Actions → ECR → App Runner |

## Estructura del proyecto

```
.
├── .github/workflows/
│   └── deploy.yml         # Build → ECR → Deploy App Runner
├── prisma/
│   ├── schema.prisma      # Modelo de datos y configuración Prisma
│   └── migrations/        # Migraciones SQL
├── src/
│   ├── prisma/            # PrismaService
│   ├── users/             # Módulo de usuarios (DTOs, servicio, controlador)
│   ├── app.module.ts
│   └── main.ts
├── terraform/
│   ├── modules/           # Módulos reutilizables (vpc, rds, ecr, apprunner, waf, cloudfront)
│   ├── envs/
│   │   ├── dev.tfvars
│   │   └── prod.tfvars
│   ├── main.tf            # Llamadas a módulos
│   ├── variables.tf
│   └── outputs.tf
├── Dockerfile
├── docker-compose.yml
├── DEPLOYMENT.md          # Guía de despliegue (local, AWS, GitHub Actions)
└── README.md
```

## Desarrollo local (sin Docker)

1. **Requisitos:** Node.js 18+, PostgreSQL 14+.

2. **Instalación:**

```bash
npm install
```

3. **Variables de entorno:** la app usa [ConfigModule de NestJS](https://docs.nestjs.com/techniques/configuration), que carga un archivo `.env` desde la raíz del proyecto. Copia `.env.example` a `.env` y define `DATABASE_URL` o bien `DB_HOST`, `DB_PORT`, `DB_USERNAME`, `DB_PASSWORD`, `DB_DATABASE`. Para cargar `.env` antes del arranque (p. ej. con `node dist/main`), puedes usar `nest start --env-file .env` o definir las variables en el sistema.

4. **Migraciones:**

```bash
npm run db:migrate:dev
```

5. **Ejecución:**

```bash
npm run start:dev
```

El API estará en `http://localhost:3000`. Documentación Swagger: `http://localhost:3000/docs`.

## Despliegue local con Docker

1. **Levantar todo** (app + PostgreSQL; la app espera a que la BD esté sana):

```bash
docker compose up --build
```

2. Cuando veas en logs algo como *"Nest application successfully started"*, la API está en **http://localhost:3000**. Documentación Swagger: **http://localhost:3000/docs**.

3. **Probar el API** (en otra terminal):

```bash
# Prueba automática (health + CRUD completo)
./scripts/test-docker-api.sh
```

O a mano:

```bash
curl http://localhost:3000
curl -X POST http://localhost:3000/users -H "Content-Type: application/json" -d '{"name":"Ana","email":"ana@test.com"}'
# Usar el id que devuelva el POST en:
curl http://localhost:3000/users/<id>
```

El contenedor ejecuta `prisma migrate deploy` al arranque. Ver **DEPLOYMENT.md** para más ejemplos del API.

## Despliegue en AWS (dev y prod)

Región por defecto: **us-east-1** (Virginia).

1. Configurar variables en `terraform/envs/dev.tfvars` y `terraform/envs/prod.tfvars`, y definir `db_password`. Para que GitHub Actions despliegue al mismo ECR/App Runner, **`project_name`** debe coincidir con el nombre del repositorio (ej. `project_name = "demo-infra"`).
2. Crear infraestructura por ambiente:
   - Dev: `cd terraform && terraform init && terraform apply -var-file=envs/dev.tfvars -var="db_password=..."`
   - Prod: `terraform apply -var-file=envs/prod.tfvars -var="db_password=..."`
3. En GitHub: configurar secrets **AWS_ACCESS_KEY_ID_TERRAFORM**, **AWS_SECRET_ACCESS_KEY_TERRAFORM**, **ROLE_ARN_APP_RUNNER** (`terraform output -raw apprunner_access_role_arn`) y variable **AWS_REGION** = `us-east-1`.
4. Push a `main`/`develop` dispara el despliegue (workflow **Trigger Deploy** → **Deploy AppRunner Service from ECR**).

**Instrucciones detalladas:** [DEPLOYMENT.md](./DEPLOYMENT.md).

## API de usuarios

| Método   | Ruta        | Descripción        |
|----------|-------------|--------------------|
| POST     | /users      | Crear usuario      |
| GET      | /users/:id  | Obtener usuario    |
| PATCH    | /users/:id  | Actualizar usuario |
| DELETE   | /users/:id  | Eliminar usuario   |

**Crear usuario** – cuerpo JSON:

```json
{
  "name": "Nombre del usuario",
  "email": "correo@ejemplo.com"
}
```

**Actualizar usuario** – cuerpo JSON (campos opcionales):

```json
{
  "name": "Nuevo nombre",
  "email": "nuevo@ejemplo.com"
}
```

## Scripts útiles

| Script            | Descripción                    |
|-------------------|--------------------------------|
| `npm run build`   | Genera Prisma Client y compila NestJS |
| `npm run db:migrate` | Aplica migraciones (producción/CI) |
| `npm run db:migrate:dev` | Crea/aplica migraciones en desarrollo |
| `npm run db:studio` | Abre Prisma Studio en el navegador |

## Tests

- **Unit tests (NestJS)**: `npm run test` o `npm run test:unit` — no requieren BD.
- **E2E (NestJS)**: `npm run test:e2e` — requieren PostgreSQL (ver abajo).
- **Terraform**: `npm run test:terraform` (o `cd terraform && ./run-tests.sh`) — formato, `terraform validate` y opcionalmente `plan`. Ver **terraform/test/README.md**.

Guía detallada (comandos y cómo probar cada uno en local): **[TESTING.md](./TESTING.md)**.

## Licencia

UNLICENSED.
