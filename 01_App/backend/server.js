const path = require('path');
const express = require('express');
const cors = require('cors');
require('dotenv').config();

const { getPool, formatSqlError, closeAllPools } = require('./src/config/db');
const authRoutes = require('./src/routes/authRoutes');
const metaRoutes = require('./src/routes/metaRoutes');
const tv1Routes = require('./src/routes/tv1Routes');
const tv2Routes = require('./src/routes/tv2Routes');
const tv3Routes = require('./src/routes/tv3Routes');
const tv4Routes = require('./src/routes/tv4Routes');
const tv5Routes = require('./src/routes/tv5Routes');

const app = express();
const PORT = Number(process.env.PORT || 3000);

app.use(cors());
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// Kiểm tra tình trạng kết nối SQL Server
app.get('/api/health', async (req, res) => {
  try {
    const pool = await getPool(null);
    const rs = await pool.request().query(`SELECT DB_NAME() AS DatabaseName, @@VERSION AS SqlVersion;`);
    res.json({
      success: true,
      status: 'connected',
      database: rs.recordset[0].DatabaseName,
      useRoleLogins: String(process.env.DB_USE_ROLE_LOGINS || 'true').toLowerCase() === 'true',
      sqlVersion: rs.recordset[0].SqlVersion.split('\n')[0],
    });
  } catch (err) {
    const f = formatSqlError(err);
    res.status(f.status).json({
      success: false,
      status: 'disconnected',
      message: f.message,
    });
  }
});

// Các API route theo 5 phân hệ
app.use('/api/auth', authRoutes);
app.use('/api/meta', metaRoutes);
app.use('/api/tv1', tv1Routes);
app.use('/api/tv2', tv2Routes);
app.use('/api/tv3', tv3Routes);
app.use('/api/tv4', tv4Routes);
app.use('/api/tv5', tv5Routes);

// Phục vụ trực tiếp giao diện Frontend tĩnh (Bootstrap 5)
const frontendDir = path.resolve(__dirname, '../frontend');
app.use(express.static(frontendDir));

app.get('*', (req, res, next) => {
  if (req.path.startsWith('/api/')) return next();
  res.sendFile(path.join(frontendDir, 'index.html'));
});

// Bắt lỗi API 404
app.use('/api/*', (req, res) => {
  res.status(404).json({ success: false, message: `Không tìm thấy API endpoint: ${req.originalUrl}` });
});

// Error handler chung
app.use((err, req, res, _next) => {
  console.error('[SERVER ERROR]', err);
  res.status(500).json({ success: false, message: err.message || 'Lỗi máy chủ nội bộ.' });
});

const server = app.listen(PORT, () => {
  console.log(`================================================================`);
  console.log(`  HỆ THỐNG QUẢN LÝ TRUNG TÂM NGOẠI NGỮ - GROUP 16 (HQTCSDL K66)`);
  console.log(`  Server đang chạy tại: http://localhost:${PORT}`);
  console.log(`  Database: ${process.env.DB_NAME || 'QuanLyTrungTamNgoaiNgu'} @ ${process.env.DB_SERVER || 'localhost'}`);
  console.log(`  Chế độ RBAC Login động: ${process.env.DB_USE_ROLE_LOGINS || 'true'}`);
  console.log(`================================================================`);
});

process.on('SIGINT', async () => {
  await closeAllPools();
  server.close(() => process.exit(0));
});
