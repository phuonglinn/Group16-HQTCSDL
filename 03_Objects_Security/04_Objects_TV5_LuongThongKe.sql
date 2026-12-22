/*==============================================================================
  BÀI TẬP LỚN HQTCSDL - GROUP 16 (K66, CNTT - TLU)
  PHÂN HỆ 5 (TV5): LƯƠNG GIẢNG VIÊN & THỐNG KÊ
  File: 03_Objects_Security/04_Objects_TV5_LuongThongKe.sql
  Gồm đúng 5 đối tượng:
    1. Function (iTVF): dbo.fn_TinhLuongGiangVien
    2. View:            dbo.vw_BaoCaoTyLeDatChuan
    3. Procedure:       dbo.sp_ThongKeDoanhThuThang
    4. Trigger:         dbo.trg_GhiLogChinhSuaLuong
    5. Transaction:     dbo.tran_ChotLuongThang
==============================================================================*/

USE QuanLyTrungTamNgoaiNgu;
GO

/*------------------------------------------------------------------------------
  1. FUNCTION (Inline Table-Valued Function): fn_TinhLuongGiangVien
     Mục đích: Tính chi tiết lương giảng viên theo tháng/năm dựa trên số buổi
               đã dạy, đơn giá buổi, hệ số thâm niên và phụ cấp chuyên cần dạy.
------------------------------------------------------------------------------*/
CREATE OR ALTER FUNCTION dbo.fn_TinhLuongGiangVien (
    @MaGiangVien INT,
    @Thang       TINYINT,
    @Nam         SMALLINT
)
RETURNS TABLE
AS
RETURN
(
    WITH BuoiDay AS (
        SELECT COUNT(*) AS SoBuoiDaDay
        FROM dbo.LichHoc
        WHERE MaGiangVien   = @MaGiangVien
          AND MONTH(NgayHoc) = @Thang
          AND YEAR(NgayHoc)  = @Nam
          AND TrangThaiBuoi  = N'Đã dạy'
    )
    SELECT
        gv.MaGiangVien,
        gv.MaCodeGV,
        gv.HoTen,
        gv.HocVi,
        @Thang AS Thang,
        @Nam   AS Nam,
        b.SoBuoiDaDay,
        gv.DonGiaMotBuoi,
        gv.HeSoThamNien,
        CAST(CASE
            WHEN b.SoBuoiDaDay >= 15 THEN 800000
            WHEN b.SoBuoiDaDay >= 10 THEN 500000
            WHEN b.SoBuoiDaDay >= 5  THEN 300000
            ELSE 0
        END AS DECIMAL(18,2)) AS PhuCapDuKien,
        CAST(ROUND(
            b.SoBuoiDaDay * gv.DonGiaMotBuoi * gv.HeSoThamNien
            + CASE
                WHEN b.SoBuoiDaDay >= 15 THEN 800000
                WHEN b.SoBuoiDaDay >= 10 THEN 500000
                WHEN b.SoBuoiDaDay >= 5  THEN 300000
                ELSE 0
              END
        , 0) AS DECIMAL(18,2)) AS TongLuongDuKien
    FROM dbo.GiangVien gv
    CROSS JOIN BuoiDay b
    WHERE gv.MaGiangVien = @MaGiangVien
);
GO

/*------------------------------------------------------------------------------
  2. VIEW: vw_BaoCaoTyLeDatChuan
     Mục đích: Báo cáo tỷ lệ học viên đạt chuẩn, đã cấp chứng chỉ và điểm TB
               theo từng khóa học và lớp học.
------------------------------------------------------------------------------*/
CREATE OR ALTER VIEW dbo.vw_BaoCaoTyLeDatChuan
AS
SELECT
    kh.MaKhoaHoc,
    kh.MaCodeKH,
    kh.TenKhoaHoc,
    kh.NgonNgu,
    l.MaLop,
    l.MaCodeLop,
    l.TenLop,
    gv.HoTen AS TenGiangVien,
    l.TrangThai AS TrangThaiLop,
    COUNT(DISTINCT p.MaPhieu) AS TongSoHocVien,
    COUNT(DISTINCT CASE WHEN kq.DiemTrungBinh IS NOT NULL THEN p.MaPhieu END) AS SoDaCoDiem,
    COUNT(DISTINCT CASE WHEN kq.KetQuaTotNghiep IN (N'Đủ điều kiện', N'Đã cấp chứng chỉ') THEN p.MaPhieu END) AS SoDatChuan,
    COUNT(DISTINCT CASE WHEN kq.KetQuaTotNghiep = N'Đã cấp chứng chỉ' THEN p.MaPhieu END) AS SoDaCapChungChi,
    COUNT(DISTINCT CASE WHEN kq.KetQuaTotNghiep = N'Không đạt' THEN p.MaPhieu END) AS SoKhongDat,
    CAST(
        CASE
            WHEN COUNT(DISTINCT CASE WHEN kq.DiemTrungBinh IS NOT NULL THEN p.MaPhieu END) = 0 THEN 0
            ELSE ROUND(
                COUNT(DISTINCT CASE WHEN kq.KetQuaTotNghiep IN (N'Đủ điều kiện', N'Đã cấp chứng chỉ') THEN p.MaPhieu END) * 100.0
                / COUNT(DISTINCT CASE WHEN kq.DiemTrungBinh IS NOT NULL THEN p.MaPhieu END), 2
            )
        END AS DECIMAL(5,2)
    ) AS TyLeDatChuanPhanTram,
    CAST(ISNULL(AVG(kq.DiemTrungBinh), 0) AS DECIMAL(4,2)) AS DiemTrungBinhLop
