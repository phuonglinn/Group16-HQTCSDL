/*==============================================================================
  BÀI TẬP LỚN HQTCSDL - GROUP 16 (K66, CNTT - TLU)
  PHÂN HỆ 3 (TV3): ĐIỂM DANH & LỊCH GIẢNG DẠY
  File: 03_Objects_Security/04_Objects_TV3_DiemDanh.sql
  Gồm đúng 5 đối tượng:
    1. Function:    dbo.fn_TinhTyLeChuyenCan
    2. View:        dbo.vw_ThoiKhoaBieuChiTiet
    3. Procedure:   dbo.sp_XepLichKiemTraTrung
    4. Trigger:     dbo.trg_CamDiemDanhQuaHan
    5. Transaction: dbo.tran_BaoNghiVaDayBu
==============================================================================*/

USE QuanLyTrungTamNgoaiNgu;
GO

/*------------------------------------------------------------------------------
  1. FUNCTION: fn_TinhTyLeChuyenCan
     Mục đích: Tính tỷ lệ chuyên cần (%) của 1 học viên trong 1 lớp học.
               Quy đổi: 'Có mặt' = 1.0, 'Đi muộn' = 0.75, 'Vắng có phép' = 0.5,
                        'Vắng không phép' = 0.0.
------------------------------------------------------------------------------*/
CREATE OR ALTER FUNCTION dbo.fn_TinhTyLeChuyenCan (
    @MaHocVien INT,
    @MaLop     INT
)
RETURNS DECIMAL(5,2)
AS
BEGIN
    DECLARE @TongBuoi INT = 0;
    DECLARE @DiemCC   DECIMAL(10,2) = 0;

    SELECT
        @TongBuoi = COUNT(*),
        @DiemCC = SUM(
            CASE dd.TrangThai
                WHEN N'Có mặt'          THEN 1.00
                WHEN N'Đi muộn'         THEN 0.75
                WHEN N'Vắng có phép'    THEN 0.50
                ELSE 0.00
            END
        )
    FROM dbo.DiemDanh dd
    INNER JOIN dbo.LichHoc lh ON dd.MaLich = lh.MaLich
    WHERE dd.MaHocVien = @MaHocVien
      AND lh.MaLop     = @MaLop
      AND lh.TrangThaiBuoi NOT IN (N'Báo nghỉ', N'Đã hủy');

    IF ISNULL(@TongBuoi, 0) = 0
        RETURN 100.00; -- Chưa có buổi điểm danh nào thì mặc định 100%

    RETURN ROUND((@DiemCC * 100.0) / @TongBuoi, 2);
END;
GO

/*------------------------------------------------------------------------------
  2. VIEW: vw_ThoiKhoaBieuChiTiet
     Mục đích: Thời khóa biểu tổng hợp kèm lớp, khóa học, giảng viên, phòng học,
               cờ cho phép điểm danh (<= 3 ngày).
------------------------------------------------------------------------------*/
CREATE OR ALTER VIEW dbo.vw_ThoiKhoaBieuChiTiet
AS
SELECT
    lh.MaLich,
    lh.MaLop,
    l.MaCodeLop,
    l.TenLop,
    kh.TenKhoaHoc,
    lh.MaGiangVien,
    gv.HoTen        AS TenGiangVien,
    lh.MaPhong,
    p.TenPhong,
    p.CoSo,
    lh.SoThuTuBuoi,
    lh.NgayHoc,
    lh.CaHoc,
    lh.GioBatDau,
    lh.GioKetThuc,
    lh.LoaiBuoi,
    lh.TrangThaiBuoi,
    lh.GhiChu,
    (SELECT COUNT(*) FROM dbo.DiemDanh d WHERE d.MaLich = lh.MaLich) AS SoLuotDiemDanh,
    CASE
        WHEN lh.TrangThaiBuoi IN (N'Báo nghỉ', N'Đã hủy') THEN 0
        WHEN DATEDIFF(DAY, lh.NgayHoc, CAST(GETDATE() AS DATE)) > 3 THEN 0
        ELSE 1
    END AS ChoPhepDiemDanh
