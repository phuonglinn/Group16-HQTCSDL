const express = require('express');
const { sql, getPool, formatSqlError } = require('../config/db');
const { authenticateToken, requireRoles } = require('../middleware/auth');

const router = express.Router();
router.use(authenticateToken);

// 1. View: vw_DanhSachLopMo
router.get('/lop-mo', async (req, res) => {
  try {
    const pool = await getPool(req.user.role);
    const rs = await pool.request().query(`SELECT * FROM dbo.vw_DanhSachLopMo ORDER BY MaLop DESC;`);
    res.json({ success: true, object: 'vw_DanhSachLopMo', data: rs.recordset });
  } catch (err) {
    const f = formatSqlError(err);
    res.status(f.status).json({ success: false, message: f.message, code: f.code });
  }
});

// 2. Function: fn_DemSoChoTrong
router.get('/cho-trong/:maLop', async (req, res) => {
  try {
    const pool = await getPool(req.user.role);
    const rs = await pool.request()
      .input('MaLop', sql.Int, Number(req.params.maLop))
      .query(`SELECT dbo.fn_DemSoChoTrong(@MaLop) AS SoChoTrong;`);
    res.json({ success: true, object: 'fn_DemSoChoTrong', data: rs.recordset[0] });
  } catch (err) {
    const f = formatSqlError(err);
    res.status(f.status).json({ success: false, message: f.message, code: f.code });
  }
});

// 3. Stored Procedure: sp_MoLopHocMoi
router.post('/mo-lop', requireRoles('GiamDoc', 'GiaoVu'), async (req, res) => {
  const {
    maCodeLop, tenLop, maKhoaHoc, maGiangVien, maPhong,
    ngayKhaiGiang, ngayKetThucDuKien, siSoToiDa,
  } = req.body || {};

  try {
    const pool = await getPool(req.user.role);
    const rs = await pool.request()
      .input('MaCodeLop', sql.VarChar(30), maCodeLop)
      .input('TenLop', sql.NVarChar(120), tenLop)
      .input('MaKhoaHoc', sql.Int, Number(maKhoaHoc))
      .input('MaGiangVien', sql.Int, Number(maGiangVien))
      .input('MaPhong', sql.Int, Number(maPhong))
      .input('NgayKhaiGiang', sql.Date, ngayKhaiGiang)
      .input('NgayKetThucDuKien', sql.Date, ngayKetThucDuKien)
      .input('SiSoToiDa', sql.Int, Number(siSoToiDa))
      .output('MaLopMoi', sql.Int)
      .execute('dbo.sp_MoLopHocMoi');

    res.status(201).json({
      success: true,
      object: 'sp_MoLopHocMoi',
      message: `Mở lớp học mới thành công (MaLopMoi = ${rs.output.MaLopMoi}).`,
      data: { maLopMoi: rs.output.MaLopMoi },
    });
  } catch (err) {
    const f = formatSqlError(err);
    res.status(f.status).json({ success: false, message: f.message, code: f.code });
  }
});

