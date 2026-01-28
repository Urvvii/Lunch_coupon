// routes/qr.js
const express = require('express');
const router = express.Router();
const QRCode = require('qrcode'); // 👈 Add this for the actual image
const { v4: uuidv4 } = require('uuid');
const { mysqlPool } = require('../db'); // 👈 Reuse your existing pool

// ✅ POST /api/qr/generate-qr
router.post('/generate-qr', async (req, res) => {
  const { employeeId, type, date } = req.body;

  if (!employeeId || !type || !date) {
    return res.status(400).json({ message: 'Missing employeeId, type, or date' });
  }

  try {
    const qrId = uuidv4();
    // This is the data that will be encoded inside the QR
    const token = `QR_${qrId}|${employeeId}|${type}|${date}`;
    const expiresAt = new Date(Date.now() + 3600000); // 1 hour from now

    // 1️⃣ INSERT into your specific table (Matches your Workbench screenshot)
    await mysqlPool.query(
      `INSERT INTO food_lunch_qr_tokens (employee_id, token, expires_at) VALUES (?, ?, ?)`,
      [employeeId, token, expiresAt]
    );

    // 2️⃣ Generate the QR Image Base64 string
    const qrImage = await QRCode.toDataURL(token);

    // 3️⃣ Send both to the manager/frontend
    return res.status(200).json({ 
      success: true,
      qrData: token, 
      qrImage: qrImage // 👈 Frontend puts this in <img src="...">
    });
    
  } catch (err) {
    console.error('🔥 QR Generation Error:', err.message);
    return res.status(500).json({ message: 'Failed to generate QR', error: err.message });
  }
});

module.exports = router;