const request = require('supertest');
const jwt = require('jsonwebtoken');

jest.mock('../utils/db');
const { query } = require('../utils/db');

process.env.JWT_SECRET = 'test-secret';

const app = require('../index');

const ADMIN_ID = '00000000-0000-0000-0000-000000000001';
const USER_ID  = '00000000-0000-0000-0000-000000000002';

function makeToken(userId, role) {
  return jwt.sign({ userId, email: `${role}@test.com`, role }, process.env.JWT_SECRET);
}

const adminToken = makeToken(ADMIN_ID, 'admin');
const teenToken  = makeToken(USER_ID, 'teen');

afterEach(() => jest.clearAllMocks());

describe('GET /ledger/balance/:userId', () => {
  test('zero balance when no transactions', async () => {
    query.mockResolvedValueOnce({ rows: [{ credits: '0', debits: '0' }] });

    const res = await request(app)
      .get(`/ledger/balance/${USER_ID}`)
      .set('Authorization', `Bearer ${adminToken}`);

    expect(res.status).toBe(200);
    expect(res.body.balance).toBe(0);
  });

  test('correct balance with single credit', async () => {
    query.mockResolvedValueOnce({ rows: [{ credits: '10.00', debits: '0' }] });

    const res = await request(app)
      .get(`/ledger/balance/${USER_ID}`)
      .set('Authorization', `Bearer ${adminToken}`);

    expect(res.status).toBe(200);
    expect(res.body.balance).toBe(10.00);
  });

  test('correct balance with mixed credits and debits', async () => {
    query.mockResolvedValueOnce({ rows: [{ credits: '50.00', debits: '15.75' }] });

    const res = await request(app)
      .get(`/ledger/balance/${USER_ID}`)
      .set('Authorization', `Bearer ${adminToken}`);

    expect(res.status).toBe(200);
    expect(res.body.balance).toBe(34.25);
  });

  test('teen can view own balance', async () => {
    query.mockResolvedValueOnce({ rows: [{ credits: '5.00', debits: '0' }] });

    const res = await request(app)
      .get(`/ledger/balance/${USER_ID}`)
      .set('Authorization', `Bearer ${teenToken}`);

    expect(res.status).toBe(200);
    expect(res.body.balance).toBe(5.00);
  });

  test('non-admin cannot view another user\'s balance (403)', async () => {
    const otherUserId = '00000000-0000-0000-0000-000000000099';

    const res = await request(app)
      .get(`/ledger/balance/${otherUserId}`)
      .set('Authorization', `Bearer ${teenToken}`);

    expect(res.status).toBe(403);
  });
});

describe('POST /ledger/deduction', () => {
  test('admin deduction succeeds and returns 201', async () => {
    query.mockResolvedValueOnce({
      rows: [{
        id: 'txn-1', user_id: USER_ID, amount: '5.00',
        type: 'debit', description: 'Penalty', created_at: new Date(),
      }],
    });
    query.mockResolvedValueOnce({ rows: [{ credits: '10.00', debits: '5.00' }] });

    const res = await request(app)
      .post('/ledger/deduction')
      .set('Authorization', `Bearer ${adminToken}`)
      .send({ userId: USER_ID, amount: 5.00, description: 'Penalty' });

    expect(res.status).toBe(201);
    expect(res.body.transaction.type).toBe('debit');
    expect(res.body.updatedBalance).toBe(5.00);
  });

  test('teen cannot deduct (403)', async () => {
    const res = await request(app)
      .post('/ledger/deduction')
      .set('Authorization', `Bearer ${teenToken}`)
      .send({ userId: USER_ID, amount: 5.00 });

    expect(res.status).toBe(403);
  });

  test('negative amount rejected (400)', async () => {
    const res = await request(app)
      .post('/ledger/deduction')
      .set('Authorization', `Bearer ${adminToken}`)
      .send({ userId: USER_ID, amount: -1 });

    expect(res.status).toBe(400);
  });
});

describe('GET /ledger/transactions/:userId', () => {
  test('returns paginated transactions with default limit 20', async () => {
    const rows = Array.from({ length: 20 }, (_, i) => ({
      id: `txn-${i}`, user_id: USER_ID, amount: '1.00',
      type: 'credit', description: null, reference_id: null,
      created_at: new Date(),
    }));
    query.mockResolvedValueOnce({ rows });
    query.mockResolvedValueOnce({ rows: [{ total: '25' }] });

    const res = await request(app)
      .get(`/ledger/transactions/${USER_ID}`)
      .set('Authorization', `Bearer ${adminToken}`);

    expect(res.status).toBe(200);
    expect(res.body.transactions).toHaveLength(20);
    expect(res.body.pagination.total).toBe(25);
  });

  test('custom limit and offset respected', async () => {
    const rows = Array.from({ length: 5 }, (_, i) => ({
      id: `txn-${i}`, user_id: USER_ID, amount: '1.00',
      type: 'credit', description: null, reference_id: null,
      created_at: new Date(),
    }));
    query.mockResolvedValueOnce({ rows });
    query.mockResolvedValueOnce({ rows: [{ total: '25' }] });

    const res = await request(app)
      .get(`/ledger/transactions/${USER_ID}?limit=5&offset=20`)
      .set('Authorization', `Bearer ${adminToken}`);

    expect(res.status).toBe(200);
    expect(res.body.transactions).toHaveLength(5);
    expect(res.body.pagination.offset).toBe(20);
    expect(res.body.pagination.limit).toBe(5);
  });
});
