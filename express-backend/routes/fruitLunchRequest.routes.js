const express = require('express');
const router = express.Router();
const db = require('../db');

// GET /api/fruit-lunch-requests
router.get('/', async (req, res) => {
  try {
    const [rows] = await db.query(
      `SELECT f.employee_id AS employeeId, u.name, u.department AS room
       FROM fruit_lunch_orders f
       JOIN users u ON f.employee_id = u.id
       ORDER BY f.last_scanned DESC`
    );
    res.json(rows);
  } catch (error) {
    console.error('❌ Error fetching fruit lunch requests:', error);
    res.status(500).json({ message: 'Internal server error' });
  }
});

module.exports = router;

