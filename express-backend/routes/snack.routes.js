const express = require('express');
const router = express.Router();
const { mysqlPool } = require('../db'); // Import the pool from your db.js

// ✅ Get all snack orders
router.get('/snack-orders', async (req, res) => {
  try {
    const [rows] = await mysqlPool.query("SELECT * FROM snack_orders");
    res.json(rows);
  } catch (err) {
    console.error("❌ Error fetching snack orders:", err);
    res.status(500).json({ success: false, error: err.message });
  }
});

// ✅ Update snack order status
router.put('/snack-orders/:id', async (req, res) => {
  const { id } = req.params;
  const { status } = req.body;
  try {
    await mysqlPool.query("UPDATE snack_orders SET status = ? WHERE id = ?", [status, id]);
    res.json({ success: true });
  } catch (err) {
    console.error("❌ Error updating snack order:", err);
    res.status(500).json({ success: false, error: err.message });
  }
});

// ✅ Delete a snack order
router.delete('/snack-orders/:id', async (req, res) => {
  const { id } = req.params;
  try {
    await mysqlPool.query("DELETE FROM snack_orders WHERE id = ?", [id]);
    res.json({ success: true });
  } catch (err) {
    console.error("❌ Error deleting snack order:", err);
    res.status(500).json({ success: false, error: err.message });
  }
});

module.exports = router;