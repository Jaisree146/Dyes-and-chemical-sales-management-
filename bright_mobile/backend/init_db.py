import mysql.connector
from mysql.connector import Error
import os
from dotenv import load_dotenv

load_dotenv()

def init_database():
    host = os.getenv('DB_HOST', 'localhost')
    user = os.getenv('DB_USER', 'root')
    password = os.getenv('DB_PASSWORD', 'password') # Make sure this matches your setup!
    
    print(f"Attempting to connect to MySQL at {host} with user '{user}'...")

    try:
        # Connect to MySQL Server (no specific database yet)
        connection = mysql.connector.connect(
            host=host,
            user=user,
            password=password
        )
        
        if connection.is_connected():
            cursor = connection.cursor()
            print("Connected to MySQL successfully!")

            # Read schema.sql
            with open('schema.sql', 'r') as f:
                schema_sql = f.read()

            # Execute SQL commands
            # Split by ';' to execute individual statements
            commands = schema_sql.split(';')
            
            for command in commands:
                if command.strip():
                    try:
                        cursor.execute(command)
                        print(f"Executed: {command[:50].replace('\n', ' ')}...")
                    except Error as err:
                        # Ignore "database exists" or similar non-fatal warnings if desired
                        print(f"Info/Error executing command: {err}")
            
            connection.commit()
            print("\nDatabase and Tables initialized successfully!")
            
    except Error as e:
        print(f"\nError: {e}")
        print("Please check your password in the .env file or app.py")

    finally:
        if 'connection' in locals() and connection.is_connected():
            cursor.close()
            connection.close()

if __name__ == '__main__':
    init_database()
