# BrewLedger macOS App

BrewLedger is a modern, premium macOS desktop client designed for managing cafe/restaurant operations, inventory, cashier shifts, and sales reports. Built natively using SwiftUI and the MVVM architecture, it integrates seamlessly with the BrewLedger Spring Boot backend to support multi-role operational workflows.

---

## 🚀 Key Features

BrewLedger implements **Role-Based Access Control (RBAC)**, tailoring the sidebar menu and available features to the logged-in user's role:

### 1. ☕ Point of Sale (POS) & Checkout (Kasir)
- **Shift Requirement**: POS checkout is disabled unless a cashier shift is opened by management.
- **Cart Management**: Add items, search product catalog, filter by categories, and apply discounts with notes.
- **Dine-In & Take-Away**: Require table selection for dine-in transactions.
- **Payment Processing**: Validation of cashier cash receipts with automatic change calculation.
- **Receipt Preview**: Visual receipt modal after checkout with print or export controls.

### 2. 📋 Cashier Shift Management (Management)
- **Control Shifts**: Open and close shifts for cashiers or warehouse staff.
- **Audit Trails**: Track expected cash vs. actual cash collected and alert on discrepancies.

### 3. 📦 Warehouse & Inventory Workspace (Gudang)
- **Real-Time Inventory**: View stock status, package sizes, and unit values.
- **Low Stock Alerts**: Automatically highlight ingredients under safe thresholds.
- **Stock Movement Log**: Audit trail of every addition, subtraction, or correction.
- **Stock Requests**: Submit stock addition or correction requests for management approval.

### 4. ⚖️ Approval Inbox (Management)
- **Task-Based Inbox**: Approve or reject stock requests and purchase orders.
- **Self-Processing Block**: Users cannot approve/reject their own requests.

### 5. 📊 Reports & Insights (Management)
- **Visual Trends**: Charts showing sales trends and bestseller products.
- **Financial Statistics**: Overview of gross sales, discounts, tax, and net sales.
- **Inventory Valuation**: Current total asset value of stored stock.
- **Export**: Export report logs into CSV format.

### 6. 🪑 Table Layout (Kasir & Management)
- **Real-Time Statuses**: Track tables through states (`AVAILABLE`, `OCCUPIED`, `RESERVED`, `CLEANING`).
- **Interactive Map**: Quick links from Dine-In orders to active tables.

---

## 🛠 Tech Stack & Architecture

- **Core**: macOS SDK (SwiftUI)
- **Design Pattern**: MVVM (Model-View-ViewModel) + Service-Repository pattern
- **Network Interface**: Combine / Async-Await based REST API client with JWT authentication and Heartbeat polling.
- **State Management**: `@StateObject` and `@EnvironmentObject` for shared session and network state.

---

## 💻 Local Setup & Installation

### Prerequisites
- macOS Sonoma or later
- Xcode 15.0 or later

### Steps
1. **Clone the Repository**:
   ```bash
   git clone https://github.com/Bapakardhie93/BrewLedger-macos.git
   cd BrewLedger-macos
   ```
2. **Open in Xcode**:
   Double click `BrewLedger.xcodeproj` or open via terminal:
   ```bash
   open BrewLedger.xcodeproj
   ```
3. **Configure Backend API URL**:
   Ensure the API endpoint configuration in the `NetworkClient.swift` file points to your running backend (usually `http://localhost:8080`).
4. **Build and Run**:
   Press `Cmd + R` in Xcode to build and run the app.

---

## 📝 Commit Notes / Log of Implemented Changes

The repository includes the implementation of:
- **POS Checkout & Cart Engine**: Native macOS catalog grid and payment validation.
- **Shift Management Controls**: Restrict/allow cashier workspace.
- **Warehouse & Inventory Module**: Quick stock request form, movements log.
- **Approval Inbox**: Multi-tab inbox layout with validation checks.
- **Interactive Reports Dashboard**: Sales and inventory valuation metrics with export features.
- **Table Grid Management**: Table statuses view.
- **Heartbeat Connection Tracker**: Automatic session check.
