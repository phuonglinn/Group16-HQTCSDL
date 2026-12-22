/*==============================================================================
  BÀI TẬP LỚN HQTCSDL - GROUP 16 (K66, CNTT - TLU)
  GVHD: Lê Thị Tú Kiên
  File: 03_Objects_Security/05_TestCases.sql
  Mô tả: Kịch bản kiểm thử toàn bộ 25 đối tượng CSDL (5 TV x 5 đối tượng)
         và kiểm thử phân quyền RBAC. Các test ghi dữ liệu đều được đặt trong
         TRANSACTION + ROLLBACK (hoặc dọn dẹp sạch) để không làm hỏng dữ liệu mẫu.
==============================================================================*/

USE QuanLyTrungTamNgoaiNgu;
GO

SET NOCOUNT ON;
PRINT N'=====================================================================';
PRINT N' BẮT ĐẦU KIỂM THỬ 25 ĐỐI TƯỢNG CSDL - GROUP 16 (QUẢN LÝ TRUNG TÂM NN)';
PRINT N'=====================================================================';
GO

/*==============================================================================
  PHẦN 1: TV1 - KHÓA HỌC & XẾP LỚP
==============================================================================*/
PRINT N'';
PRINT N'--- [TV1] 1.1 View vw_DanhSachLopMo ---';
SELECT TOP 5 MaCodeLop, TenLop, TenGiangVien, TenPhong, SiSoHienTai, SiSoToiDa, SoChoTrong, TinhTrangCho
FROM dbo.vw_DanhSachLopMo
ORDER BY MaLop;

PRINT N'--- [TV1] 1.2 Function fn_DemSoChoTrong ---';
SELECT MaLop, MaCodeLop, SiSoToiDa, SiSoHienTai, dbo.fn_DemSoChoTrong(MaLop) AS SoChoTrong_FN
FROM dbo.LopHoc
WHERE MaCodeLop IN ('IELTSF-K01', 'TOEIC65-K03');

PRINT N'--- [TV1] 1.3 Procedure sp_MoLopHocMoi (Positive + Rollback) ---';
BEGIN TRY
    BEGIN TRANSACTION;
    DECLARE @NewLop INT;
    DECLARE @Today DATE = CAST(GETDATE() AS DATE);
    EXEC dbo.sp_MoLopHocMoi
        @MaCodeLop         = 'TEST-K99',
        @TenLop            = N'Lớp kiểm thử tự động K99',
        @MaKhoaHoc         = 1,
        @MaGiangVien       = 1,
        @MaPhong           = 2,
        @NgayKhaiGiang     = @Today,
        @NgayKetThucDuKien = '2027-03-01',
        @SiSoToiDa         = 10,
        @MaLopMoi          = @NewLop OUTPUT;
    PRINT N'[PASS] sp_MoLopHocMoi tạo lớp thành công, MaLopMoi = ' + CAST(@NewLop AS NVARCHAR(20));
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT N'[FAIL] sp_MoLopHocMoi: ' + ERROR_MESSAGE();
END CATCH;

PRINT N'--- [TV1] 1.4 Trigger trg_KiemTraSiSoToiDa (Negative: lớp TOEIC65-K03 đã đầy 3/3) ---';
BEGIN TRY
    INSERT INTO dbo.PhieuDangKy (MaCodePhieu, MaHocVien, MaLop, HocPhiGoc, TyLeUuDai, HocPhiPhaiDong, SoTienDaDong, TrangThaiHoc)
    VALUES ('PDK-TEST-FULL', 6, 5, 4200000, 0, 4200000, 0, N'Đang học');
    PRINT N'[FAIL] Trigger không chặn khi lớp đã đầy!';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT N'[PASS] trg_KiemTraSiSoToiDa đã chặn đúng: ' + ERROR_MESSAGE();
END CATCH;

PRINT N'--- [TV1] 1.5 Transaction tran_ChuyenLopHocVien (Positive + Rollback) ---';
BEGIN TRY
    BEGIN TRANSACTION;
    DECLARE @NewPDK INT;
    -- Chuyển phiếu #1 (IELTSF-K01) sang lớp #2 (IELTSF-K02)
    EXEC dbo.tran_ChuyenLopHocVien
        @MaPhieuCu  = 1,
        @MaLopMoi   = 2,
        @LyDo       = N'Test chuyển lớp',
        @MaPhieuMoi = @NewPDK OUTPUT;
    PRINT N'[PASS] tran_ChuyenLopHocVien thành công, MaPhieuMoi = ' + CAST(@NewPDK AS NVARCHAR(20));
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT N'[FAIL] tran_ChuyenLopHocVien: ' + ERROR_MESSAGE();
END CATCH;
GO

