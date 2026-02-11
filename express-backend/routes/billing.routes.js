const express = require("express");
const router = express.Router();
const { getDB } = require("../db");

/**
 * ======================================
 * GET /api/billing
 * ======================================
 * ?date=YYYY-MM-DD
 * ?from=YYYY-MM-DD&to=YYYY-MM-DD
 */
router.get("/", async (req, res) => {
  const { date, from, to } = req.query;

  if (!date && !(from && to)) {
    return res.status(400).json({
      success: false,
      message: "Provide either date OR from & to"
    });
  }

  try {
    const db = getDB();

    const condition = date
      ? "bill_date = ?"
      : "bill_date BETWEEN ? AND ?";

    const params = date ? [date] : [from, to];

    const [rows] = await db.query(
      `
      SELECT
        COUNT(*) AS totalCoupons,
        SUM(price) AS totalAmount
      FROM billing
      WHERE ${condition}
      `,
      params
    );

    res.json({
      success: true,
      period: date || { from, to },
      totalCoupons: rows[0]?.totalCoupons || 0,
      totalAmount: rows[0]?.totalAmount || 0
    });

  } catch (err) {
    console.error("❌ Billing error:", err);
    res.status(500).json({
      success: false,
      error: err.message
    });
  }
});

module.exports = router;
