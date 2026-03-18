const express = require('express');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const { query } = require('../utils/db');
const { authenticate, authorize } = require('../middleware/auth');

const router = express.Router();

const VALID_ROLES = ['admin', 'teen', 'child'];

router.post('/register', async (req, res) => {
  const { email, password, displayName, role, dateOfBirth } = req.body;

  if (!email || !password || !displayName || !role) {
    return res.status(400).json({ error: 'Missing required fields: email, password, displayName, role' });
  }

  if (!VALID_ROLES.includes(role)) {
    return res.status(400).json({ error: `Invalid role. Must be one of: ${VALID_ROLES.join(', ')}` });
  }

  try {
    const existing = await query('SELECT id FROM users WHERE email = $1', [email]);
    if (existing.rows.length > 0) {
      return res.status(409).json({ error: 'Email already registered' });
    }

    const passwordHash = await bcrypt.hash(password, 10);

    const result = await query(
      `INSERT INTO users (email, password_hash, display_name, role, date_of_birth)
       VALUES ($1, $2, $3, $4, $5)
       RETURNING id, email, display_name, role, date_of_birth, created_at`,
      [email, passwordHash, displayName, role, dateOfBirth || null]
    );

    const user = result.rows[0];
    res.status(201).json({
      user: {
        id: user.id,
        email: user.email,
        displayName: user.display_name,
        role: user.role,
        dateOfBirth: user.date_of_birth,
        createdAt: user.created_at,
      },
    });
  } catch (err) {
    res.status(500).json({ error: 'Internal server error' });
  }
});

router.post('/login', async (req, res) => {
  const { email, password } = req.body;

  if (!email || !password) {
    return res.status(400).json({ error: 'Missing required fields: email, password' });
  }

  try {
    const result = await query('SELECT * FROM users WHERE email = $1', [email]);
    if (result.rows.length === 0) {
      return res.status(401).json({ error: 'Invalid credentials' });
    }

    const user = result.rows[0];
    const valid = await bcrypt.compare(password, user.password_hash);
    if (!valid) {
      return res.status(401).json({ error: 'Invalid credentials' });
    }

    const token = jwt.sign(
      { userId: user.id, email: user.email, role: user.role },
      process.env.JWT_SECRET,
      { expiresIn: '24h' }
    );

    res.json({
      token,
      user: {
        id: user.id,
        email: user.email,
        displayName: user.display_name,
        role: user.role,
        dateOfBirth: user.date_of_birth,
        createdAt: user.created_at,
      },
    });
  } catch (err) {
    res.status(500).json({ error: 'Internal server error' });
  }
});

router.get('/users', authenticate, authorize('admin'), async (req, res) => {
  try {
    const result = await query(
      `SELECT id, email, display_name, role, date_of_birth, created_at
       FROM users
       ORDER BY created_at ASC`
    );
    res.json({
      users: result.rows.map(u => ({
        id: u.id,
        email: u.email,
        displayName: u.display_name,
        role: u.role,
        dateOfBirth: u.date_of_birth,
        createdAt: u.created_at,
      })),
    });
  } catch (err) {
    res.status(500).json({ error: 'Internal server error' });
  }
});

module.exports = router;
