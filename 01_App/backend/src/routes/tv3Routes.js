const express = require('express');
const { sql, getPool, formatSqlError } = require('../config/db');
const { authenticateToken, requireRoles } = require('../middleware/auth');

const router = express.Router();
router.use(authenticateToken);

// 1. View: vw_ThoiKhoaBieuChiTiet
router.get('/thoi-khoa-bieu', async (req, res) => {
  try {
    const pool = await getPool(req.user.role);
    const request = pool.request();
    const conds = [];

    if (req.query.maLop) {
      request.input('MaLop', sql.Int, Number(req.query.maLop));
      conds.push('MaLop = @MaLop');
    }
    if (req.user.role === 'GiangVien' && req.user.maGiangVien) {
      request.input('MaGV', sql.Int, req.user.maGiangVien);
      conds.push('MaGiangVien = @MaGV');
    }

    let query = 'SELECT * FROM dbo.vw_ThoiKhoaBieuChiTiet';
    if (conds.length) query += ` WHERE ${conds.join(' AND ')}`;
    query += ' ORDER BY NgayHoc DESC, CaHoc ASC;';

    const rs = await request.query(query);
    res.json({ success: true, object: 'vw_ThoiKhoaBieuChiTiet', data: rs.recordset });
  } catch (err) {
    const f = formatSqlError(err);
    res.status(f.status).json({ success: false, message: f.message, code: f.code });
  }
});

// 2. Function: fn_TinhTyLeChuyenCan
router.get('/ty-le-chuyen-can', async (req, res) => {
  const { maHocVien, maLop } = req.query;
  try {
    const pool = await getPool(req.user.role);
    const rs = await pool.request()
      .input('MaHocVien', sql.Int, Number(maHocVien))
      .input('MaLop', sql.Int, Number(maLop))
      .query(`SELECT dbo.fn_TinhTyLeChuyenCan(@MaHocVien, @MaLop) AS TyLeChuyenCan;`);
    res.json({ success: true, object: 'fn_TinhTyLeChuyenCan', data: rs.recordset[0] });
  } catch (err) {
    const f = formatSqlError(err);
    res.status(f.status).json({ success: false, message: f.message, code: f.code });
  }
});

// Lấy danh sách học viên để điểm danh cho 1 buổi học
router.get('/diem-danh/:maLich', async (req, res) => {
  try {
    const pool = await getPool(req.user.role);
    const rs = await pool.request()
      .input('MaLich', sql.Int, Number(req.params.maLich))
      .query(`
        SELECT
          hv.MaHocVien,
          hv.MaCodeHV,
          hv.HoTen,
          lh.MaLich,
          lh.MaLop,
          lh.NgayHoc,
          lh.TrangThaiBuoi,
          dd.MaDiemDanh,
          dd.TrangThai AS TrangThaiDiemDanh,
          dd.GhiChu,
          dd.NgayGhiNhan,
          dbo.fn_TinhTyLeChuyenCan(hv.MaHocVien, lh.MaLop) AS TyLeChuyenCan
        FROM dbo.LichHoc lh
        INNER JOIN dbo.PhieuDangKy p ON p.MaLop = lh.MaLop AND p.TrangThaiHoc IN (N'Đang học', N'Đã hoàn thành')
        INNER JOIN dbo.HocVien hv ON p.MaHocVien = hv.MaHocVien
        LEFT  JOIN dbo.DiemDanh dd ON dd.MaLich = lh.MaLich AND dd.MaHocVien = hv.MaHocVien
        WHERE lh.MaLich = @MaLich
        ORDER BY hv.MaCodeHV;
      `);
    res.json({ success: true, data: rs.recordset });
  } catch (err) {
    const f = formatSqlError(err);
    res.status(f.status).json({ success: false, message: f.message, code: f.code });
  }
});

