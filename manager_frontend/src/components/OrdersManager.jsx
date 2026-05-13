import { useState, useEffect } from 'react';

export default function OrdersManager() {
  const [orders, setOrders] = useState([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    fetchOrders();
  }, []);

  const fetchOrders = async () => {
    try {
      const res = await fetch('/api/orders');
      const data = await res.json();
      setOrders(Array.isArray(data) ? data : []);
    } catch (err) {
      console.error(err);
    } finally {
      setLoading(false);
    }
  };

  const updateStatus = async (id, status) => {
    try {
        await fetch(`/api/orders/${id}/status`, {
            method: 'PUT',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ status })
        });
        fetchOrders(); // Refresh
    } catch (err) { console.error(err); }
  };

  if (loading) return <div>Loading Orders...</div>;

  return (
    <div>
      <h2 className="text-2xl font-bold mb-6 text-gray-800">Order Management</h2>
      <div className="space-y-4">
        {!Array.isArray(orders) ? <div className="text-red-500">Error loading orders.</div> : orders.map(order => (
          <div key={order.id} className="bg-white p-6 rounded-xl shadow-sm border border-gray-200">
            <div className="flex justify-between items-start mb-4">
              <div>
                <h3 className="font-bold text-lg">Order #{order.id}</h3>
                <div className="text-sm text-gray-500">
                  {order.date ? new Date(order.date).toLocaleString() : 'N/A'}
                </div>
                <div className="text-sm font-medium text-blue-600">{order.customerName || 'Unknown Customer'}</div>
              </div>
              <div className="text-right">
                <div className="text-xl font-bold">${order.total_amount}</div>
                <span className={`inline-block px-3 py-1 rounded-full text-xs font-semibold mt-1 ${
                  order.status === 'Processing' ? 'bg-yellow-100 text-yellow-800' :
                  order.status === 'Approved' ? 'bg-green-100 text-green-800' :
                  order.status === 'Rejected' ? 'bg-red-100 text-red-800' : 'bg-gray-100'
                }`}>
                  {order.status}
                </span>
              </div>
            </div>

            <div className="border-t border-gray-100 pt-4 mb-4">
              <h4 className="text-xs font-semibold text-gray-500 uppercase mb-2">Items</h4>
              <ul className="space-y-2">
                {order.items && order.items.map(item => (
                  <li key={item.id} className="flex justify-between text-sm">
                    <span>{item.productName} (x{item.quantity})</span>
                    <span>${item.price_at_time}</span>
                  </li>
                ))}
              </ul>
            </div>

            <div className="flex justify-end gap-3">
              {order.status === 'Processing' && (
                <>
                  <button 
                    onClick={() => updateStatus(order.id, 'Rejected')}
                    className="px-4 py-2 text-sm text-red-600 hover:bg-red-50 rounded border border-red-200"
                  >
                    Reject
                  </button>
                  <button 
                    onClick={() => updateStatus(order.id, 'Approved')}
                    className="px-4 py-2 text-sm text-white bg-green-600 hover:bg-green-700 rounded shadow-sm"
                  >
                    Approve Order
                  </button>
                </>
              )}
            </div>
          </div>
        ))}
        {orders.length === 0 && <div className="text-center text-gray-500 py-10">No orders found.</div>}
      </div>
    </div>
  );
}
