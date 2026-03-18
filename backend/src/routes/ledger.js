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

// POST /ledger/credit — admin direct credit to any user
router.post('/credit', authenticate, authorize('admin'), async (req, res) => {
  const { userId, amount, description } = req.body;

  if (!userId || amount === undefined) {
    return res.status(400).json({ error: 'Missing userId or amount' });
  }
  if (amount <= 0) {
    return res.status(400).json({ error: 'Amount must be positive' });
  }

  try {
    const result = await query(
      `INSERT INTO transactions (user_id, amount, type, description)
       VALUES ($1, $2, 'credit', $3)
       RETURNING id, user_id, amount, type, description, created_at`,
      [userId, amount, description || null]
    );

    const transaction = result.rows[0];

    const balanceResult = await query(
      `SELECT
        COALESCE(SUM(CASE WHEN type = 'credit' THEN amount ELSE 0 END), 0) as credits,
        COALESCE(SUM(CASE WHEN type = 'debit' THEN amount ELSE 0 END), 0) as debits
       FROM transactions WHERE user_id = $1`,
      [userId]
    );
    const balRow = balanceResult.rows[0];
    const balance = parseFloat(balRow.credits) - parseFloat(balRow.debits);

    res.status(201).json({ transaction, updatedBalance: parseFloat(balance.toFixed(2)) });
  } catch (err) {
    res.status(500).json({ error: 'Internal server error' });
  }
});

// POST /ledger/request — kid submits a balance adjustment request (reason required)
router.post('/request', authenticate, async (req, res) => {
  const { amount, type, reason } = req.body;
  const userId = req.user.userId;

  if (!amount || !type || !reason || reason.trim() === '') {
    return res.status(400).json({ error: 'amount, type, and reason are required' });
  }
  if (!['credit', 'debit'].includes(type)) {
    return res.status(400).json({ error: 'type must be credit or debit' });
  }
  if (amount <= 0) {
    return res.status(400).json({ error: 'Amount must be positive' });
  }

  try {
    const result = await query(
      `INSERT INTO balance_requests (user_id, amount, type, reason)
       VALUES ($1, $2, $3, $4)
       RETURNING id, user_id, amount, type, reason, status, created_at`,
      [userId, amount, type, reason.trim()]
    );
    res.status(201).json({ request: result.rows[0] });
  } catch (err) {
    res.status(500).json({ error: 'Internal server error' });
  }
});

// GET /ledger/requests — admin sees all pending requests with user display name
router.get('/requests', authenticate, authorize('admin'), async (req, res) => {
  try {
    const result = await query(
      `SELECT br.id, br.user_id, br.amount, br.type, br.reason, br.status, br.created_at,
              u.display_name, u.email
       FROM balance_requests br
       JOIN users u ON u.id = br.user_id
       WHERE br.status = 'pending'
       ORDER BY br.created_at ASC`
    );
    res.json({ requests: result.rows });
  } catch (err) {
    res.status(500).json({ error: 'Internal server error' });
  }
});

// PATCH /ledger/requests/:id — admin approves or rejects; approval inserts a transaction
router.patch('/requests/:id', authenticate, authorize('admin'), async (req, res) => {
  const { id } = req.params;
  const { status } = req.body;

  if (!['approved', 'rejected'].includes(status)) {
    return res.status(400).json({ error: 'status must be approved or rejected' });
  }

  try {
    const reqResult = await query(
      `SELECT * FROM balance_requests WHERE id = $1 AND status = 'pending'`,
      [id]
    );
    if (reqResult.rows.length === 0) {
      return res.status(404).json({ error: 'Pending request not found' });
    }
    const balReq = reqResult.rows[0];

    await query(
      `UPDATE balance_requests SET status = $1, reviewed_by = $2, updated_at = NOW() WHERE id = $3`,
      [status, req.user.userId, id]
    );

    let transaction = null;
    let updatedBalance = null;

    if (status === 'approved') {
      const txResult = await query(
        `INSERT INTO transactions (user_id, amount, type, description)
         VALUES ($1, $2, $3, $4)
         RETURNING id, user_id, amount, type, description, created_at`,
        [balReq.user_id, balReq.amount, balReq.type, `Approved: ${balReq.reason}`]
      );
      transaction = txResult.rows[0];

      const balanceResult = await query(
        `SELECT
          COALESCE(SUM(CASE WHEN type = 'credit' THEN amount ELSE 0 END), 0) as credits,
          COALESCE(SUM(CASE WHEN type = 'debit' THEN amount ELSE 0 END), 0) as debits
         FROM transactions WHERE user_id = $1`,
        [balReq.user_id]
      );
      const balRow = balanceResult.rows[0];
      updatedBalance = parseFloat((parseFloat(balRow.credits) - parseFloat(balRow.debits)).toFixed(2));
    }

    res.json({ status, transaction, updatedBalance });
  } catch (err) {
    res.status(500).json({ error: 'Internal server error' });
  }
});

module.exports = router;
