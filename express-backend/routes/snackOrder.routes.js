// routes/snackOrder.routes.js
const express = require('express');
const router = express.Router();
const db = require('../db');

// ✅ GET all snack orders
router.get('/', async (req, res) => {
  try {
    const [rows] = await db.query('SELECT * FROM snack_orders ORDER BY created_at DESC');

    const data = rows.map(row => {
      let parsedItems;

      try {
        parsedItems = JSON.parse(row.items);
      } catch (e) {
        console.error(`❌ JSON parse failed for ID ${row.id}:`, e.message);
        parsedItems = []; // fallback
      }

      return {
        id: row.id,
        employeeId: row.employee_id,
        room: row.room,
        total: row.total,
        status: row.status,
        createdAt: row.created_at,
        items: parsedItems,
      };
    });

    console.log('✅ Snack orders fetched successfully');
    res.json(data); // OR: res.json({ data }) if frontend expects a wrapper
  } catch (err) {
    console.error('❌ Error fetching snack orders:', err);
    res.status(500).json({ message: 'Failed to fetch snack orders', error: err.message });
  }
});

// ✅ POST new order
router.post('/', async (req, res) => {
  try {
    const { employeeId, room, items, total } = req.body;

    if (!employeeId || !room || !Array.isArray(items) || items.length === 0) {
      return res.status(400).json({ message: 'Missing required fields' });
    }

    const result = await db.query(
      'INSERT INTO snack_orders (employee_id, room, items, total, status) VALUES (?, ?, ?, ?, ?)',
      [employeeId, room, JSON.stringify(items), total, 'pending']
    );

    res.status(201).json({ message: 'Snack order submitted', id: result.insertId });
  } catch (err) {
    console.error('❌ Error submitting snack order:', err);
    res.status(500).json({ message: 'Server error', error: err.message });
  }
});

// ✅ PUT to update status (accept/decline)
router.put('/:id', async (req, res) => {
  try {
    const { status } = req.body;
    const { id } = req.params;

    if (!['accepted', 'declined'].includes(status)) {
      return res.status(400).json({ message: 'Invalid status' });
    }

    await db.query('UPDATE snack_orders SET status = ? WHERE id = ?', [status, id]);

    res.json({ message: 'Status updated', id, status });
  } catch (err) {
    console.error('❌ Error updating snack order status:', err);
    res.status(500).json({ message: 'Update failed', error: err.message });
  }
});

// ✅ DELETE declined request
router.delete('/:id', async (req, res) => {
  try {
    const { id } = req.params;

    await db.query('DELETE FROM snack_orders WHERE id = ?', [id]);

    res.json({ message: 'Snack order deleted', id });
  } catch (err) {
    console.error('❌ Error deleting snack order:', err);
    res.status(500).json({ message: 'Delete failed', error: err.message });
  }
});

module.exports = router;

