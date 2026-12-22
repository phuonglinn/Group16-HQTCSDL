/*==============================================================================
  BÀI TẬP LỚN HQTCSDL - GROUP 16 (K66, CNTT - TLU)
  PHÂN HỆ 2 (TV2): ĐĂNG KÝ HỌC & THU HỌC PHÍ
  File: 03_Objects_Security/04_Objects_TV2_HocPhi.sql
  Gồm đúng 5 đối tượng:
    1. Function:    dbo.fn_TinhHocPhiSauUuDai
    2. View:        dbo.vw_CongNoHocPhi
    3. Procedure:   dbo.sp_XuatHoaDonHocPhi
    4. Trigger:     dbo.trg_CapNhatTrangThaiDangKy
    5. Transaction: dbo.tran_DongHocPhiVaBaoLuu
==============================================================================*/

USE QuanLyTrungTamNgoaiNgu;
GO

/*------------------------------------------------------------------------------
  1. FUNCTION: fn_TinhHocPhiSauUuDai
     Mục đích: Tính số tiền học phí phải đóng sau khi áp dụng ưu đãi theo
               đối tượng học viên hoặc tỷ lệ tùy chỉnh.
------------------------------------------------------------------------------*/
CREATE OR ALTER FUNCTION dbo.fn_TinhHocPhiSauUuDai (
    @HocPhiGoc     DECIMAL(18,2),
    @DoiTuongUuDai NVARCHAR(30) = N'Không',
    @TyLeTuyChinh  DECIMAL(5,2) = NULL
)
RETURNS DECIMAL(18,2)
AS
BEGIN
    DECLARE @TyLe DECIMAL(5,2);

    IF @TyLeTuyChinh IS NOT NULL AND @TyLeTuyChinh >= 0 AND @TyLeTuyChinh <= 100
        SET @TyLe = @TyLeTuyChinh;
    ELSE
        SET @TyLe = CASE @DoiTuongUuDai
            WHEN N'Học bổng'             THEN 25.00
            WHEN N'Học viên cũ'          THEN 15.00
            WHEN N'Học sinh - Sinh viên' THEN 10.00
            WHEN N'Nhóm 3+ người'        THEN  8.00
            ELSE 0.00
        END;

    IF @HocPhiGoc < 0 RETURN 0;
    RETURN ROUND(@HocPhiGoc * (100.0 - @TyLe) / 100.0, 0);
END;
GO

/*------------------------------------------------------------------------------
  2. VIEW: vw_CongNoHocPhi
     Mục đích: Báo cáo công nợ học phí chi tiết theo từng phiếu đăng ký.
------------------------------------------------------------------------------*/
CREATE OR ALTER VIEW dbo.vw_CongNoHocPhi
AS
SELECT
    p.MaPhieu,
    p.MaCodePhieu,
    hv.MaHocVien,
    hv.MaCodeHV,
    hv.HoTen          AS TenHocVien,
    hv.SoDienThoai,
    hv.DoiTuongUuDai,
    l.MaLop,
    l.MaCodeLop,
    l.TenLop,
    kh.TenKhoaHoc,
    p.NgayDangKy,
    p.HocPhiGoc,
    p.TyLeUuDai,
    p.HocPhiGoc - p.HocPhiPhaiDong AS SoTienGiam,
    p.HocPhiPhaiDong,
    p.SoTienDaDong,
    p.HocPhiPhaiDong - p.SoTienDaDong AS SoTienConNo,
    p.TrangThaiThanhToan,
    p.TrangThaiHoc,
    p.NgayDongGanNhat,
    p.GhiChu
FROM dbo.PhieuDangKy p
INNER JOIN dbo.HocVien hv ON p.MaHocVien = hv.MaHocVien
INNER JOIN dbo.LopHoc  l  ON p.MaLop     = l.MaLop
INNER JOIN dbo.KhoaHoc kh ON l.MaKhoaHoc = kh.MaKhoaHoc;
GO

