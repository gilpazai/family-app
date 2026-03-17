const request = require('supertest');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');

// Mock the db module before requiring app
jest.mock('../utils/db');
const { query } = require('../utils/db');

process.env.JWT_SECRET = 'test-secret';

const app = require('../index');

const TEST_USER = {
  id: '550e8400-e29b-41d4-a716-446655440000',
  email: 'admin@test.com',
  password_hash: null, // set in beforeAll
  display_name: 'Test Admin',
  role: 'admin',
  date_of_birth: '1990-01-01',
  created_at: new Date().toISOString(),
};

beforeAll(async () => {
  TEST_USER.password_hash = await bcrypt.hash('password123', 10);
});

afterEach(() => {
  jest.clearAllMocks();
});

describe('POST /auth/register', () => {
  test('returns 201 on successful registration', async () => {
    query.mockResolvedValueOnce({ rows: [] }); // no existing user
    query.mockResolvedValueOnce({
      rows: [{
        id: TEST_USER.id,
        email: 'new@test.com',
        display_name: 'New User',
        role: 'teen',
        date_of_birth: null,
        created_at: TEST_USER.created_at,
      }],
    });

    const res = await request(app)
      .post('/auth/register')
      .send({ email: 'new@test.com', password: 'password123', displayName: 'New User', role: 'teen' });

    expect(res.status).toBe(201);
    expect(res.body.user).toHaveProperty('id');
    expect(res.body.user.email).toBe('new@test.com');
    expect(res.body.user.role).toBe('teen');
  });

  test('returns 409 on duplicate email', async () => {
    query.mockResolvedValueOnce({ rows: [{ id: TEST_USER.id }] }); // existing user found

    const res = await request(app)
      .post('/auth/register')
      .send({ email: 'admin@test.com', password: 'password123', displayName: 'Dup', role: 'admin' });

    expect(res.status).toBe(409);
    expect(res.body.error).toMatch(/already registered/i);
  });

  test('returns 400 on invalid role', async () => {
    const res = await request(app)
      .post('/auth/register')
      .send({ email: 'bad@test.com', password: 'password123', displayName: 'Bad', role: 'invalid' });

    expect(res.status).toBe(400);
    expect(res.body.error).toMatch(/invalid role/i);
  });
});

describe('POST /auth/login', () => {
  test('returns JWT on successful login', async () => {
    query.mockResolvedValueOnce({ rows: [TEST_USER] });

    const res = await request(app)
      .post('/auth/login')
      .send({ email: 'admin@test.com', password: 'password123' });

    expect(res.status).toBe(200);
    expect(res.body).toHaveProperty('token');
    expect(res.body.user.email).toBe('admin@test.com');

    const decoded = jwt.verify(res.body.token, process.env.JWT_SECRET);
    expect(decoded.userId).toBe(TEST_USER.id);
    expect(decoded.email).toBe(TEST_USER.email);
    expect(decoded.role).toBe('admin');
  });

  test('returns 401 on wrong password', async () => {
    query.mockResolvedValueOnce({ rows: [TEST_USER] });

    const res = await request(app)
      .post('/auth/login')
      .send({ email: 'admin@test.com', password: 'wrongpassword' });

    expect(res.status).toBe(401);
    expect(res.body.error).toMatch(/invalid credentials/i);
  });

  test('returns 401 on non-existent email', async () => {
    query.mockResolvedValueOnce({ rows: [] });

    const res = await request(app)
      .post('/auth/login')
      .send({ email: 'nobody@test.com', password: 'password123' });

    expect(res.status).toBe(401);
    expect(res.body.error).toMatch(/invalid credentials/i);
  });

  test('JWT contains correct role', async () => {
    const teenUser = { ...TEST_USER, role: 'teen', email: 'teen@test.com' };
    query.mockResolvedValueOnce({ rows: [teenUser] });

    const res = await request(app)
      .post('/auth/login')
      .send({ email: 'teen@test.com', password: 'password123' });

    const decoded = jwt.verify(res.body.token, process.env.JWT_SECRET);
    expect(decoded.role).toBe('teen');
  });
});
