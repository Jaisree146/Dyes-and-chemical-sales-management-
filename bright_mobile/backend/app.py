

import os
import random
import smtplib
from io import BytesIO
from email.mime.text import MIMEText
from email.mime.multipart import MIMEMultipart

import cv2
import numpy as np
import pandas as pd
import mysql.connector
import torch
import torch.nn as nn

from flask import Flask, request, jsonify
from flask_cors import CORS
from PIL import Image
from sklearn.cluster import KMeans
from dotenv import load_dotenv
from mysql.connector import Error
from flask import send_from_directory, make_response
from reportlab.lib.pagesizes import letter
from reportlab.pdfgen import canvas


# ==========================================================
# CONFIGURATION
# ==========================================================
load_dotenv()

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
MODEL_PATH = os.getenv("MODEL_PATH", os.path.join(BASE_DIR, "final_dye_model.pth"))
CSV_PATH = os.getenv("CSV_PATH", os.path.join(BASE_DIR, "industrial_dye_dataset.csv"))

app = Flask(__name__)
CORS(app)
app.config["MAX_CONTENT_LENGTH"] = 10 * 1024 * 1024

otp_store = {}


# ==========================================================
# DATABASE
# ==========================================================
def get_db_connection():
    try:
        return mysql.connector.connect(
            host=os.getenv('DB_HOST', 'localhost'),
            user=os.getenv('DB_USER', 'root'),
            password=os.getenv('DB_PASSWORD', 'password'),
            database=os.getenv('DB_NAME', 'bright_traders')
        )
    except Error as e:
        print("DB Error:", e)
        return None


# ==========================================================
# LOAD ML MODEL (PyTorch)
# ==========================================================
print("Loading PyTorch ML model...")

checkpoint = torch.load(MODEL_PATH, map_location="cpu", weights_only=False)

DYE_NAMES = checkpoint["dye_names"]       # list of 36 dye names
SCALER_MEAN = np.array(checkpoint["scaler_mean"])
SCALER_SCALE = np.array(checkpoint["scaler_scale"])

# Reconstruct the neural network architecture
class DyeNet(nn.Module):
    def __init__(self, input_size, hidden1, hidden2, output_size):
        super().__init__()
        self.net = nn.Sequential(
            nn.Linear(input_size, hidden1),
            nn.ReLU(),
            nn.Linear(hidden1, hidden2),
            nn.ReLU(),
            nn.Linear(hidden2, output_size),
        )

    def forward(self, x):
        return self.net(x)


torch_model = DyeNet(3, 32, 64, len(DYE_NAMES))
torch_model.load_state_dict(checkpoint["model_state_dict"])
torch_model.eval()

# Load dye dataset for LAB lookup
dye_df = pd.read_csv(CSV_PATH)

print(f"ML model loaded — {len(DYE_NAMES)} dyes, dataset has {len(dye_df)} rows.")


# ==========================================================
# EMAIL OTP
# ==========================================================
def send_email_otp(email, otp):
    try:
        sender = os.getenv("EMAIL_SENDER")
        password = os.getenv("EMAIL_PASSWORD")

        msg = MIMEMultipart()
        msg["From"] = sender
        msg["To"] = email
        msg["Subject"] = "Bright Traders OTP Verification"
        msg.attach(MIMEText(f"Your OTP is: {otp}", "plain"))

        server = smtplib.SMTP("smtp.gmail.com", 587)
        server.starttls()
        server.login(sender, password)
        server.sendmail(sender, email, msg.as_string())
        server.quit()
    except Exception as e:
        print("Email Error:", e)


# ==========================================================
# SIMPLE RGB MATCHING
# ==========================================================
def get_dominant_colors(image_bytes, k=3):
    nparr = np.frombuffer(image_bytes, np.uint8)
    img = cv2.imdecode(nparr, cv2.IMREAD_COLOR)
    img = cv2.cvtColor(img, cv2.COLOR_BGR2RGB)
    img = cv2.resize(img, (100, 100))

    img_flat = img.reshape((-1, 3))
    kmeans = KMeans(n_clusters=k, n_init=10)
    kmeans.fit(img_flat)

    colors = kmeans.cluster_centers_.astype(int)
    labels = kmeans.labels_
    counts = np.bincount(labels)
    proportions = counts / len(labels)

    results = []
    for i in range(k):
        results.append({
            'rgb': colors[i].tolist(),
            'proportion': float(proportions[i])
        })

    results.sort(key=lambda x: x['proportion'], reverse=True)
    return results


