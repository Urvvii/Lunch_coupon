require('dotenv').config();
console.log("🔥 MONGO_URI =", process.env.MONGO_URI);
console.log("🔥 PORT =", process.env.PORT);
const express = require('express');
const cors = require('cors');
const morgan = require('morgan');
const { mysqlPool, connectMongo } = require('./db');
const rateLimit = require('express-rate-limit');

const otpLimiter = rateLimit({
  windowMs: 15 * 60 * 1000, // 15 minutes
  max: 5, // Limit each IP to 5 OTP requests per window
  message: { message: 'Too many OTP requests, please try again after 15 minutes' }
});

// Apply only to the request-otp route in your auth routes
app.use('/api/auth/request-otp', otpLimiter);


// Routes
const qrRoutes = require('./routes/qr.routes');
const menuRoutes = require('./routes/menu.routes');
const fruitMenuRoutes = require('./routes/fruitMenu.routes');
const loginRoutes = require('./routes/login.routes');

const app = express();
const PORT = process.env.PORT || 8000;

app.use(cors());
app.use(morgan('dev'));
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

app.use('/api/auth', require('./routes/auth.routes'));
app.use('/api', qrRoutes);
app.use('/api', menuRoutes);
app.use('/api', fruitMenuRoutes);
app.use('/api', loginRoutes);

app.use((req, res) => {
  res.status(404).json({ message: 'Not Found' });
});

async function startServer() {
  try {
    // 1️⃣ MySQL
    await mysqlPool.query('SELECT 1');
    console.log('✅ MySQL connected');

    // 2️⃣ MongoDB
    await connectMongo();

    // 3️⃣ Start server
    app.listen(PORT, '0.0.0.0', () => {
      console.log(`🚀 Server running at http://0.0.0.0:${PORT}`);
    });
  } catch (error) {
    console.error('❌ Database startup failed:', error.message);
    process.exit(1);
  }
}

startServer();
