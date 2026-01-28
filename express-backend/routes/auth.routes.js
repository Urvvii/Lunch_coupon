const express = require('express');
const router = express.Router();
// DESTRICTURING FIX: We pull only mysqlPool out of the db object
const { mysqlPool } = require('../db'); 
const jwt = require('jsonwebtoken');

const JWT_SECRET = process.env.JWT_SECRET || 'supersecretkey123';

router.post('/login', async (req, res) => {
  console.log("--- Login Attempt ---");
  console.log("Payload received:", req.body);

  const idToCheck = req.body.employeeId || req.body.email;
  const password = req.body.password;

  if (!idToCheck || !password) {
    return res.status(400).json({ 
      message: 'Missing employeeId or password'
    });
  }

  try {
    const formattedId = idToCheck.trim().toUpperCase();
    console.log(`Searching database for ID: ${formattedId}`);

    // Using the destructured mysqlPool directly
    const [rows] = await mysqlPool.query(
      'SELECT * FROM users WHERE id = ? LIMIT 1',
      [formattedId]
    );

    if (rows.length === 0) {
      console.log("❌ Error: User not found");
      return res.status(401).json({ message: 'Invalid employee ID' });
    }

    const user = rows[0];

    // Simple password check (matches your plain-text DB storage)
    if (user.password.trim() !== password.trim()) {
      console.log("❌ Error: Password mismatch");
      return res.status(401).json({ message: 'Invalid password' });
    }

    const token = jwt.sign(
      { id: user.id, is_admin: user.is_admin },
      JWT_SECRET,
      { expiresIn: '7d' }
    );

    console.log(`✅ Success: ${user.name} logged in`);

    res.json({
      message: 'Login successful',
      token,
      user: {
        id: user.id,
        name: user.name,
        department: user.department,
        is_admin: user.is_admin,
      }
    });

  } catch (err) {
    console.error("🔥 Server Error:", err.message);
    res.status(500).json({ message: 'Server error', error: err.message });
  }
});

router.post('/login-request', async (req, res) => {
  const { employeeId } = req.body;

  try {
    const formattedId = employeeId.trim().toUpperCase();
    const [users] = await mysqlPool.query('SELECT * FROM users WHERE id = ?', [formattedId]);

    if (users.length === 0) {
      return res.status(404).json({ message: 'Employee not found' });
    }

    const user = users[0];
    const otp = Math.floor(100000 + Math.random() * 900000).toString();
    const expiresAt = new Date(Date.now() + 5 * 60000); // 5 mins

    // Save OTP to the new otp_verifications table
    await mysqlPool.query(
      'INSERT INTO otp_verifications (phone_number, otp_code, expires_at) VALUES (?, ?, ?)',
      [user.phone_number, otp, expiresAt]
    );

    // TODO: Trigger Twilio/SMS Gateway here using user.phone_number
    console.log(`DEBUG: OTP for ${user.name} is ${otp}`); 

    res.json({ message: 'OTP sent to registered mobile number', phoneSuffix: user.phone_number.slice(-4) });
  } catch (err) {
    res.status(500).json({ message: 'Server error', error: err.message });
  }
});

module.exports = router;