def hex_to_rgb(hex_color):
    if not hex_color:
        return [0, 0, 0]
    hex_color = hex_color.replace('#', '')
    return [int(hex_color[i:i+2], 16) for i in (0, 2, 4)]


def color_distance(rgb1, rgb2):
    return np.sqrt(np.sum((np.array(rgb1) - np.array(rgb2)) ** 2))


# ==========================================================
# ADVANCED ML HELPERS
# ==========================================================
def extract_dominant_rgb(image_bytes):
    img = Image.open(BytesIO(image_bytes)).convert("RGB")
    img = img.resize((100, 100))
    pixels = np.array(img).reshape(-1, 3)

    kmeans = KMeans(n_clusters=3, n_init=10, random_state=42)
    kmeans.fit(pixels)

    dominant_idx = np.argmax(np.bincount(kmeans.labels_))
    return kmeans.cluster_centers_[dominant_idx].astype(int).tolist()


def rgb_to_lab(r, g, b):
    def linear(c):
        c /= 255
        return c/12.92 if c <= 0.04045 else ((c+0.055)/1.055)**2.4

    rl, gl, bl = linear(r), linear(g), linear(b)

    x = rl*0.4124 + gl*0.3576 + bl*0.1805
    y = rl*0.2126 + gl*0.7152 + bl*0.0722
    z = rl*0.0193 + gl*0.1192 + bl*0.9505

    x /= 0.95047
    z /= 1.08883

    def f(t):
        return t**(1/3) if t > 0.008856 else (7.787*t + 16/116)

    L = 116*f(y) - 16
    a = 500*(f(x) - f(y))
    b_val = 200*(f(y) - f(z))

    return [round(L,2), round(a,2), round(b_val,2)]


def delta_e(lab1, lab2):
    """CIE76 Delta E between two LAB colors."""
    return float(np.sqrt(sum((a - b)**2 for a, b in zip(lab1, lab2))))


def get_dye_lab(dye_name):
    """Look up the LAB values for a dye from the dataset."""
    row = dye_df[dye_df["dye_name"] == dye_name]
    if row.empty:
        return None
    r = row.iloc[0]
    return [float(r["L"]), float(r["a"]), float(r["b"])]


def predict_dye(lab):
    """
    Use the PyTorch model to predict the best dye name for given LAB values.
    Returns (predicted_dye_name, all_probabilities).
    """
    # Standardize input
    scaled = (np.array(lab) - SCALER_MEAN) / SCALER_SCALE
    inp = torch.tensor(scaled, dtype=torch.float32).unsqueeze(0)

    with torch.no_grad():
        logits = torch_model(inp)
        probs = torch.softmax(logits, dim=1).squeeze().numpy()

    best_idx = int(np.argmax(probs))
    return DYE_NAMES[best_idx], probs


def find_best_match(target_lab):
    """
    Find the single dye from the dataset with the smallest ΔE to target_lab.
    """
    best_name = None
    best_de = float("inf")
    for _, row in dye_df.iterrows():
        dye_lab = [float(row["L"]), float(row["a"]), float(row["b"])]
        de = delta_e(target_lab, dye_lab)
        if de < best_de:
            best_de = de
            best_name = row["dye_name"]
    return best_name, round(best_de, 4)


def find_best_mix(target_lab, exclude_dye=None):
    """
    Try all pairs of dyes in the dataset and find the best 2-dye mix
    (linear interpolation in LAB space) that minimises ΔE.
    Returns (dye1, dye2, ratio1, ratio2, mix_delta_e).
    """
    best = None
    n = len(dye_df)
    for i in range(n):
        for j in range(i + 1, n):
            lab1 = [float(dye_df.iloc[i]["L"]), float(dye_df.iloc[i]["a"]), float(dye_df.iloc[i]["b"])]
            lab2 = [float(dye_df.iloc[j]["L"]), float(dye_df.iloc[j]["a"]), float(dye_df.iloc[j]["b"])]

            # Try 11 ratio steps: 0%, 10%, ..., 100%
            for step in range(11):
                ratio = step / 10.0
                mixed = [lab1[k] * ratio + lab2[k] * (1 - ratio) for k in range(3)]
                de = delta_e(target_lab, mixed)
                if best is None or de < best["delta_e"]:
                    best = {
                        "dye1": dye_df.iloc[i]["dye_name"],
                        "dye2": dye_df.iloc[j]["dye_name"],
                        "ratio1": round(ratio, 2),
                        "ratio2": round(1 - ratio, 2),
                        "delta_e": round(de, 4),
                    }
    return best


