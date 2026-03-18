const express = require('express');
const { authenticate, authorize } = require('../middleware/auth');
const { query } = require('../utils/db');
const { validateTransition } = require('../services/taskStateMachine');

const router = express.Router();

// Coerce PostgreSQL types to JSON-safe values iOS can decode
function formatTask(row) {
  return {
    ...row,
    reward_amount: row.reward_amount !== null ? parseFloat(row.reward_amount) : 0,
    due_date: row.due_date ? (row.due_date instanceof Date ? row.due_date.toISOString().slice(0, 10) : row.due_date) : null,
    due_time: row.due_time ?? null,
  };
}

// POST /tasks — admin creates a draft task
router.post('/', authenticate, authorize('admin'), async (req, res) => {
  const { title, description, rewardAmount, assigneeId, requiresPhoto, dueDate, dueTime, notificationMinutesBefore } = req.body;

  if (!title) {
    return res.status(400).json({ error: 'title is required' });
  }

  const reward = rewardAmount !== undefined ? parseFloat(rewardAmount) : 0;
  if (isNaN(reward) || reward < 0) {
    return res.status(400).json({ error: 'rewardAmount must be a non-negative number' });
  }

  try {
    const result = await query(
      `INSERT INTO tasks (created_by, assignee_id, title, description, reward_amount, requires_photo, due_date, due_time, notification_minutes_before)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
       RETURNING *`,
      [
        req.user.userId,
        assigneeId || null,
        title,
        description || null,
        reward,
        requiresPhoto || false,
        dueDate || null,
        dueTime || null,
        notificationMinutesBefore !== undefined ? notificationMinutesBefore : null,
      ]
    );

    res.status(201).json({ task: formatTask(result.rows[0]) });
  } catch (err) {
    res.status(500).json({ error: 'Internal server error' });
  }
});

// GET /tasks — role-filtered list with optional date and status filters
router.get('/', authenticate, async (req, res) => {
  try {
    const { date, status } = req.query;
    const conditions = [];
    const values = [];
    let idx = 1;

    if (req.user.role !== 'admin') {
      conditions.push(`assignee_id = $${idx++}`);
      values.push(req.user.userId);
    }

    if (date) {
      conditions.push(`due_date = $${idx++}`);
      values.push(date);
    }

    if (status) {
      const statuses = status.split(',').map(s => s.trim());
      const placeholders = statuses.map(() => `$${idx++}`).join(', ');
      conditions.push(`status IN (${placeholders})`);
      values.push(...statuses);
    }

    const whereClause = conditions.length > 0 ? `WHERE ${conditions.join(' AND ')}` : '';
    const result = await query(
      `SELECT * FROM tasks ${whereClause} ORDER BY due_date ASC NULLS LAST, due_time ASC NULLS LAST, created_at DESC`,
      values
    );
    res.json({ tasks: result.rows.map(formatTask) });
  } catch (err) {
    res.status(500).json({ error: 'Internal server error' });
  }
});

// GET /tasks/:id — single task
router.get('/:id', authenticate, async (req, res) => {
  try {
    const result = await query('SELECT * FROM tasks WHERE id = $1', [req.params.id]);

    if (result.rows.length === 0) {
      return res.status(404).json({ error: 'Task not found' });
    }

    const task = result.rows[0];

    // Non-admins can only see tasks assigned to them
    if (req.user.role !== 'admin' && task.assignee_id !== req.user.userId) {
      return res.status(403).json({ error: 'Access denied' });
    }

    res.json({ task: formatTask(task) });
  } catch (err) {
    res.status(500).json({ error: 'Internal server error' });
  }
});

