const express = require('express');
const { sql, getPool, formatSqlError } = require('../config/db');
const { authenticateToken, requireRoles } = require('../middleware/auth');

const router = express.Router();
router.use(authenticateToken);

// 1. View: vw_BangDiemTongHop
router.get('/bang-diem', requireRoles('GiamDoc', 'GiaoVu', 'GiangVien', 'HocVien'), async (req, res) => {
  try {
    const pool = await getPool(req.user.role);
    const request = pool.request();
    const conds = [];

    if (req.query.maLop) {
      request.input('MaLop', sql.Int, Number(req.query.maLop));
      conds.push('MaLop = @MaLop');
    }
    if (req.user.role === 'HocVien' && req.user.maHocVien) {
      request.input('MaHV', sql.Int, req.user.maHocVien);
      conds.push('MaHocVien = @MaHV');
    }

    let query = 'SELECT * FROM dbo.vw_BangDiemTongHop';
    if (conds.length) query += ` WHERE ${conds.join(' AND ')}`;
    query += ' ORDER BY MaLop, MaCodeHV;';

    const rs = await request.query(query);
    res.json({ success: true, object: 'vw_BangDiemTongHop', data: rs.recordset });
  } catch (err) {
    const f = formatSqlError(err);
    res.status(f.status).json({ success: false, message: f.message, code: f.code });
  }
});

// 2. Function (iTVF): fn_TinhDiemTBVaXepLoai
router.get('/tinh-diem-tb', requireRoles('GiamDoc', 'GiaoVu', 'GiangVien', 'HocVien'), async (req, res) => {
  const { cc, gk, ck } = req.query;
  try {
    const pool = await getPool(req.user.role);
    const rs = await pool.request()
      .input('CC', sql.Decimal(4, 2), cc !== undefined && cc !== '' ? Number(cc) : null)
      .input('GK', sql.Decimal(4, 2), gk !== undefined && gk !== '' ? Number(gk) : null)
      .input('CK', sql.Decimal(4, 2), ck !== undefined && ck !== '' ? Number(ck) : null)
      .query(`SELECT * FROM dbo.fn_TinhDiemTBVaXepLoai(@CC, @GK, @CK);`);
    res.json({ success: true, object: 'fn_TinhDiemTBVaXepLoai', data: rs.recordset[0] });
  } catch (err) {
    const f = formatSqlError(err);
    res.status(f.status).json({ success: false, message: f.message, code: f.code });
  }
});

// 3. Stored Procedure + Trigger: sp_NhapDiemThi + trg_TuDongXetTotNghiep
router.post('/nhap-diem', requireRoles('GiamDoc', 'GiaoVu', 'GiangVien'), async (req, res) => {
  const { maPhieu, diemChuyenCan, diemGiuaKy, diemCuoiKy } = req.body || {};
  try {
    const pool = await getPool(req.user.role);
    const parseScore = (v) => (v === undefined || v === null || v === '' ? null : Number(v));

    const rs = await pool.request()
      .input('MaPhieu', sql.Int, Number(maPhieu))
      .input('DiemChuyenCan', sql.Decimal(4, 2), parseScore(diemChuyenCan))
      .input('DiemGiuaKy', sql.Decimal(4, 2), parseScore(diemGiuaKy))
      .input('DiemCuoiKy', sql.Decimal(4, 2), parseScore(diemCuoiKy))
      .execute('dbo.sp_NhapDiemThi');

    res.json({
      success: true,
      object: 'sp_NhapDiemThi + trg_TuDongXetTotNghiep',
      message: 'Lưu điểm thành công! Trigger đã tự động tính điểm TB, xếp loại và xét tốt nghiệp.',
      data: rs.recordset[0] || null,
    });
  } catch (err) {
    const f = formatSqlError(err);
    res.status(f.status).json({ success: false, message: f.message, code: f.code });
  }
});

// 4. Transaction: tran_CapChungChiHangLoat
router.post('/cap-chung-chi', requireRoles('GiamDoc', 'GiaoVu'), async (req, res) => {
  const { maLop } = req.body || {};
  try {
    const pool = await getPool(req.user.role);
    const rs = await pool.request()
      .input('MaLop', sql.Int, Number(maLop))
      .output('SoLuongCap', sql.Int)
      .execute('dbo.tran_CapChungChiHangLoat');

    res.json({
      success: true,
      object: 'tran_CapChungChiHangLoat',
      message: `Đã cấp chứng chỉ hàng loạt thành công cho ${rs.output.SoLuongCap} học viên!`,
      data: { soLuongCap: rs.output.SoLuongCap, danhSach: rs.recordset },
    });
  } catch (err) {
    const f = formatSqlError(err);
    res.status(f.status).json({ success: false, message: f.message, code: f.code });
  }
});

module.exports = router;