def build_recommendation(lab):
    """
    Build the full structured recommendation response:
    {
      "lab": [L, a, b],
      "ml_prediction": "color_name",
      "best_match": { "dye": ..., "delta_e": ... },
      "final_result": { "type": "single"/"mix", ... }
    }
    """
    # 1. ML prediction
    ml_dye, _ = predict_dye(lab)

    # 2. Best single match (by ΔE across the whole dataset)
    best_dye, best_de = find_best_match(lab)

    # 3. Decision: if single dye ΔE < 5 → use single, else try mix
    SINGLE_THRESHOLD = 5.0

    if best_de <= SINGLE_THRESHOLD:
        final_result = {
            "type": "single",
            "dye": best_dye,
            "delta_e": best_de,
        }
    else:
        mix = find_best_mix(lab)
        if mix and mix["delta_e"] < best_de:
            final_result = {
                "type": "mix",
                "dye1": mix["dye1"],
                "dye2": mix["dye2"],
                "ratio1": mix["ratio1"],
                "ratio2": mix["ratio2"],
                "delta_e": mix["delta_e"],
            }
        else:
            # Even mix didn't help — fall back to best single
            final_result = {
                "type": "single",
                "dye": best_dye,
                "delta_e": best_de,
            }

    return {
        "lab": [round(lab[0], 2), round(lab[1], 2), round(lab[2], 2)],
        "ml_prediction": ml_dye,
        "best_match": {
            "dye": best_dye,
            "delta_e": best_de,
        },
        "final_result": final_result,
    }


# ==========================================================
# ROUTES
# ==========================================================

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
FRONTEND_FOLDER = os.path.abspath(
    os.path.join(BASE_DIR, "../../manager_frontend/dist")
)

@app.route('/')
def serve():
    return send_from_directory(FRONTEND_FOLDER, "index.html")

@app.route('/<path:path>')
def static_proxy(path):
    # Important: Do not serve index.html for missing /api routes
    # This prevents the frontend from trying to parse HTML as JSON if an API call fails
    if path.startswith('api/'):
        return jsonify({'error': 'Not Found'}), 404

    file_path = os.path.join(FRONTEND_FOLDER, path)

    if os.path.exists(file_path):
        return send_from_directory(FRONTEND_FOLDER, path)
    else:
        return send_from_directory(FRONTEND_FOLDER, "index.html")


# ---------------- AUTH ----------------

@app.route('/api/auth/register', methods=['POST'])
def register():
    data = request.json
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    
    try:
        # Assign role based on email if needed (admins/owners)
        role = 'owner' if data.get('email') == 'admin@brighttraders.com' else 'customer'
        
        cursor.execute("""
            INSERT INTO users (name, email, password, phone, address, role)
            VALUES (%s, %s, %s, %s, %s, %s)
        """, (data.get('name'), data.get('email'), data.get('password'), data.get('phone'), data.get('address'), role))
        conn.commit()
    except Exception as e:
        cursor.close()
        conn.close()
        return jsonify({'error': 'Email already exists or invalid data'}), 400
        
    cursor.close()
    conn.close()
    return jsonify({'message': 'Registration successful'})


@app.route('/api/auth/login', methods=['POST'])
def login():
    data = request.json
    conn = get_db_connection()
    if not conn:
        return jsonify({'error': 'Database connection failed'}), 500
    cursor = conn.cursor(dictionary=True)

    cursor.execute("""
        SELECT id,name,email,role FROM users
        WHERE email=%s AND password=%s
    """, (data['email'], data['password']))

    user = cursor.fetchone()
    cursor.close()
    conn.close()

    if not user:
        return jsonify({'error': 'Invalid credentials'}), 401

    return jsonify({'user': user})


