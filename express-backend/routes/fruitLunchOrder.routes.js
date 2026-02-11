const express = require('express');
const router = express.Router();
// ✅ FIX: Import mysqlPool from your db.js
const { mysqlPool } = require('../db'); 

// ✅ GET: summary of all fruit lunch orders
router.get('/', async (req, res) => {
  try {
    const [rows] = await mysqlPool.query(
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

// ✅ POST: Place a fruit lunch order (with Coupon deduction)
router.post('/order-fruit-lunch', async (req, res) => {
  const { employeeId, quantity, orderType, roomNumber, deliveryTime } = req.body;

  // 1. Basic Validation
  if (!employeeId || !quantity || !orderType) {
    return res.status(400).json({ error: 'Missing required fields' });
  }

  if (typeof quantity !== 'number' || quantity <= 0) {
    return res.status(400).json({ error: 'Quantity must be a positive number' });
  }

  if (orderType === 'cabin' && (!roomNumber || !deliveryTime)) {
    return res.status(400).json({ error: 'Room number and delivery time required for cabin orders' });
  }

  try {
    // 2. Check User & Coupons
    const [userRows] = await mysqlPool.query(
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

    // 3. Prepare Date (Fixes the Admin "disappearing" orders issue)
    const today = new Date().toLocaleDateString('en-CA'); // YYYY-MM-DD

    // 4. Insert into fruit lunch orders (Added 'date' column)
    await mysqlPool.query(
      `INSERT INTO fruit_lunch_orders 
        (employee_id, name, quantity, order_type, room_number, delivery_time, date, status, created_at) 
        VALUES (?, ?, ?, ?, ?, ?, ?, 'pending', NOW())`,
      [
        employeeId,
        user.name,
        quantity,
        orderType,
        orderType === 'cabin' ? roomNumber : null,
        orderType === 'cabin' ? deliveryTime : null,
        today
      ]
    );

    // 5. Deduct coupons from users table
    await mysqlPool.query(
      'UPDATE users SET coupons_left = coupons_left - ?, coupons_used = coupons_used + ? WHERE id = ?',
      [quantity, quantity, employeeId]
    );

    res.json({ success: true, message: `Fruit lunch ordered. ${quantity} coupons deducted.` });
  } catch (err) {
    console.error('❌ Error placing fruit lunch order:', err);
    res.status(500).json({ error: 'Internal server error', details: err.message });
  }
});

// ✅ POST: Reset all fruit lunch orders
router.post('/reset', async (req, res) => {
  try {
    await mysqlPool.query('TRUNCATE TABLE fruit_lunch_orders');
    res.status(200).json({ message: 'Fruit lunch counts reset' });
  } catch (error) {
    console.error('❌ Error resetting fruit lunch counts:', error);
    res.status(500).json({ message: 'Reset failed' });
  }
});

module.exports = router;