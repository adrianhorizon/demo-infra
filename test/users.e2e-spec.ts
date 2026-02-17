import { INestApplication } from '@nestjs/common';
import { Test, TestingModule } from '@nestjs/testing';
import { ValidationPipe } from '@nestjs/common';
import request from 'supertest';
import { App } from 'supertest/types';
import { AppModule } from '../src/app.module';

/** Respuesta del API para un usuario (POST/GET/PATCH). */
interface UserResponse {
  id: string;
  name: string;
  email: string;
  createdAt: string;
  updatedAt: string;
}

/**
 * E2E tests para el API de usuarios.
 * Requiere DATABASE_URL o DB_* configurado (ej. PostgreSQL en CI o local).
 */
describe('UsersController (e2e)', () => {
  let app: INestApplication<App>;

  beforeAll(async () => {
    const moduleFixture: TestingModule = await Test.createTestingModule({
      imports: [AppModule],
    }).compile();

    app = moduleFixture.createNestApplication();
    app.useGlobalPipes(
      new ValidationPipe({
        whitelist: true,
        forbidNonWhitelisted: true,
        transform: true,
      }),
    );
    await app.init();
  });

  afterAll(async () => {
    await app.close();
  });

  it('POST /users - crea un usuario', async () => {
    const res = await request(app.getHttpServer())
      .post('/users')
      .send({ name: 'Test User', email: `test-${Date.now()}@example.com` })
      .expect(201);

    const body = res.body as UserResponse;
    expect(body).toHaveProperty('id');
    expect(body.name).toBe('Test User');
    expect(body.email).toMatch(/@example\.com$/);
    expect(body).toHaveProperty('createdAt');
    expect(body).toHaveProperty('updatedAt');
  });

  it('POST /users - rechaza email inválido', () => {
    return request(app.getHttpServer())
      .post('/users')
      .send({ name: 'Test', email: 'not-an-email' })
      .expect(400);
  });

  it('POST /users - rechaza body vacío', () => {
    return request(app.getHttpServer()).post('/users').send({}).expect(400);
  });

  it('POST /users - rechaza propiedades no permitidas (forbidNonWhitelisted)', () => {
    return request(app.getHttpServer())
      .post('/users')
      .send({
        name: 'Test',
        email: 'test@example.com',
        extraField: 'not-allowed',
      })
      .expect(400);
  });

  it('POST /users - 409 cuando el email ya existe', async () => {
    const email = `duplicate-${Date.now()}@example.com`;
    await request(app.getHttpServer())
      .post('/users')
      .send({ name: 'First', email })
      .expect(201);

    await request(app.getHttpServer())
      .post('/users')
      .send({ name: 'Second', email })
      .expect(409);
  });

  it('GET /users/:id - obtiene un usuario creado', async () => {
    const createRes = await request(app.getHttpServer())
      .post('/users')
      .send({ name: 'Get Test', email: `get-${Date.now()}@example.com` })
      .expect(201);

    const created = createRes.body as UserResponse;
    const id = created.id;
    const getRes = await request(app.getHttpServer())
      .get(`/users/${id}`)
      .expect(200);

    const gotten = getRes.body as UserResponse;
    expect(gotten.id).toBe(id);
    expect(gotten.name).toBe('Get Test');
  });

  it('GET /users/:id - 404 para UUID inexistente', () => {
    return request(app.getHttpServer())
      .get('/users/00000000-0000-0000-0000-000000000000')
      .expect(404);
  });

  it('GET /users/:id - 400 para id que no es UUID', () => {
    return request(app.getHttpServer()).get('/users/not-a-uuid').expect(400);
  });

  it('PATCH /users/:id - actualiza un usuario', async () => {
    const createRes = await request(app.getHttpServer())
      .post('/users')
      .send({ name: 'Patch Test', email: `patch-${Date.now()}@example.com` })
      .expect(201);

    const created = createRes.body as UserResponse;
    const id = created.id;
    const patchRes = await request(app.getHttpServer())
      .patch(`/users/${id}`)
      .send({ name: 'Updated Name' })
      .expect(200);

    const patched = patchRes.body as UserResponse;
    expect(patched.name).toBe('Updated Name');
    expect(patched.email).toBe(created.email);
  });

  it('DELETE /users/:id - elimina un usuario', async () => {
    const createRes = await request(app.getHttpServer())
      .post('/users')
      .send({ name: 'Delete Test', email: `delete-${Date.now()}@example.com` })
      .expect(201);

    const created = createRes.body as UserResponse;
    await request(app.getHttpServer())
      .delete(`/users/${created.id}`)
      .expect(204);

    await request(app.getHttpServer()).get(`/users/${created.id}`).expect(404);
  });

  it('DELETE /users/:id - 404 para UUID inexistente', () => {
    return request(app.getHttpServer())
      .delete('/users/00000000-0000-0000-0000-000000000000')
      .expect(404);
  });

  it('PATCH /users/:id - 400 para id que no es UUID', () => {
    return request(app.getHttpServer())
      .patch('/users/not-a-uuid')
      .send({ name: 'Foo' })
      .expect(400);
  });
});
