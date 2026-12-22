const express = require('express');
const { sql, getPool, formatSqlError } = require('../config/db');
const { authenticateToken, requireRoles } = require('../middleware/auth');

const router = express.Router();
router.use(authenticateToken);

// 1. View: vw_BaoCaoTyLeDatChuan
router.get('/ty-le-dat-chuan', requireRoles('GiamDoc', 'GiaoVu', 'KeToan'), async (req, res) => {
  try {
    const pool = await getPool(req.user.role);
    const rs = await pool.request().query(`SELECT * FROM dbo.vw_BaoCaoTyLeDatChuan ORDER BY MaLop;`);
    res.json({ success: true, object: 'vw_BaoCaoTyLeDatChuan', data: rs.recordset });
  } catch (err) {
    const f = formatSqlError(err);
    res.status(f.status).json({ success: false, message: f.message, code: f.code });
  }
});

// 2. Stored Procedure: sp_ThongKeDoanhThuThang
router.get('/doanh-thu-thang', requireRoles('GiamDoc', 'KeToan'), async (req, res) => {
  const nam = Number(req.query.nam || new Date().getFullYear());
  const thang = req.query.thang ? Number(req.query.thang) : null;
  try {
    const pool = await getPool(req.user.role);
    const rs = await pool.request()
      .input('Nam', sql.SmallInt, nam)
      .input('Thang', sql.TinyInt, thang)
      .execute('dbo.sp_ThongKeDoanhThuThang');
    res.json({ success: true, object: 'sp_ThongKeDoanhThuThang', data: rs.recordset });
  } catch (err) {
    const f = formatSqlError(err);
    res.status(f.status).json({ success: false, message: f.message, code: f.code });
  }
});

// 3. Function (iTVF): fn_TinhLuongGiangVien
router.get('/tinh-luong', requireRoles('GiamDoc', 'KeToan'), async (req, res) => {
  const maGV = Number(req.query.maGiangVien);
  const thang = Number(req.query.thang || new Date().getMonth() + 1);
  const nam = Number(req.query.nam || new Date().getFullYear());
  try {
    const pool = await getPool(req.user.role);
    const rs = await pool.request()
      .input('MaGV', sql.Int, maGV)
      .input('Thang', sql.TinyInt, thang)
      .input('Nam', sql.SmallInt, nam)
      .query(`SELECT * FROM dbo.fn_TinhLuongGiangVien(@MaGV, @Thang, @Nam);`);
    res.json({ success: true, object: 'fn_TinhLuongGiangVien', data: rs.recordset[0] || null });
  } catch (err) {
    const f = formatSqlError(err);
    res.status(f.status).json({ success: false, message: f.message, code: f.code });
  }
});

// Danh sách bảng lương
router.get('/bang-luong', requireRoles('GiamDoc', 'KeToan'), async (req, res) => {
  try {
    const pool = await getPool(req.user.role);
    const rs = await pool.request().query(`
      SELECT
        bl.*, gv.MaCodeGV, gv.HoTen AS TenGiangVien, gv.HocVi
      FROM dbo.BangLuong bl
      INNER JOIN dbo.GiangVien gv ON bl.MaGiangVien = gv.MaGiangVien
      ORDER BY bl.Nam DESC, bl.Thang DESC, bl.TongLuong DESC;
    `);
    res.json({ success: true, data: rs.recordset });
  } catch (err) {
    const f = formatSqlError(err);
    res.status(f.status).json({ success: false, message: f.message, code: f.code });
  }
});