// PATCH /tasks/:id — status transition + assignment
router.patch('/:id', authenticate, async (req, res) => {
  const { status: newStatus, assigneeId, photoUrl, dueDate, dueTime, notificationMinutesBefore, title, description, rewardAmount, requiresPhoto } = req.body;

  try {
    const taskResult = await query('SELECT * FROM tasks WHERE id = $1', [req.params.id]);

    if (taskResult.rows.length === 0) {
      return res.status(404).json({ error: 'Task not found' });
    }

    const task = taskResult.rows[0];

    if (newStatus !== undefined) {
      const { valid, error: transitionError } = validateTransition(task.status, newStatus, req.user.role, {
        requiresPhoto: task.requires_photo,
        photoUrl: photoUrl || task.photo_url,
      });

      if (!valid) {
        return res.status(400).json({ error: transitionError });
      }

      // --- Step 3.5: Atomic credit on completion ---
      if (newStatus === 'completed') {
        const pool = require('../config/database');
        const client = await pool.connect();
        try {
          await client.query('BEGIN');

          const updatedTask = await client.query(
            `UPDATE tasks
             SET status = $1, updated_at = NOW()
             WHERE id = $2
             RETURNING *`,
            [newStatus, task.id]
          );

          if (task.assignee_id && parseFloat(task.reward_amount) > 0) {
            await client.query(
              `INSERT INTO transactions (user_id, amount, type, description, reference_id)
               VALUES ($1, $2, 'credit', $3, $4)`,
              [
                task.assignee_id,
                task.reward_amount,
                `Task reward: ${task.title}`,
                task.id,
              ]
            );
          }

          await client.query('COMMIT');

          return res.json({ task: formatTask(updatedTask.rows[0]) });
        } catch (txErr) {
          await client.query('ROLLBACK');
          throw txErr;
        } finally {
          client.release();
        }
      }
    }

    // Non-completion transitions / field edits
    const fields = ['updated_at = NOW()'];
    const values = [];
    let idx = 1;

    if (newStatus !== undefined) {
      fields.unshift(`status = $${idx++}`);
      values.unshift(newStatus);
    }

    if (assigneeId !== undefined) {
      fields.push(`assignee_id = $${idx++}`);
      values.push(assigneeId);
    }
    if (photoUrl !== undefined) {
      fields.push(`photo_url = $${idx++}`);
      values.push(photoUrl);
    }
    if (dueDate !== undefined) {
      fields.push(`due_date = $${idx++}`);
      values.push(dueDate);
    }
    if (dueTime !== undefined) {
      fields.push(`due_time = $${idx++}`);
      values.push(dueTime);
    }
    if (notificationMinutesBefore !== undefined) {
      fields.push(`notification_minutes_before = $${idx++}`);
      values.push(notificationMinutesBefore);
    }
    if (title !== undefined) {
      fields.push(`title = $${idx++}`);
      values.push(title);
    }
    if (description !== undefined) {
      fields.push(`description = $${idx++}`);
      values.push(description);
    }
    if (rewardAmount !== undefined) {
      fields.push(`reward_amount = $${idx++}`);
      values.push(parseFloat(rewardAmount));
    }
    if (requiresPhoto !== undefined) {
      fields.push(`requires_photo = $${idx++}`);
      values.push(requiresPhoto);
    }
    values.push(task.id);

    const updated = await query(
      `UPDATE tasks SET ${fields.join(', ')} WHERE id = $${idx} RETURNING *`,
      values
    );

    res.json({ task: formatTask(updated.rows[0]) });
  } catch (err) {
    res.status(500).json({ error: 'Internal server error' });
  }
});

// DELETE /tasks/:id — admin only
router.delete('/:id', authenticate, authorize('admin'), async (req, res) => {
  try {
    const result = await query('SELECT id FROM tasks WHERE id = $1', [req.params.id]);
    if (result.rows.length === 0) {
      return res.status(404).json({ error: 'Task not found' });
    }
    await query('DELETE FROM tasks WHERE id = $1', [req.params.id]);
    res.status(204).send();
  } catch (err) {
    res.status(500).json({ error: 'Internal server error' });
  }
});

// POST /tasks/:id/duplicate — admin only
router.post('/:id/duplicate', authenticate, authorize('admin'), async (req, res) => {
  try {
    const result = await query('SELECT * FROM tasks WHERE id = $1', [req.params.id]);
    if (result.rows.length === 0) {
      return res.status(404).json({ error: 'Task not found' });
    }
    const orig = result.rows[0];
    const dup = await query(
      `INSERT INTO tasks (created_by, assignee_id, title, description, reward_amount, requires_photo, due_date, due_time, notification_minutes_before)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
       RETURNING *`,
      [
        req.user.userId,
        orig.assignee_id,
        orig.title,
        orig.description,
        orig.reward_amount,
        orig.requires_photo,
        orig.due_date,
        orig.due_time,
        orig.notification_minutes_before,
      ]
    );
    res.status(201).json({ task: formatTask(dup.rows[0]) });
  } catch (err) {
    res.status(500).json({ error: 'Internal server error' });
  }
});

module.exports = router;
