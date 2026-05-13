from app import get_db_connection

def update():
    print("Connecting to DB...")
    conn = get_db_connection()
    if not conn:
        print("Failed to connect")
        return

    cursor = conn.cursor()
    try:
        print("Checking if 'address' column exists in 'users' table...")
        cursor.execute("DESCRIBE users")
        columns = [row[0] for row in cursor.fetchall()]
        
        if 'address' not in columns:
            print("Adding 'address' column...")
            cursor.execute("ALTER TABLE users ADD COLUMN address TEXT")
        else:
            print("'address' column already exists.")

        conn.commit()
    except Exception as e:
        print(f"Error: {e}")
    finally:
        cursor.close()
        conn.close()

if __name__ == "__main__":
    update()