@app.route('/api/auth/login-otp', methods=['POST'])
def login_otp():
    data = request.json
    conn = get_db_connection()
    if not conn:
        return jsonify({'error': 'Database connection failed'}), 500
    cursor = conn.cursor(dictionary=True)

    cursor.execute("""
        SELECT id,name,email,role FROM users
        WHERE email=%s AND password=%s
    """, (data['email'], data['password']))

    user = cursor.fetchone()
    if not user:
        return jsonify({'error': 'Invalid credentials'}), 401

    otp = str(random.randint(100000, 999999))
    otp_store[data['email']] = otp
    print(f"\n{'='*50}")
    print(f"OTP for {data['email']}: {otp}")
    print(f"{'='*50}\n")
    send_email_otp(data['email'], otp)

    cursor.close()
    conn.close()
    return jsonify({'message': 'OTP sent'})


@app.route('/api/auth/send-otp', methods=['POST'])
def send_otp():
    email = request.json['email']
    otp = str(random.randint(100000, 999999))
    otp_store[email] = otp
    print(f"\n{'='*50}")
    print(f"OTP for {email}: {otp}")
    print(f"{'='*50}\n")
    send_email_otp(email, otp)
    return jsonify({'message': 'OTP sent'})


@app.route('/api/auth/verify-otp', methods=['POST'])
def verify_otp():
    data = request.json
    if otp_store.get(data['email']) != data['otp']:
        return jsonify({'error': 'Invalid OTP'}), 400

    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    cursor.execute("SELECT id,name,email,role FROM users WHERE email=%s", (data['email'],))
    user = cursor.fetchone()
    cursor.close()
    conn.close()

    return jsonify({'user': user})


# ---------------- PRODUCTS ----------------
@app.route('/api/products', methods=['GET', 'POST'])
def get_products():
    if request.method == 'POST':
        data = request.json
        conn = get_db_connection()
        cursor = conn.cursor()
        
        cursor.execute("""
            INSERT INTO products (name, description, price, category_id, color_hex, unit, stock_quantity)
            VALUES (%s, %s, %s, %s, %s, %s, %s)
        """, (
            data.get('name'),
            data.get('description'),
            data.get('price'),
            data.get('category_id'),
            data.get('color_hex'),
            data.get('unit'),
            data.get('stock_quantity')
        ))
        
        conn.commit()
        cursor.close()
        conn.close()
        
        return jsonify({'message': 'Product added successfully'})

    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)

    cursor.execute("""
        SELECT p.*, c.name as category_name
        FROM products p
        LEFT JOIN categories c ON p.category_id = c.id
    """)

    rows = cursor.fetchall()

    products = []
    for p in rows:
        # Convert HEX to ARGB integer for Flutter
        hex_color = p.get("color_hex") or "#CCCCCC"
        hex_color = hex_color.replace("#", "")
        argb_color = int("FF" + hex_color, 16)

        products.append({
            "id": p["id"],
            "name": p["name"],
            "description": p["description"] or "",
            "price": float(p["price"]),   # VERY IMPORTANT
            "category": p.get("category_name") or "Uncategorized",
            "color": argb_color,
            "unit": p.get("unit") or "kg",
            "stockQuantity": int(p.get("stock_quantity") or 0)
        })

    cursor.close()
    conn.close()

    return jsonify(products)

@app.route('/api/products/<int:product_id>/stock', methods=['PUT'])
def update_stock(product_id):
    new_stock = request.json.get('stockQuantity')
    conn = get_db_connection()
    cursor = conn.cursor()
    cursor.execute("UPDATE products SET stock_quantity=%s WHERE id=%s",
                   (new_stock, product_id))
    conn.commit()
    cursor.close()
    conn.close()
    return jsonify({'message': 'Stock updated successfully'})


# ---------------- ORDERS ----------------
@app.route('/api/orders', methods=['POST'])
def create_order():
    data = request.json

    conn = get_db_connection()
    cursor = conn.cursor()

    # 1️⃣ Insert into orders table first
    cursor.execute("""
        INSERT INTO orders (user_id, total_amount)
        VALUES (%s, %s)
    """, (data['user_id'], data['total_amount']))

    order_id = cursor.lastrowid  # Now we get order_id

    # 2️⃣ Insert each item into order_items
    for item in data['items']:
        cursor.execute("""
            INSERT INTO order_items (order_id, product_id, quantity, price_at_time)
            VALUES (%s, %s, %s, %s)
        """, (
            order_id,
            item['id'],
            item['quantity'],
            item['price']
        ))

    conn.commit()
    cursor.close()
    conn.close()

    return jsonify({
        'message': 'Order created successfully',
        'order_id': order_id
    })


