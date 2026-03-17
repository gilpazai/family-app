const pool = require('../config/database');

async function query(text, params) {
  const result = await pool.query(text, params);
  return result;
}

module.exports = { query };
