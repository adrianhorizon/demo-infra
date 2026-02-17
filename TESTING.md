# Cómo probar en local

Guía para ejecutar **unit tests** (NestJS y Terraform) y **e2e** en tu máquina.

---

## 1. Unit tests en NestJS

Los unit tests usan **Jest** y mockean dependencias (Prisma, otros servicios). No necesitan base de datos ni servicios externos.

### Comandos

```bash
# Ejecutar todos los unit tests (una vez)
npm run test

# Modo watch: se re-ejecutan al cambiar archivos
npm run test:watch

# Con cobertura
npm run test:cov

# Solo un archivo (por ejemplo)
npm run test -- users.service.spec
```

### Qué se ejecuta

- **`src/**/*.spec.ts`**: por defecto Jest tiene `rootDir: "src"` y `testRegex: ".*\\.spec\\.ts$"`, así que solo se ejecutan los `*.spec.ts` dentro de `src/`.
- Tests actuales:
  - `src/app.controller.spec.ts` – AppController (getHello).
  - `src/users/users.service.spec.ts` – UsersService (create, findOne, update, remove) con Prisma mockeado.
  - `src/users/users.controller.spec.ts` – UsersController delegando en UsersService mockeado.

### Requisitos

- Node.js 18+ y `npm install` ya hecho. No hace falta PostgreSQL ni variables de entorno para los unit tests.

---

## 2. E2E en NestJS

Los tests e2e levantan la aplicación real y llaman al API (por ejemplo con `supertest`). **Sí necesitan una base de datos** (PostgreSQL) disponible.

### Comandos

```bash
# Opción A: PostgreSQL ya corriendo en local (puerto 5432)
export DATABASE_URL="postgresql://postgres:postgres@localhost:5432/users_db"
npm run db:migrate:dev   # crea/actualiza tablas si hace falta
npm run test:e2e

# Opción B: Usar Docker solo para la BD
docker run -d --name postgres-test -e POSTGRES_USER=postgres -e POSTGRES_PASSWORD=postgres -e POSTGRES_DB=users_db -p 5432:5432 postgres:16-alpine
export DATABASE_URL="postgresql://postgres:postgres@localhost:5432/users_db"
npx prisma migrate deploy
npm run test:e2e
docker stop postgres-test && docker rm postgres-test
```

### Qué se ejecuta

- **`test/**/*.e2e-spec.ts`**: Jest con config `test/jest-e2e.json` (`testRegex: ".e2e-spec.ts$"`, `rootDir: "."`).
- Tests actuales: `test/app.e2e-spec.ts`, `test/users.e2e-spec.ts` (CRUD de usuarios contra el API).

---

## 3. Terraform (validación y formato)

No hay “unit tests” al estilo Jest; se comprueba **formato** y **validez** de la configuración (equivalente a un sanity check local).

### Comandos

```bash
cd terraform

# 1) Formato: comprobar que .tf estén formateados
terraform fmt -check -recursive -diff

# 2) Formatear en su lugar (si falla el check)
terraform fmt -recursive

# 3) Inicializar (sin backend remoto) y validar
terraform init -backend=false -input=false
terraform validate
```

### Script todo-en-uno (validación)

```bash
cd terraform
chmod +x validate.sh   # solo la primera vez
./validate.sh
```

`validate.sh` hace: `fmt -check`, `init -backend=false`, `validate`. Si algo falla, el script termina con error.

### Pruebas completas (validación + plan opcional)

Desde la raíz del repo:

```bash
npm run test:terraform
```

Eso ejecuta `terraform/run-tests.sh`, que:
1. **Siempre**: ejecuta `validate.sh` (fmt, init, validate). No requiere AWS.
2. **Opcional**: si defines `TF_VAR_db_password`, además ejecuta `terraform plan` con `envs/dev.tfvars` (sí requiere AWS configurado).

Para incluir el plan en local:

```bash
cd terraform
TF_VAR_db_password=tu_password ./run-tests.sh
```

Ver más en **terraform/test/README.md**.

### Requisitos

- **Terraform** instalado (>= 1.0). No hace falta AWS configurado ni `terraform apply` para validar.

---

## Resumen rápido

| Qué quieres probar      | Comando (desde la raíz del repo) |
|-------------------------|-----------------------------------|
| Unit tests NestJS       | `npm run test`                    |
| Unit tests en watch     | `npm run test:watch`              |
| Cobertura NestJS        | `npm run test:cov`                |
| E2E NestJS (con DB)     | `DATABASE_URL=... npm run test:e2e` |
| Terraform formato       | `cd terraform && terraform fmt -check -recursive -diff` |
| Terraform validar       | `cd terraform && terraform init -backend=false && terraform validate` |
| Terraform validación    | `cd terraform && ./validate.sh`   |
| Terraform pruebas      | `npm run test:terraform` o `cd terraform && ./run-tests.sh` |

---

## Comprobar todo antes de subir

```bash
npm run test
cd terraform && ./validate.sh
# Opcional, si tienes PostgreSQL:
# DATABASE_URL="postgresql://postgres:postgres@localhost:5432/users_db" npm run test:e2e
```
