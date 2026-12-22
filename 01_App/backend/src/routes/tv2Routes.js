const express = require('express');
const { sql, getPool, formatSqlError } = require('../config/db');
const { authenticateToken, requireRoles } = require('../middleware/auth');

const router = express.Router();
router.use(authenticateToken);

// 1. View: vw_CongNoHocPhi
router.get('/cong-no', requireRoles('GiamDoc', 'GiaoVu', 'KeToan', 'HocVien'), async (req, res) => {
  try {
    const pool = await getPool(req.user.role);
    const request = pool.request();
    let query = 'SELECT * FROM dbo.vw_CongNoHocPhi';
    const conds = [];

    if (req.user.role === 'HocVien' && req.user.maHocVien) {
      request.input('MaHV', sql.Int, req.user.maHocVien);
      conds.push('MaHocVien = @MaHV');
    }
    if (req.query.trangThai) {
      request.input('TT', sql.NVarChar(20), req.query.trangThai);
      conds.push('TrangThaiThanhToan = @TT');
    }
    if (conds.length) query += ` WHERE ${conds.join(' AND ')}`;
    query += ' ORDER BY MaPhieu DESC;';

    const rs = await request.query(query);
    res.json({ success: true, object: 'vw_CongNoHocPhi', data: rs.recordset });
  } catch (err) {
    const f = formatSqlError(err);
    res.status(f.status).json({ success: false, message: f.message, code: f.code });
  }
});

// 2. Function: fn_TinhHocPhiSauUuDai
router.get('/tinh-uu-dai', requireRoles('GiamDoc', 'GiaoVu', 'KeToan', 'HocVien'), async (req, res) => {
  const { hocPhiGoc = 0, doiTuongUuDai = 'Không', tyLeTuyChinh } = req.query;
  try {
    const pool = await getPool(req.user.role);
    const custom = tyLeTuyChinh !== undefined && tyLeTuyChinh !== '' ? Number(tyLeTuyChinh) : null;
    const rs = await pool.request()
      .input('HocPhiGoc', sql.Decimal(18, 2), Number(hocPhiGoc))
      .input('DoiTuongUuDai', sql.NVarChar(30), doiTuongUuDai)
      .input('TyLeTuyChinh', sql.Decimal(5, 2), custom)
      .query(`SELECT dbo.fn_TinhHocPhiSauUuDai(@HocPhiGoc, @DoiTuongUuDai, @TyLeTuyChinh) AS HocPhiSauUuDai;`);
    res.json({ success: true, object: 'fn_TinhHocPhiSauUuDai', data: rs.recordset[0] });
  } catch (err) {
    const f = formatSqlError(err);
    res.status(f.status).json({ success: false, message: f.message, code: f.code });
  }
});

// 3. Stored Procedure: sp_XuatHoaDonHocPhi
router.get('/hoa-don/:maPhieu', requireRoles('GiamDoc', 'KeToan', 'HocVien'), async (req, res) => {
  try {
    const pool = await getPool(req.user.role);
    const rs = await pool.request()
      .input('MaPhieu', sql.Int, Number(req.params.maPhieu))
      .execute('dbo.sp_XuatHoaDonHocPhi');
    res.json({ success: true, object: 'sp_XuatHoaDonHocPhi', data: rs.recordset[0] || null });
  } catch (err) {
    const f = formatSqlError(err);
    res.status(f.status).json({ success: false, message: f.message, code: f.code });
  }
});

// 4. Transaction + Trigger: tran_DongHocPhiVaBaoLuu + trg_CapNhatTrangThaiDangKy
router.post('/dong-hoc-phi', requireRoles('GiamDoc', 'KeToan'), async (req, res) => {
  const { maPhieu, soTienDong, baoLuu, ghiChu } = req.body || {};
  try {
    const pool = await getPool(req.user.role);
    const rs = await pool.request()
      .input('MaPhieu', sql.Int, Number(maPhieu))
      .input('SoTienDong', sql.Decimal(18, 2), Number(soTienDong || 0))
      .input('BaoLuu', sql.Bit, baoLuu ? 1 : 0)
      .input('GhiChu', sql.NVarChar(255), ghiChu || null)
      .execute('dbo.tran_DongHocPhiVaBaoLuu');

    res.json({
      success: true,
      object: 'tran_DongHocPhiVaBaoLuu + trg_CapNhatTrangThaiDangKy',
      message: baoLuu
        ? 'Đã cập nhật học phí và chuyển trạng thái Bảo lưu thành công!'
        : 'Thu học phí thành công! Trigger đã tự động cập nhật trạng thái thanh toán.',
      data: rs.recordset[0] || null,
    });
  } catch (err) {
    const f = formatSqlError(err);
    res.status(f.status).json({ success: false, message: f.message, code: f.code });
  }
});

module.exports = router;