FROM dbo.LopHoc l
INNER JOIN dbo.KhoaHoc kh      ON l.MaKhoaHoc   = kh.MaKhoaHoc
INNER JOIN dbo.GiangVien gv    ON l.MaGiangVien = gv.MaGiangVien
LEFT  JOIN dbo.PhieuDangKy p   ON l.MaLop       = p.MaLop
                               AND p.TrangThaiHoc NOT IN (N'Đã hủy', N'Đã chuyển lớp')
LEFT  JOIN dbo.KetQuaHocTap kq ON p.MaPhieu     = kq.MaPhieu
GROUP BY
    kh.MaKhoaHoc, kh.MaCodeKH, kh.TenKhoaHoc, kh.NgonNgu,
    l.MaLop, l.MaCodeLop, l.TenLop, gv.HoTen, l.TrangThai;
GO

/*------------------------------------------------------------------------------
  3. STORED PROCEDURE: sp_ThongKeDoanhThuThang
     Mục đích: Thống kê doanh thu học phí, công nợ, chi phí lương giảng viên
               và lợi nhuận ròng theo tháng/năm (hoặc toàn bộ 12 tháng của năm).
------------------------------------------------------------------------------*/
CREATE OR ALTER PROCEDURE dbo.sp_ThongKeDoanhThuThang
    @Nam   SMALLINT,
    @Thang TINYINT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @Nam < 2020 OR @Nam > 2100
        THROW 55001, N'Năm thống kê không hợp lệ (2020 - 2100).', 1;

    ;WITH ThangList AS (
        SELECT Thang FROM (VALUES (1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),(12)) AS T(Thang)
        WHERE @Thang IS NULL OR Thang = @Thang
    ),
    ThuHocPhi AS (
        SELECT
            MONTH(NgayDangKy) AS Thang,
            COUNT(*) AS SoPhieuDangKy,
            SUM(HocPhiPhaiDong) AS TongPhaiThu,
            SUM(SoTienDaDong)   AS TongDaThu,
            SUM(HocPhiPhaiDong - SoTienDaDong) AS TongCongNo
        FROM dbo.PhieuDangKy
        WHERE YEAR(NgayDangKy) = @Nam
          AND TrangThaiHoc <> N'Đã hủy'
        GROUP BY MONTH(NgayDangKy)
    ),
    ChiLuong AS (
        SELECT
            Thang,
            SUM(TongLuong) AS TongChiLuong,
            COUNT(*)       AS SoBangLuong
        FROM dbo.BangLuong
        WHERE Nam = @Nam
        GROUP BY Thang
    )
    SELECT
        @Nam AS Nam,
        t.Thang,
        ISNULL(hp.SoPhieuDangKy, 0) AS SoPhieuDangKy,
        ISNULL(hp.TongPhaiThu, 0)   AS TongPhaiThu,
        ISNULL(hp.TongDaThu, 0)     AS TongDaThu,
        ISNULL(hp.TongCongNo, 0)    AS TongCongNo,
        ISNULL(cl.SoBangLuong, 0)   AS SoBangLuong,
        ISNULL(cl.TongChiLuong, 0)  AS TongChiLuong,
        ISNULL(hp.TongDaThu, 0) - ISNULL(cl.TongChiLuong, 0) AS LoiNhuanTamTinh
    FROM ThangList t
    LEFT JOIN ThuHocPhi hp ON t.Thang = hp.Thang
    LEFT JOIN ChiLuong  cl ON t.Thang = cl.Thang
    ORDER BY t.Thang;
END;
GO

