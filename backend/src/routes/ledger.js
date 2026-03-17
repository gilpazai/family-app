const express = require('express');
const { authenticate, authorize } = require('../middleware/auth');
const { query } = require('../utils/db');

const router = express.Router();

router.get('/balance/:userId', authenticate, async (req, res) => {
  const { userId } = req.params;

  if (req.user.role !== 'admin' && req.user.userId !== userId) {
    return res.status(403).json({ error: 'Cannot access another user\'s balance' });
  }

  try {
    const result = await query(
      `SELECT
        COALESCE(SUM(CASE WHEN type = 'credit' THEN amount ELSE 0 END), 0) as credits,
        COALESCE(SUM(CASE WHEN type = 'debit' THEN amount ELSE 0 END), 0) as debits
       FROM transactions
       WHERE user_id = $1`,
      [userId]
    );

    const row = result.rows[0];
    const balance = parseFloat(row.credits) - parseFloat(row.debits);

    res.json({ userId, balance: parseFloat(balance.toFixed(2)) });
  } catch (err) {
    res.status(500).json({ error: 'Internal server error' });
  }
});

router.get('/transactions/:userId', authenticate, async (req, res) => {
  const { userId } = req.params;
  const limit = Math.min(parseInt(req.query.limit) || 20, 100);
  const offset = parseInt(req.query.offset) || 0;

  if (req.user.role !== 'admin' && req.user.userId !== userId) {
    return res.status(403).json({ error: 'Cannot access another user\'s transactions' });
  }

  try {
    const result = await query(
      `SELECT id, user_id, amount, type, description, reference_id, created_at
       FROM transactions
       WHERE user_id = $1
       ORDER BY created_at DESC
       LIMIT $2 OFFSET $3`,
      [userId, limit, offset]
    );

    const countResult = await query('SELECT COUNT(*) as total FROM transactions WHERE user_id = $1', [userId]);
    const total = parseInt(countResult.rows[0].total);

    res.json({
      transactions: result.rows,
      pagination: { limit, offset, total }
    });
  } catch (err) {
    res.status(500).json({ error: 'Internal server error' });
  }
});

router.post('/deduction', authenticate, authorize('admin'), async (req, res) => {
  const { userId, amount, description } = req.body;

  if (!userId || amount === undefined) {
    return res.status(400).json({ error: 'Missing userId or amount' });
  }

  if (amount < 0) {
    return res.status(400).json({ error: 'Amount must be non-negative' });
  }

  try {
    const result = await query(
      `INSERT INTO transactions (user_id, amount, type, description)
       VALUES ($1, $2, 'debit', $3)
       RETURNING id, user_id, amount, type, description, created_at`,
      [userId, amount, description || null]
    );

    const transaction = result.rows[0];

    // Get updated balance
    const balanceResult = await query(
      `SELECT
        COALESCE(SUM(CASE WHEN type = 'credit' THEN amount ELSE 0 END), 0) as credits,
        COALESCE(SUM(CASE WHEN type = 'debit' THEN amount ELSE 0 END), 0) as debits
       FROM transactions
       WHERE user_id = $1`,
      [userId]
    );

    const balRow = balanceResult.rows[0];
    const balance = parseFloat(balRow.credits) - parseFloat(balRow.debits);

    res.status(201).json({
      transaction,
      updatedBalance: parseFloat(balance.toFixed(2))
    });
  } catch (err) {
    res.status(500).json({ error: 'Internal server error' });
  }
});

module.exports = router;
