# Etapa de construcción
FROM node:22-alpine AS builder

WORKDIR /app

COPY package*.json ./
COPY prisma ./prisma
RUN npm ci

COPY . .
RUN npm run build

# Etapa de producción
FROM node:22-alpine AS production

RUN apk add --no-cache curl

WORKDIR /app

ENV NODE_ENV=production
ENV PORT=8080

COPY package*.json ./
COPY prisma ./prisma
RUN npm ci --omit=dev && npm cache clean --force

COPY --from=builder /app/dist ./dist

EXPOSE 8080

USER node

# Ejecutar migraciones Prisma al arranque y luego iniciar la aplicación
CMD ["sh", "-c", "npx prisma migrate deploy && node dist/main.js"]
