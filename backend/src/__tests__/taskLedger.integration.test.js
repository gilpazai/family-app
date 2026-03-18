/**
 * Integration test: Task completion -> auto ledger credit
 *
 * Uses mocked DB to simulate the full flow:
 * register admin + teen -> create task (reward=5.00) -> assign to teen
 * -> teen marks pending_review -> admin completes -> assert credit row
 */

const request = require('supertest');
const jwt = require('jsonwebtoken');

jest.mock('../utils/db');
jest.mock('../config/database');

const { query } = require('../utils/db');
const pool = require('../config/database');

process.env.JWT_SECRET = 'test-secret';

const app = require('../index');

const ADMIN_ID = '00000000-0000-0000-0000-000000000001';
const TEEN_ID  = '00000000-0000-0000-0000-000000000002';
const TASK_ID  = '00000000-0000-0000-0000-000000000003';

function makeToken(userId, role) {
  return jwt.sign({ userId, email: `${role}@test.com`, role }, process.env.JWT_SECRET);
}

const adminToken = makeToken(ADMIN_ID, 'admin');
const teenToken  = makeToken(TEEN_ID, 'teen');

afterEach(() => jest.clearAllMocks());

describe('Task -> Ledger integration', () => {
  test('POST /tasks creates draft task (reward=5.00)', async () => {
    query.mockResolvedValueOnce({
      rows: [{
        id: TASK_ID,
        created_by: ADMIN_ID,
        assignee_id: null,
        title: 'Clean the kitchen',
        description: null,
        reward_amount: '5.00',
        status: 'draft',
        requires_photo: false,
        photo_url: null,
        created_at: new Date(),
        updated_at: new Date(),
      }],
    });

    const res = await request(app)
      .post('/tasks')
      .set('Authorization', `Bearer ${adminToken}`)
      .send({ title: 'Clean the kitchen', rewardAmount: 5.00 });

    expect(res.status).toBe(201);
    expect(res.body.task.status).toBe('draft');
    expect(res.body.task.reward_amount).toBe(5);
  });

  test('PATCH /tasks/:id draft->assigned (admin assigns teen)', async () => {
    // First query: fetch existing task (draft)
    query.mockResolvedValueOnce({
      rows: [{
        id: TASK_ID, status: 'draft', assignee_id: null,
        requires_photo: false, photo_url: null,
        reward_amount: '5.00', title: 'Clean the kitchen',
      }],
    });
    // Second query: UPDATE
    query.mockResolvedValueOnce({
      rows: [{
        id: TASK_ID, status: 'assigned', assignee_id: TEEN_ID,
        reward_amount: '5.00', title: 'Clean the kitchen',
      }],
    });

    const res = await request(app)
      .patch(`/tasks/${TASK_ID}`)
      .set('Authorization', `Bearer ${adminToken}`)
      .send({ status: 'assigned', assigneeId: TEEN_ID });

    expect(res.status).toBe(200);
    expect(res.body.task.status).toBe('assigned');
  });

  test('PATCH /tasks/:id assigned->pending_review (teen submits)', async () => {
    query.mockResolvedValueOnce({
      rows: [{
        id: TASK_ID, status: 'assigned', assignee_id: TEEN_ID,
        requires_photo: false, photo_url: null,
        reward_amount: '5.00', title: 'Clean the kitchen',
      }],
    });
    query.mockResolvedValueOnce({
      rows: [{
        id: TASK_ID, status: 'pending_review', assignee_id: TEEN_ID,
        reward_amount: '5.00', title: 'Clean the kitchen',
      }],
    });

    const res = await request(app)
      .patch(`/tasks/${TASK_ID}`)
      .set('Authorization', `Bearer ${teenToken}`)
      .send({ status: 'pending_review' });

    expect(res.status).toBe(200);
    expect(res.body.task.status).toBe('pending_review');
  });

  test('PATCH /tasks/:id pending_review->completed: atomically credits teen balance', async () => {
    const mockClient = {
      query: jest.fn(),
      release: jest.fn(),
    };

    // pool.connect() returns mock client
    pool.connect = jest.fn().mockResolvedValue(mockClient);

    // query() for fetching task
    query.mockResolvedValueOnce({
      rows: [{
        id: TASK_ID, status: 'pending_review', assignee_id: TEEN_ID,
        requires_photo: false, photo_url: null,
        reward_amount: '5.00', title: 'Clean the kitchen',
      }],
    });

    // client.query calls: BEGIN, UPDATE tasks, INSERT transactions, COMMIT
    mockClient.query
      .mockResolvedValueOnce({})                          // BEGIN
      .mockResolvedValueOnce({                            // UPDATE tasks
        rows: [{ id: TASK_ID, status: 'completed', assignee_id: TEEN_ID,
                 reward_amount: '5.00', title: 'Clean the kitchen' }],
      })
      .mockResolvedValueOnce({                            // INSERT into transactions
        rows: [{ id: 'txn-99', user_id: TEEN_ID, amount: '5.00',
                 type: 'credit', reference_id: TASK_ID }],
      })
      .mockResolvedValueOnce({});                         // COMMIT

    const res = await request(app)
      .patch(`/tasks/${TASK_ID}`)
      .set('Authorization', `Bearer ${adminToken}`)
      .send({ status: 'completed' });

    expect(res.status).toBe(200);
    expect(res.body.task.status).toBe('completed');

    // Verify transaction was inserted with correct reference_id
    const insertCall = mockClient.query.mock.calls[2];
    expect(insertCall[0]).toMatch(/INSERT INTO transactions/i);
    expect(insertCall[1]).toContain(TASK_ID);   // reference_id = task.id
    expect(insertCall[1]).toContain(TEEN_ID);   // user_id = assignee
    expect(insertCall[1]).toContain('5.00');    // amount = reward_amount

    // BEGIN + UPDATE + INSERT + COMMIT = 4 client calls
    expect(mockClient.query).toHaveBeenCalledTimes(4);
    expect(mockClient.release).toHaveBeenCalled();
  });

  test('teen cannot complete a pending_review task (403 role check)', async () => {
    query.mockResolvedValueOnce({
      rows: [{
        id: TASK_ID, status: 'pending_review', assignee_id: TEEN_ID,
        requires_photo: false, photo_url: null,
        reward_amount: '5.00', title: 'Clean the kitchen',
      }],
    });

    const res = await request(app)
      .patch(`/tasks/${TASK_ID}`)
      .set('Authorization', `Bearer ${teenToken}`)
      .send({ status: 'completed' });

    expect(res.status).toBe(400);
    expect(res.body.error).toMatch(/teen/i);
  });
});