// 3. Stored Procedure: sp_XepLichKiemTraTrung
router.post('/xep-lich', requireRoles('GiamDoc', 'GiaoVu'), async (req, res) => {
  const { maLop, maGiangVien, maPhong, ngayHoc, caHoc, loaiBuoi, ghiChu } = req.body || {};
  try {
    const pool = await getPool(req.user.role);
    const rs = await pool.request()
      .input('MaLop', sql.Int, Number(maLop))
      .input('MaGiangVien', sql.Int, Number(maGiangVien))
      .input('MaPhong', sql.Int, Number(maPhong))
      .input('NgayHoc', sql.Date, ngayHoc)
      .input('CaHoc', sql.TinyInt, Number(caHoc))
      .input('LoaiBuoi', sql.NVarChar(20), loaiBuoi || 'Chính thức')
      .input('GhiChu', sql.NVarChar(255), ghiChu || null)
      .output('MaLichMoi', sql.Int)
      .execute('dbo.sp_XepLichKiemTraTrung');

    res.status(201).json({
      success: true,
      object: 'sp_XepLichKiemTraTrung',
      message: `Xếp lịch thành công (không trùng phòng/GV/lớp). MaLichMoi = #${rs.output.MaLichMoi}.`,
      data: { maLichMoi: rs.output.MaLichMoi },
    });
  } catch (err) {
    const f = formatSqlError(err);
    res.status(f.status).json({ success: false, message: f.message, code: f.code });
  }
});

// 4. Điểm danh học viên (kích hoạt Trigger trg_CamDiemDanhQuaHan)
router.post('/diem-danh', requireRoles('GiamDoc', 'GiaoVu', 'GiangVien'), async (req, res) => {
  const { maLich, maHocVien, trangThai, ghiChu } = req.body || {};
  try {
    const pool = await getPool(req.user.role);
    await pool.request()
      .input('MaLich', sql.Int, Number(maLich))
      .input('MaHocVien', sql.Int, Number(maHocVien))
      .input('TrangThai', sql.NVarChar(20), trangThai)
      .input('GhiChu', sql.NVarChar(255), ghiChu || null)
      .query(`
        IF EXISTS (SELECT 1 FROM dbo.DiemDanh WHERE MaLich = @MaLich AND MaHocVien = @MaHocVien)
          UPDATE dbo.DiemDanh
          SET TrangThai = @TrangThai, GhiChu = @GhiChu, NgayGhiNhan = GETDATE(), NguoiDiemDanh = SUSER_SNAME()
          WHERE MaLich = @MaLich AND MaHocVien = @MaHocVien;
        ELSE
          INSERT INTO dbo.DiemDanh (MaLich, MaHocVien, TrangThai, GhiChu)
          VALUES (@MaLich, @MaHocVien, @TrangThai, @GhiChu);
      `);

    res.json({
      success: true,
      object: 'trg_CamDiemDanhQuaHan',
      message: `Đã lưu điểm danh "${trangThai}" cho học viên #${maHocVien}.`,
    });
  } catch (err) {
    const f = formatSqlError(err);
    res.status(f.status).json({ success: false, message: f.message, code: f.code });
  }
});

// 5. Transaction: tran_BaoNghiVaDayBu
router.post('/bao-nghi-day-bu', requireRoles('GiamDoc', 'GiaoVu', 'GiangVien'), async (req, res) => {
  const { maLichGoc, lyDoNghi, ngayDayBu, caDayBu, maPhongBu, maGiangVienBu } = req.body || {};
  try {
    const pool = await getPool(req.user.role);
    const rs = await pool.request()
      .input('MaLichGoc', sql.Int, Number(maLichGoc))
      .input('LyDoNghi', sql.NVarChar(255), lyDoNghi)
      .input('NgayDayBu', sql.Date, ngayDayBu)
      .input('CaDayBu', sql.TinyInt, Number(caDayBu))
      .input('MaPhongBu', sql.Int, maPhongBu ? Number(maPhongBu) : null)
      .input('MaGiangVienBu', sql.Int, maGiangVienBu ? Number(maGiangVienBu) : null)
      .output('MaLichBuMoi', sql.Int)
      .execute('dbo.tran_BaoNghiVaDayBu');

    res.json({
      success: true,
      object: 'tran_BaoNghiVaDayBu',
      message: `Đã báo nghỉ buổi #${maLichGoc} và xếp buổi dạy bù mới #${rs.output.MaLichBuMoi} trong cùng 1 Transaction!`,
      data: { maLichBuMoi: rs.output.MaLichBuMoi },
    });
  } catch (err) {
    const f = formatSqlError(err);
    res.status(f.status).json({ success: false, message: f.message, code: f.code });
  }
});

module.exports = router;
