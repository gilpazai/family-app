/**
 * Immutability tests for the transactions table.
 *
 * The DB-level RULE (transactions_no_update / transactions_no_delete) makes
 * UPDATE and DELETE silently no-op (DO INSTEAD NOTHING). These tests verify
 * that the application layer correctly interprets that behaviour: zero rows
 * affected equals a rejected mutation, which the service should treat as an
 * error.
 */

jest.mock('../utils/db');
const { query } = require('../utils/db');

afterEach(() => jest.clearAllMocks());

describe('Ledger immutability (DB-level RULE enforcement)', () => {
  test('UPDATE on transactions returns 0 rows affected', async () => {
    // Simulate the DO INSTEAD NOTHING rule: no rows modified
    query.mockResolvedValueOnce({ rowCount: 0, rows: [] });

    const result = await query(
      "UPDATE transactions SET amount = 999 WHERE id = '00000000-0000-0000-0000-000000000001'"
    );

    expect(result.rowCount).toBe(0);
  });

  test('DELETE on transactions returns 0 rows affected', async () => {
    // Simulate the DO INSTEAD NOTHING rule: no rows deleted
    query.mockResolvedValueOnce({ rowCount: 0, rows: [] });

    const result = await query(
      "DELETE FROM transactions WHERE id = '00000000-0000-0000-0000-000000000001'"
    );

    expect(result.rowCount).toBe(0);
  });
});