/*------------------------------------------------------------------------------
  4. TRIGGER: trg_GhiLogChinhSuaLuong
     Mục đích: Tự động ghi vết mọi thao tác thêm/sửa/xóa trên BangLuong vào
               NhatKyHeThong; đồng thời chặn xóa bảng lương đã chốt/đã chi trả.
------------------------------------------------------------------------------*/
CREATE OR ALTER TRIGGER dbo.trg_GhiLogChinhSuaLuong
ON dbo.BangLuong
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- Chặn xóa bảng lương đã chốt hoặc đã chi trả
    IF EXISTS (
        SELECT 1 FROM deleted d
        WHERE NOT EXISTS (SELECT 1 FROM inserted i WHERE i.MaBangLuong = d.MaBangLuong)
          AND d.TrangThai IN (N'Đã chốt', N'Đã chi trả')
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 55101, N'Không được phép xóa bảng lương đã chốt hoặc đã chi trả.', 1;
    END

    -- Log INSERT
    INSERT INTO dbo.NhatKyHeThong (TenBang, HanhDong, MaBanGhi, GiaTriMoi, NoiDung)
    SELECT
        N'BangLuong', N'INSERT', CAST(i.MaBangLuong AS NVARCHAR(50)),
        CONCAT(N'GV=', i.MaGiangVien, N'; Ky=', i.Thang, N'/', i.Nam,
               N'; SoBuoi=', i.SoBuoiDaDay, N'; TongLuong=', i.TongLuong, N'; TrangThai=', i.TrangThai),
        CONCAT(N'Tạo mới bảng lương GV #', i.MaGiangVien, N' kỳ ', i.Thang, N'/', i.Nam)
    FROM inserted i
    WHERE NOT EXISTS (SELECT 1 FROM deleted d WHERE d.MaBangLuong = i.MaBangLuong);

    -- Log UPDATE
    INSERT INTO dbo.NhatKyHeThong (TenBang, HanhDong, MaBanGhi, GiaTriCu, GiaTriMoi, NoiDung)
    SELECT
        N'BangLuong', N'UPDATE', CAST(i.MaBangLuong AS NVARCHAR(50)),
        CONCAT(N'SoBuoi=', d.SoBuoiDaDay, N'; PhuCap=', d.PhuCap, N'; KhauTru=', d.KhauTru,
               N'; TongLuong=', d.TongLuong, N'; TrangThai=', d.TrangThai),
        CONCAT(N'SoBuoi=', i.SoBuoiDaDay, N'; PhuCap=', i.PhuCap, N'; KhauTru=', i.KhauTru,
               N'; TongLuong=', i.TongLuong, N'; TrangThai=', i.TrangThai),
        CONCAT(N'Chỉnh sửa bảng lương #', i.MaBangLuong, N' (GV #', i.MaGiangVien, N', kỳ ', i.Thang, N'/', i.Nam, N')')
    FROM inserted i
    INNER JOIN deleted d ON i.MaBangLuong = d.MaBangLuong;

    -- Log DELETE (chỉ với bản ghi Nháp)
    INSERT INTO dbo.NhatKyHeThong (TenBang, HanhDong, MaBanGhi, GiaTriCu, NoiDung)
    SELECT
        N'BangLuong', N'DELETE', CAST(d.MaBangLuong AS NVARCHAR(50)),
        CONCAT(N'GV=', d.MaGiangVien, N'; Ky=', d.Thang, N'/', d.Nam, N'; TongLuong=', d.TongLuong),
        CONCAT(N'Xóa bảng lương nháp #', d.MaBangLuong)
    FROM deleted d
    WHERE NOT EXISTS (SELECT 1 FROM inserted i WHERE i.MaBangLuong = d.MaBangLuong);
END;
GO

/*------------------------------------------------------------------------------
  5. TRANSACTION: tran_ChotLuongThang
     Mục đích: Tính toán & chốt lương toàn bộ giảng viên cho tháng/năm trong
               1 giao dịch nguyên tử (sử dụng fn_TinhLuongGiangVien).
               Nếu đã có bảng lương 'Đã chi trả' thì giữ nguyên, không ghi đè.
------------------------------------------------------------------------------*/
CREATE OR ALTER PROCEDURE dbo.tran_ChotLuongThang
    @Thang          TINYINT,
    @Nam            SMALLINT,
    @SoGiangVien    INT OUTPUT,
    @TongQuyLuong   DECIMAL(18,2) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        IF @Thang NOT BETWEEN 1 AND 12
            THROW 55201, N'Tháng chốt lương phải từ 1 đến 12.', 1;

        IF @Nam < 2020 OR @Nam > 2100
            THROW 55202, N'Năm chốt lương không hợp lệ.', 1;

        -- Tính tạm bảng lương cho tất cả giảng viên đang hoạt động (hoặc có buổi dạy trong kỳ)
        DECLARE @TamTinh TABLE (
            MaGiangVien   INT PRIMARY KEY,
            SoBuoiDaDay   INT,
            DonGiaApDung  DECIMAL(18,2),
            HeSoApDung    DECIMAL(4,2),
            PhuCap        DECIMAL(18,2),
            TongLuong     DECIMAL(18,2)
        );

        INSERT INTO @TamTinh (MaGiangVien, SoBuoiDaDay, DonGiaApDung, HeSoApDung, PhuCap, TongLuong)
        SELECT
            f.MaGiangVien,
            f.SoBuoiDaDay,
            f.DonGiaMotBuoi,
            f.HeSoThamNien,
            f.PhuCapDuKien,
            f.TongLuongDuKien
        FROM dbo.GiangVien gv
        CROSS APPLY dbo.fn_TinhLuongGiangVien(gv.MaGiangVien, @Thang, @Nam) f
        WHERE gv.TrangThai = N'Đang giảng dạy' OR f.SoBuoiDaDay > 0;

        -- Cập nhật các bảng lương chưa chi trả
        UPDATE bl
        SET bl.SoBuoiDaDay        = t.SoBuoiDaDay,
            bl.DonGiaApDung       = t.DonGiaApDung,
            bl.HeSoThamNienApDung = t.HeSoApDung,
            bl.PhuCap             = t.PhuCap,
            bl.TongLuong          = CASE WHEN t.TongLuong - bl.KhauTru < 0 THEN 0 ELSE t.TongLuong - bl.KhauTru END,
            bl.TrangThai          = N'Đã chốt',
            bl.NgayChot           = GETDATE(),
            bl.GhiChu             = CONCAT(N'Chốt tự động kỳ ', @Thang, N'/', @Nam)
        FROM dbo.BangLuong bl
        INNER JOIN @TamTinh t ON bl.MaGiangVien = t.MaGiangVien
        WHERE bl.Thang = @Thang
          AND bl.Nam   = @Nam
          AND bl.TrangThai <> N'Đã chi trả';

        -- Chèn mới cho giảng viên chưa có bảng lương kỳ này
        INSERT INTO dbo.BangLuong (
            MaGiangVien, Thang, Nam, SoBuoiDaDay, DonGiaApDung, HeSoThamNienApDung,
            PhuCap, KhauTru, TongLuong, TrangThai, NgayChot, GhiChu
        )
        SELECT
            t.MaGiangVien, @Thang, @Nam, t.SoBuoiDaDay, t.DonGiaApDung, t.HeSoApDung,
            t.PhuCap, 0, t.TongLuong, N'Đã chốt', GETDATE(),
            CONCAT(N'Chốt tự động kỳ ', @Thang, N'/', @Nam)
        FROM @TamTinh t
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.BangLuong bl
            WHERE bl.MaGiangVien = t.MaGiangVien
              AND bl.Thang = @Thang
              AND bl.Nam   = @Nam
        );

        SELECT
            @SoGiangVien  = COUNT(*),
            @TongQuyLuong = ISNULL(SUM(TongLuong), 0)
        FROM dbo.BangLuong
        WHERE Thang = @Thang AND Nam = @Nam;

        INSERT INTO dbo.NhatKyHeThong (TenBang, HanhDong, MaBanGhi, NoiDung)
        VALUES (
            N'BangLuong', N'TRANSACTION', CONCAT(@Nam, '-', @Thang),
            CONCAT(N'Chốt bảng lương kỳ ', @Thang, N'/', @Nam, N': ', @SoGiangVien,
                   N' giảng viên, tổng quỹ lương ', FORMAT(@TongQuyLuong, 'N0'), N' đ.')
        );

        COMMIT TRANSACTION;

        SELECT
            bl.MaBangLuong, gv.MaCodeGV, gv.HoTen AS TenGiangVien,
            bl.Thang, bl.Nam, bl.SoBuoiDaDay, bl.DonGiaApDung, bl.HeSoThamNienApDung,
            bl.PhuCap, bl.KhauTru, bl.TongLuong, bl.TrangThai, bl.NgayChot
        FROM dbo.BangLuong bl
        INNER JOIN dbo.GiangVien gv ON bl.MaGiangVien = gv.MaGiangVien
        WHERE bl.Thang = @Thang AND bl.Nam = @Nam
        ORDER BY bl.TongLuong DESC;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

/*------------------------------------------------------------------------------
  Cấp quyền TV5
------------------------------------------------------------------------------*/
IF DATABASE_PRINCIPAL_ID('role_GiamDoc') IS NOT NULL
BEGIN
    GRANT SELECT  ON dbo.vw_BaoCaoTyLeDatChuan  TO role_GiamDoc, role_GiaoVu, role_KeToan;
    GRANT SELECT  ON dbo.fn_TinhLuongGiangVien  TO role_GiamDoc, role_KeToan;
    GRANT EXECUTE ON dbo.sp_ThongKeDoanhThuThang TO role_GiamDoc, role_KeToan;
    GRANT EXECUTE ON dbo.tran_ChotLuongThang    TO role_GiamDoc, role_KeToan;
END
GO

PRINT N'Hoàn tất tạo 5 đối tượng TV5 (Lương giảng viên & Thống kê).';
GO
