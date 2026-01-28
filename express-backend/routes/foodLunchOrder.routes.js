// routes/foodLunchOrder.routes.js
const express = require('express');
const router = express.Router();
const db = require('../db');

// POST /order-food-lunch - Create a new food lunch order
router.post('/order-food-lunch', async (req, res) => {
  try {
    const {
      employee_id,
      name,
      quantity,
      order_type,
      room_number,
      delivery_time,
    } = req.body;

    if (!employee_id || !name || !quantity) {
      return res.status(400).json({ error: 'employee_id, name and quantity are required' });
    }

    // Set today's date as YYYY-MM-DD string
    const today = new Date().toISOString().split('T')[0];

    // Insert the new order
    const [result] = await db.query(
      `INSERT INTO food_lunch_orders 
       (employee_id, name, quantity, order_type, room_number, delivery_time, date, status, created_at) 
       VALUES (?, ?, ?, ?, ?, ?, ?, 'pending', NOW())`,
      [employee_id, name, quantity, order_type || null, room_number || null, delivery_time || null, today]
    );

    res.status(201).json({ success: true, orderId: result.insertId });
  } catch (err) {
    console.error('Error creating food lunch order:', err);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// GET: admin -> all food lunch orders with details
router.get('/details', async (req, res) => {
  try {
    const [rows] = await db.query(
      `SELECT id, employee_id, name, quantity, order_type, room_number, 
              TIME_FORMAT(delivery_time, '%H:%i') AS delivery_time, date, created_at, status, last_scanned
       FROM food_lunch_orders
       ORDER BY created_at DESC`
    );
    res.json(rows);
  } catch (err) {
    console.error('Error fetching food lunch details:', err);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// GET: admin -> pending food requests for TODAY
router.get('/requests', async (req, res) => {
  try {
    const today = new Date().toISOString().split('T')[0];
    const [rows] = await db.query(
      `SELECT id, employee_id, name, quantity, order_type, room_number, 
              TIME_FORMAT(delivery_time, '%H:%i') AS delivery_time, date, created_at, status
       FROM food_lunch_orders
       WHERE date = ? AND status = 'pending'
       ORDER BY created_at ASC`,
      [today]
    );
    res.json(rows);
  } catch (err) {
    console.error('Error fetching food lunch requests:', err);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// PATCH: admin -> accept/reject order
router.patch('/:id/status', async (req, res) => {
  try {
    const orderId = req.params.id;
    const { status } = req.body;
    if (!['accepted', 'rejected'].includes(status)) {
      return res.status(400).json({ error: 'Invalid status' });
    }
    await db.query('UPDATE food_lunch_orders SET status = ? WHERE id = ?', [status, orderId]);
    const [rows] = await db.query('SELECT id, employee_id, name, quantity, order_type, room_number, date, status FROM food_lunch_orders WHERE id = ?', [orderId]);
    res.json({ success: true, order: rows[0] });
  } catch (err) {
    console.error('Error updating food lunch status:', err);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// POST: user -> mark delivered (only if accepted)
router.post('/:id/mark-delivered', async (req, res) => {
  try {
    const orderId = req.params.id;
    const [rows] = await db.query('SELECT status FROM food_lunch_orders WHERE id = ?', [orderId]);
    if (rows.length === 0) return res.status(404).json({ error: 'Order not found' });
    const current = rows[0].status;
    if (current !== 'accepted') {
      return res.status(400).json({ error: `Order must be accepted before marking delivered. Current: ${current}` });
    }
    await db.query('UPDATE food_lunch_orders SET status = ?, delivered_at = NOW() WHERE id = ?', ['delivered', orderId]);
    return res.json({ success: true, message: 'Order marked as delivered' });
  } catch (err) {
    console.error('Error marking food delivered:', err);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// GET: user -> check their latest order status for today
router.get('/status', async (req, res) => {
  try {
    const { employeeId } = req.query;
    if (!employeeId) return res.status(400).json({ error: 'employeeId required' });

    const today = new Date().toISOString().split('T')[0];
    const [rows] = await db.query(
      `SELECT id, quantity, order_type, room_number, TIME_FORMAT(delivery_time, '%H:%i') AS delivery_time, status
       FROM food_lunch_orders
       WHERE employee_id = ? AND date = ?
       ORDER BY created_at DESC
       LIMIT 1`, [employeeId, today]
    );

    return res.json({ order: rows[0] || null });
  } catch (err) {
    console.error('Error fetching food status:', err);
    res.status(500).json({ error: 'Internal server error' });
  }
});

module.exports = router;