/*==============================================================================
  PHẦN 2: TV2 - ĐĂNG KÝ HỌC & THU HỌC PHÍ
==============================================================================*/
PRINT N'';
PRINT N'--- [TV2] 2.1 View vw_CongNoHocPhi ---';
SELECT TOP 5 MaCodePhieu, TenHocVien, MaCodeLop, HocPhiPhaiDong, SoTienDaDong, SoTienConNo, TrangThaiThanhToan
FROM dbo.vw_CongNoHocPhi
WHERE SoTienConNo > 0
ORDER BY SoTienConNo DESC;

PRINT N'--- [TV2] 2.2 Function fn_TinhHocPhiSauUuDai ---';
SELECT
    dbo.fn_TinhHocPhiSauUuDai(5500000, N'Không', NULL)                AS KhongUuDai,
    dbo.fn_TinhHocPhiSauUuDai(5500000, N'Học sinh - Sinh viên', NULL) AS HSSV_10pt,
    dbo.fn_TinhHocPhiSauUuDai(5500000, N'Học viên cũ', NULL)          AS Cu_15pt,
    dbo.fn_TinhHocPhiSauUuDai(5500000, N'Học bổng', NULL)             AS HocBong_25pt;

PRINT N'--- [TV2] 2.3 Procedure sp_XuatHoaDonHocPhi ---';
BEGIN TRY
    EXEC dbo.sp_XuatHoaDonHocPhi @MaPhieu = 1;
    PRINT N'[PASS] sp_XuatHoaDonHocPhi thực thi thành công.';
END TRY
BEGIN CATCH
    PRINT N'[FAIL] sp_XuatHoaDonHocPhi: ' + ERROR_MESSAGE();
END CATCH;

PRINT N'--- [TV2] 2.4 Trigger trg_CapNhatTrangThaiDangKy (Đóng 1 phần -> Đóng đủ + Rollback) ---';
BEGIN TRY
    BEGIN TRANSACTION;
    -- Phiếu #4 hiện Chưa đóng (0 / 5,060,000)
    UPDATE dbo.PhieuDangKy SET SoTienDaDong = 2000000 WHERE MaPhieu = 4;
    DECLARE @TT1 NVARCHAR(20) = (SELECT TrangThaiThanhToan FROM dbo.PhieuDangKy WHERE MaPhieu = 4);
    UPDATE dbo.PhieuDangKy SET SoTienDaDong = 5060000 WHERE MaPhieu = 4;
    DECLARE @TT2 NVARCHAR(20) = (SELECT TrangThaiThanhToan FROM dbo.PhieuDangKy WHERE MaPhieu = 4);
    IF @TT1 = N'Đóng một phần' AND @TT2 = N'Đã thanh toán'
        PRINT N'[PASS] trg_CapNhatTrangThaiDangKy tự cập nhật: ' + @TT1 + N' -> ' + @TT2;
    ELSE
        PRINT N'[FAIL] Trạng thái không đúng: ' + ISNULL(@TT1, '') + N' -> ' + ISNULL(@TT2, '');
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT N'[FAIL] trg_CapNhatTrangThaiDangKy: ' + ERROR_MESSAGE();
END CATCH;

PRINT N'--- [TV2] 2.5 Transaction tran_DongHocPhiVaBaoLuu (Positive + Rollback) ---';
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.tran_DongHocPhiVaBaoLuu @MaPhieu = 4, @SoTienDong = 1000000, @BaoLuu = 1, @GhiChu = N'Test đóng cọc & bảo lưu';
    PRINT N'[PASS] tran_DongHocPhiVaBaoLuu thành công.';
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT N'[FAIL] tran_DongHocPhiVaBaoLuu: ' + ERROR_MESSAGE();
END CATCH;
GO

/*==============================================================================
  PHẦN 3: TV3 - ĐIỂM DANH & LỊCH GIẢNG DẠY
==============================================================================*/
PRINT N'';
PRINT N'--- [TV3] 3.1 View vw_ThoiKhoaBieuChiTiet ---';
SELECT TOP 5 MaLich, MaCodeLop, TenGiangVien, TenPhong, NgayHoc, CaHoc, TrangThaiBuoi, ChoPhepDiemDanh
FROM dbo.vw_ThoiKhoaBieuChiTiet
ORDER BY NgayHoc DESC;

