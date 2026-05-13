import { useState, useEffect } from 'react';

export default function CustomersManager() {
  const [customers, setCustomers] = useState([]);
  const [loading, setLoading] = useState(true);
  const [selectedCustomer, setSelectedCustomer] = useState(null);
  const [customerOrders, setCustomerOrders] = useState([]);

  useEffect(() => {
    fetchCustomers();
  }, []);

  const fetchCustomers = async () => {
    try {
      const res = await fetch('/api/customers');
      const data = await res.json();
      setCustomers(Array.isArray(data) ? data : []);
    } catch (err) {
      console.error(err);
    } finally {
      setLoading(false);
    }
  };

  const fetchCustomerOrders = async (customerId) => {
    try {
        const res = await fetch(`/api/customers/${customerId}/orders`);
        const data = await res.json();
        setCustomerOrders(Array.isArray(data) ? data : []);
    } catch (err) { console.error(err); }
  };

  if (loading) return <div>Loading Customers...</div>;

  return (
    <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
      {/* Customer List */}
      <div className="bg-white rounded-lg shadow-sm border border-gray-200">
        <h2 className="text-xl font-bold p-4 border-b">Registered Customers</h2>
        <div className="divide-y divide-gray-100">
            {customers.map(customer => (
                <div 
                    key={customer.id} 
                    onClick={() => {
                        setSelectedCustomer(customer);
                        fetchCustomerOrders(customer.id);
                    }}
                    className={`p-4 cursor-pointer hover:bg-gray-50 flex justify-between items-center ${selectedCustomer?.id === customer.id ? 'bg-blue-50 border-l-4 border-blue-500' : ''}`}
                >
                    <div>
                        <div className="font-semibold text-gray-800">{customer.name}</div>
                        <div className="text-sm text-gray-500">{customer.email}</div>
                    </div>
                    <div className="text-right text-xs text-gray-400">
                        Orders: {customer.orderCount || 0}
                    </div>
                </div>
            ))}
        </div>
      </div>

      {/* Customer Details & Orders */}
      <div className="bg-white rounded-lg shadow-sm border border-gray-200 p-6">
        {selectedCustomer ? (
            <>
                <div className="mb-6">
                    <h2 className="text-2xl font-bold text-gray-800 mb-1">{selectedCustomer.name}</h2>
                    <div className="text-gray-500 text-sm">{selectedCustomer.email}</div>
                    <div className="mt-4 grid grid-cols-2 gap-4 text-sm">
                        <div>
                            <span className="block text-gray-500">Phone</span>
                            <span className="font-medium">{selectedCustomer.phone}</span>
                        </div>
                        <div>
                            <span className="block text-gray-500">Address</span>
                            <span className="font-medium">{selectedCustomer.address}</span>
                        </div>
                        <div>
                             <span className="block text-gray-500">Joined</span>
                             <span className="font-medium">{selectedCustomer.created_at ? new Date(selectedCustomer.created_at).toLocaleDateString() : 'N/A'}</span>
                        </div>
                         <div>
                             <span className="block text-gray-500">Total Spent</span>
                             <span className="font-medium text-green-600">${selectedCustomer.totalSpent}</span>
                        </div>
                    </div>
                </div>

                <h3 className="font-bold text-lg mb-3 border-b pb-2">Order History</h3>
                <div className="space-y-3 max-h-96 overflow-y-auto">
                    {customerOrders.length > 0 ? customerOrders.map(order => (
                        <div key={order.id} className="border rounded p-3 text-sm">
                            <div className="flex justify-between font-medium">
                                <span>Order #{order.id}</span>
                                <span>${order.total_amount}</span>
                            </div>
                            <div className="flex justify-between mt-1 text-xs text-gray-500">
                                <span>{new Date(order.created_at).toLocaleDateString()}</span>
                                <span className={`px-2 py-0.5 rounded-full ${
                                    order.status === 'Approved' ? 'bg-green-100 text-green-800' : 
                                    order.status === 'Processing' ? 'bg-yellow-100 text-yellow-800' : 'bg-gray-100'
                                }`}>{order.status}</span>
                            </div>
                        </div>
                    )) : <p className="text-gray-500 text-sm">No orders found for this customer.</p>}
                </div>
            </>
        ) : (
            <div className="h-full flex flex-col items-center justify-center text-gray-400">
                <span className="text-4xl mb-2">👤</span>
                <p>Select a customer to view details</p>
            </div>
        )}
      </div>
    </div>
  );
}
