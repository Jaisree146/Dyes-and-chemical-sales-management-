const pool = require('../config/db');
const { sendEmail } = require('../utils/emailService');

exports.sendOTP = async (req, res) => {
  const { email } = req.body;
  if (!email) return res.status(400).json({ error: 'Email is required' });

  // Generate 6-digit OTP
  const otp = Math.floor(100000 + Math.random() * 900000).toString();

  console.log('---------------------------------------------------');
  console.log(`🔑 OTP generated for ${email}: ${otp}`);
  console.log('---------------------------------------------------');

  try {
    // Upsert into otp_verification
    // MySQL 8.0+: INSERT ... ON DUPLICATE KEY UPDATE or REPLACE
    await pool.query('REPLACE INTO otp_verification (email, otp_code, created_at) VALUES (?, ?, NOW())', [email, otp]);

    // Send Email
    const message = `Your Verification Code is: ${otp}\n\nThis code is valid for 10 minutes.`;
    await sendEmail(email, 'Bright Mobile Login OTP', message, `<b>Your Verification Code is: ${otp}</b><br>This code is valid for 10 minutes.`);

    res.json({ message: 'OTP sent successfully' });
  } catch (err) {
    console.error('Error in sendOTP:', err);
    res.status(500).json({ error: 'Server Error' });
  }
};

exports.verifyOTP = async (req, res) => {
  const { email, otp } = req.body;
  if (!email || !otp) return res.status(400).json({ error: 'Email and OTP are required' });

  try {
    const [rows] = await pool.query('SELECT * FROM otp_verification WHERE email = ? AND otp_code = ?', [email, otp]);
    if (rows.length === 0) {
      return res.status(401).json({ error: 'Invalid OTP' });
    }

    // Check expiry if timestamp exists (optional enhancement for later)

    // Check if user exists or create new
    const [users] = await pool.query('SELECT * FROM users WHERE email = ?', [email]);
    let user = users[0];

    if (!user) {
      // Create new customer
      const [result] = await pool.query("INSERT INTO users (email, role) VALUES (?, 'customer')", [email]);
      user = { id: result.insertId, email, role: 'customer', new_user: true };
    }

    // Cleanup OTP
    await pool.query('DELETE FROM otp_verification WHERE email = ?', [email]);

    // In a real app, generate JWT token here. For now, return user object.
    res.json({ message: 'Login successful', user });

  } catch (err) {
    console.error('Error in verifyOTP:', err);
    res.status(500).json({ error: 'Server Error' });
  }
};

// --- Login with Password + OTP (Two-Factor) ---
exports.loginWithPasswordOtp = async (req, res) => {
  const { email, password } = req.body;
  if (!email || !password) return res.status(400).json({ error: 'Email and Password required' });

  try {
    // Step 1: Validate credentials
    const [users] = await pool.query('SELECT * FROM users WHERE email = ? AND password = ?', [email, password]);
    if (users.length === 0) {
      return res.status(401).json({ error: 'Invalid email or password' });
    }

    // Step 2: Generate & send OTP
    const otp = Math.floor(100000 + Math.random() * 900000).toString();

    console.log('---------------------------------------------------');
    console.log(`🔑 OTP generated for ${email}: ${otp}`);
    console.log('---------------------------------------------------');

    await pool.query('REPLACE INTO otp_verification (email, otp_code, created_at) VALUES (?, ?, NOW())', [email, otp]);

    const message = `Your Verification Code is: ${otp}\n\nThis code is valid for 10 minutes.`;
    await sendEmail(email, 'Bright Mobile Login OTP', message, `<b>Your Verification Code is: ${otp}</b><br>This code is valid for 10 minutes.`);

    res.json({ message: 'Credentials verified. OTP sent to your email.' });
  } catch (err) {
    console.error('Error in loginWithPasswordOtp:', err);
    res.status(500).json({ error: 'Server Error' });
  }
};

// --- Password Based Auth ---
exports.register = async (req, res) => {
  const { name, email, password, phone, address } = req.body;
  if (!name || !email || !password) return res.status(400).json({ error: 'Name, Email, Password required' });

  try {
    // Check existing
    const [existing] = await pool.query('SELECT id FROM users WHERE email = ?', [email]);
    if (existing.length > 0) return res.status(400).json({ error: 'Email already exists' });

    // Insert (Ideally hash password with bcrypt)
    const [result] = await pool.query(
      'INSERT INTO users (name, email, password, phone, address, role) VALUES (?, ?, ?, ?, ?, "customer")',
      [name, email, password, phone, address]
    );

    res.json({ message: 'Registration successful', userId: result.insertId });
  } catch (err) {
    console.error('Registration Error:', err);
    res.status(500).json({ error: 'Server Error' });
  }
};

exports.login = async (req, res) => {
  const { email, password } = req.body;
  if (!email || !password) return res.status(400).json({ error: 'Email and Password required' });

  try {
    const [users] = await pool.query('SELECT * FROM users WHERE email = ? AND password = ?', [email, password]);
    if (users.length === 0) return res.status(401).json({ error: 'Invalid credentials' });

    const user = users[0];
    delete user.password; // Don't send password back
    res.json({ message: 'Login successful', user });
  } catch (err) {
    res.status(500).json({ error: 'Server Error' });
  }
};

// --- Manager Functions ---
exports.getAllCustomers = async (req, res) => {
  try {
    const [customers] = await pool.query("SELECT id, name, email, phone, address, created_at FROM users WHERE role = 'customer'");
    
    // Enrich with order stats (simple count)
    for (const customer of customers) {
        const [stats] = await pool.query("SELECT COUNT(*) as orderCount, SUM(total_amount) as totalSpent FROM orders WHERE user_id = ?", [customer.id]);
        customer.orderCount = stats[0].orderCount;
        customer.totalSpent = stats[0].totalSpent || 0;
    }
    
    res.json(customers);
  } catch (err) {
    res.status(500).json({ error: 'Server Error' });
  }
};

exports.getCustomerOrders = async (req, res) => {
    try {
        const [orders] = await pool.query("SELECT * FROM orders WHERE user_id = ? ORDER BY created_at DESC", [req.params.id]);
        res.json(orders);
    } catch (err) {
        res.status(500).json({ error: 'Server Error' });
    }
};
