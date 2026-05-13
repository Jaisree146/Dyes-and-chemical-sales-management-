const express = require('express');
const cors = require('cors');
const bodyParser = require('body-parser');
require('dotenv').config();

const app = express();
const PORT = process.env.PORT || 3000;

app.use(cors());
app.use(bodyParser.json());

const path = require('path');

// Serve Static Files (Manager Frontend)
app.use(express.static(path.join(__dirname, '../../manager_frontend/dist')));

// Routes
const apiRouter = require('./src/routes/api');
app.use('/api', apiRouter);

// Global Error Handler
app.use((err, req, res, next) => {
  console.error(err.stack);
  res.status(500).send('Something broke!');
});

// Catch-All Route (Serve Frontend index.html)
app.get('*', (req, res) => {
  res.sendFile(path.join(__dirname, '../../manager_frontend/dist', 'index.html'));
});

app.listen(PORT, () => {
  console.log(`Server running on port ${PORT}`);
});
