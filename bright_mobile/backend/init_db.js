const mysql = require('mysql2/promise');
const fs = require('fs');
const path = require('path');
require('dotenv').config();

async function initDatabase() {
  const host = process.env.DB_HOST || 'localhost';
  const user = process.env.DB_USER || 'root';
  const password = process.env.DB_PASSWORD || '';

  console.log(`Connecting to MySQL at ${host} with user '${user}'...`);

  try {
    // Connect without database selected
    const connection = await mysql.createConnection({
      host,
      user,
      password,
      multipleStatements: true // Important for running schema.sql
    });

    console.log('Connected to MySQL successfully!');

    const schemaPath = path.join(__dirname, 'schema.sql');
    const schemaSql = fs.readFileSync(schemaPath, 'utf8');

    console.log('Executing schema.sql...');
    await connection.query(schemaSql);

    console.log('Database and Tables initialized successfully!');
    await connection.end();

  } catch (err) {
    console.error('Error initializing database:', err);
  }
}

initDatabase();
