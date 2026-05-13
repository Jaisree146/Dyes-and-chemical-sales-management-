from app import get_db_connection

def update():
    print("Connecting to DB...")
    conn = get_db_connection()
    if not conn:
        print("Failed to connect")
        return

    cursor = conn.cursor()
    try:
        print("Altering table orders...")
        cursor.execute("ALTER TABLE orders MODIFY status VARCHAR(50) DEFAULT 'Pending'")
        print("Updating existing rows...")
        cursor.execute("UPDATE orders SET status = 'Pending' WHERE status = 'Processing'")
        conn.commit()
        print("Done.")
    except Exception as e:
        print(f"Error: {e}")
    finally:
        cursor.close()
        conn.close()

if __name__ == "__main__":
    update()