@app.route('/api/orders', methods=['GET'])
def get_orders():
    user_id = request.args.get('user_id')

    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)

    if not user_id:
        # Admin view → get all orders
        cursor.execute("""
            SELECT o.*, u.name as customerName, u.email as customerEmail
            FROM orders o
            JOIN users u ON o.user_id = u.id
            ORDER BY o.created_at DESC
        """)
    else:
        # Customer view → only own orders
        cursor.execute("""
            SELECT * FROM orders
            WHERE user_id=%s
            ORDER BY created_at DESC
        """, (user_id,))

    orders = cursor.fetchall()

    for order in orders:
        if 'customerName' not in order:
            order['customerName'] = "You" 
        order['date'] = order.get('created_at')
        
        # fetch items
        cursor.execute("""
            SELECT oi.*, p.name as productName 
            FROM order_items oi
            JOIN products p ON oi.product_id = p.id
            WHERE oi.order_id=%s
        """, (order['id'],))
        order['items'] = cursor.fetchall()
        
        # fix decimal format
        order['total_amount'] = float(order['total_amount'])
        for item in order['items']:
            item['price_at_time'] = float(item['price_at_time'])

    cursor.close()
    conn.close()

    return jsonify(orders)


@app.route('/api/orders/<int:order_id>/status', methods=['PUT'])
def update_order_status(order_id):
    status = request.json.get('status')
    if not status:
        return jsonify({'error': 'Status is required'}), 400
        
    conn = get_db_connection()
    cursor = conn.cursor()
    cursor.execute("UPDATE orders SET status=%s WHERE id=%s", (status, order_id))
    conn.commit()
    cursor.close()
    conn.close()
    
    return jsonify({'message': 'Order updated successfully'})


@app.route('/api/orders/<int:order_id>/pay', methods=['POST'])
def pay_order(order_id):
    data = request.json
    amount = data.get('amount')
    method = data.get('method', 'UPI')
    reference = f"TRX-{random.randint(100000, 999999)}"

    conn = get_db_connection()
    cursor = conn.cursor()

    try:
        # Create payment record
        cursor.execute("""
            INSERT INTO payments (order_id, amount, payment_method, transaction_reference, status)
            VALUES (%s, %s, %s, %s, 'Completed')
        """, (order_id, amount, method, reference))

        # Update order status to 'Confirmed'
        cursor.execute("UPDATE orders SET status='Confirmed' WHERE id=%s", (order_id,))

        # Add to sales table (creating log)
        cursor.execute("""
            INSERT INTO sales (order_id, amount, customer_id)
            SELECT o.id, o.total_amount, o.user_id 
            FROM orders o WHERE o.id = %s
        """, (order_id,))

        conn.commit()
        return jsonify({
            'message': 'Payment successful',
            'transaction_reference': reference
        })
    except Exception as e:
        conn.rollback()
        return jsonify({'error': str(e)}), 500
    finally:
        cursor.close()
        conn.close()


