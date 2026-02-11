import React, { useState, useEffect } from "react";
import "./MenuManager.css";

export default function MenuManager() {
  const today = new Date().toISOString().split("T")[0];

  const [date, setDate] = useState(today);
  const [type, setType] = useState("lunch"); // lunch | fruit | snacks
  const [items, setItems] = useState("");
  const [mode, setMode] = useState("set"); // set | view
  const [loading, setLoading] = useState(false);

  const fetchMenu = async () => {
    setLoading(true);

    const res = await fetch(
      `/api/menu/get?date=${date}&type=${type}`
    );
    const data = await res.json();

    setItems((data.items || []).join("\n"));
    setLoading(false);
  };

  const saveMenu = async () => {
    await fetch("/api/menu/update", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        date,
        lunchType: type, // lunch | fruit | snacks
        items,
      }),
    });

    alert("Menu saved successfully");
  };

  useEffect(() => {
    if (mode === "view") fetchMenu();
  }, [mode, date, type]);

  return (
    <div className="menu-card">
      <div className="menu-header">
        <h2>🍽️ Menu Management</h2>

        <div className="menu-toggle">
          <button
            className={mode === "set" ? "active" : ""}
            onClick={() => setMode("set")}
          >
            Set Menu
          </button>
          <button
            className={mode === "view" ? "active" : ""}
            onClick={() => setMode("view")}
          >
            View Menu
          </button>
        </div>
      </div>

      <div className="menu-form">
        <label>
          Date
          <input
            type="date"
            value={date}
            onChange={(e) => setDate(e.target.value)}
          />
        </label>

        <label>
          Menu Type
          <select
            value={type}
            onChange={(e) => setType(e.target.value)}
          >
            <option value="lunch">Lunch</option>
            <option value="fruit">Fruit</option>   {/* ✅ ADDED */}
            <option value="snacks">Snacks</option>
          </select>
        </label>

        <label>
          Menu Items
          {type === "snacks" && (
            <small>Format: Item - Price</small>
          )}
          <textarea
            rows="6"
            value={items}
            onChange={(e) => setItems(e.target.value)}
            placeholder={
              type === "snacks"
                ? "Samosa - 20\nTea - 10"
                : type === "fruit"
                ? "Apple\nBanana\nPapaya"
                : "Rice\nDal\nSabzi"
            }
          />
        </label>

        {mode === "set" && (
          <button className="save-btn" onClick={saveMenu}>
            Save Menu
          </button>
        )}

        {mode === "view" && loading && <p>Loading...</p>}
      </div>
    </div>
  );
}
