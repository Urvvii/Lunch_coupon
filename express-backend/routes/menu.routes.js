const express = require('express');
const router = express.Router();
const db = require('../db');

// ✅ Route: Update Menu (admin use)
router.post('/menu/update', async (req, res) => {
  const { date, lunchType, items } = req.body;

  if (!date || !lunchType || !items || !Array.isArray(items)) {
    return res.status(400).json({ success: false, message: 'Missing or invalid fields' });
  }

  try {
    // Upsert the menu using REPLACE (if unique key on date + lunchType exists)
    await db.query(
      'REPLACE INTO menu (date, lunch_type, items) VALUES (?, ?, ?)',
      [date, lunchType, JSON.stringify(items)]
    );

    return res.json({ success: true, message: '✅ Menu updated successfully' });
  } catch (err) {
    console.error('❌ Menu update error:', err);
    return res.status(500).json({ success: false, message: 'Server error', error: err.message });
  }
});

// ✅ Route: Get Menu (employee use)
router.get('/menu', async (req, res) => {
  const { date, type } = req.query;

  if (!date || !type) {
    return res.status(400).json({ success: false, message: 'Missing date or type' });
  }

  try {
    const [rows] = await db.query(
      'SELECT items FROM menu WHERE date = ? AND lunch_type = ? LIMIT 1',
      [date, type]
    );

    if (rows.length === 0) {
      return res.status(404).json({ success: false, message: 'No menu found for the selected date and type' });
    }

    return res.json({ success: true, items: JSON.parse(rows[0].items) });
  } catch (err) {
    console.error('❌ Menu fetch error:', err);
    return res.status(500).json({ success: false, message: 'Server error', error: err.message });
  }
});

module.exports = router;
