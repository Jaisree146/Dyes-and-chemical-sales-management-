import mysql.connector
import os
from dotenv import load_dotenv

load_dotenv()

def test():
    print("Testing connection...")
    try:
        conn = mysql.connector.connect(
            host=os.getenv('DB_HOST', 'localhost'),
            user=os.getenv('DB_USER', 'root'),
            password=os.getenv('DB_PASSWORD', ''),
            database=os.getenv('DB_NAME', 'bright_traders')
        )
        if conn.is_connected():
            print("Successfully connected to MySQL!")
            cursor = conn.cursor()
            cursor.execute("SHOW TABLES")
            tables = cursor.fetchall()
            print(f"Tables found: {tables}")
            conn.close()
    except Exception as e:
        print(f"Error: {e}")

if __name__ == "__main__":
    test()
