const crypto = require('crypto');
const express = require('express');
const jwt = require('jsonwebtoken');
const { sql, getPool, formatSqlError } = require('../config/db');
const { JWT_SECRET, authenticateToken } = require('../middleware/auth');

const router = express.Router();

const ROLE_MODULES = {
  GiamDoc:   ['dashboard', 'tv1', 'tv2', 'tv3', 'tv4', 'tv5', 'audit'],
  GiaoVu:    ['dashboard', 'tv1', 'tv2', 'tv3', 'tv4'],
  GiangVien: ['dashboard', 'tv1', 'tv3', 'tv4'],
  KeToan:    ['dashboard', 'tv1', 'tv2', 'tv5'],
  HocVien:   ['dashboard', 'tv1', 'tv2', 'tv3', 'tv4'],
};

// Danh sách tài khoản mẫu để thuận tiện demo trên lớp (mật khẩu chung: 123456)
router.get('/demo-accounts', (req, res) => {
  res.json({
    success: true,
    data: [
      { username: 'giamdoc', role: 'GiamDoc',   sqlRole: 'role_GiamDoc',   label: 'Giám đốc (Nguyễn Văn Minh)' },
      { username: 'giaovu',  role: 'GiaoVu',    sqlRole: 'role_GiaoVu',    label: 'Giáo vụ (Trần Thị Lan Anh)' },
      { username: 'gv_hung', role: 'GiangVien', sqlRole: 'role_GiangVien', label: 'Giảng viên (Phạm Quốc Hùng)' },
      { username: 'ketoan',  role: 'KeToan',    sqlRole: 'role_KeToan',    label: 'Kế toán (Lê Hoàng Thu Trang)' },
      { username: 'hv_an',   role: 'HocVien',   sqlRole: 'role_HocVien',   label: 'Học viên (Nguyễn Gia An)' },
    ],
  });
});

router.post('/login', async (req, res) => {
  const { username, password } = req.body || {};

  if (!username || !password) {
    return res.status(400).json({
      success: false,
      message: 'Vui lòng nhập đầy đủ tên đăng nhập và mật khẩu.',
    });
  }

  try {
    // Dùng pool mặc định (DB_USER) để xác thực bảng NguoiDung
    const pool = await getPool(null);
    const pwdHash = crypto.createHash('sha256').update(String(password)).digest('hex').toLowerCase();

    const result = await pool.request()
      .input('TenDangNhap', sql.VarChar(50), String(username).trim())
      .query(`
        SELECT TOP 1
          nd.MaNguoiDung,
          nd.TenDangNhap,
          nd.MatKhauHash,
          nd.HoTen,
          nd.Email,
          nd.SoDienThoai,
          nd.TrangThai,
          vt.TenVaiTro,
          vt.SqlRoleName,
          vt.MoTa AS MoTaVaiTro,
          hv.MaHocVien,
          hv.MaCodeHV,
          gv.MaGiangVien,
          gv.MaCodeGV
        FROM dbo.NguoiDung nd
        INNER JOIN dbo.VaiTro vt ON nd.MaVaiTro = vt.MaVaiTro
        LEFT  JOIN dbo.HocVien hv ON hv.MaNguoiDung = nd.MaNguoiDung
        LEFT  JOIN dbo.GiangVien gv ON gv.MaNguoiDung = nd.MaNguoiDung
        WHERE nd.TenDangNhap = @TenDangNhap;
      `);

    const user = result.recordset[0];
    if (!user || user.MatKhauHash.toLowerCase() !== pwdHash) {
      return res.status(401).json({
        success: false,
        message: 'Sai tên đăng nhập hoặc mật khẩu.',
      });
    }

    if (user.TrangThai !== 'Hoạt động') {
      return res.status(403).json({
        success: false,
        message: `Tài khoản đang ở trạng thái "${user.TrangThai}".`,
      });
    }

    const payload = {
      id: user.MaNguoiDung,
      username: user.TenDangNhap,
      fullName: user.HoTen,
      email: user.Email,
      role: user.TenVaiTro,
      sqlRole: user.SqlRoleName,
      maHocVien: user.MaHocVien || null,
      maCodeHV: user.MaCodeHV || null,
      maGiangVien: user.MaGiangVien || null,
      maCodeGV: user.MaCodeGV || null,
      modules: ROLE_MODULES[user.TenVaiTro] || ['dashboard'],
    };

    const token = jwt.sign(payload, JWT_SECRET, { expiresIn: '12h' });

    // Kiểm tra nhanh kết nối SQL Login tương ứng với Role
    let roleConnectionStatus = 'default';
    if (String(process.env.DB_USE_ROLE_LOGINS || 'true').toLowerCase() === 'true') {
      try {
        await getPool(user.TenVaiTro);
        roleConnectionStatus = `connected_as_${user.SqlRoleName}`;
      } catch (roleErr) {
        roleConnectionStatus = `fallback_default (${roleErr.message})`;
      }
    }

    return res.json({
      success: true,
      message: `Đăng nhập thành công với vai trò ${user.TenVaiTro} (${user.SqlRoleName}).`,
      token,
      user: payload,
      roleConnectionStatus,
    });
  } catch (err) {
    const f = formatSqlError(err);
    return res.status(f.status).json({ success: false, message: f.message, code: f.code });
  }
});

router.get('/me', authenticateToken, (req, res) => {
  res.json({ success: true, user: req.user });
});

module.exports = router;
