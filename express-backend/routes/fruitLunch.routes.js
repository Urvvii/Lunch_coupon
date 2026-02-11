const express = require('express');
const router = express.Router();
// ✅ FIX: Destructure mysqlPool to match your db.js
const { mysqlPool } = require('../db'); 

// ✅ 1. POST: Create order
router.post('/order-fruit-lunch', async (req, res) => {
  try {
    const { employee_id, name, quantity, order_type, room_number, delivery_time } = req.body;

    if (!employee_id || !name || !quantity) {
      return res.status(400).json({ error: 'employee_id, name and quantity are required' });
    }

    // ✅ FIX: Use local date to avoid timezone offset issues (2026-01-29)
    const today = new Date().toLocaleDateString('en-CA');

    const [result] = await mysqlPool.query(
      `INSERT INTO fruit_lunch_orders 
       (employee_id, name, quantity, order_type, room_number, delivery_time, date, status, created_at) 
       VALUES (?, ?, ?, ?, ?, ?, ?, 'pending', NOW())`,
      [employee_id, name, quantity, order_type || null, room_number || null, delivery_time || null, today]
    );

    res.status(201).json({ success: true, orderId: result.insertId });
  } catch (err) {
    console.error('❌ Error creating fruit lunch order:', err);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// ✅ 2. GET: admin -> pending requests for TODAY
router.get('/requests', async (req, res) => {
  try {
    const today = new Date().toLocaleDateString('en-CA');
    const [rows] = await mysqlPool.query(
      `SELECT id, employee_id, name, quantity, order_type, room_number, 
              TIME_FORMAT(delivery_time, '%H:%i') AS delivery_time, date, created_at, status
       FROM fruit_lunch_orders
       WHERE date = ? AND status = 'pending'
       ORDER BY created_at ASC`,
      [today]
    );
    res.json(rows);
  } catch (err) {
    console.error('❌ Error fetching fruit lunch requests:', err);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// ✅ 3. PATCH: admin -> update status (accept / reject)
router.patch('/:id/status', async (req, res) => {
  try {
    const orderId = req.params.id;
    const { status } = req.body; 
    if (!['accepted', 'rejected'].includes(status)) {
      return res.status(400).json({ error: 'Invalid status' });
    }

    await mysqlPool.query('UPDATE fruit_lunch_orders SET status = ? WHERE id = ?', [status, orderId]);

    const [rows] = await mysqlPool.query(
      'SELECT id, employee_id, name, quantity, status FROM fruit_lunch_orders WHERE id = ?', 
      [orderId]
    );
    res.json({ success: true, order: rows[0] });
  } catch (err) {
    console.error('❌ Error updating fruit lunch status:', err);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// ✅ 4. POST: user marks delivered
router.post('/:id/mark-delivered', async (req, res) => {
  try {
    const orderId = req.params.id;

    const [rows] = await mysqlPool.query('SELECT status FROM fruit_lunch_orders WHERE id = ?', [orderId]);
    if (rows.length === 0) return res.status(404).json({ error: 'Order not found' });

    const current = rows[0].status;
    if (current !== 'accepted') {
      return res.status(400).json({ error: `Order must be accepted before marking delivered. Current: ${current}` });
    }

    await mysqlPool.query('UPDATE fruit_lunch_orders SET status = ?, delivered_at = NOW() WHERE id = ?', ['delivered', orderId]);
    return res.json({ success: true, message: 'Order marked as delivered' });
  } catch (err) {
    console.error('❌ Error marking fruit delivered:', err);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// ✅ 5. GET: user -> check status
router.get('/status', async (req, res) => {
  try {
    const { employeeId } = req.query;
    if (!employeeId) return res.status(400).json({ error: 'employeeId required' });

    const today = new Date().toLocaleDateString('en-CA');
    const [rows] = await mysqlPool.query(
      `SELECT id, quantity, order_type, room_number, TIME_FORMAT(delivery_time, '%H:%i') AS delivery_time, status
       FROM fruit_lunch_orders
       WHERE employee_id = ? AND date = ?
       ORDER BY created_at DESC
       LIMIT 1`, [employeeId, today]
    );

    return res.json({ order: rows[0] || null });
  } catch (err) {
    console.error('❌ Error fetching fruit status:', err);
    res.status(500).json({ error: 'Internal server error' });
  }
});

module.exports = router;