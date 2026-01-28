const express = require('express');
const router = express.Router();
const mysql = require('mysql2/promise'); // or your DB library
const bcrypt = require('bcrypt'); // if you hash passwords

console.log("✅ auth.routes.js loaded");

// Create a MySQL pool
const pool = mysql.createPool({
  host: 'localhost',
  user: 'root',
  password: 'your_mysql_password',
  database: 'your_database_name',
});

// POST /login
router.post('/login', async (req, res) => {
  try {
    const { email, password } = req.body;
    if (!email || !password) {
      return res.status(400).json({ message: 'Missing email or password' });
    }

    const [rows] = await pool.query('SELECT * FROM users WHERE email = ?', [email]);
    if (rows.length === 0) {
      return res.status(401).json({ message: 'Invalid credentials' });
    }

    const user = rows[0];

    // If passwords are hashed
    // const validPassword = await bcrypt.compare(password, user.password);
    const validPassword = password === user.password; // use this if plain text

    if (!validPassword) {
      return res.status(401).json({ message: 'Invalid credentials' });
    }

    res.json({ message: 'Login successful', user });
  } catch (err) {
    console.error(err);
    res.status(500).json({ message: 'Server error' });
  }
});

module.exports = router;

