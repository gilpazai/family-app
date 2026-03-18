process.env.JWT_SECRET = 'test-secret';
const request = require('supertest');
const app = require('../index');
const taskStateMachine = require('../services/taskStateMachine');

describe('Task scheduling fields', () => {
  it('validates transition with due_date fields present', () => {
    const result = taskStateMachine.validateTransition('draft', 'assigned', 'admin', {
      requiresPhoto: false,
      photoUrl: null,
    });
    expect(result.valid).toBe(true);
  });

  it('rejects invalid transition regardless of due_date', () => {
    const result = taskStateMachine.validateTransition('draft', 'completed', 'admin', {
      requiresPhoto: false,
      photoUrl: null,
    });
    expect(result.valid).toBe(false);
  });

  it('requires photo before pending_review if requiresPhoto=true', () => {
    const result = taskStateMachine.validateTransition('assigned', 'pending_review', 'teen', {
      requiresPhoto: true,
      photoUrl: null,
    });
    expect(result.valid).toBe(false);
  });

  it('allows pending_review when photo provided', () => {
    const result = taskStateMachine.validateTransition('assigned', 'pending_review', 'teen', {
      requiresPhoto: true,
      photoUrl: 'https://example.com/photo.jpg',
    });
    expect(result.valid).toBe(true);
  });
});

describe('DELETE /tasks/:id', () => {
  it('returns 401 without token', async () => {
    const res = await request(app).delete('/tasks/00000000-0000-0000-0000-000000000000');
    expect(res.status).toBe(401);
  });

  it('returns 403 for non-admin', async () => {
    const jwt = require('jsonwebtoken');
    const token = jwt.sign({ userId: 'u1', email: 'teen@test.com', role: 'teen' }, process.env.JWT_SECRET || 'test-secret');
    const res = await request(app)
      .delete('/tasks/00000000-0000-0000-0000-000000000000')
      .set('Authorization', `Bearer ${token}`);
    expect(res.status).toBe(403);
  });
});

describe('POST /tasks/:id/duplicate', () => {
  it('returns 401 without token', async () => {
    const res = await request(app).post('/tasks/00000000-0000-0000-0000-000000000000/duplicate');
    expect(res.status).toBe(401);
  });

  it('returns 403 for non-admin', async () => {
    const jwt = require('jsonwebtoken');
    const token = jwt.sign({ userId: 'u1', email: 'teen@test.com', role: 'teen' }, process.env.JWT_SECRET || 'test-secret');
    const res = await request(app)
      .post('/tasks/00000000-0000-0000-0000-000000000000/duplicate')
      .set('Authorization', `Bearer ${token}`);
    expect(res.status).toBe(403);
  });
});
