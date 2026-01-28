const express = require('express');
const router = express.Router();
const db = require('../db');

// ✅ GET coupon info by employeeId
router.get('/:employeeId', async (req, res) => {
  const employeeId = req.params.employeeId;

  try {
    const [rows] = await db.query(
      `SELECT name, 
              coupons_used AS couponsUsed, 
              coupons_left AS couponsLeft, 
              monthly_limit AS monthlyLimit 
       FROM users 
       WHERE TRIM(id) = ?`,
      [employeeId]
    );

    if (rows.length === 0) {
      return res.status(404).json({ message: 'Not Found' });
    }

    return res.json(rows[0]);
  } catch (err) {
    console.error('❌ Error fetching coupon data:', err);
    return res.status(500).json({ message: 'Internal Server Error' });
  }
});

module.exports = router;

