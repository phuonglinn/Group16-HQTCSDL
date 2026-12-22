const express = require('express');
const { sql, getPool, formatSqlError } = require('../config/db');
const { authenticateToken } = require('../middleware/auth');

const router = express.Router();
router.use(authenticateToken);

router.get('/khoa-hoc', async (req, res) => {
  try {
    const pool = await getPool(req.user.role);
    const rs = await pool.request().query(`SELECT * FROM dbo.KhoaHoc ORDER BY MaKhoaHoc;`);
    res.json({ success: true, data: rs.recordset });
  } catch (err) {
    const f = formatSqlError(err);
    res.status(f.status).json({ success: false, message: f.message, code: f.code });
  }
});

router.get('/giang-vien', async (req, res) => {
  try {
    const pool = await getPool(req.user.role);
    const rs = await pool.request().query(`
      SELECT MaGiangVien, MaCodeGV, HoTen, HocVi, ChuyenMon, SoDienThoai, Email,
             DonGiaMotBuoi, HeSoThamNien, TrangThai
      FROM dbo.GiangVien ORDER BY MaGiangVien;
    `);
    res.json({ success: true, data: rs.recordset });
  } catch (err) {
    const f = formatSqlError(err);
    res.status(f.status).json({ success: false, message: f.message, code: f.code });
  }
});

router.get('/phong-hoc', async (req, res) => {
  try {
    const pool = await getPool(req.user.role);
    const rs = await pool.request().query(`SELECT * FROM dbo.PhongHoc ORDER BY MaPhong;`);
    res.json({ success: true, data: rs.recordset });
  } catch (err) {
    const f = formatSqlError(err);
    res.status(f.status).json({ success: false, message: f.message, code: f.code });
  }
});

router.get('/hoc-vien', async (req, res) => {
  try {
    const pool = await getPool(req.user.role);
    const reqDb = pool.request();
    let query = `
      SELECT MaHocVien, MaCodeHV, HoTen, NgaySinh, GioiTinh, SoDienThoai, Email,
             DoiTuongUuDai, NgayNhapHoc, TrangThai
      FROM dbo.HocVien
    `;
    if (req.user.role === 'HocVien' && req.user.maHocVien) {
      reqDb.input('MaHV', sql.Int, req.user.maHocVien);
      query += ' WHERE MaHocVien = @MaHV';
    }
    query += ' ORDER BY MaHocVien;';
    const rs = await reqDb.query(query);
    res.json({ success: true, data: rs.recordset });
  } catch (err) {
    const f = formatSqlError(err);
    res.status(f.status).json({ success: false, message: f.message, code: f.code });
  }
});

router.get('/dashboard-summary', async (req, res) => {
  try {
    const pool = await getPool(req.user.role);
    const rs = await pool.request().query(`
      SELECT
        (SELECT COUNT(*) FROM dbo.LopHoc WHERE TrangThai IN (N'Đang tuyển sinh', N'Đang học')) AS LopDangMo,
        (SELECT COUNT(*) FROM dbo.HocVien WHERE TrangThai = N'Đang học') AS HocVienDangHoc,
        (SELECT COUNT(*) FROM dbo.KhoaHoc WHERE TrangThai = N'Đang mở') AS KhoaHocDangMo,
        (SELECT COUNT(*) FROM dbo.LichHoc WHERE NgayHoc = CAST(GETDATE() AS DATE) AND TrangThaiBuoi <> N'Đã hủy') AS BuoiHocHomNay,
        (SELECT ISNULL(SUM(SoTienDaDong), 0) FROM dbo.PhieuDangKy WHERE TrangThaiHoc <> N'Đã hủy') AS TongHocPhiDaThu,
        (SELECT ISNULL(SUM(HocPhiPhaiDong - SoTienDaDong), 0) FROM dbo.PhieuDangKy WHERE TrangThaiHoc <> N'Đã hủy') AS TongCongNoConLai;
    `);
    res.json({ success: true, data: rs.recordset[0] });
  } catch (err) {
    const f = formatSqlError(err);
    res.status(f.status).json({ success: false, message: f.message, code: f.code });
  }
});

module.exports = router;