PRINT N'--- [TV3] 3.2 Function fn_TinhTyLeChuyenCan ---';
SELECT
    dbo.fn_TinhTyLeChuyenCan(1, 4)  AS HV1_Lop4_PhanTram,
    dbo.fn_TinhTyLeChuyenCan(12, 4) AS HV12_Lop4_PhanTram;

PRINT N'--- [TV3] 3.3 Procedure sp_XepLichKiemTraTrung (Negative: trùng lịch phòng/GV) ---';
BEGIN TRY
    DECLARE @NgayTrung DATE, @CaTrung TINYINT, @PhongTrung INT, @GVTrung INT, @LichOut INT;
    SELECT TOP 1 @NgayTrung = NgayHoc, @CaTrung = CaHoc, @PhongTrung = MaPhong, @GVTrung = MaGiangVien
    FROM dbo.LichHoc WHERE MaLich = 5;
    EXEC dbo.sp_XepLichKiemTraTrung
        @MaLop = 2, @MaGiangVien = @GVTrung, @MaPhong = @PhongTrung,
        @NgayHoc = @NgayTrung, @CaHoc = @CaTrung, @MaLichMoi = @LichOut OUTPUT;
    PRINT N'[FAIL] Không phát hiện trùng lịch!';
END TRY
BEGIN CATCH
    PRINT N'[PASS] sp_XepLichKiemTraTrung đã chặn trùng lịch: ' + ERROR_MESSAGE();
END CATCH;

PRINT N'--- [TV3] 3.4 Trigger trg_CamDiemDanhQuaHan (Negative: buổi #1 quá 20 ngày) ---';
BEGIN TRY
    UPDATE dbo.DiemDanh SET TrangThai = N'Vắng không phép' WHERE MaLich = 1 AND MaHocVien = 1;
    PRINT N'[FAIL] Trigger không chặn sửa điểm danh quá hạn!';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT N'[PASS] trg_CamDiemDanhQuaHan đã chặn đúng: ' + ERROR_MESSAGE();
END CATCH;

PRINT N'--- [TV3] 3.5 Transaction tran_BaoNghiVaDayBu (Positive + Rollback) ---';
BEGIN TRY
    BEGIN TRANSACTION;
    DECLARE @LichBu INT;
    DECLARE @NgayBu DATE = DATEADD(DAY, 20, CAST(GETDATE() AS DATE));
    EXEC dbo.tran_BaoNghiVaDayBu
        @MaLichGoc   = 5,
        @LyDoNghi    = N'Test giảng viên công tác',
        @NgayDayBu   = @NgayBu,
        @CaDayBu     = 6,
        @MaLichBuMoi = @LichBu OUTPUT;
    PRINT N'[PASS] tran_BaoNghiVaDayBu thành công, MaLichBuMoi = ' + CAST(@LichBu AS NVARCHAR(20));
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT N'[FAIL] tran_BaoNghiVaDayBu: ' + ERROR_MESSAGE();
END CATCH;
GO

/*==============================================================================
  PHẦN 4: TV4 - ĐIỂM THI & CẤP CHỨNG CHỈ
==============================================================================*/
PRINT N'';
PRINT N'--- [TV4] 4.1 Function fn_TinhDiemTBVaXepLoai ---';
SELECT * FROM dbo.fn_TinhDiemTBVaXepLoai(9.0, 8.5, 9.0);
SELECT * FROM dbo.fn_TinhDiemTBVaXepLoai(4.0, 4.5, 4.0);

PRINT N'--- [TV4] 4.2 View vw_BangDiemTongHop ---';
SELECT TOP 5 MaCodePhieu, TenHocVien, MaCodeLop, TyLeChuyenCan, DiemTrungBinh, XepLoai, KetQuaTotNghiep, SoChungChi
FROM dbo.vw_BangDiemTongHop
WHERE MaLop = 4;

PRINT N'--- [TV4] 4.3 & 4.4 sp_NhapDiemThi + Trigger trg_TuDongXetTotNghiep (Rollback) ---';
BEGIN TRY
    BEGIN TRANSACTION;
    -- Nhập điểm cuối kỳ cho phiếu #1 (IELTSF-K01)
    EXEC dbo.sp_NhapDiemThi @MaPhieu = 1, @DiemChuyenCan = 9.5, @DiemGiuaKy = 8.0, @DiemCuoiKy = 8.5;
    DECLARE @KQ NVARCHAR(30) = (SELECT KetQuaTotNghiep FROM dbo.KetQuaHocTap WHERE MaPhieu = 1);
    PRINT N'[PASS] sp_NhapDiemThi + trg_TuDongXetTotNghiep -> KetQuaTotNghiep = ' + ISNULL(@KQ, N'NULL');
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT N'[FAIL] sp_NhapDiemThi: ' + ERROR_MESSAGE();
END CATCH;

