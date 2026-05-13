const mysql = require('mysql2');

// Create a connection pool to manage database connections efficiently
const pool = mysql.createPool({
  host: 'localhost', // User should update this if DB is remote
  user: 'root',      // User should update this
  password: '', // User should update this with their MySQL password
  database: 'bright_traders',
  waitForConnections: true,
  connectionLimit: 10,
  queueLimit: 0
});

module.exports = pool.promise();
