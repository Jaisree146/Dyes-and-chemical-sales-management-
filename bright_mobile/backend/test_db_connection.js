const mysql = require('mysql2/promise');
require('dotenv').config();

async function testConnection() {
  console.log('Testing database connection...');
  const config = {
    host: process.env.DB_HOST || 'localhost',
    user: process.env.DB_USER || 'root',
    password: process.env.DB_PASSWORD || '',
    database: process.env.DB_NAME || 'bright_traders'
  };

  try {
    const connection = await mysql.createConnection(config);
    console.log('✅ Successfully connected to the database!');
    
    const [rows] = await connection.execute('SELECT 1 + 1 AS solution');
    console.log('✅ Query executed successfully. Solution:', rows[0].solution);
    
    await connection.end();
  } catch (error) {
    console.error('❌ Database connection failed:', error.message);
  }
}

testConnection();