// 4. Sửa bảng lương (kích hoạt Trigger trg_GhiLogChinhSuaLuong)
router.put('/bang-luong/:id', requireRoles('GiamDoc', 'KeToan'), async (req, res) => {
  const { phuCap, khauTru, trangThai, ghiChu } = req.body || {};
  try {
    const pool = await getPool(req.user.role);
    await pool.request()
      .input('MaBL', sql.Int, Number(req.params.id))
      .input('PhuCap', sql.Decimal(18, 2), Number(phuCap || 0))
      .input('KhauTru', sql.Decimal(18, 2), Number(khauTru || 0))
      .input('TrangThai', sql.NVarChar(20), trangThai || 'Đã chốt')
      .input('GhiChu', sql.NVarChar(255), ghiChu || null)
      .query(`
        UPDATE dbo.BangLuong
        SET PhuCap = @PhuCap,
            KhauTru = @KhauTru,
            TongLuong = CASE
              WHEN (SoBuoiDaDay * DonGiaApDung * HeSoThamNienApDung + @PhuCap - @KhauTru) < 0 THEN 0
              ELSE ROUND(SoBuoiDaDay * DonGiaApDung * HeSoThamNienApDung + @PhuCap - @KhauTru, 0)
            END,
            TrangThai = @TrangThai,
            GhiChu = @GhiChu
        WHERE MaBangLuong = @MaBL;
      `);

    res.json({
      success: true,
      object: 'trg_GhiLogChinhSuaLuong',
      message: `Cập nhật bảng lương #${req.params.id} thành công! Trigger đã ghi log vào NhatKyHeThong.`,
    });
  } catch (err) {
    const f = formatSqlError(err);
    res.status(f.status).json({ success: false, message: f.message, code: f.code });
  }
});

// Xóa bảng lương (Trigger trg_GhiLogChinhSuaLuong sẽ chặn nếu Đã chốt / Đã chi trả)
router.delete('/bang-luong/:id', requireRoles('GiamDoc', 'KeToan'), async (req, res) => {
  try {
    const pool = await getPool(req.user.role);
    await pool.request()
      .input('MaBL', sql.Int, Number(req.params.id))
      .query(`DELETE FROM dbo.BangLuong WHERE MaBangLuong = @MaBL;`);
    res.json({
      success: true,
      object: 'trg_GhiLogChinhSuaLuong',
      message: `Đã xóa bảng lương nháp #${req.params.id}.`,
    });
  } catch (err) {
    const f = formatSqlError(err);
    res.status(f.status).json({ success: false, message: f.message, code: f.code });
  }
});

// 5. Transaction: tran_ChotLuongThang
router.post('/chot-luong', requireRoles('GiamDoc', 'KeToan'), async (req, res) => {
  const { thang, nam } = req.body || {};
  try {
    const pool = await getPool(req.user.role);
    const rs = await pool.request()
      .input('Thang', sql.TinyInt, Number(thang))
      .input('Nam', sql.SmallInt, Number(nam))
      .output('SoGiangVien', sql.Int)
      .output('TongQuyLuong', sql.Decimal(18, 2))
      .execute('dbo.tran_ChotLuongThang');

    res.json({
      success: true,
      object: 'tran_ChotLuongThang',
      message: `Đã chốt lương kỳ ${thang}/${nam} cho ${rs.output.SoGiangVien} giảng viên! Tổng quỹ lương: ${Number(rs.output.TongQuyLuong).toLocaleString('vi-VN')} đ.`,
      data: {
        soGiangVien: rs.output.SoGiangVien,
        tongQuyLuong: rs.output.TongQuyLuong,
        chiTiet: rs.recordset,
      },
    });
  } catch (err) {
    const f = formatSqlError(err);
    res.status(f.status).json({ success: false, message: f.message, code: f.code });
  }
});

// Nhật ký hệ thống (Audit Log)
router.get('/nhat-ky', requireRoles('GiamDoc', 'GiaoVu', 'KeToan'), async (req, res) => {
  try {
    const pool = await getPool(req.user.role);
    const rs = await pool.request().query(`SELECT TOP 100 * FROM dbo.NhatKyHeThong ORDER BY MaLog DESC;`);
    res.json({ success: true, data: rs.recordset });
  } catch (err) {
    const f = formatSqlError(err);
    res.status(f.status).json({ success: false, message: f.message, code: f.code });
  }
});

module.exports = router;
