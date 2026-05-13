const mysql = require('mysql2/promise');
const fs = require('fs');
const path = require('path');
require('dotenv').config();

// Config
const DB_HOST = process.env.DB_HOST || 'localhost';
const DB_USER = process.env.DB_USER || 'root';
const DB_PASSWORD = process.env.DB_PASSWORD || '';
const DB_NAME = process.env.DB_NAME || 'bright_traders';

async function initDB() {
  console.log('Initializing Database...');
  
  try {
    const conn = await mysql.createConnection({
      host: DB_HOST,
      user: DB_USER,
      password: DB_PASSWORD
    });
    
    // Create DB if not exists
    await conn.query(`CREATE DATABASE IF NOT EXISTS ${DB_NAME}`);
    await conn.changeUser({ database: DB_NAME });
    
    // Run schema
    const schemaPath = path.join(__dirname, 'schema_normalized.sql');
    const schema = fs.readFileSync(schemaPath, 'utf8');
    
    // Multiple statements enabled in createConnection for schema execution?
    // mysql2/promise `query` splits by default? No, need manual splitting or `multipleStatements: true`
    
    // Reconnect with multipleStatements
    await conn.end();
    const dbConn = await mysql.createConnection({
      host: DB_HOST,
      user: DB_USER,
      password: DB_PASSWORD,
      database: DB_NAME,
      multipleStatements: true
    });
    
    console.log('Executing schema...');
    await dbConn.query(schema);
    
    console.log('✅ Database Initialized Successfully!');
    await dbConn.end();
    
  } catch (err) {
    console.error('❌ DB Init Failed:', err);
    process.exit(1);
  }
}

initDB();
