const metrics = [
  { label: "Sales today", value: "NPR 0.00", note: "No transactions connected yet" },
  { label: "Orders to process", value: "0", note: "Across all sales channels" },
  { label: "Inventory items", value: "0", note: "Shared warehouse stock" },
  { label: "Open imports", value: "0", note: "Purchase orders and shipments" }
];

const modules = [
  { title: "Online Store", detail: "Retail and wholesale orders, customers and storefront.", tag: "Sales division" },
  { title: "Trading", detail: "Suppliers, procurement, shipments and landed costs.", tag: "Import division" },
  { title: "Products & Inventory", detail: "Shared product catalog, stock movements and reservations.", tag: "Shared module" },
  { title: "Finance & Accounting", detail: "Double-entry ledger, receivables, payables and reports.", tag: "Shared module" }
];

export default function Home() {
  return (
    <main className="shell">
      <aside className="sidebar">
        <div className="brand">
          <div className="brand-mark">S</div>
          <div><strong>SANDUK</strong><span>BUSINESS HUB</span></div>
        </div>
        <div className="workspace-label">WORKSPACE</div>
        <nav>
          <a className="nav-item active" href="#overview">◫ <span>Overview</span></a>
          <a className="nav-item" href="#online-store">▣ <span>Online Store</span></a>
          <a className="nav-item" href="#trading">⇄ <span>Trading</span></a>
          <a className="nav-item" href="#products">◇ <span>Products & Inventory</span></a>
          <a className="nav-item" href="#sales">▤ <span>Sales & Orders</span></a>
          <a className="nav-item" href="#finance">＄ <span>Finance</span></a>
          <a className="nav-item" href="#reports">▥ <span>Reports</span></a>
        </nav>
        <div className="sidebar-bottom">
          <div className="avatar">SA</div>
          <div><strong>Sanduk Admin</strong><span>Setup required</span></div>
        </div>
      </aside>

      <section className="content" id="overview">
        <header className="topbar">
          <div><span className="eyebrow">CENTRAL MANAGEMENT</span><h1>Business overview</h1></div>
          <div className="top-actions"><span className="currency">NPR · CNY · USD</span><button className="profile">SA</button></div>
        </header>

        <section className="welcome">
          <div>
            <span className="eyebrow light">SANDUK BUSINESS HUB</span>
            <h2>One place to manage<br />both business divisions.</h2>
            <p>Shared inventory, connected operations and consolidated reporting.</p>
          </div>
          <div className="welcome-symbol">S</div>
        </section>

        <div className="section-heading"><div><h2>Business snapshot</h2><p>Live figures will appear after connecting your database and recording transactions.</p></div><span className="period">All divisions⌄</span></div>
        <section className="metrics">
          {metrics.map((metric) => (
            <article className="metric-card" key={metric.label}>
              <span>{metric.label}</span><strong>{metric.value}</strong><small>{metric.note}</small>
            </article>
          ))}
        </section>

        <div className="section-heading"><div><h2>Your business divisions</h2><p>Separate workflows, shared business infrastructure.</p></div></div>
        <section className="division-grid">
          <article className="division-card blue" id="online-store">
            <div className="division-icon">▣</div><span className="division-kicker">DIVISION 01</span>
            <h3>Sanduk Online Store</h3><p>Manage retail and wholesale sales across your website, social channels, Daraz and physical shop.</p>
            <div className="pill-row"><span>Retail</span><span>Wholesale</span><span>Orders</span></div>
            <a href="#sales">Explore sales module →</a>
          </article>
          <article className="division-card green" id="trading">
            <div className="division-icon">⇄</div><span className="division-kicker">DIVISION 02</span>
            <h3>Sanduk Trading</h3><p>Manage international suppliers, purchase orders, imports, shipment costs and landed cost.</p>
            <div className="pill-row"><span>Suppliers</span><span>Imports</span><span>Procurement</span></div>
            <a href="#products">Explore trading module →</a>
          </article>
        </section>

        <div className="section-heading"><div><h2>Core modules</h2><p>Initial navigation and product foundation.</p></div></div>
        <section className="module-grid">
          {modules.map((module) => <article className="module-card" key={module.title}><span>{module.tag}</span><h3>{module.title}</h3><p>{module.detail}</p></article>)}
        </section>
        <footer>Sanduk Business Hub · Foundation build · Version 0.1.0</footer>
      </section>
    </main>
  );
}