@app.route('/api/orders/<int:order_id>/invoice', methods=['GET'])
def generate_invoice(order_id):
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)

    # 1. Fetch Order
    cursor.execute("""
        SELECT o.*, u.name as customerName, u.email as customerEmail, u.address as customerAddress
        FROM orders o
        JOIN users u ON o.user_id = u.id
        WHERE o.id = %s
    """, (order_id,))
    order = cursor.fetchone()

    if not order:
        cursor.close()
        conn.close()
        return jsonify({'error': 'Order not found'}), 404

    # 2. Fetch Items
    cursor.execute("""
        SELECT oi.*, p.name as productName 
        FROM order_items oi
        JOIN products p ON oi.product_id = p.id
        WHERE oi.order_id = %s
    """, (order_id,))
    items = cursor.fetchall()

    cursor.close()
    conn.close()

    # 3. Generate PDF
    buffer = BytesIO()
    c = canvas.Canvas(buffer, pagesize=letter)
    width, height = letter

    # Header
    c.setFont("Helvetica-Bold", 24)
    c.drawString(50, height - 50, "BRIGHT TRADERS")
    c.setFont("Helvetica", 10)
    c.drawString(50, height - 65, "Quality Dye & Chemical Distributors")
    c.drawString(50, height - 78, "Contact: +91 9876543210 | info@brighttraders.com")

    c.line(50, height - 90, width - 50, height - 90)

    # Invoice Info
    c.setFont("Helvetica-Bold", 14)
    c.drawString(50, height - 120, f"INVOICE: #INV-{order['id']}")
    c.setFont("Helvetica", 12)
    c.drawString(width - 200, height - 120, f"Date: {order['created_at'].strftime('%Y-%m-%d')}")

    # Customer Info
    c.setFont("Helvetica-Bold", 12)
    c.drawString(50, height - 150, "Billed To:")
    c.setFont("Helvetica", 11)
    c.drawString(50, height - 165, order['customerName'])
    c.drawString(50, height - 178, order['customerEmail'])

    # Safely handle multiline address
    address_lines = (order['customerAddress'] or "N/A").split('\n')
    y_post = 191
    for line in address_lines[:3]:
        c.drawString(50, height - y_post, line)
        y_post += 13

    # Table Header
    y = height - 250
    c.setFont("Helvetica-Bold", 11)
    c.drawString(50, y, "Product Name")
    c.drawString(300, y, "Qty")
    c.drawString(380, y, "Price")
    c.drawString(480, y, "Subtotal")
    c.line(50, y - 5, width - 50, y - 5)

    # Items
    y -= 25
    c.setFont("Helvetica", 11)
    for item in items:
        if y < 100: # Simple pagination check
            c.showPage()
            y = height - 50

        c.drawString(50, y, item['productName'][:40])
        c.drawString(300, y, str(item['quantity']))
        c.drawString(380, y, f"INR {float(item['price_at_time']):.2f}")
        subtotal = float(item['quantity']) * float(item['price_at_time'])
        c.drawString(480, y, f"INR {subtotal:.2f}")
        y -= 20

    # Total
    c.line(50, y, width - 50, y)
    y -= 25
    c.setFont("Helvetica-Bold", 14)
    c.drawString(380, y, "TOTAL AMOUNT:")
    c.drawString(480, y, f"INR {float(order['total_amount']):.2f}")

    # Footer
    c.setFont("Helvetica-Oblique", 10)
    c.drawCentredString(width/2, 50, "Thank you for shopping with Bright Traders!")

    c.save()
    buffer.seek(0)

    # 4. Return PDF
    response = make_response(buffer.getvalue())
    response.headers['Content-Type'] = 'application/pdf'
    response.headers['Content-Disposition'] = f'attachment; filename=invoice_{order_id}.pdf'
    return response

@app.route('/api/admin/stats', methods=['GET'])
def get_admin_stats():
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    
    cursor.execute("SELECT COUNT(*) as c FROM orders")
    total_orders = cursor.fetchone()['c']

    cursor.execute("SELECT COUNT(*) as c FROM orders WHERE status IN ('Confirmed', 'Shipped', 'Delivered')")
    active_orders = cursor.fetchone()['c']
    
    cursor.execute("SELECT SUM(total_amount) as s FROM orders WHERE status IN ('Confirmed', 'Shipped', 'Delivered', 'Approved')")
    rev = cursor.fetchone()['s']
    revenue = float(rev) if rev else 0.0
    
    cursor.execute("SELECT COUNT(*) as c FROM users WHERE role='customer'")
    customers = cursor.fetchone()['c']
    
    # Low stock items
    cursor.execute("SELECT COUNT(*) as c FROM products WHERE stock_quantity <= reorder_level")
    low_stock = cursor.fetchone()['c']
    
    cursor.close()
    conn.close()
    
    return jsonify({
        'totalOrders': total_orders,
        'activeOrders': active_orders,
        'revenue': revenue,
        'totalCustomers': customers,
        'lowStockCount': low_stock
    })

