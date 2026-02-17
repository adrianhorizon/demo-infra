# Guía de despliegue - Microservicio de gestión de usuarios

Esta guía describe los pasos para desplegar la infraestructura en AWS y el microservicio utilizando Terraform, Docker, **Prisma** (con migraciones) y **AWS App Runner**. Hay dos ambientes: **dev** y **prod**.

## Requisitos previos

- **Docker** y **Docker Compose** (para construcción de imagen y despliegue local).
- **Terraform** >= 1.0 ([instalación](https://developer.hashicorp.com/terraform/downloads)).
- **AWS CLI** configurado con credenciales con permisos para VPC, RDS, App Runner, ECR, IAM, etc.
- **Node.js** 18+ (para desarrollo local y scripts Prisma).

## 1. Despliegue local con Docker Compose

Para ejecutar el microservicio y PostgreSQL en tu máquina:

```bash
# Construir y levantar los servicios (incluye migraciones Prisma al arranque)
docker compose up --build

# El API estará en http://localhost:3000
# PostgreSQL en localhost:5432 (usuario: postgres, contraseña: postgres, BD: users_db)
```

El contenedor ejecuta `prisma migrate deploy` al iniciar, creando o actualizando las tablas.

Ejemplos de uso del API:

```bash
# Crear usuario
curl -X POST http://localhost:3000/users \
  -H "Content-Type: application/json" \
  -d '{"name":"Juan Pérez","email":"juan@example.com"}'

# Obtener usuario (sustituir <ID> por el UUID devuelto al crear)
curl http://localhost:3000/users/<ID>

# Actualizar usuario
curl -X PATCH http://localhost:3000/users/<ID> \
  -H "Content-Type: application/json" \
  -d '{"name":"Juan García"}'

# Eliminar usuario
curl -X DELETE http://localhost:3000/users/<ID>
```

### Migraciones Prisma en local

```bash
# Crear una nueva migración tras cambiar prisma/schema.prisma
npm run db:migrate:dev

# Aplicar migraciones existentes (por ejemplo en CI)
npm run db:migrate

# Abrir Prisma Studio para ver/editar datos
npm run db:studio
```

---

## 2. Despliegue en AWS con Terraform (ambientes dev y prod)

La infraestructura se despliega con **dos ambientes**: **dev** y **prod**, usando archivos de variables por ambiente.

### 2.1 Configurar variables por ambiente

En `terraform/` existen:

- **`envs/dev.tfvars`** – variables para desarrollo (RDS db.t3.micro, sin Multi-AZ, sin protección de borrado).
- **`envs/prod.tfvars`** – variables para producción (RDS db.t3.small, Multi-AZ, protección de borrado en RDS).

La contraseña de la base de datos **no** debe ir en los tfvars versionados. Opciones:

1. Crear `terraform.tfvars` en `terraform/` con `db_password = "..."` (y añadirlo a `.gitignore` si ya no lo está).
2. Pasar la contraseña en cada comando: `-var="db_password=TuPasswordSegura"`.

Ejemplo para **dev**:

```bash
cd terraform
terraform init
terraform plan -var-file=envs/dev.tfvars -var="db_password=TuPasswordDev"
terraform apply -var-file=envs/dev.tfvars -var="db_password=TuPasswordDev"
```

Ejemplo para **prod**:

```bash
terraform plan -var-file=envs/prod.tfvars -var="db_password=TuPasswordProd"
terraform apply -var-file=envs/prod.tfvars -var="db_password=TuPasswordProd"
```

**Importante:** Para no mezclar estados entre ambientes, usa **workspaces** o **backends separados** (por ejemplo un bucket S3 con `key = "users-microservice/${environment}/terraform.tfstate"`). Con un solo backend, no ejecutes `apply` de dev y prod en el mismo directorio sin separar estado.

### 2.2 Inicializar y aplicar (por ambiente)

```bash
cd terraform
terraform init
terraform plan -var-file=envs/dev.tfvars -var="db_password=..."
terraform apply -var-file=envs/dev.tfvars -var="db_password=..."
```

La primera ejecución puede tardar varios minutos (VPC, RDS, ECR, App Runner, VPC connector, etc.).

### 2.3 Construir y subir la imagen Docker a ECR

Tras el primer `terraform apply`, el repositorio ECR ya existirá.

1. **Autenticación en ECR:**

```bash
aws ecr get-login-password --region <REGION> | \
  docker login --username AWS --password-stdin <ACCOUNT_ID>.dkr.ecr.<REGION>.amazonaws.com
```

Sustituye `<REGION>` (ej: `eu-west-1`) y `<ACCOUNT_ID>`. Puedes obtener la URL del repositorio:

```bash
terraform -chdir=terraform output -raw ecr_repository_url
```

2. **Construir la imagen:**

```bash
docker build -t users-microservice:latest .
```

3. **Etiquetar y empujar a ECR:**

```bash
ECR_URL=$(terraform -chdir=terraform output -raw ecr_repository_url)
docker tag users-microservice:latest $ECR_URL:latest
docker push $ECR_URL:latest
```

Si usas `-var-file=envs/dev.tfvars` o `envs/prod.tfvars`, los outputs corresponden al estado del workspace/backend que hayas aplicado.

### 2.4 Comprobar el despliegue

App Runner arranca el contenedor desde ECR. En el arranque, el contenedor ejecuta `prisma migrate deploy` y luego la aplicación. Puede tardar 1–2 minutos en estar listo.

Obtén la URL del API (si hay CDN es la URL de CloudFront; si no, la de App Runner):

```bash
terraform -chdir=terraform output public_url
# o solo App Runner:
terraform -chdir=terraform output apprunner_service_url
```

Abre esa URL en el navegador o con `curl`. Los endpoints son:

- `POST <url>/users` – crear usuario
- `GET <url>/users/:id` – obtener usuario
- `PATCH <url>/users/:id` – actualizar usuario
- `DELETE <url>/users/:id` – eliminar usuario

### 2.5 Actualizar el microservicio (nuevas versiones)

1. Construir una nueva imagen y subirla a ECR (mismo tag que usa Terraform, p. ej. `latest`, o el definido en `app_image_tag`).
2. En App Runner, puedes activar **auto deployments** (en Terraform `auto_deployments_enabled = true`) para que detecte cambios de imagen, o lanzar un despliegue manual:

```bash
aws apprunner start-deployment --service-arn <SERVICE_ARN>
```

El ARN del servicio (necesario para `start-deployment` y para GitHub Actions):

```bash
terraform -chdir=terraform output -raw apprunner_service_arn
```

---

## 2.6 Terraform por módulos

La infraestructura está organizada en **módulos reutilizables** en `terraform/modules/`:

| Módulo           | Descripción                          |
|------------------|--------------------------------------|
| `vpc`            | VPC, subredes públicas/privadas, NAT |
| `security_groups`| SGs para App Runner (connector) y RDS |
| `rds`            | RDS PostgreSQL, subnet group         |
| `ecr`            | Repositorio ECR y política de ciclo de vida |
| `apprunner`      | IAM, VPC connector, servicio App Runner, autoscaling (min/max) |
| `waf`            | WAF Web ACL (reglas gestionadas, rate limit, opcional IP allowlist) |
| `cloudfront`     | CDN con origen en App Runner, opcional WAF |

En el root se invocan con `module "nombre" { source = "./modules/nombre"; ... }`. Puedes reutilizar los módulos en otros proyectos o combinar distintos `var-file` por ambiente.

### Capacidad reservada (App Runner)

Las variables `apprunner_min_instances` y `apprunner_max_instances` definen el autoscaling. **min_instances** actúa como capacidad reservada: siempre habrá al menos esa cantidad de instancias en ejecución. En `envs/prod.tfvars` se puede subir (ej. `apprunner_min_instances = 2`).

### CDN (CloudFront) y WAF

- **enable_cdn**: si es `true`, se crea una distribución CloudFront con origen en la URL de App Runner. La URL pública pasa a ser la del CDN (`output public_url`).
- **enable_waf**: si es `true`, se crea un Web ACL (reglas comunes AWS y rate limiting) y se asocia a CloudFront. Opcionalmente `waf_allowed_cidrs` restringe el acceso por IP.

---

## 2.7 Despliegue con GitHub Actions (Access Keys)

El flujo **Build → ECR → App Runner** usa un workflow reutilizable **Deploy AppRunner Service from ECR** (`.github/workflows/deploy-apprunner.yml`), invocado desde **Trigger Deploy** (`.github/workflows/deploy-trigger.yml`) en push a `main`, `master` o `develop`. Región por defecto: **us-east-1** (Virginia).

### Nombres ECR y App Runner

El workflow usa `repo-name-env`: ECR y servicio App Runner se llaman **`<nombre-repo>-dev`** o **`<nombre-repo>-prod`** (ej. `demo-infra-dev`). En Terraform, **`project_name`** debe coincidir con el nombre del repositorio en GitHub para que los nombres cuadren. En `envs/dev.tfvars` y `envs/prod.tfvars` puedes poner `project_name = "demo-infra"` (o el nombre de tu repo).

### Secrets (Settings → Secrets and variables → Actions)

- **AWS_ACCESS_KEY_ID_TERRAFORM**: Access Key ID de un usuario IAM con permisos ECR (push) y App Runner (deploy).
- **AWS_SECRET_ACCESS_KEY_TERRAFORM**: Secret Access Key correspondiente.
- **ROLE_ARN_APP_RUNNER**: ARN del rol IAM que App Runner usa para acceder a ECR (no es un rol de GitHub). Salida de Terraform: `terraform output -raw apprunner_access_role_arn`.

### Variables del repositorio

- **AWS_REGION**: región AWS; usar **`us-east-1`** (Virginia).

### Resolución de ambiente

- **dev**: ramas `develop`, `feat/*`, `hotfix/*`, `fix/*`.
- **prod**: ramas `main`, `master`, `release/*`.

### Tests en CI

El workflow **Test** (`.github/workflows/test.yml`) ejecuta en push/PR a `main`, `master`, `develop`:

- **Unit tests**: `npm run test`
- **E2E tests**: `npm run test:e2e` con PostgreSQL en servicio.
- **Terraform**: `terraform fmt -check`, `terraform init -backend=false`, `terraform validate`.

---

## 3. Destruir la infraestructura

Para eliminar todos los recursos del ambiente que tengas en estado:

```bash
cd terraform
terraform destroy -var-file=envs/dev.tfvars -var="db_password=..."
```

Para prod, usa `envs/prod.tfvars`. **Nota:** En prod, RDS tiene `deletion_protection = true`; desactívalo antes si quieres que Terraform pueda borrar la instancia.

---

## 4. Resumen de recursos creados por Terraform

| Recurso           | Descripción                                        |
|-------------------|----------------------------------------------------|
| VPC (módulo)      | Red con subredes públicas y privadas, NAT           |
| Security groups   | Conector App Runner y RDS                           |
| RDS (módulo)      | PostgreSQL (dev: db.t3.micro; prod: db.t3.small, Multi-AZ) |
| ECR (módulo)      | Repositorio de imágenes Docker                     |
| App Runner (módulo)| Servicio, VPC connector, autoscaling (min/max instancias) |
| WAF (módulo, opc.)| Web ACL con reglas gestionadas y rate limit        |
| CloudFront (módulo, opc.) | CDN con origen en App Runner, opcional WAF   |
| IAM roles         | ECR, App Runner access e instance                  |

---

## 5. Variables de entorno del microservicio

El microservicio usa **Prisma** y acepta:

- **`DATABASE_URL`** – URL de conexión completa a PostgreSQL, o
- Variables por separado: **`DB_HOST`**, **`DB_PORT`**, **`DB_USERNAME`**, **`DB_PASSWORD`**, **`DB_DATABASE`** (la app construye la URL internamente).

En local las define `docker-compose`. En AWS, Terraform las inyecta en la configuración del servicio App Runner.

| Variable       | Descripción        | Ejemplo local  |
|----------------|--------------------|----------------|
| `PORT`         | Puerto HTTP        | 3000           |
| `DB_HOST`      | Host PostgreSQL    | postgres       |
| `DB_PORT`      | Puerto PostgreSQL  | 5432           |
| `DB_USERNAME`  | Usuario BD         | postgres       |
| `DB_PASSWORD`  | Contraseña BD      | postgres       |
| `DB_DATABASE`  | Nombre BD          | users_db       |
