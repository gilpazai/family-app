/**
 * Security tests — Phase 5.3 & 5.4
 *
 * 5.3: Every protected endpoint returns 401 when no Authorization header is sent.
 * 5.4: Every admin-only endpoint returns 403 when a teen-role JWT is used.
 */

jest.mock('../utils/db');
jest.mock('../config/database');

process.env.JWT_SECRET = 'test-secret';

const jwt = require('jsonwebtoken');
const request = require('supertest');
const app = require('../index');

const ADMIN_ID = '00000000-0000-0000-0000-000000000001';
const TEEN_ID  = '00000000-0000-0000-0000-000000000002';

const adminToken = jwt.sign({ userId: ADMIN_ID, email: 'admin@test.com', role: 'admin' }, process.env.JWT_SECRET);
const teenToken  = jwt.sign({ userId: TEEN_ID,  email: 'teen@test.com',  role: 'teen'  }, process.env.JWT_SECRET);

// ──────────────────────────────────────────────────────────────────────────────
// 5.3 — JWT required: all protected routes return 401 without a token
// ──────────────────────────────────────────────────────────────────────────────

describe('5.3 — 401 on all protected routes (no token)', () => {
  const FAKE_UUID = '00000000-0000-0000-0000-000000000099';

  test('GET /ledger/balance/:userId → 401', async () => {
    const res = await request(app).get(`/ledger/balance/${FAKE_UUID}`);
    expect(res.status).toBe(401);
  });

  test('GET /ledger/transactions/:userId → 401', async () => {
    const res = await request(app).get(`/ledger/transactions/${FAKE_UUID}`);
    expect(res.status).toBe(401);
  });

  test('POST /ledger/deduction → 401', async () => {
    const res = await request(app).post('/ledger/deduction').send({ userId: FAKE_UUID, amount: 5 });
    expect(res.status).toBe(401);
  });

  test('POST /tasks → 401', async () => {
    const res = await request(app).post('/tasks').send({ title: 'Test task' });
    expect(res.status).toBe(401);
  });

  test('GET /tasks → 401', async () => {
    const res = await request(app).get('/tasks');
    expect(res.status).toBe(401);
  });

  test('GET /tasks/:id → 401', async () => {
    const res = await request(app).get(`/tasks/${FAKE_UUID}`);
    expect(res.status).toBe(401);
  });

  test('PATCH /tasks/:id → 401', async () => {
    const res = await request(app).patch(`/tasks/${FAKE_UUID}`).send({ status: 'assigned' });
    expect(res.status).toBe(401);
  });

  test('POST /events/parse → 401', async () => {
    const res = await request(app).post('/events/parse').send({ rawText: 'test' });
    expect(res.status).toBe(401);
  });

  test('GET /events/drafts → 401', async () => {
    const res = await request(app).get('/events/drafts');
    expect(res.status).toBe(401);
  });

  test('PATCH /events/drafts/:id → 401', async () => {
    const res = await request(app).patch(`/events/drafts/${FAKE_UUID}`).send({ status: 'approved' });
    expect(res.status).toBe(401);
  });

  test('GET /auth/users → 401', async () => {
    const res = await request(app).get('/auth/users');
    expect(res.status).toBe(401);
  });
});

// ──────────────────────────────────────────────────────────────────────────────
// 5.4 — RBAC: admin-only routes return 403 when accessed with a teen token
// ──────────────────────────────────────────────────────────────────────────────

describe('5.4 — 403 on admin-only routes (teen token)', () => {
  const FAKE_UUID = '00000000-0000-0000-0000-000000000099';

  test('POST /ledger/deduction → 403 for teen', async () => {
    const res = await request(app)
      .post('/ledger/deduction')
      .set('Authorization', `Bearer ${teenToken}`)
      .send({ userId: TEEN_ID, amount: 5 });
    expect(res.status).toBe(403);
  });

  test('POST /tasks → 403 for teen', async () => {
    const res = await request(app)
      .post('/tasks')
      .set('Authorization', `Bearer ${teenToken}`)
      .send({ title: 'Test task' });
    expect(res.status).toBe(403);
  });

  test('GET /events/drafts → 403 for teen', async () => {
    const res = await request(app)
      .get('/events/drafts')
      .set('Authorization', `Bearer ${teenToken}`);
    expect(res.status).toBe(403);
  });

  test('PATCH /events/drafts/:id → 403 for teen', async () => {
    const res = await request(app)
      .patch(`/events/drafts/${FAKE_UUID}`)
      .set('Authorization', `Bearer ${teenToken}`)
      .send({ status: 'approved' });
    expect(res.status).toBe(403);
  });

  test('GET /auth/users → 403 for teen', async () => {
    const res = await request(app)
      .get('/auth/users')
      .set('Authorization', `Bearer ${teenToken}`);
    expect(res.status).toBe(403);
  });
});

// ──────────────────────────────────────────────────────────────────────────────
// Public routes — must remain accessible without a token
// ──────────────────────────────────────────────────────────────────────────────

describe('Public routes remain accessible without token', () => {
  test('GET /health → 200', async () => {
    const res = await request(app).get('/health');
    expect(res.status).toBe(200);
  });

  test('POST /auth/login → not 401 (may fail 400/401 on bad creds, not missing token)', async () => {
    // We just verify it doesn't require a Bearer token to reach the handler
    const res = await request(app).post('/auth/login').send({ email: 'x@x.com', password: 'wrong' });
    // 401 here means bad credentials (handled by login logic), not missing token
    // The important thing is that the response is not due to missing auth header (which would be "Missing or invalid token")
    expect(res.body.error).not.toBe('Missing or invalid token');
  });
});
