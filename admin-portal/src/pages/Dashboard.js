import React, { useState } from "react";
import Navbar from "../components/Navbar";
import DashboardTabs from "../components/DashboardTabs";
import MenuManager from "../components/MenuManager";
// import OrdersManager from "../components/OrdersManager"; (later)

export default function Dashboard() {
  const [activeTab, setActiveTab] = useState("menu");

  const handleLogout = () => {
    localStorage.removeItem("adminToken");
    window.location.href = "/";
  };

  return (
    <>
      <Navbar onLogout={handleLogout} />

      <div className="dashboard-container">
        <h1>Admin Dashboard</h1>

        <DashboardTabs
          activeTab={activeTab}
          setActiveTab={setActiveTab}
        />

        {/* CONTENT AREA */}
        {activeTab === "menu" && <MenuManager />}

        {activeTab === "orders" && (
          <p style={{ padding: 20 }}>Orders coming soon</p>
        )}
      </div>
    </>
  );
}
