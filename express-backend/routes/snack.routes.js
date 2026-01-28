// snack.routes.js
router.get('/snack-orders', async (req, res) => {
  const [rows] = await db.query("SELECT * FROM snack_orders");
  res.json(rows);
});

router.put('/snack-orders/:id', async (req, res) => {
  const { id } = req.params;
  const { status } = req.body;
  await db.query("UPDATE snack_orders SET status = ? WHERE id = ?", [status, id]);
  res.json({ success: true });
});

router.delete('/snack-orders/:id', async (req, res) => {
  const { id } = req.params;
  await db.query("DELETE FROM snack_orders WHERE id = ?", [id]);
  res.json({ success: true });
});