@app.route('/api/admin/detailed-stats', methods=['GET'])
def get_detailed_stats():
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    
    # 1. Summary already done by /api/admin/stats, but we'll include it or just fetch here
    cursor.execute("SELECT SUM(total_amount) as s, COUNT(*) as c FROM orders WHERE status != 'Cancelled'")
    stats = cursor.fetchone()
    total_revenue = float(stats['s'] or 0)
    total_orders = stats['c']
    
    cursor.execute("SELECT COUNT(*) as c FROM users WHERE role='customer'")
    total_customers = cursor.fetchone()['c']
    
    # 2. Sales Trend (Last 7 months)
    cursor.execute("""
        SELECT DATE_FORMAT(created_at, '%b %Y') as month, SUM(total_amount) as total
        FROM orders
        WHERE status != 'Cancelled'
        GROUP BY month
        ORDER BY MIN(created_at) DESC
        LIMIT 7
    """)
    sales_trend = cursor.fetchall()
    sales_trend.reverse() # Chronological
    for s in sales_trend:
        s['total'] = float(s['total'])

    # 3. Low Stock Alerts
    cursor.execute("""
        SELECT name, stock_quantity, reorder_level, unit 
        FROM products 
        WHERE stock_quantity <= reorder_level
        ORDER BY stock_quantity ASC
        LIMIT 5
    """)
    low_stock_products = cursor.fetchall()

    # 4. Top Customers
    cursor.execute("""
        SELECT u.name, SUM(o.total_amount) as total_spent
        FROM users u
        JOIN orders o ON u.id = o.user_id
        GROUP BY u.id
        ORDER BY total_spent DESC
        LIMIT 5
    """)
    top_customers = cursor.fetchall()
    for c in top_customers:
        c['total_spent'] = float(c['total_spent'])

    cursor.close()
    conn.close()
    
    return jsonify({
        'summary': {
            'revenue': total_revenue,
            'orders': total_orders,
            'customers': total_customers,
            'lowStockCount': len(low_stock_products)
        },
        'salesTrend': sales_trend,
        'lowStock': low_stock_products,
        'topCustomers': top_customers
    })

@app.route('/api/admin/report', methods=['GET'])
def download_admin_report():
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)

    # Fetch stats
    cursor.execute("SELECT SUM(total_amount) as s, COUNT(*) as c FROM orders WHERE status != 'Cancelled'")
    stats = cursor.fetchone()
    total_revenue = float(stats['s'] or 0)
    total_orders = stats['c']

    cursor.execute("SELECT COUNT(*) as c FROM users WHERE role='customer'")
    total_customers = cursor.fetchone()['c']

    # Fetch low stock items
    cursor.execute("SELECT name, stock_quantity, unit FROM products WHERE stock_quantity <= reorder_level")
    low_stock = cursor.fetchall()

    cursor.close()
    conn.close()

    # Generate PDF
    buffer = BytesIO()
    c = canvas.Canvas(buffer, pagesize=letter)
    width, height = letter

    # Header
    c.setFont("Helvetica-Bold", 24)
    c.drawString(50, height - 50, "BRIGHT TRADERS - BUSINESS REPORT")
    c.setFont("Helvetica", 10)
    c.drawString(50, height - 65, f"Generated on: {pd.Timestamp.now().strftime('%Y-%m-%d %H:%M:%S')}")
    c.line(50, height - 80, width - 50, height - 80)

    # Summary Section
    c.setFont("Helvetica-Bold", 16)
    c.drawString(50, height - 110, "Summary Metrics")
    c.setFont("Helvetica", 12)
    c.drawString(70, height - 135, f"Total Revenue: INR {total_revenue:,.2f}")
    c.drawString(70, height - 155, f"Total Orders: {total_orders}")
    c.drawString(70, height - 175, f"Total Customers: {total_customers}")

    # Low Stock Alerts
    y = height - 220
    c.setFont("Helvetica-Bold", 16)
    c.drawString(50, y, "Inventory Alerts (Low Stock)")
    y -= 25
    c.setFont("Helvetica-Bold", 11)
    c.drawString(70, y, "Product Name")
    c.drawString(350, y, "Current Stock")
    c.line(70, y - 5, width - 70, y - 5)
    
    y -= 20
    c.setFont("Helvetica", 11)
    if not low_stock:
        c.drawString(70, y, "All products are well-stocked.")
    else:
        for item in low_stock:
            c.drawString(70, y, item['name'])
            c.drawString(350, y, f"{item['stock_quantity']} {item['unit']}")
            y -= 20
            if y < 100:
                c.showPage()
                y = height - 50

    c.save()
    buffer.seek(0)

    response = make_response(buffer.getvalue())
    response.headers['Content-Type'] = 'application/pdf'
    response.headers['Content-Disposition'] = 'attachment; filename=business_report.pdf'
    return response


@app.route('/api/customers', methods=['GET'])
def get_customers():
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    
    cursor.execute("""
        SELECT u.id, u.name, u.email, u.phone, u.address, u.created_at as joinDate,
               COUNT(o.id) as totalOrders, SUM(o.total_amount) as totalSpent
        FROM users u
        LEFT JOIN orders o ON u.id = o.user_id
        WHERE u.role != 'manager' AND u.role != 'owner'
        GROUP BY u.id
    """)
    customers = cursor.fetchall()
    
    for c in customers:
        if c['totalSpent'] is None:
            c['totalSpent'] = 0.0
        c['totalSpent'] = float(c['totalSpent'])
        
    cursor.close()
    conn.close()
    
    return jsonify(customers)

