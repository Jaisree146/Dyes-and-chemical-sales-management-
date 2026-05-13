import { useState, useEffect } from 'react';

export default function Dashboard() {
  const [stats, setStats] = useState(null);
  const [loading, setLoading] = useState(true);

  const fetchStats = () => {
    fetch('/api/admin/detailed-stats')
      .then(res => res.json())
      .then(data => {
        setStats(data);
        setLoading(false);
      })
      .catch(err => {
        console.error(err);
        setLoading(false);
      });
  };

  useEffect(() => {
    fetchStats();
    const interval = setInterval(fetchStats, 30000); // Update every 30s
    return () => clearInterval(interval);
  }, []);

  const handleDownloadReport = () => {
    window.location.href = '/api/admin/report';
  };

  if (loading) return (
    <div className="flex items-center justify-center h-64">
      <div className="animate-spin rounded-full h-12 w-12 border-b-2 border-red-600"></div>
    </div>
  );

  if (!stats) return <div className="text-red-500">Failed to load dashboard data.</div>;

  const maxSales = Math.max(...stats.salesTrend.map(s => s.total), 1);

  return (
    <div className="space-y-8 animate-in fade-in duration-700">
      <div className="flex justify-between items-center bg-white p-6 rounded-2xl shadow-sm border border-red-50/50">
        <div>
          <h2 className="text-3xl font-bold text-gray-800">Business Overview</h2>
          <p className="text-gray-500 text-sm mt-1">Real-time performance metrics</p>
        </div>
        <button 
          onClick={handleDownloadReport}
          className="bg-red-600 hover:bg-red-700 text-white px-6 py-2.5 rounded-xl font-semibold flex items-center gap-2 transition shadow-lg shadow-red-200"
        >
          <span>📥</span> Download Full Report
        </button>
      </div>

      {/* Metric Cards */}
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-6">
        <div className="bg-gradient-to-br from-white to-red-50/30 p-6 rounded-2xl shadow-sm border border-red-100/50 group hover:scale-[1.02] transition-transform duration-300">
          <div className="text-red-500 font-bold mb-1 flex items-center gap-2">
            <span className="text-xl">💰</span> Revenue
          </div>
          <div className="text-3xl font-black text-gray-800 tracking-tight">₹{stats.summary.revenue.toLocaleString()}</div>
          <p className="text-xs text-gray-400 mt-2">Lifetime total earnings</p>
        </div>

        <div className="bg-gradient-to-br from-white to-orange-50/30 p-6 rounded-2xl shadow-sm border border-orange-100/50 group hover:scale-[1.02] transition-transform duration-300">
          <div className="text-orange-500 font-bold mb-1 flex items-center gap-2">
            <span className="text-xl">📊</span> Orders
          </div>
          <div className="text-3xl font-black text-gray-800 tracking-tight">{stats.summary.orders}</div>
          <p className="text-xs text-gray-400 mt-2">Total successful transactions</p>
        </div>

        <div className="bg-gradient-to-br from-white to-blue-50/30 p-6 rounded-2xl shadow-sm border border-blue-100/50 group hover:scale-[1.02] transition-transform duration-300">
          <div className="text-blue-500 font-bold mb-1 flex items-center gap-2">
            <span className="text-xl">👥</span> Customers
          </div>
          <div className="text-3xl font-black text-gray-800 tracking-tight">{stats.summary.customers}</div>
          <p className="text-xs text-gray-400 mt-2">Enrolled active clients</p>
        </div>

        <div className={`p-6 rounded-2xl shadow-sm border group hover:scale-[1.02] transition-transform duration-300 ${
          stats.summary.lowStockCount > 0 
          ? 'bg-gradient-to-br from-red-50 to-red-100 border-red-200' 
          : 'bg-white border-green-100'
        }`}>
          <div className={`${stats.summary.lowStockCount > 0 ? 'text-red-600' : 'text-green-600'} font-bold mb-1 flex items-center gap-2`}>
            <span className="text-xl">⚠️</span> Stock Alerts
          </div>
          <div className="text-3xl font-black text-gray-800 tracking-tight">{stats.summary.lowStockCount}</div>
          <p className="text-xs text-gray-500 mt-2">Items below reorder level</p>
        </div>
      </div>

      <div className="grid grid-cols-1 lg:grid-cols-2 gap-8">
        {/* Sales Trend Chart */}
        <div className="bg-white p-8 rounded-3xl shadow-sm border border-gray-100">
          <h3 className="text-xl font-bold mb-8 flex items-center gap-2">
            <span className="p-2 bg-indigo-50 rounded-lg text-indigo-600">📈</span> Sales Trend
          </h3>
          <div className="h-64 flex items-end gap-4 px-4 overflow-x-auto">
            {stats.salesTrend.map((item, idx) => (
              <div key={idx} className="flex-1 flex flex-col items-center group min-w-[50px]">
                <div className="relative w-full flex flex-col items-center">
                  <div className="opacity-0 group-hover:opacity-100 absolute -top-8 bg-gray-800 text-white text-[10px] px-2 py-1 rounded transition-opacity whitespace-nowrap z-10">
                    ₹{item.total.toLocaleString()}
                  </div>
                  <div 
                    className="w-8 bg-gradient-to-t from-red-600 to-red-400 rounded-t-lg transition-all duration-500 hover:from-red-500"
                    style={{ height: `${(item.total / maxSales) * 180 + 10}px` }}
                  ></div>
                </div>
                <span className="text-[10px] text-gray-400 mt-3 font-medium uppercase">{item.month}</span>
              </div>
            ))}
          </div>
        </div>

        {/* Low Stock Alerts */}
        <div className="bg-white p-8 rounded-3xl shadow-sm border border-gray-100">
          <h3 className="text-xl font-bold mb-6 flex items-center gap-2">
            <span className="p-2 bg-red-50 rounded-lg text-red-600">🚨</span> Low Stock Inventory
          </h3>
          <div className="space-y-4">
            {stats.lowStock.length > 0 ? stats.lowStock.map((item, idx) => (
              <div key={idx} className="flex items-center justify-between p-4 bg-gray-50 rounded-2xl hover:bg-red-50 transition border border-transparent hover:border-red-100">
                <div>
                  <div className="font-bold text-gray-800">{item.name}</div>
                  <div className="text-xs text-gray-500">Threshold: {item.reorder_level} {item.unit}</div>
                </div>
                <div className="text-right">
                  <div className="text-red-600 font-black text-lg">{item.stock_quantity}</div>
                  <div className="text-[10px] text-red-400 font-bold uppercase tracking-widest">{item.unit} LEFT</div>
                </div>
              </div>
            )) : (
              <div className="text-center py-12 text-gray-400 italic">
                All inventory levels are healthy ✨
              </div>
            )}
          </div>
        </div>
      </div>

      {/* Top Customers Section */}
      <div className="bg-white p-8 rounded-3xl shadow-sm border border-gray-100">
        <h3 className="text-xl font-bold mb-6 flex items-center gap-2">
          <span className="p-2 bg-yellow-50 rounded-lg text-yellow-600">⭐</span> Top Performance Tier Customers
        </h3>
        <div className="grid grid-cols-1 md:grid-cols-5 gap-4">
          {stats.topCustomers.map((c, i) => (
            <div key={i} className="text-center p-6 bg-gradient-to-b from-gray-50 to-white rounded-2xl border border-gray-100 shadow-sm hover:shadow-md transition">
              <div className="w-12 h-12 bg-white rounded-full shadow-inner flex items-center justify-center mx-auto mb-3 border border-gray-50">
                <span className="text-xl">👤</span>
              </div>
              <div className="font-bold text-gray-800 truncate">{c.name}</div>
              <div className="text-red-600 font-bold text-sm mt-1">₹{c.total_spent.toLocaleString()}</div>
              <div className="text-[9px] text-gray-400 mt-2 uppercase tracking-wide">Total Contribution</div>
            </div>
          ))}
        </div>
      </div>
    </div>
  );
}
