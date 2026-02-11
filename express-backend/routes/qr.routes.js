// routes/qr.routes.js
const express = require('express');
const router = express.Router();
const { v4: uuidv4 } = require('uuid');
const mysql = require('mysql2/promise');

// ✅ MySQL pool — reuse across routes
const pool = mysql.createPool({
  host: 'localhost',
  user: 'nodeuser',
  password: 'nodepass123',
  database: 'lunch_app',
});


// ✅ TEST ROUTE
router.get('/test', (req, res) => {
  return res.status(200).json({
    success: true,
    message: 'QR routes are reachable ✅',
  });
});

// ✅ POST /api/qr/generate-qr
router.post('/generate-qr', async (req, res) => {
  const { employeeId, type, date } = req.body;

  if (!employeeId || !type || !date) {
    return res.status(400).json({
      success: false,
      message: 'Missing employeeId, type, or date',
    });
  }

  try {
    const qrId = uuidv4();
    const qrData = `QR_${qrId}|${employeeId}|${type}|${date}`;

    const conn = await pool.getConnection();
    await conn.execute(
      `INSERT INTO qr_codes (id, type, used) VALUES (?, ?, 0)`,
      [qrId, type]
    );
    conn.release();

    return res.status(200).json({
      success: true,
      message: 'QR generated',
      qrData,
    });
  } catch (err) {
    console.error('QR Generation Error:', err);
    return res.status(500).json({
      success: false,
      message: 'Failed to generate QR',
    });
  }
});

// ✅ POST /api/qr/scan
router.post('/scan', async (req, res) => {
  const { qrData, scannerId } = req.body;

  if (!qrData || !scannerId) {
    return res.status(400).json({
      success: false,
      message: 'Missing qrData or scannerId',
    });
  }

  try {
    const parts = qrData.split('|');
    if (parts.length !== 4) {
      return res.status(400).json({
        success: false,
        message: 'Invalid QR format',
      });
    }

    const qrId = parts[0].replace('QR_', '');
    const employeeId = parts[1];
    const type = parts[2];
    const qrDate = parts[3];

    const today = new Date().toISOString().slice(0, 10);
    if (qrDate !== today) {
      return res.status(400).json({
        success: false,
        message: 'QR is expired or not for today',
      });
    }

    const conn = await pool.getConnection();

    const [qrRows] = await conn.execute(
      `SELECT * FROM qr_codes WHERE id = ?`,
      [qrId]
    );

    if (qrRows.length === 0) {
      conn.release();
      return res.status(404).json({
        success: false,
        message: 'QR not found',
      });
    }

    const qr = qrRows[0];
    if (qr.used) {
      conn.release();
      return res.status(400).json({
        success: false,
        message: 'QR already used',
      });
    }

    const [userRows] = await conn.execute(
      `SELECT * FROM users WHERE id = ?`,
      [employeeId]
    );

    if (userRows.length === 0) {
      conn.release();
      return res.status(404).json({
        success: false,
        message: 'User not found',
      });
    }

    const user = userRows[0];
    if (user.coupons_left <= 0) {
      conn.release();
      return res.status(400).json({
        success: false,
        message: 'No coupons left',
      });
    }

    await conn.beginTransaction();

    await conn.execute(
      `UPDATE qr_codes SET used = 1, used_by = ?, used_at = NOW() WHERE id = ?`,
      [scannerId, qrId]
    );

    await conn.execute(
      `UPDATE users SET coupons_left = coupons_left - 1, coupons_used = coupons_used + 1 WHERE id = ?`,
      [employeeId]
    );

    await conn.execute(
      `INSERT INTO qr_scan_logs (qr_id, scanned_by, lunch_type) VALUES (?, ?, ?)`,
      [qrId, scannerId, type]
    );

    await conn.commit();
    conn.release();

    return res.status(200).json({
      success: true,
      message: 'QR scanned successfully and coupon deducted.',
    });
  } catch (err) {
    console.error('QR Scan Error:', err);
    return res.status(500).json({
      success: false,
      message: 'Failed to scan QR',
    });
  }
});

module.exports = router;