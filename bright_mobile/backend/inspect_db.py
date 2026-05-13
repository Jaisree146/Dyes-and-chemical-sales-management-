import mysql.connector
import os
from dotenv import load_dotenv

load_dotenv()

def check_db():
    conn = mysql.connector.connect(
        host=os.getenv('DB_HOST', 'localhost'),
        user=os.getenv('DB_USER', 'root'),
        password=os.getenv('DB_PASSWORD', 'password'),
        database=os.getenv('DB_NAME', 'bright_traders')
    )
    cursor = conn.cursor(dictionary=True)
    
    print("--- ORDERS ---")
    cursor.execute("SELECT id, total_amount, status FROM orders")
    rows = cursor.fetchall()
    for r in rows:
        print(f"Order #{r['id']}: Amount {r['total_amount']}, Status: {r['status']}")
    
    print("\n--- REVENUE CALCULATION TEST ---")
    cursor.execute("SELECT SUM(total_amount) as s FROM orders WHERE status IN ('Confirmed', 'Shipped', 'Delivered', 'Approved')")
    rev = cursor.fetchone()['s']
    print(f"Calculated Revenue: {rev}")
    
    print("\n--- PAYMENTS ---")
    cursor.execute("SELECT id, order_id, amount, status FROM payments")
    rows = cursor.fetchall()
    for r in rows:
        print(f"Payment #{r['id']}: Order {r['order_id']}, Amount {r['amount']}, Status: {r['status']}")
    print("\n--- SALES ---")
    try:
        cursor.execute("SELECT * FROM sales")
        rows = cursor.fetchall()
        print(f"Total Sales Records FOUND: {len(rows)}")
        for r in rows:
            print(f"Sale Record: Order {r['order_id']}, Amount {r['amount']}, Date {r['sale_date']}")
    except Exception as e:
        print(f"Error checking sales table: {e}")

    cursor.close()
    conn.close()

if __name__ == '__main__':
    check_db()
