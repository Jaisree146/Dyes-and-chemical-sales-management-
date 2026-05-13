import mysql.connector
import os
from dotenv import load_dotenv

load_dotenv()

def create_sales_table():
    conn = mysql.connector.connect(
        host=os.getenv('DB_HOST', 'localhost'),
        user=os.getenv('DB_USER', 'root'),
        password=os.getenv('DB_PASSWORD', 'password'),
        database=os.getenv('DB_NAME', 'bright_traders')
    )
    cursor = conn.cursor()
    cursor.execute("""
        CREATE TABLE IF NOT EXISTS sales (
            id INT AUTO_INCREMENT PRIMARY KEY,
            order_id INT,
            amount DECIMAL(10, 2),
            customer_id INT,
            sale_date DATETIME DEFAULT CURRENT_TIMESTAMP,
            FOREIGN KEY (order_id) REFERENCES orders(id),
            FOREIGN KEY (customer_id) REFERENCES users(id)
        )
    """)
    conn.commit()
    cursor.close()
    conn.close()
    print("Sales table created/verified.")

if __name__ == '__main__':
    create_sales_table()
