const express = require("express");
const router = express.Router();
const db = require("../db");

/* ================= FOOD MENU ================= */

router.post("/food", async (req, res) => {
  const { menu_date, items } = req.body;

  try {
    await db.query(
      "INSERT INTO food_menu (menu_date, items) VALUES (?, ?)",
      [menu_date, JSON.stringify(items)]
    );
    res.json({ success: true });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.get("/food", async (req, res) => {
  const { date } = req.query;

  const [rows] = await db.query(
    "SELECT items FROM food_menu WHERE menu_date = ?",
    [date]
  );

  if (!rows.length) return res.json({ items: [] });

  res.json({ items: JSON.parse(rows[0].items) });
});

/* ================= FRUIT MENU ================= */

router.post("/fruit", async (req, res) => {
  const { menu_date, fruits } = req.body;

  try {
    await db.query(
      "INSERT INTO fruit_menu (menu_date, fruits) VALUES (?, ?)",
      [menu_date, JSON.stringify(fruits)]
    );
    res.json({ success: true });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.get("/fruit", async (req, res) => {
  const { date } = req.query;

  const [rows] = await db.query(
    "SELECT fruits FROM fruit_menu WHERE menu_date = ?",
    [date]
  );

  if (!rows.length) return res.json({ items: [] });

  res.json({ items: JSON.parse(rows[0].fruits) });
});

/* ================= SNACKS MENU ================= */

router.post("/snacks", async (req, res) => {
  const { menu_date, session, items } = req.body;

  try {
    await db.query(
      "INSERT INTO snacks_menu (menu_date, session, items) VALUES (?, ?, ?)",
      [menu_date, session, JSON.stringify(items)]
    );
    res.json({ success: true });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.get("/snacks", async (req, res) => {
  const [rows] = await db.query(
    "SELECT * FROM snacks_menu ORDER BY menu_date DESC"
  );
  res.json(rows);
});

/* ======= ADD THIS PART (🔥 IMPORTANT) ======= */

router.get("/snacks-by-time", async (req, res) => {
  const { date, session } = req.query;

  try {
    const [rows] = await db.query(
      "SELECT items FROM snacks_menu WHERE menu_date = ? AND session = ?",
      [date, session]
    );

    if (!rows.length) {
      return res.json({ items: [] });
    }

    res.json({ items: JSON.parse(rows[0].items) });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

/* ============================================ */

module.exports = router;
