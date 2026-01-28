// routes/fruitLunchOrder.routes.js
const express = require('express');
const router = express.Router();
const db = require('../db');

// ✅ Get all fruit lunch orders summary
router.get('/', async (req, res) => {
  try {
    const [rows] = await db.query(
      `SELECT o.employee_id, u.name, SUM(o.quantity) AS totalQuantity
       FROM fruit_lunch_orders o
       JOIN users u ON o.employee_id = u.id
       GROUP BY o.employee_id, u.name
       ORDER BY totalQuantity DESC`
    );
    res.json(rows);
  } catch (error) {
    console.error('❌ Error fetching fruit lunch orders:', error);
    res.status(500).json({ message: 'Internal server error' });
  }
});

// ✅ Place a fruit lunch order
router.post('/order-fruit-lunch', async (req, res) => {
  const { employeeId, quantity, orderType, roomNumber, deliveryTime } = req.body;

  if (!employeeId || !quantity || !orderType) {
    return res.status(400).json({ error: 'Missing required fields: employeeId, quantity, or orderType' });
  }

  if (typeof quantity !== 'number' || quantity <= 0) {
    return res.status(400).json({ error: 'Quantity must be a positive number' });
  }

  if (orderType === 'cabin' && (!roomNumber || !deliveryTime)) {
    return res.status(400).json({ error: 'Room number and delivery time required for cabin orders' });
  }

  try {
    const [userRows] = await db.query(
      'SELECT coupons_left, coupons_used, name FROM users WHERE id = ?',
      [employeeId]
    );

    if (userRows.length === 0) {
      return res.status(404).json({ error: 'User not found' });
    }

    const user = userRows[0];

    if (user.coupons_left < quantity) {
      return res.status(400).json({ error: `Not enough coupons. You have ${user.coupons_left} left.` });
    }

    // Insert into fruit lunch orders
    await db.query(
      `INSERT INTO fruit_lunch_orders 
        (employee_id, name, quantity, order_type, room_number, delivery_time, created_at) 
        VALUES (?, ?, ?, ?, ?, ?, NOW())`,
      [
        employeeId,
        user.name,
        quantity,
        orderType,
        orderType === 'cabin' ? roomNumber : null,
        orderType === 'cabin' ? deliveryTime : null
      ]
    );

    // Deduct coupons
    await db.query(
      'UPDATE users SET coupons_left = coupons_left - ?, coupons_used = coupons_used + ? WHERE id = ?',
      [quantity, quantity, employeeId]
    );

    res.json({ success: true, message: `Fruit lunch ordered. ${quantity} coupons deducted.` });
  } catch (err) {
    console.error('❌ Error placing fruit lunch order:', err);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// ✅ Reset fruit lunch orders
router.post('/reset', async (req, res) => {
  try {
    await db.query('TRUNCATE TABLE fruit_lunch_orders');
    res.status(200).json({ message: 'Fruit lunch counts reset' });
  } catch (error) {
    console.error('❌ Error resetting fruit lunch counts:', error);
    res.status(500).json({ message: 'Reset failed' });
  }
});

module.exports = router;