FROM dbo.LichHoc lh
INNER JOIN dbo.LopHoc    l  ON lh.MaLop       = l.MaLop
INNER JOIN dbo.KhoaHoc   kh ON l.MaKhoaHoc    = kh.MaKhoaHoc
INNER JOIN dbo.GiangVien gv ON lh.MaGiangVien = gv.MaGiangVien
INNER JOIN dbo.PhongHoc  p  ON lh.MaPhong     = p.MaPhong;
GO

/*------------------------------------------------------------------------------
  3. STORED PROCEDURE: sp_XepLichKiemTraTrung
     Mục đích: Xếp 1 buổi học mới có kiểm tra trùng phòng học, trùng giảng viên
               và trùng lịch của chính lớp học trong cùng ngày & ca học.
------------------------------------------------------------------------------*/
CREATE OR ALTER PROCEDURE dbo.sp_XepLichKiemTraTrung
    @MaLop        INT,
    @MaGiangVien  INT,
    @MaPhong      INT,
    @NgayHoc      DATE,
    @CaHoc        TINYINT,
    @LoaiBuoi     NVARCHAR(20) = N'Chính thức',
    @GhiChu       NVARCHAR(255) = NULL,
    @MaLichMoi    INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.LopHoc WHERE MaLop = @MaLop AND TrangThai IN (N'Đang tuyển sinh', N'Đang học'))
        THROW 53001, N'Lớp học không tồn tại hoặc đã kết thúc/hủy.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.GiangVien WHERE MaGiangVien = @MaGiangVien AND TrangThai = N'Đang giảng dạy')
        THROW 53002, N'Giảng viên không tồn tại hoặc không hoạt động.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.PhongHoc WHERE MaPhong = @MaPhong AND TrangThai = N'Sẵn sàng')
        THROW 53003, N'Phòng học không tồn tại hoặc đang bảo trì.', 1;

    -- Xác định khung giờ chuẩn theo Ca học
    DECLARE @GioBD TIME(0), @GioKT TIME(0);
    SELECT @GioBD = CASE @CaHoc
            WHEN 1 THEN '07:30' WHEN 2 THEN '09:45' WHEN 3 THEN '13:30'
            WHEN 4 THEN '15:45' WHEN 5 THEN '18:00' WHEN 6 THEN '20:15'
        END,
           @GioKT = CASE @CaHoc
            WHEN 1 THEN '09:30' WHEN 2 THEN '11:45' WHEN 3 THEN '15:30'
            WHEN 4 THEN '17:45' WHEN 5 THEN '20:00' WHEN 6 THEN '22:15'
        END;

    IF @GioBD IS NULL
        THROW 53004, N'Ca học không hợp lệ (chỉ chấp nhận ca 1 đến 6).', 1;

    -- Kiểm tra trùng phòng
    IF EXISTS (
        SELECT 1 FROM dbo.LichHoc
        WHERE MaPhong = @MaPhong
          AND NgayHoc = @NgayHoc
          AND CaHoc   = @CaHoc
          AND TrangThaiBuoi NOT IN (N'Báo nghỉ', N'Đã hủy')
    )
        THROW 53005, N'Xung đột lịch: Phòng học đã được xếp lớp khác vào ngày và ca này.', 1;

    -- Kiểm tra trùng giảng viên
    IF EXISTS (
        SELECT 1 FROM dbo.LichHoc
        WHERE MaGiangVien = @MaGiangVien
          AND NgayHoc     = @NgayHoc
          AND CaHoc       = @CaHoc
          AND TrangThaiBuoi NOT IN (N'Báo nghỉ', N'Đã hủy')
    )
        THROW 53006, N'Xung đột lịch: Giảng viên đã có lịch dạy khác vào ngày và ca này.', 1;

    -- Kiểm tra trùng lịch lớp
    IF EXISTS (
        SELECT 1 FROM dbo.LichHoc
        WHERE MaLop   = @MaLop
          AND NgayHoc = @NgayHoc
          AND CaHoc   = @CaHoc
          AND TrangThaiBuoi NOT IN (N'Báo nghỉ', N'Đã hủy')
    )
        THROW 53007, N'Xung đột lịch: Lớp học đã có buổi học vào ngày và ca này.', 1;

    DECLARE @SoBuoi INT = ISNULL((SELECT MAX(SoThuTuBuoi) FROM dbo.LichHoc WHERE MaLop = @MaLop), 0) + 1;

    INSERT INTO dbo.LichHoc (
        MaLop, MaGiangVien, MaPhong, SoThuTuBuoi, NgayHoc, CaHoc,
        GioBatDau, GioKetThuc, LoaiBuoi, TrangThaiBuoi, GhiChu
    )
    VALUES (
        @MaLop, @MaGiangVien, @MaPhong, @SoBuoi, @NgayHoc, @CaHoc,
        @GioBD, @GioKT, @LoaiBuoi, N'Chưa học', @GhiChu
    );

    SET @MaLichMoi = SCOPE_IDENTITY();

    INSERT INTO dbo.NhatKyHeThong (TenBang, HanhDong, MaBanGhi, NoiDung)
    VALUES (N'LichHoc', N'INSERT', CAST(@MaLichMoi AS NVARCHAR(50)),
            CONCAT(N'Xếp lịch buổi #', @SoBuoi, N' lớp #', @MaLop, N' ngày ', CONVERT(VARCHAR(10), @NgayHoc, 120), N' ca ', @CaHoc));
