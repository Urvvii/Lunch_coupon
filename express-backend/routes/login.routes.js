const express = require('express');
const router = express.Router();
const jwt = require('jsonwebtoken');
const bcrypt = require("bcryptjs");
const { mysqlPool } = require('../db');
require('dotenv').config();

/* ---------------------------------------------------
   1️⃣ CHECK EMPLOYEE ID (AUTO-FILL)
--------------------------------------------------- */
router.get('/check-id/:employeeId', async (req, res) => {
  try {
    const employeeId = req.params.employeeId.trim().toUpperCase();

    const [rows] = await mysqlPool.query(
      'SELECT id, name, department, is_registered FROM users WHERE id = ?',
      [employeeId]
    );

    if (rows.length === 0) {
      return res.status(404).json({ message: 'Invalid Employee ID' });
    }

    if (rows[0].is_registered === 1) {
      return res.status(400).json({ message: 'Employee already registered' });
    }

    res.json({
      name: rows[0].name,
      department: rows[0].department,
    });
  } catch (err) {
    console.error('❌ check-id error:', err);
    res.status(500).json({ message: 'Server error' });
  }
});

/* ---------------------------------------------------
   2️⃣ REQUEST OTP (SIGNUP)
--------------------------------------------------- */
router.post('/login-request', async (req, res) => {
  try {
    const { employeeId, phone } = req.body;
    const formattedId = employeeId.trim().toUpperCase();

    if (!employeeId || !phone) {
      return res.status(400).json({ message: 'Employee ID & phone required' });
    }

    const [users] = await mysqlPool.query(
      'SELECT id, phone FROM users WHERE id = ?',
      [formattedId]
    );

    if (users.length === 0) {
      return res.status(404).json({ message: 'Employee not found' });
    }

    if (!users[0].phone) {
      await mysqlPool.query(
        'UPDATE users SET phone = ? WHERE id = ?',
        [phone, formattedId]
      );
    }

    const otp = Math.floor(100000 + Math.random() * 900000).toString();
    const expiresAt = new Date(Date.now() + 5 * 60 * 1000);

    await mysqlPool.query(
      'INSERT INTO otp_verifications (phone_number, otp_code, expires_at) VALUES (?, ?, ?)',
      [phone, otp, expiresAt]
    );

    console.log(`📲 OTP for ${phone}: ${otp}`);

    res.json({ message: 'OTP sent successfully' });
  } catch (err) {
    console.error('❌ login-request error:', err);
    res.status(500).json({ message: 'Server error' });
  }
});

/* ---------------------------------------------------
   3️⃣ VERIFY OTP + SET PASSWORD
--------------------------------------------------- */
router.post('/verify-otp', async (req, res) => {
  try {
    const { employeeId, phone, otp, password } = req.body;
    const formattedId = employeeId.trim().toUpperCase();

    if (!otp || !password) {
      return res.status(400).json({ message: 'OTP & password required' });
    }

    const [rows] = await mysqlPool.query(
      `SELECT * FROM otp_verifications
       WHERE phone_number = ? AND otp_code = ?
       ORDER BY created_at DESC LIMIT 1`,
      [phone, otp]
    );

    if (rows.length === 0) {
      return res.status(400).json({ message: 'Invalid OTP' });
    }

    if (new Date(rows[0].expires_at) < new Date()) {
      return res.status(400).json({ message: 'OTP expired' });
    }

    const hashedPassword = await bcrypt.hash(password, 10); // ✅ HASH

    await mysqlPool.query(
      'UPDATE users SET password = ?, is_registered = 1 WHERE id = ?',
      [hashedPassword, formattedId]
    );

    res.json({ message: 'Account created successfully' });
  } catch (err) {
    console.error('❌ verify-otp error:', err);
    res.status(500).json({ message: 'Server error' });
  }
});

/* ---------------------------------------------------
   4️⃣ LOGIN WITH EMPLOYEE ID + PASSWORD
--------------------------------------------------- */
router.post('/login', async (req, res) => {
  try {
    const { employeeId, password } = req.body;
    const formattedId = employeeId.trim().toUpperCase();

    const [rows] = await mysqlPool.query(
      'SELECT id, name, password, is_admin FROM users WHERE id = ?',
      [formattedId]
    );

    if (rows.length === 0) {
      return res.status(404).json({ message: 'User not found' });
    }

    // ✅ CORRECT bcrypt comparison
    const isMatch = await bcrypt.compare(password, rows[0].password);
    if (!isMatch) {
      return res.status(401).json({ message: 'Invalid password' });
    }

    const token = jwt.sign(
      { id: rows[0].id, isAdmin: rows[0].is_admin },
      process.env.JWT_SECRET,
      { expiresIn: '8h' }
    );

    res.json({
      token,
      user: {
        id: rows[0].id,
        name: rows[0].name,
        is_admin: rows[0].is_admin,
      },
    });
  } catch (err) {
    console.error('❌ login error:', err);
    res.status(500).json({ message: 'Server error' });
  }
});

module.exports = router;
