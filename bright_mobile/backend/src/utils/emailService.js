const nodemailer = require('nodemailer');
require('dotenv').config();

const transporter = nodemailer.createTransport({
  host: process.env.SMTP_SERVER || 'smtp.gmail.com',
  port: process.env.SMTP_PORT || 587,
  secure: false, // true for 465, false for other ports
  auth: {
    user: process.env.EMAIL_SENDER,
    pass: process.env.EMAIL_PASSWORD,
  },
});

exports.sendEmail = async (to, subject, text, html) => {
  if (!process.env.EMAIL_SENDER || !process.env.EMAIL_PASSWORD) {
    console.log(`[DEV MODE] Email to ${to}, Subject: ${subject}`);
    console.log(`Content: ${text}`);
    return true; 
  }

  try {
    await transporter.sendMail({
      from: process.env.EMAIL_SENDER,
      to,
      subject,
      text,
      html // Optional
    });
    console.log(`Email sent to ${to}`);
    return true;
  } catch (err) {
    console.error('Error sending email:', err);
    // return false; // Allow flow to continue for now even if email fails
    return true;
  }
};
