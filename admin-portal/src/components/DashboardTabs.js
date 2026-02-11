import React from "react";
import "../styles/Tabs.css";

export default function DashboardTabs({ activeTab, setActiveTab }) {
  return (
    <div className="tabs">
      <div
        className={`tab-card ${activeTab === "menu" ? "active" : ""}`}
        onClick={() => setActiveTab("menu")}
      >
        <div className="tab-icon">🍱</div>
        <span>Menu</span>
      </div>

      <div
        className={`tab-card ${activeTab === "orders" ? "active" : ""}`}
        onClick={() => setActiveTab("orders")}
      >
        <div className="tab-icon">📦</div>
        <span>Orders</span>
      </div>

      <div
        className={`tab-card ${activeTab === "billing" ? "active" : ""}`}
        onClick={() => setActiveTab("billing")}
      >
        <div className="tab-icon">💳</div>
        <span>Billing</span>
      </div>
    </div>
  );
}