@app.route('/api/customers/<int:customer_id>/orders', methods=['GET'])
def get_customer_orders(customer_id):
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    
    cursor.execute("SELECT * FROM orders WHERE user_id=%s ORDER BY created_at DESC", (customer_id,))
    orders = cursor.fetchall()
    
    for order in orders:
        order['date'] = order.get('created_at')
        order['total_amount'] = float(order['total_amount'])
    
    cursor.close()
    conn.close()
    return jsonify(orders)
# ---------------- MESSAGING ----------------
@app.route('/api/messages', methods=['POST'])
def send_message():
    data = request.json
    sender_id = data.get('sender_id')
    content = data.get('content')
    is_from_admin = data.get('is_from_admin', False)

    if not sender_id or not content:
        return jsonify({'error': 'sender_id and content are required'}), 400

    conn = get_db_connection()
    cursor = conn.cursor()
    cursor.execute("""
        INSERT INTO messages (sender_id, content, is_from_admin)
        VALUES (%s, %s, %s)
    """, (sender_id, content, is_from_admin))
    conn.commit()
    cursor.close()
    conn.close()

    return jsonify({'message': 'Message sent'})

@app.route('/api/messages/customer/<int:user_id>', methods=['GET'])
def get_customer_messages(user_id):
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    cursor.execute("""
        SELECT * FROM messages
        WHERE sender_id = %s
        ORDER BY created_at ASC
    """, (user_id,))
    messages = cursor.fetchall()
    
    # Format date strings for easier parsing in frontend
    for msg in messages:
        msg['created_at'] = msg['created_at'].isoformat() if msg['created_at'] else None
        
    cursor.close()
    conn.close()
    return jsonify(messages)

@app.route('/api/messages/admin/chats', methods=['GET'])
def get_admin_chats():
    """List of all customers who have sent messages."""
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    cursor.execute("""
        SELECT DISTINCT u.id, u.name, u.email,
               (SELECT content FROM messages WHERE sender_id = u.id ORDER BY created_at DESC LIMIT 1) as last_message,
               (SELECT created_at FROM messages WHERE sender_id = u.id ORDER BY created_at DESC LIMIT 1) as last_time
        FROM users u
        JOIN messages m ON u.id = m.sender_id
        ORDER BY last_time DESC
    """)
    chats = cursor.fetchall()
    
    for chat in chats:
        chat['last_time'] = chat['last_time'].isoformat() if chat['last_time'] else None
        
    cursor.close()
    conn.close()
    return jsonify(chats)


# ---------------- ML: Accept LAB values directly from Flutter ----------------
@app.route('/api/ml/recommend-lab', methods=['POST'])
def recommend_from_lab():
    """Accept LAB values directly (Flutter extracts them locally)."""
    data = request.json
    if not data or 'L' not in data or 'a' not in data or 'b' not in data:
        return jsonify({'error': 'Missing L, a, b values in request body'}), 400

    try:
        lab = [float(data['L']), float(data['a']), float(data['b'])]
    except (ValueError, TypeError):
        return jsonify({'error': 'L, a, b must be numeric values'}), 400

    try:
        result = build_recommendation(lab)
        return jsonify(result)
    except Exception as e:
        print(f"ML Error: {e}")
        return jsonify({'error': f'ML prediction failed: {str(e)}'}), 500


# ---------------- ML: Accept image upload (fallback) ----------------
@app.route('/api/recommend', methods=['POST'])
def recommend_dyes():
    """Extract color from uploaded image, convert to LAB, then predict."""
    if 'image' not in request.files:
        return jsonify({'error': 'No image file provided'}), 400

    try:
        image_bytes = request.files['image'].read()
        rgb = extract_dominant_rgb(image_bytes)
        lab = rgb_to_lab(*rgb)
        result = build_recommendation(lab)
        return jsonify(result)
    except Exception as e:
        print(f"ML Error: {e}")
        return jsonify({'error': f'ML prediction failed: {str(e)}'}), 500


# ==========================================================
# START SERVER
# ==========================================================
if __name__ == '__main__':
    # threaded=True allows simultaneous connections from desktop and mobile
    app.run(host='0.0.0.0', port=5000, debug=False, threaded=True)