PRINT N'--- [TV4] 4.5 Transaction tran_CapChungChiHangLoat (Lớp 4 + Rollback) ---';
BEGIN TRY
    BEGIN TRANSACTION;
    DECLARE @SoCC INT;
    EXEC dbo.tran_CapChungChiHangLoat @MaLop = 4, @SoLuongCap = @SoCC OUTPUT;
    PRINT N'[PASS] tran_CapChungChiHangLoat đã cấp ' + CAST(@SoCC AS NVARCHAR(10)) + N' chứng chỉ.';
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT N'[FAIL] tran_CapChungChiHangLoat: ' + ERROR_MESSAGE();
END CATCH;
GO

/*==============================================================================
  PHẦN 5: TV5 - LƯƠNG GIẢNG VIÊN & THỐNG KÊ
==============================================================================*/
PRINT N'';
PRINT N'--- [TV5] 5.1 Function fn_TinhLuongGiangVien ---';
SELECT * FROM dbo.fn_TinhLuongGiangVien(1, MONTH(GETDATE()), YEAR(GETDATE()));

PRINT N'--- [TV5] 5.2 View vw_BaoCaoTyLeDatChuan ---';
SELECT MaCodeLop, TenLop, TongSoHocVien, SoDaCoDiem, SoDatChuan, SoDaCapChungChi, TyLeDatChuanPhanTram, DiemTrungBinhLop
FROM dbo.vw_BaoCaoTyLeDatChuan;

PRINT N'--- [TV5] 5.3 Procedure sp_ThongKeDoanhThuThang ---';
EXEC dbo.sp_ThongKeDoanhThuThang @Nam = 2026;

PRINT N'--- [TV5] 5.4 Trigger trg_GhiLogChinhSuaLuong (Negative: cấm xóa lương Đã chi trả) ---';
BEGIN TRY
    DELETE FROM dbo.BangLuong WHERE MaBangLuong = 1;
    PRINT N'[FAIL] Trigger không chặn xóa bảng lương Đã chi trả!';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT N'[PASS] trg_GhiLogChinhSuaLuong đã chặn xóa: ' + ERROR_MESSAGE();
END CATCH;

PRINT N'--- [TV5] 5.5 Transaction tran_ChotLuongThang (Tháng hiện tại + Rollback) ---';
BEGIN TRY
    BEGIN TRANSACTION;
    DECLARE @SoGV INT, @QuyLuong DECIMAL(18,2);
    DECLARE @ThangHT TINYINT = MONTH(GETDATE()), @NamHT SMALLINT = YEAR(GETDATE());
    EXEC dbo.tran_ChotLuongThang
        @Thang        = @ThangHT,
        @Nam          = @NamHT,
        @SoGiangVien  = @SoGV OUTPUT,
        @TongQuyLuong = @QuyLuong OUTPUT;
    PRINT N'[PASS] tran_ChotLuongThang: ' + CAST(@SoGV AS NVARCHAR(10))
        + N' GV, tổng quỹ lương = ' + FORMAT(@QuyLuong, 'N0') + N' đ.';
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT N'[FAIL] tran_ChotLuongThang: ' + ERROR_MESSAGE();
END CATCH;

PRINT N'';
PRINT N'--- KIỂM THỬ BẢO MẬT RBAC (role_HocVien không được đọc BangLuong) ---';
BEGIN TRY
    EXECUTE AS USER = 'usr_HocVien';
    SELECT TOP 1 * FROM dbo.BangLuong;
    REVERT;
    PRINT N'[FAIL] usr_HocVien đọc được BangLuong!';
END TRY
BEGIN CATCH
    IF USER_NAME() = 'usr_HocVien' REVERT;
    PRINT N'[PASS] RBAC chặn usr_HocVien truy cập BangLuong: ' + ERROR_MESSAGE();
END CATCH;

PRINT N'';
PRINT N'=====================================================================';
PRINT N' HOÀN TẤT KIỂM THỬ TOÀN BỘ 25 ĐỐI TƯỢNG + RBAC!';
PRINT N'=====================================================================';
GO