/*------------------------------------------------------------------------------
  3. STORED PROCEDURE: sp_XuatHoaDonHocPhi
     Mục đích: Xuất thông tin biên lai / hóa đơn thu học phí cho một phiếu
               đăng ký (kèm tính toán lại mức ưu đãi chuẩn từ Function).
------------------------------------------------------------------------------*/
CREATE OR ALTER PROCEDURE dbo.sp_XuatHoaDonHocPhi
    @MaPhieu INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.PhieuDangKy WHERE MaPhieu = @MaPhieu)
        THROW 52001, N'Không tìm thấy phiếu đăng ký để xuất hóa đơn.', 1;

    SELECT
        CONCAT('HD-', p.MaCodePhieu) AS SoHoaDon,
        GETDATE()                    AS NgayXuatHoaDon,
        N'TRUNG TÂM NGOẠI NGỮ TLU - GROUP 16' AS TenDonVi,
        N'175 Tây Sơn, Đống Đa, Hà Nội'       AS DiaChiDonVi,
        p.MaPhieu,
        p.MaCodePhieu,
        hv.MaCodeHV,
        hv.HoTen                     AS TenHocVien,
        hv.SoDienThoai,
        hv.Email,
        hv.DoiTuongUuDai,
        l.MaCodeLop,
        l.TenLop,
        kh.TenKhoaHoc,
        kh.SoBuoi,
        p.HocPhiGoc,
        p.TyLeUuDai,
        dbo.fn_TinhHocPhiSauUuDai(p.HocPhiGoc, hv.DoiTuongUuDai, p.TyLeUuDai) AS HocPhiTheoQuyDinh,
        p.HocPhiGoc - p.HocPhiPhaiDong AS SoTienUuDai,
        p.HocPhiPhaiDong,
        p.SoTienDaDong,
        p.HocPhiPhaiDong - p.SoTienDaDong AS SoTienConNo,
        p.TrangThaiThanhToan,
        p.TrangThaiHoc,
        p.NgayDongGanNhat,
        p.GhiChu
    FROM dbo.PhieuDangKy p
    INNER JOIN dbo.HocVien hv ON p.MaHocVien = hv.MaHocVien
    INNER JOIN dbo.LopHoc  l  ON p.MaLop     = l.MaLop
    INNER JOIN dbo.KhoaHoc kh ON l.MaKhoaHoc = kh.MaKhoaHoc
    WHERE p.MaPhieu = @MaPhieu;

    INSERT INTO dbo.NhatKyHeThong (TenBang, HanhDong, MaBanGhi, NoiDung)
    VALUES (N'PhieuDangKy', N'INSERT', CAST(@MaPhieu AS NVARCHAR(50)),
            CONCAT(N'Xuất hóa đơn học phí cho phiếu #', @MaPhieu));
END;
GO

/*------------------------------------------------------------------------------
  4. TRIGGER: trg_CapNhatTrangThaiDangKy
     Mục đích: Tự động cập nhật TrangThaiThanhToan và NgayDongGanNhat mỗi khi
               thêm mới hoặc thay đổi SoTienDaDong / HocPhiPhaiDong.
------------------------------------------------------------------------------*/
CREATE OR ALTER TRIGGER dbo.trg_CapNhatTrangThaiDangKy
ON dbo.PhieuDangKy
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF TRIGGER_NESTLEVEL() > 1 RETURN;

    IF NOT EXISTS (SELECT 1 FROM deleted) OR UPDATE(SoTienDaDong) OR UPDATE(HocPhiPhaiDong)
    BEGIN
        UPDATE p
        SET p.TrangThaiThanhToan = CASE
                WHEN p.TrangThaiThanhToan = N'Đã hoàn tiền' THEN N'Đã hoàn tiền'
                WHEN i.SoTienDaDong <= 0 THEN N'Chưa đóng'
                WHEN i.SoTienDaDong >= i.HocPhiPhaiDong THEN N'Đã thanh toán'
                ELSE N'Đóng một phần'
            END,
            p.NgayDongGanNhat = CASE
                WHEN i.SoTienDaDong > ISNULL(d.SoTienDaDong, 0) THEN GETDATE()
                ELSE p.NgayDongGanNhat
            END
        FROM dbo.PhieuDangKy p
        INNER JOIN inserted i ON p.MaPhieu = i.MaPhieu
        LEFT  JOIN deleted  d ON i.MaPhieu = d.MaPhieu;
    END
END;
GO