// 4. Đăng ký học viên vào lớp (kích hoạt Trigger trg_KiemTraSiSoToiDa & trg_CapNhatTrangThaiDangKy)
router.post('/dang-ky-lop', requireRoles('GiamDoc', 'GiaoVu', 'KeToan'), async (req, res) => {
  const { maHocVien, maLop, tyLeUuDai, soTienDaDong, ghiChu } = req.body || {};
  try {
    const pool = await getPool(req.user.role);

    // Lấy học phí gốc và đối tượng ưu đãi để gọi Function fn_TinhHocPhiSauUuDai
    const infoRs = await pool.request()
      .input('MaLop', sql.Int, Number(maLop))
      .input('MaHV', sql.Int, Number(maHocVien))
      .query(`
        SELECT kh.HocPhiGoc, hv.DoiTuongUuDai
        FROM dbo.LopHoc l
        INNER JOIN dbo.KhoaHoc kh ON l.MaKhoaHoc = kh.MaKhoaHoc
        CROSS JOIN dbo.HocVien hv
        WHERE l.MaLop = @MaLop AND hv.MaHocVien = @MaHV;
      `);

    if (!infoRs.recordset.length) {
      return res.status(404).json({ success: false, message: 'Không tìm thấy học viên hoặc lớp học.' });
    }

    const { HocPhiGoc, DoiTuongUuDai } = infoRs.recordset[0];
    const customRate = tyLeUuDai !== undefined && tyLeUuDai !== '' && tyLeUuDai !== null ? Number(tyLeUuDai) : null;

    const feeRs = await pool.request()
      .input('HocPhiGoc', sql.Decimal(18, 2), HocPhiGoc)
      .input('DoiTuongUuDai', sql.NVarChar(30), DoiTuongUuDai)
      .input('TyLeTuyChinh', sql.Decimal(5, 2), customRate)
      .query(`SELECT dbo.fn_TinhHocPhiSauUuDai(@HocPhiGoc, @DoiTuongUuDai, @TyLeTuyChinh) AS HocPhiPhaiDong;`);

    const hocPhiPhaiDong = feeRs.recordset[0].HocPhiPhaiDong;
    const appliedRate = customRate !== null
      ? customRate
      : (HocPhiGoc > 0 ? Math.round(((HocPhiGoc - hocPhiPhaiDong) / HocPhiGoc) * 10000) / 100 : 0);
    const maCodePhieu = `PDK-${Date.now().toString().slice(-8)}-${maHocVien}`;

    await pool.request()
      .input('MaCodePhieu', sql.VarChar(30), maCodePhieu)
      .input('MaHocVien', sql.Int, Number(maHocVien))
      .input('MaLop', sql.Int, Number(maLop))
      .input('HocPhiGoc', sql.Decimal(18, 2), HocPhiGoc)
      .input('TyLeUuDai', sql.Decimal(5, 2), appliedRate)
      .input('HocPhiPhaiDong', sql.Decimal(18, 2), hocPhiPhaiDong)
      .input('SoTienDaDong', sql.Decimal(18, 2), Number(soTienDaDong || 0))
      .input('GhiChu', sql.NVarChar(255), ghiChu || null)
      .query(`
        INSERT INTO dbo.PhieuDangKy (
          MaCodePhieu, MaHocVien, MaLop, HocPhiGoc, TyLeUuDai,
          HocPhiPhaiDong, SoTienDaDong, TrangThaiHoc, GhiChu
        )
        VALUES (
          @MaCodePhieu, @MaHocVien, @MaLop, @HocPhiGoc, @TyLeUuDai,
          @HocPhiPhaiDong, @SoTienDaDong, N'Đang học', @GhiChu
        );
      `);

    res.status(201).json({
      success: true,
      object: 'trg_KiemTraSiSoToiDa + fn_TinhHocPhiSauUuDai',
      message: `Đăng ký học viên thành công! Mã phiếu: ${maCodePhieu}. Học phí phải đóng: ${Number(hocPhiPhaiDong).toLocaleString('vi-VN')} đ.`,
      data: { maCodePhieu, hocPhiPhaiDong, appliedRate },
    });
  } catch (err) {
    const f = formatSqlError(err);
    res.status(f.status).json({ success: false, message: f.message, code: f.code });
  }
});

// 5. Transaction: tran_ChuyenLopHocVien
router.post('/chuyen-lop', requireRoles('GiamDoc', 'GiaoVu'), async (req, res) => {
  const { maPhieuCu, maLopMoi, lyDo } = req.body || {};
  try {
    const pool = await getPool(req.user.role);
    const rs = await pool.request()
      .input('MaPhieuCu', sql.Int, Number(maPhieuCu))
      .input('MaLopMoi', sql.Int, Number(maLopMoi))
      .input('LyDo', sql.NVarChar(255), lyDo || 'Chuyển lớp theo nguyện vọng học viên')
      .output('MaPhieuMoi', sql.Int)
      .execute('dbo.tran_ChuyenLopHocVien');

    res.json({
      success: true,
      object: 'tran_ChuyenLopHocVien',
      message: `Chuyển lớp thành công trong Transaction! Mã phiếu mới: #${rs.output.MaPhieuMoi}.`,
      data: { maPhieuMoi: rs.output.MaPhieuMoi },
    });
  } catch (err) {
    const f = formatSqlError(err);
    res.status(f.status).json({ success: false, message: f.message, code: f.code });
  }
});

module.exports = router;
