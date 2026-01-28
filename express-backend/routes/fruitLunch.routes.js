// routes/fruitLunch.routes.js
const express = require('express');
const router = express.Router();
const db = require('../db');

// Create order (existing) — keep as-is (ensure it sets date and status default 'pending')
// ... (keep your existing /order-fruit-lunch POST route) ...

// GET: admin -> pending requests for TODAY
router.get('/requests', async (req, res) => {
  try {
    const today = new Date().toISOString().split('T')[0];
    const [rows] = await db.query(
      `SELECT id, employee_id, name, quantity, order_type, room_number, 
              TIME_FORMAT(delivery_time, '%H:%i') AS delivery_time, date, created_at, status
       FROM fruit_lunch_orders
       WHERE date = ? AND status = 'pending'
       ORDER BY created_at ASC`,
      [today]
    );
    res.json(rows);
  } catch (err) {
    console.error('Error fetching fruit lunch requests:', err);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// PATCH: admin -> update status (accept / reject)
router.patch('/:id/status', async (req, res) => {
  try {
    const orderId = req.params.id;
    const { status } = req.body; // expected 'accepted' or 'rejected'
    if (!['accepted', 'rejected'].includes(status)) {
      return res.status(400).json({ error: 'Invalid status' });
    }

    // update status
    await db.query('UPDATE fruit_lunch_orders SET status = ? WHERE id = ?', [status, orderId]);

    // return the updated order row
    const [rows] = await db.query('SELECT id, employee_id, name, quantity, order_type, room_number, date, status FROM fruit_lunch_orders WHERE id = ?', [orderId]);
    res.json({ success: true, order: rows[0] });
  } catch (err) {
    console.error('Error updating fruit lunch status:', err);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// POST: user marks delivered (allowed only when status == 'accepted') -> mark delivered
router.post('/:id/mark-delivered', async (req, res) => {
  try {
    const orderId = req.params.id;

    // Check current status
    const [rows] = await db.query('SELECT status FROM fruit_lunch_orders WHERE id = ?', [orderId]);
    if (rows.length === 0) return res.status(404).json({ error: 'Order not found' });

    const current = rows[0].status;
    if (current !== 'accepted') {
      return res.status(400).json({ error: `Order must be accepted before marking delivered. Current: ${current}` });
    }

    await db.query('UPDATE fruit_lunch_orders SET status = ?, delivered_at = NOW() WHERE id = ?', ['delivered', orderId]);
    return res.json({ success: true, message: 'Order marked as delivered' });
  } catch (err) {
    console.error('Error marking fruit delivered:', err);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// GET: user -> check their latest order status for today (optional convenience)
router.get('/status', async (req, res) => {
  try {
    const { employeeId } = req.query;
    if (!employeeId) return res.status(400).json({ error: 'employeeId required' });

    const today = new Date().toISOString().split('T')[0];
    const [rows] = await db.query(
      `SELECT id, quantity, order_type, room_number, TIME_FORMAT(delivery_time, '%H:%i') AS delivery_time, status
       FROM fruit_lunch_orders
       WHERE employee_id = ? AND date = ?
       ORDER BY created_at DESC
       LIMIT 1`, [employeeId, today]
    );

    return res.json({ order: rows[0] || null });
  } catch (err) {
    console.error('Error fetching fruit status:', err);
    res.status(500).json({ error: 'Internal server error' });
  }
});

module.exports = router;