/*------------------------------------------------------------------------------
  5. TRANSACTION: tran_DongHocPhiVaBaoLuu
     Mục đích: Đóng học phí (và tùy chọn chuyển trạng thái Bảo lưu) nguyên tử.
               Kiểm tra không đóng vượt công nợ; nếu có lỗi thì ROLLBACK toàn bộ.
------------------------------------------------------------------------------*/
CREATE OR ALTER PROCEDURE dbo.tran_DongHocPhiVaBaoLuu
    @MaPhieu      INT,
    @SoTienDong   DECIMAL(18,2),
    @BaoLuu       BIT = 0,
    @GhiChu       NVARCHAR(255) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @PhaiDong DECIMAL(18,2), @DaDong DECIMAL(18,2), @TrangThaiHoc NVARCHAR(20), @MaHV INT;

        SELECT
            @PhaiDong     = HocPhiPhaiDong,
            @DaDong       = SoTienDaDong,
            @TrangThaiHoc = TrangThaiHoc,
            @MaHV         = MaHocVien
        FROM dbo.PhieuDangKy WITH (UPDLOCK, HOLDLOCK)
        WHERE MaPhieu = @MaPhieu;

        IF @MaHV IS NULL
            THROW 52201, N'Không tìm thấy phiếu đăng ký.', 1;

        IF @TrangThaiHoc IN (N'Đã hủy', N'Đã chuyển lớp')
            THROW 52202, N'Phiếu đăng ký đã hủy hoặc đã chuyển lớp, không thể thu học phí.', 1;

        IF @SoTienDong < 0
            THROW 52203, N'Số tiền đóng không được là số âm.', 1;

        IF @SoTienDong = 0 AND @BaoLuu = 0
            THROW 52204, N'Vui lòng nhập số tiền đóng lớn hơn 0 hoặc chọn bảo lưu.', 1;

        IF (@DaDong + @SoTienDong) > @PhaiDong
        BEGIN
            DECLARE @ConNo DECIMAL(18,2) = @PhaiDong - @DaDong;
            DECLARE @ErrTien NVARCHAR(250) = CONCAT(
                N'Số tiền đóng (', FORMAT(@SoTienDong, 'N0'),
                N' đ) vượt quá công nợ còn lại (', FORMAT(@ConNo, 'N0'), N' đ).'
            );
            THROW 52205, @ErrTien, 1;
        END

        -- Cập nhật số tiền đã đóng (trigger trg_CapNhatTrangThaiDangKy sẽ tự đổi TrangThaiThanhToan)
        UPDATE dbo.PhieuDangKy
        SET SoTienDaDong = @DaDong + @SoTienDong,
            TrangThaiHoc = CASE WHEN @BaoLuu = 1 THEN N'Bảo lưu' ELSE TrangThaiHoc END,
            GhiChu = CASE
                WHEN @GhiChu IS NOT NULL AND LEN(LTRIM(RTRIM(@GhiChu))) > 0
                    THEN CONCAT(ISNULL(GhiChu, N''), N' | ', @GhiChu)
                ELSE GhiChu
            END
        WHERE MaPhieu = @MaPhieu;

        -- Nếu chọn bảo lưu thì đồng bộ trạng thái học viên nếu không còn lớp nào đang học khác
        IF @BaoLuu = 1
        BEGIN
            IF NOT EXISTS (
                SELECT 1 FROM dbo.PhieuDangKy
                WHERE MaHocVien = @MaHV
                  AND MaPhieu <> @MaPhieu
                  AND TrangThaiHoc = N'Đang học'
            )
            BEGIN
                UPDATE dbo.HocVien
                SET TrangThai = N'Bảo lưu'
                WHERE MaHocVien = @MaHV;
            END
        END

        INSERT INTO dbo.NhatKyHeThong (TenBang, HanhDong, MaBanGhi, GiaTriCu, GiaTriMoi, NoiDung)
        VALUES (
            N'PhieuDangKy', N'TRANSACTION', CAST(@MaPhieu AS NVARCHAR(50)),
            CONCAT(N'DaDong=', @DaDong, N'; TTHoc=', @TrangThaiHoc),
            CONCAT(N'DaDong=', @DaDong + @SoTienDong, N'; BaoLuu=', @BaoLuu),
            CONCAT(N'Thu học phí ', FORMAT(@SoTienDong, 'N0'), N' đ',
                   CASE WHEN @BaoLuu = 1 THEN N' và chuyển trạng thái Bảo lưu' ELSE N'' END,
                   N' cho phiếu #', @MaPhieu)
        );

        COMMIT TRANSACTION;

        SELECT * FROM dbo.vw_CongNoHocPhi WHERE MaPhieu = @MaPhieu;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

/*------------------------------------------------------------------------------
  Cấp quyền TV2
------------------------------------------------------------------------------*/
IF DATABASE_PRINCIPAL_ID('role_GiamDoc') IS NOT NULL
BEGIN
    GRANT SELECT  ON dbo.vw_CongNoHocPhi         TO role_GiamDoc, role_GiaoVu, role_KeToan, role_HocVien;
    GRANT EXECUTE ON dbo.fn_TinhHocPhiSauUuDai   TO role_GiamDoc, role_GiaoVu, role_KeToan, role_HocVien;
    GRANT EXECUTE ON dbo.sp_XuatHoaDonHocPhi     TO role_GiamDoc, role_KeToan, role_HocVien;
    GRANT EXECUTE ON dbo.tran_DongHocPhiVaBaoLuu TO role_GiamDoc, role_KeToan;
END
GO

PRINT N'Hoàn tất tạo 5 đối tượng TV2 (Đăng ký & Thu học phí).';
GO
