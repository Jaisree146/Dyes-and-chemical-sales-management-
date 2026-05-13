import { useState, useEffect } from 'react';
import ProductsManager from './components/ProductsManager';
import Dashboard from './components/Dashboard';
import OrdersManager from './components/OrdersManager';
import CustomersManager from './components/CustomersManager';
import MessagingManager from './components/MessagingManager';

export default function App() {
  const [activeTab, setActiveTab] = useState('dashboard');
  const [msgCount, setMsgCount] = useState(0);

  useEffect(() => {
    const checkMessages = () => {
      fetch('/api/messages/admin/chats')
        .then(res => res.json())
        .then(data => {
          if (data.length > msgCount) {
             // New chat arrived!
             new Notification('Bright Traders Support', {
               body: `New message from ${data[0].name}: ${data[0].last_message}`,
               icon: 'https://cdn-icons-png.flaticon.com/512/3652/3652267.png'
             });
          }
          setMsgCount(data.length);
        })
        .catch(() => {});
    };
    // Request permission for notifications if not granted
    if (Notification.permission === 'default') {
      Notification.requestPermission();
    }
    checkMessages();
    const interval = setInterval(checkMessages, 10000);
    return () => clearInterval(interval);
  }, [msgCount]);
  
  return (
    <div className="flex h-screen bg-gradient-to-br from-gray-50 via-red-50 to-gray-100">
      {/* Sidebar */}
      <aside className="w-72 bg-gradient-to-b from-red-600 to-red-700 text-white flex flex-col shadow-2xl">
        {/* Header */}
        <div className="p-8 border-b border-red-500/30">
          <div className="flex items-center gap-3 mb-2">
            <div className="w-12 h-12 bg-white/10 backdrop-blur-sm rounded-xl flex items-center justify-center">
              <span className="text-3xl">💎</span>
            </div>
            <div>
              <h1 className="text-2xl font-bold tracking-tight">FluxManager</h1>
              <p className="text-red-200 text-xs">Bright Traders</p>
            </div>
          </div>
        </div>
        
        {/* Navigation */}
        <nav className="flex-1 px-4 py-6 space-y-2 overflow-y-auto">
          <button 
            onClick={() => setActiveTab('dashboard')}
            className={`group w-full text-left px-5 py-3.5 rounded-xl flex items-center gap-3 font-medium transition-all duration-300 ${
              activeTab === 'dashboard' 
                ? 'bg-white text-red-600 shadow-lg shadow-red-900/20 scale-105' 
                : 'hover:bg-white/10 text-red-100 hover:translate-x-1'
            }`}
          >
            <span className={`text-xl ${activeTab === 'dashboard' ? 'animate-pulse' : ''}`}>📊</span>
            <span>Dashboard</span>
          </button>
          
          <button 
            onClick={() => setActiveTab('products')}
            className={`group w-full text-left px-5 py-3.5 rounded-xl flex items-center gap-3 font-medium transition-all duration-300 ${
              activeTab === 'products' 
                ? 'bg-white text-red-600 shadow-lg shadow-red-900/20 scale-105' 
                : 'hover:bg-white/10 text-red-100 hover:translate-x-1'
            }`}
          >
            <span className="text-xl">📦</span>
            <span>Products</span>
          </button>
          
          <button 
            onClick={() => setActiveTab('orders')}
            className={`group w-full text-left px-5 py-3.5 rounded-xl flex items-center gap-3 font-medium transition-all duration-300 relative ${
              activeTab === 'orders' 
                ? 'bg-white text-red-600 shadow-lg shadow-red-900/20 scale-105' 
                : 'hover:bg-white/10 text-red-100 hover:translate-x-1'
            }`}
          >
            <span className="text-xl">🚚</span>
            <span>Orders</span>
            <span className="ml-auto bg-yellow-400 text-red-900 text-xs font-bold px-2 py-1 rounded-full animate-bounce">New</span>
          </button>
          
          <button 
            onClick={() => setActiveTab('customers')}
            className={`group w-full text-left px-5 py-3.5 rounded-xl flex items-center gap-3 font-medium transition-all duration-300 ${
              activeTab === 'customers' 
                ? 'bg-white text-red-600 shadow-lg shadow-red-900/20 scale-105' 
                : 'hover:bg-white/10 text-red-100 hover:translate-x-1'
            }`}
          >
            <span className="text-xl">👥</span>
            <span>Customers</span>
          </button>

          <button 
            onClick={() => setActiveTab('messages')}
            className={`group w-full text-left px-5 py-3.5 rounded-xl flex items-center gap-3 font-medium transition-all duration-300 ${
              activeTab === 'messages' 
                ? 'bg-white text-red-600 shadow-lg shadow-red-900/20 scale-105' 
                : 'hover:bg-white/10 text-red-100 hover:translate-x-1'
            }`}
          >
            <span className="text-xl">💬</span>
            <span>Support</span>
            {msgCount > 0 && (
              <span className="ml-auto bg-white text-red-600 text-[10px] font-bold px-2 py-0.5 rounded-full shadow-sm">
                {msgCount}
              </span>
            )}
          </button>
        </nav>
        
        {/* Footer */}
        <div className="p-6 border-t border-red-500/30 bg-red-800/30 backdrop-blur-sm">
          <div className="text-xs text-red-200 text-center">
            <p className="font-semibold">v1.0.2 • 2026</p>
            <p className="opacity-75">© Bright Traders</p>
          </div>
        </div>
      </aside>

      {/* Main Content */}
      <main className="flex-1 overflow-auto">
        <div className="container mx-auto p-8">
          <div className="bg-white/80 backdrop-blur-sm rounded-2xl shadow-xl border border-red-100 p-8 min-h-full">
            {activeTab === 'dashboard' && <Dashboard />}
            {activeTab === 'products' && <ProductsManager />}
            {activeTab === 'orders' && <OrdersManager />}
            {activeTab === 'customers' && <CustomersManager />}
            {activeTab === 'messages' && <MessagingManager />}
          </div>
        </div>
      </main>
    </div>
  );
}
