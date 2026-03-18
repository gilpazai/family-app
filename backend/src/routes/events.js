const express = require('express');
const { authenticate, authorize } = require('../middleware/auth');
const { query } = require('../utils/db');
const { parseMessage } = require('../services/llmRouter');

const router = express.Router();

// POST /events/parse — parse raw text through LLM and store as draft
router.post('/parse', authenticate, async (req, res) => {
  const { rawText } = req.body;

  if (!rawText || typeof rawText !== 'string' || rawText.trim() === '') {
    return res.status(400).json({ error: 'rawText is required' });
  }

  try {
    const parsedData = await parseMessage(rawText.trim());

    const result = await query(
      `INSERT INTO event_drafts (raw_text, parsed_data, status, created_by)
       VALUES ($1, $2, 'draft', $3)
       RETURNING *`,
      [rawText.trim(), JSON.stringify(parsedData), req.user.userId]
    );

    res.status(201).json({ draft: result.rows[0] });
  } catch (err) {
    if (err.message.includes('schema validation') || err.message.includes('API error')) {
      return res.status(422).json({ error: err.message });
    }
    res.status(500).json({ error: 'Internal server error' });
  }
});

// GET /events/drafts — admin: list all drafts with status='draft'
router.get('/drafts', authenticate, authorize('admin'), async (req, res) => {
  try {
    const result = await query(
      `SELECT * FROM event_drafts WHERE status = 'draft' ORDER BY created_at DESC`
    );
    res.json({ drafts: result.rows });
  } catch (err) {
    res.status(500).json({ error: 'Internal server error' });
  }
});

// PATCH /events/drafts/:id — admin: approve or reject a draft
router.patch('/drafts/:id', authenticate, authorize('admin'), async (req, res) => {
  const { status } = req.body;

  if (!['approved', 'rejected'].includes(status)) {
    return res.status(400).json({ error: "status must be 'approved' or 'rejected'" });
  }

  try {
    const result = await query(
      `UPDATE event_drafts SET status = $1, updated_at = NOW() WHERE id = $2 RETURNING *`,
      [status, req.params.id]
    );

    if (result.rows.length === 0) {
      return res.status(404).json({ error: 'Draft not found' });
    }

    res.json({ draft: result.rows[0] });
  } catch (err) {
    res.status(500).json({ error: 'Internal server error' });
  }
});

module.exports = router;
