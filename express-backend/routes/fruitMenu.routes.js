const express = require('express');
const router = express.Router();
const db = require('../db');

console.log("✅ fruitMenu.routes.js loaded");

// Simple test route
router.get('/fruit-menu', (req, res) => {
  res.json({ message: '✅ GET fruit-menu working' });
});

module.exports = router; // ✅ Must export 'router'
