const { validateTransition } = require('../services/taskStateMachine');

describe('taskStateMachine.validateTransition', () => {
  // --- Valid transitions ---

  test('admin can assign a draft task', () => {
    const result = validateTransition('draft', 'assigned', 'admin');
    expect(result.valid).toBe(true);
  });

  test('teen can move assigned task to pending_review', () => {
    const result = validateTransition('assigned', 'pending_review', 'teen');
    expect(result.valid).toBe(true);
  });

  test('child can move assigned task to pending_review', () => {
    const result = validateTransition('assigned', 'pending_review', 'child');
    expect(result.valid).toBe(true);
  });

  test('admin can complete a pending_review task', () => {
    const result = validateTransition('pending_review', 'completed', 'admin');
    expect(result.valid).toBe(true);
  });

  test('admin can reject (pending_review -> assigned)', () => {
    const result = validateTransition('pending_review', 'assigned', 'admin');
    expect(result.valid).toBe(true);
  });

  // --- Invalid transitions ---

  test('teen cannot assign a draft task', () => {
    const result = validateTransition('draft', 'assigned', 'teen');
    expect(result.valid).toBe(false);
    expect(result.error).toMatch(/teen/);
  });

  test('admin cannot move assigned to pending_review', () => {
    const result = validateTransition('assigned', 'pending_review', 'admin');
    expect(result.valid).toBe(false);
  });

  test('teen cannot complete a pending_review task', () => {
    const result = validateTransition('pending_review', 'completed', 'teen');
    expect(result.valid).toBe(false);
  });

  test('draft -> completed is invalid for any role', () => {
    expect(validateTransition('draft', 'completed', 'admin').valid).toBe(false);
    expect(validateTransition('draft', 'completed', 'teen').valid).toBe(false);
  });

  test('completed -> any is invalid', () => {
    expect(validateTransition('completed', 'assigned', 'admin').valid).toBe(false);
    expect(validateTransition('completed', 'draft', 'admin').valid).toBe(false);
  });

  // --- Photo requirement ---

  test('photo required: blocked when no photoUrl provided', () => {
    const result = validateTransition('assigned', 'pending_review', 'teen', {
      requiresPhoto: true,
      photoUrl: null,
    });
    expect(result.valid).toBe(false);
    expect(result.error).toMatch(/photo/i);
  });

  test('photo required: allowed when photoUrl is provided', () => {
    const result = validateTransition('assigned', 'pending_review', 'teen', {
      requiresPhoto: true,
      photoUrl: 'https://cdn.example.com/photo.jpg',
    });
    expect(result.valid).toBe(true);
  });

  test('photo not required: allowed without photoUrl', () => {
    const result = validateTransition('assigned', 'pending_review', 'teen', {
      requiresPhoto: false,
      photoUrl: null,
    });
    expect(result.valid).toBe(true);
  });
});