END;
GO

/*------------------------------------------------------------------------------
  4. TRIGGER: trg_CamDiemDanhQuaHan
     Mục đích: Chặn thêm/sửa/xóa điểm danh đối với các buổi học đã quá hạn
               (> 3 ngày kể từ ngày học) hoặc buổi học đã Báo nghỉ / Đã hủy.
------------------------------------------------------------------------------*/
CREATE OR ALTER TRIGGER dbo.trg_CamDiemDanhQuaHan
ON dbo.DiemDanh
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- Gom các MaLich bị tác động
    DECLARE @MaLichCheck TABLE (MaLich INT PRIMARY KEY);
    INSERT INTO @MaLichCheck (MaLich)
    SELECT DISTINCT MaLich FROM inserted
    UNION
    SELECT DISTINCT MaLich FROM deleted;

    -- 1. Chặn điểm danh cho buổi Báo nghỉ / Đã hủy
    IF EXISTS (
        SELECT 1
        FROM @MaLichCheck c
        INNER JOIN dbo.LichHoc lh ON c.MaLich = lh.MaLich
        WHERE lh.TrangThaiBuoi IN (N'Báo nghỉ', N'Đã hủy')
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 53101, N'Không thể điểm danh cho buổi học đã báo nghỉ hoặc đã hủy.', 1;
    END

    -- 2. Chặn điểm danh / chỉnh sửa quá hạn 3 ngày
    DECLARE @NgayViPham DATE, @MaLichViPham INT;
    SELECT TOP 1
        @MaLichViPham = lh.MaLich,
        @NgayViPham   = lh.NgayHoc
    FROM @MaLichCheck c
    INNER JOIN dbo.LichHoc lh ON c.MaLich = lh.MaLich
    WHERE DATEDIFF(DAY, lh.NgayHoc, CAST(GETDATE() AS DATE)) > 3;

    IF @MaLichViPham IS NOT NULL
    BEGIN
        DECLARE @Err NVARCHAR(300) = CONCAT(
            N'Quá hạn điểm danh! Buổi học #', @MaLichViPham, N' (ngày ',
            CONVERT(VARCHAR(10), @NgayViPham, 103),
            N') đã vượt quá 3 ngày, hệ thống khóa quyền thêm/sửa/xóa điểm danh.'
        );
        ROLLBACK TRANSACTION;
        THROW 53102, @Err, 1;
    END
END;
GO

/*------------------------------------------------------------------------------
  5. TRANSACTION: tran_BaoNghiVaDayBu
     Mục đích: Báo nghỉ một buổi học gốc và tự động xếp ngay buổi dạy bù mới
               trong cùng 1 giao dịch nguyên tử (nếu trùng phòng/GV sẽ rollback cả 2).
------------------------------------------------------------------------------*/
CREATE OR ALTER PROCEDURE dbo.tran_BaoNghiVaDayBu
    @MaLichGoc      INT,
    @LyDoNghi       NVARCHAR(255),
    @NgayDayBu      DATE,
    @CaDayBu        TINYINT,
    @MaPhongBu      INT = NULL,
    @MaGiangVienBu  INT = NULL,
    @MaLichBuMoi    INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @MaLop INT, @MaPhongGoc INT, @MaGVGoc INT, @TrangThaiGoc NVARCHAR(20);
        SELECT
            @MaLop        = MaLop,
            @MaPhongGoc   = MaPhong,
            @MaGVGoc      = MaGiangVien,
            @TrangThaiGoc = TrangThaiBuoi
        FROM dbo.LichHoc WITH (UPDLOCK, HOLDLOCK)
        WHERE MaLich = @MaLichGoc;

        IF @MaLop IS NULL
            THROW 53201, N'Không tìm thấy buổi học cần báo nghỉ.', 1;

        IF @TrangThaiGoc <> N'Chưa học'
            THROW 53202, N'Chỉ được báo nghỉ cho buổi học đang ở trạng thái "Chưa học".', 1;

        IF @NgayDayBu < CAST(GETDATE() AS DATE)
            THROW 53203, N'Ngày dạy bù không được ở trong quá khứ.', 1;

        -- 1. Cập nhật buổi gốc thành Báo nghỉ
        UPDATE dbo.LichHoc
        SET TrangThaiBuoi = N'Báo nghỉ',
            GhiChu = CONCAT(ISNULL(GhiChu, N''), N' | Báo nghỉ: ', @LyDoNghi)
        WHERE MaLich = @MaLichGoc;

        -- 2. Gọi sp_XepLichKiemTraTrung để kiểm tra xung đột & thêm buổi dạy bù
        DECLARE @PhongFinal INT = ISNULL(@MaPhongBu, @MaPhongGoc);
        DECLARE @GVFinal    INT = ISNULL(@MaGiangVienBu, @MaGVGoc);
        DECLARE @GhiChuBu   NVARCHAR(255) = CONCAT(N'Dạy bù cho buổi #', @MaLichGoc, N' (', @LyDoNghi, N')');

        EXEC dbo.sp_XepLichKiemTraTrung
            @MaLop       = @MaLop,
            @MaGiangVien = @GVFinal,
            @MaPhong     = @PhongFinal,
            @NgayHoc     = @NgayDayBu,
            @CaHoc       = @CaDayBu,
            @LoaiBuoi    = N'Dạy bù',
            @GhiChu      = @GhiChuBu,
            @MaLichMoi   = @MaLichBuMoi OUTPUT;

        -- 3. Ghi nhật ký giao dịch
        INSERT INTO dbo.NhatKyHeThong (TenBang, HanhDong, MaBanGhi, GiaTriCu, GiaTriMoi, NoiDung)
        VALUES (
            N'LichHoc', N'TRANSACTION', CAST(@MaLichGoc AS NVARCHAR(50)),
            CONCAT(N'MaLichGoc=', @MaLichGoc, N'; TrangThai=Chưa học'),
            CONCAT(N'TrangThai=Báo nghỉ; MaLichBu=', @MaLichBuMoi, N'; NgayBu=', CONVERT(VARCHAR(10), @NgayDayBu, 120)),
            CONCAT(N'Báo nghỉ buổi #', @MaLichGoc, N' và xếp dạy bù buổi #', @MaLichBuMoi)
        );

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

/*------------------------------------------------------------------------------
  Cấp quyền TV3
------------------------------------------------------------------------------*/
IF DATABASE_PRINCIPAL_ID('role_GiamDoc') IS NOT NULL
BEGIN
    GRANT SELECT  ON dbo.vw_ThoiKhoaBieuChiTiet TO role_GiamDoc, role_GiaoVu, role_GiangVien, role_KeToan, role_HocVien;
    GRANT EXECUTE ON dbo.fn_TinhTyLeChuyenCan   TO role_GiamDoc, role_GiaoVu, role_GiangVien, role_HocVien;
    GRANT EXECUTE ON dbo.sp_XepLichKiemTraTrung TO role_GiamDoc, role_GiaoVu;
    GRANT EXECUTE ON dbo.tran_BaoNghiVaDayBu    TO role_GiamDoc, role_GiaoVu, role_GiangVien;
END
GO

PRINT N'Hoàn tất tạo 5 đối tượng TV3 (Điểm danh & Lịch giảng dạy).';
GO
