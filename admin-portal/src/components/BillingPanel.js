import React, { useEffect, useState } from "react";
import axios from "axios";
import "../styles/billing.css";

export default function BillingPanel() {
  const today = new Date().toISOString().split("T")[0];

  const [from, setFrom] = useState(today);
  const [to, setTo] = useState(today);
  const [loading, setLoading] = useState(false);

  const [billing, setBilling] = useState({
    totalCoupons: 0,
    totalAmount: 0
  });

  const fetchBilling = async () => {
    setLoading(true);
    try {
      const res = await axios.get(
        `http://localhost:3001/api/billing?from=${from}&to=${to}`
      );

      if (res.data.success) {
        setBilling({
          totalCoupons: res.data.totalCoupons,
          totalAmount: res.data.totalAmount
        });
      }
    } catch (err) {
      console.error("Billing fetch failed", err);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchBilling();
  }, []);

  return (
    <div className="billing-container">
      <h2>💳 Billing Summary</h2>

      {/* DATE FILTER */}
      <div className="billing-filters">
        <div>
          <label>From</label>
          <input
            type="date"
            value={from}
            onChange={(e) => setFrom(e.target.value)}
          />
        </div>

        <div>
          <label>To</label>
          <input
            type="date"
            value={to}
            onChange={(e) => setTo(e.target.value)}
          />
        </div>

        <button onClick={fetchBilling}>Get Billing</button>
      </div>

      {/* RESULT */}
      <div className="billing-cards">
        <div className="billing-card">
          <h3>Total Coupons Used</h3>
          <p>{billing.totalCoupons}</p>
        </div>

        <div className="billing-card">
          <h3>Total Amount</h3>
          <p>₹ {billing.totalAmount}</p>
        </div>
      </div>

      {loading && <p className="loading">Loading billing data...</p>}
    </div>
  );
}
