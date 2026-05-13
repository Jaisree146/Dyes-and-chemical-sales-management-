import { useState, useEffect } from 'react';

export default function ProductsManager() {
  const [products, setProducts] = useState([]);
  const [loading, setLoading] = useState(true);
  const [showAddModal, setShowAddModal] = useState(false);
  const [newProduct, setNewProduct] = useState({
    name: '',
    description: '',
    price: '',
    category_id: 1, // Default to first category
    color_hex: '#FFFFFF',
    unit: 'kg',
    stock_quantity: 100
  });

  useEffect(() => {
    fetchProducts();
  }, []);

  const fetchProducts = async () => {
    try {
      const res = await fetch('/api/products');
      const data = await res.json();
      setProducts(Array.isArray(data) ? data : []);
    } catch (err) {
      console.error(err);
    } finally {
      setLoading(false);
    }
  };

  const updateStock = async (id, newStock) => {
    try {
      await fetch(`/api/products/${id}/stock`, {
        method: 'PUT',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ stockQuantity: parseInt(newStock) })
      });
      fetchProducts(); // Refresh
    } catch (err) {
      alert('Failed to update stock');
    }
  };

  const handleCreateProduct = async (e) => {
    e.preventDefault();
    try {
      const res = await fetch('/api/products', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(newProduct)
      });
      if (res.ok) {
        setShowAddModal(false);
        fetchProducts();
        setNewProduct({
            name: '',
            description: '',
            price: '',
            category_id: 1, 
            color_hex: '#FFFFFF',
            unit: 'kg',
            stock_quantity: 100
        });
      } else {
        alert('Failed to create product');
      }
    } catch (err) {
      alert('Error creating product');
    }
  };

  if (loading) return <div className="p-8 text-center">Loading Products...</div>;

  return (
    <div className="p-6">
      <header className="flex justify-between items-center mb-6">
        <h1 className="text-2xl font-bold text-gray-800">Product Management</h1>
        <button 
          onClick={() => setShowAddModal(true)}
          className="bg-blue-600 text-white px-4 py-2 rounded shadow hover:bg-blue-700 transition"
        >
          + Add New Product
        </button>
      </header>

      <div className="overflow-x-auto bg-white rounded-lg shadow">
        <table className="min-w-full divide-y divide-gray-200">
          <thead className="bg-gray-50">
            <tr>
              <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Product</th>
              <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Category</th>
              <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Price</th>
              <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Stock</th>
              <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Actions</th>
            </tr>
          </thead>
          <tbody className="bg-white divide-y divide-gray-200">
            {Array.isArray(products) && products.map((product) => (
              <tr key={product.id}>
                <td className="px-6 py-4 whitespace-nowrap">
                  <div className="flex items-center">
                    <div 
                      className="h-8 w-8 rounded-full border border-gray-300 mr-3"
                      style={{ backgroundColor: '#' + (product.color ? product.color.toString(16).substring(2) : 'FFFFFF') }} 
                      title="Color Preview"
                    ></div>
                    <div className="text-sm font-medium text-gray-900">{product.name}</div>
                  </div>
                </td>
                <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-500">
                  {product.category || product.category_name}
                </td>
                <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-500">
                  ${product.price} / {product.unit}
                </td>
                <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-500">
                  <input 
                    type="number" 
                    className="w-20 border rounded px-2 py-1 text-right focus:outline-none focus:ring-2 focus:ring-blue-500"
                    defaultValue={product.stockQuantity || product.stock_quantity}
                    onBlur={(e) => updateStock(product.id, e.target.value)}
                  />
                </td>
                <td className="px-6 py-4 whitespace-nowrap text-right text-sm font-medium">
                  {/* Additional actions like Edit/Delete could go here */}
                  <span className="text-green-600 bg-green-100 px-2 py-1 rounded text-xs">Active</span>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      {showAddModal && (
        <div className="fixed inset-0 bg-black bg-opacity-50 flex items-center justify-center p-4">
          <div className="bg-white rounded-lg shadow-xl w-full max-w-lg p-6">
            <h2 className="text-xl font-bold mb-4">Add New Product</h2>
            <form onSubmit={handleCreateProduct}>
              <div className="grid grid-cols-2 gap-4 mb-4">
                <div>
                  <label className="block text-sm font-medium text-gray-700">Name</label>
                  <input type="text" required className="mt-1 block w-full border rounded p-2" 
                    value={newProduct.name} onChange={e => setNewProduct({...newProduct, name: e.target.value})} />
                </div>
                <div>
                  <label className="block text-sm font-medium text-gray-700">Price</label>
                  <input type="number" step="0.01" required className="mt-1 block w-full border rounded p-2" 
                    value={newProduct.price} onChange={e => setNewProduct({...newProduct, price: e.target.value})} />
                </div>
                <div>
                    <label className="block text-sm font-medium text-gray-700">Stock</label>
                    <input type="number" required className="mt-1 block w-full border rounded p-2" 
                        value={newProduct.stock_quantity} onChange={e => setNewProduct({...newProduct, stock_quantity: e.target.value})} />
                </div>
                <div>
                    <label className="block text-sm font-medium text-gray-700">Unit</label>
                    <select className="mt-1 block w-full border rounded p-2" 
                        value={newProduct.unit} onChange={e => setNewProduct({...newProduct, unit: e.target.value})}>
                        <option value="kg">kg</option>
                        <option value="L">Liter</option>
                        <option value="g">gram</option>
                        <option value="ml">ml</option>
                    </select>
                </div>
                <div>
                    <label className="block text-sm font-medium text-gray-700">Color (Hex)</label>
                    <div className="flex">
                        <input type="color" className="h-10 w-10 border p-0 mr-2" 
                            value={newProduct.color_hex} onChange={e => setNewProduct({...newProduct, color_hex: e.target.value})} />
                        <input type="text" className="mt-1 block w-full border rounded p-2" 
                            value={newProduct.color_hex} onChange={e => setNewProduct({...newProduct, color_hex: e.target.value})} />
                    </div>
                </div>
                <div>
                    <label className="block text-sm font-medium text-gray-700">Category ID</label>
                    <input type="number" required className="mt-1 block w-full border rounded p-2" 
                        value={newProduct.category_id} onChange={e => setNewProduct({...newProduct, category_id: e.target.value})} />
                </div>
              </div>
              <div className="mb-4">
                  <label className="block text-sm font-medium text-gray-700">Description</label>
                  <textarea className="mt-1 block w-full border rounded p-2" rows="3"
                    value={newProduct.description} onChange={e => setNewProduct({...newProduct, description: e.target.value})}></textarea>
              </div>
              <div className="flex justify-end gap-2">
                <button type="button" onClick={() => setShowAddModal(false)} className="bg-gray-200 px-4 py-2 rounded hover:bg-gray-300">Cancel</button>
                <button type="submit" className="bg-blue-600 text-white px-4 py-2 rounded hover:bg-blue-700">Save Product</button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}
