// routes/login.routes.js
const express = require('express');
const router = express.Router();
const bcrypt = require('bcrypt'); // for password hashing
const jwt = require('jsonwebtoken');
// const Users = require('../models/User'); // your Mongoose User model
require('dotenv').config();

// POST /api/login
router.post('/login', async (req, res) => {
  try {
    const { employeeId, password } = req.body;

    if (!employeeId || !password) {
      return res.status(400).json({ message: 'Missing employeeId or password' });
    }

    // Find user by employeeId
    const user = await Users.findOne({ employeeId });
    if (!user) {
      return res.status(404).json({ message: 'User not found' });
    }

    // Check password
    const isMatch = await bcrypt.compare(password, user.password);
    if (!isMatch) {
      return res.status(401).json({ message: 'Invalid password' });
    }

    // Generate JWT token
    const token = jwt.sign(
      { id: user._id, employeeId: user.employeeId, isAdmin: user.isAdmin },
      process.env.JWT_SECRET,
      { expiresIn: '8h' }
    );

    res.status(200).json({
      message: 'Login successful',
      token,
      user: {
        employeeId: user.employeeId,
        name: user.name,
        isAdmin: user.isAdmin
      }
    });
  } catch (err) {
    console.error('Login error:', err);
    res.status(500).json({ message: 'Server error' });
  }
});

// Add this below your login route in auth.routes.js
router.post('/register', async (req, res) => {
  const { employeeId, name, password, department, is_admin } = req.body;

  // Basic validation
  if (!employeeId || !name || !password) {
    return res.status(400).json({ message: "Please provide ID, Name, and Password" });
  }

  try {
    const formattedId = employeeId.trim().toUpperCase();

    // Check if user already exists
    const [existing] = await mysqlPool.query('SELECT id FROM users WHERE id = ?', [formattedId]);
    if (existing.length > 0) {
      return res.status(400).json({ message: "Employee ID already registered" });
    }

    // Insert into MySQL (matches your SQL dump structure)
    await mysqlPool.query(
      'INSERT INTO users (id, name, password, department, is_admin) VALUES (?, ?, ?, ?, ?)',
      [formattedId, name, password, department || 'General', is_admin || 0]
    );

    res.status(201).json({ message: "User registered successfully!" });
  } catch (err) {
    console.error("Registration Error:", err.message);
    res.status(500).json({ message: "Server error during registration" });
  }
});

module.exports = router;

