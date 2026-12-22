/*==============================================================================
  BÀI TẬP LỚN HQTCSDL - GROUP 16 (K66, CNTT - TLU)
  PHÂN HỆ 4 (TV4): ĐIỂM THI & CẤP CHỨNG CHỈ
  File: 03_Objects_Security/04_Objects_TV4_DiemThi.sql
  Gồm đúng 5 đối tượng:
    1. Function (iTVF): dbo.fn_TinhDiemTBVaXepLoai
    2. View:            dbo.vw_BangDiemTongHop
    3. Procedure:       dbo.sp_NhapDiemThi
    4. Trigger:         dbo.trg_TuDongXetTotNghiep
    5. Transaction:     dbo.tran_CapChungChiHangLoat
==============================================================================*/

USE QuanLyTrungTamNgoaiNgu;
GO

/*------------------------------------------------------------------------------
  1. FUNCTION (Inline Table-Valued Function): fn_TinhDiemTBVaXepLoai
     Mục đích: Tính điểm trung bình (20% CC + 30% GK + 50% CK) và trả về Xếp loại.
------------------------------------------------------------------------------*/
CREATE OR ALTER FUNCTION dbo.fn_TinhDiemTBVaXepLoai (
    @DiemCC DECIMAL(4,2),
    @DiemGK DECIMAL(4,2),
    @DiemCK DECIMAL(4,2)
)
RETURNS TABLE
AS
RETURN
(
    WITH Calc AS (
        SELECT
            CASE
                WHEN @DiemCC IS NULL OR @DiemGK IS NULL OR @DiemCK IS NULL THEN NULL
                ELSE CAST(ROUND(@DiemCC * 0.20 + @DiemGK * 0.30 + @DiemCK * 0.50, 2) AS DECIMAL(4,2))
            END AS DiemTrungBinh
    )
    SELECT
        DiemTrungBinh,
        CASE
            WHEN DiemTrungBinh IS NULL THEN NULL
            WHEN DiemTrungBinh >= 8.50 THEN N'Xuất sắc'
            WHEN DiemTrungBinh >= 7.80 THEN N'Giỏi'
            WHEN DiemTrungBinh >= 6.50 THEN N'Khá'
            WHEN DiemTrungBinh >= 5.00 THEN N'Trung bình'
            ELSE N'Chưa đạt'
        END AS XepLoai
    FROM Calc
);
GO

/*------------------------------------------------------------------------------
  2. VIEW: vw_BangDiemTongHop
     Mục đích: Bảng điểm tổng hợp kèm thông tin học viên, lớp, chuyên cần và
               trạng thái tốt nghiệp / số chứng chỉ.
------------------------------------------------------------------------------*/
CREATE OR ALTER VIEW dbo.vw_BangDiemTongHop
AS
SELECT
    p.MaPhieu,
    p.MaCodePhieu,
    hv.MaHocVien,
    hv.MaCodeHV,
    hv.HoTen         AS TenHocVien,
    l.MaLop,
    l.MaCodeLop,
    l.TenLop,
    kh.MaCodeKH,
    kh.TenKhoaHoc,
    kh.DiemDatChuan,
    kh.TyLeChuyenCanToiThieu,
    dbo.fn_TinhTyLeChuyenCan(hv.MaHocVien, l.MaLop) AS TyLeChuyenCan,
    kq.MaKetQua,
    kq.DiemChuyenCan,
    kq.DiemGiuaKy,
    kq.DiemCuoiKy,
    kq.DiemTrungBinh,
    kq.XepLoai,
    ISNULL(kq.KetQuaTotNghiep, N'Chưa xét') AS KetQuaTotNghiep,
    kq.SoChungChi,
    kq.NgayCapChungChi,
    kq.NgayCapNhat
FROM dbo.PhieuDangKy p
INNER JOIN dbo.HocVien hv      ON p.MaHocVien = hv.MaHocVien
INNER JOIN dbo.LopHoc  l       ON p.MaLop     = l.MaLop
INNER JOIN dbo.KhoaHoc kh      ON l.MaKhoaHoc = kh.MaKhoaHoc
LEFT  JOIN dbo.KetQuaHocTap kq ON p.MaPhieu   = kq.MaPhieu
WHERE p.TrangThaiHoc NOT IN (N'Đã hủy', N'Đã chuyển lớp');
GO

/*------------------------------------------------------------------------------
  3. STORED PROCEDURE: sp_NhapDiemThi
     Mục đích: Nhập hoặc cập nhật điểm cho học viên (upsert vào KetQuaHocTap).
               Tự động lấy điểm chuyên cần từ tỷ lệ chuyên cần nếu bỏ trống.
               Trigger trg_TuDongXetTotNghiep sẽ tự động tính TB/Xếp loại/Tốt nghiệp.
------------------------------------------------------------------------------*/
CREATE OR ALTER PROCEDURE dbo.sp_NhapDiemThi
    @MaPhieu        INT,
    @DiemChuyenCan  DECIMAL(4,2) = NULL,
    @DiemGiuaKy     DECIMAL(4,2) = NULL,
    @DiemCuoiKy     DECIMAL(4,2) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @MaHocVien INT, @MaLop INT, @TrangThaiHoc NVARCHAR(20);
    SELECT @MaHocVien = MaHocVien, @MaLop = MaLop, @TrangThaiHoc = TrangThaiHoc
    FROM dbo.PhieuDangKy
    WHERE MaPhieu = @MaPhieu;

    IF @MaHocVien IS NULL
        THROW 54001, N'Không tìm thấy phiếu đăng ký để nhập điểm.', 1;

    IF @TrangThaiHoc IN (N'Đã hủy', N'Đã chuyển lớp')
        THROW 54002, N'Không thể nhập điểm cho phiếu đã hủy hoặc đã chuyển lớp.', 1;

    IF EXISTS (SELECT 1 FROM dbo.KetQuaHocTap WHERE MaPhieu = @MaPhieu AND KetQuaTotNghiep = N'Đã cấp chứng chỉ')
        THROW 54003, N'Học viên đã được cấp chứng chỉ, không thể chỉnh sửa điểm thi.', 1;

    IF (@DiemChuyenCan IS NOT NULL AND (@DiemChuyenCan < 0 OR @DiemChuyenCan > 10))
       OR (@DiemGiuaKy IS NOT NULL AND (@DiemGiuaKy < 0 OR @DiemGiuaKy > 10))
       OR (@DiemCuoiKy IS NOT NULL AND (@DiemCuoiKy < 0 OR @DiemCuoiKy > 10))
        THROW 54004, N'Điểm số phải nằm trong khoảng từ 0 đến 10.', 1;

    -- Nếu không truyền điểm chuyên cần thì tự quy đổi từ tỷ lệ chuyên cần (thang 10)
    IF @DiemChuyenCan IS NULL
        SET @DiemChuyenCan = CAST(ROUND(dbo.fn_TinhTyLeChuyenCan(@MaHocVien, @MaLop) / 10.0, 2) AS DECIMAL(4,2));

    IF EXISTS (SELECT 1 FROM dbo.KetQuaHocTap WHERE MaPhieu = @MaPhieu)
    BEGIN
        UPDATE dbo.KetQuaHocTap
        SET DiemChuyenCan = @DiemChuyenCan,
            DiemGiuaKy    = ISNULL(@DiemGiuaKy, DiemGiuaKy),
            DiemCuoiKy    = ISNULL(@DiemCuoiKy, DiemCuoiKy),
            NgayCapNhat   = GETDATE()
        WHERE MaPhieu = @MaPhieu;
    END
    ELSE
    BEGIN
        INSERT INTO dbo.KetQuaHocTap (MaPhieu, DiemChuyenCan, DiemGiuaKy, DiemCuoiKy, NgayCapNhat)
        VALUES (@MaPhieu, @DiemChuyenCan, @DiemGiuaKy, @DiemCuoiKy, GETDATE());
    END

    INSERT INTO dbo.NhatKyHeThong (TenBang, HanhDong, MaBanGhi, NoiDung)
    VALUES (N'KetQuaHocTap', N'UPDATE', CAST(@MaPhieu AS NVARCHAR(50)),
            CONCAT(N'Nhập/cập nhật điểm cho phiếu #', @MaPhieu,
                   N' (CC=', @DiemChuyenCan, N', GK=', @DiemGiuaKy, N', CK=', @DiemCuoiKy, N')'));

    SELECT * FROM dbo.vw_BangDiemTongHop WHERE MaPhieu = @MaPhieu;
END;
GO

/*------------------------------------------------------------------------------
  4. TRIGGER: trg_TuDongXetTotNghiep
     Mục đích: Tự động tính DiemTrungBinh, XepLoai (qua fn_TinhDiemTBVaXepLoai)
               và xét điều kiện tốt nghiệp ngay khi có đủ 3 đầu điểm.
------------------------------------------------------------------------------*/
CREATE OR ALTER TRIGGER dbo.trg_TuDongXetTotNghiep
ON dbo.KetQuaHocTap
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF TRIGGER_NESTLEVEL() > 1 RETURN;

    UPDATE kq
    SET kq.DiemTrungBinh = calc.DiemTrungBinh,
        kq.XepLoai       = calc.XepLoai,
        kq.KetQuaTotNghiep = CASE
            WHEN kq.KetQuaTotNghiep = N'Đã cấp chứng chỉ' THEN N'Đã cấp chứng chỉ'
            WHEN calc.DiemTrungBinh IS NULL THEN N'Chưa xét'
            WHEN calc.DiemTrungBinh >= kh.DiemDatChuan
                 AND dbo.fn_TinhTyLeChuyenCan(p.MaHocVien, l.MaLop) >= kh.TyLeChuyenCanToiThieu
                THEN N'Đủ điều kiện'
            ELSE N'Không đạt'
        END,
        kq.NgayCapNhat = GETDATE()
    FROM dbo.KetQuaHocTap kq
    INNER JOIN inserted i    ON kq.MaKetQua = i.MaKetQua
    INNER JOIN dbo.PhieuDangKy p ON kq.MaPhieu = p.MaPhieu
    INNER JOIN dbo.LopHoc l      ON p.MaLop    = l.MaLop
    INNER JOIN dbo.KhoaHoc kh    ON l.MaKhoaHoc = kh.MaKhoaHoc
    CROSS APPLY dbo.fn_TinhDiemTBVaXepLoai(i.DiemChuyenCan, i.DiemGiuaKy, i.DiemCuoiKy) calc;
END;
GO

/*------------------------------------------------------------------------------
  5. TRANSACTION: tran_CapChungChiHangLoat
     Mục đích: Cấp chứng chỉ hàng loạt cho tất cả học viên 'Đủ điều kiện' của
               một lớp học trong 1 giao dịch nguyên tử (đảm bảo sinh số chứng
               chỉ duy nhất, cập nhật trạng thái học hoàn thành và ghi log).
------------------------------------------------------------------------------*/
CREATE OR ALTER PROCEDURE dbo.tran_CapChungChiHangLoat
    @MaLop       INT,
    @SoLuongCap  INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @MaCodeKH VARCHAR(20), @Nam INT = YEAR(GETDATE());

        SELECT @MaCodeKH = kh.MaCodeKH
        FROM dbo.LopHoc l
        INNER JOIN dbo.KhoaHoc kh ON l.MaKhoaHoc = kh.MaKhoaHoc
        WHERE l.MaLop = @MaLop;

        IF @MaCodeKH IS NULL
            THROW 54201, N'Không tìm thấy lớp học để cấp chứng chỉ.', 1;

        -- Lấy danh sách học viên đủ điều kiện nhưng chưa được cấp chứng chỉ
        DECLARE @Eligible TABLE (
            RowNum   INT IDENTITY(1,1) PRIMARY KEY,
            MaKetQua INT NOT NULL,
            MaPhieu  INT NOT NULL
        );

        INSERT INTO @Eligible (MaKetQua, MaPhieu)
        SELECT kq.MaKetQua, kq.MaPhieu
        FROM dbo.KetQuaHocTap kq WITH (UPDLOCK, HOLDLOCK)
        INNER JOIN dbo.PhieuDangKy p ON kq.MaPhieu = p.MaPhieu
        WHERE p.MaLop = @MaLop
          AND kq.KetQuaTotNghiep = N'Đủ điều kiện'
          AND kq.SoChungChi IS NULL
          AND p.TrangThaiThanhToan = N'Đã thanh toán'; -- Bắt buộc hoàn tất học phí trước khi cấp CC

        SET @SoLuongCap = (SELECT COUNT(*) FROM @Eligible);

        IF @SoLuongCap = 0
            THROW 54202, N'Không có học viên nào đủ điều kiện cấp chứng chỉ (phải đạt chuẩn và đã hoàn tất học phí).', 1;

        -- Xác định số thứ tự chứng chỉ tiếp theo của khóa học trong năm
        DECLARE @Prefix VARCHAR(30) = CONCAT('CC-', REPLACE(@MaCodeKH, '-', ''), '-', @Nam, '-');
        DECLARE @MaxSeq INT = ISNULL((
            SELECT MAX(TRY_CAST(RIGHT(SoChungChi, 4) AS INT))
            FROM dbo.KetQuaHocTap
            WHERE SoChungChi LIKE @Prefix + '%'
        ), 0);

        -- Nếu số lượng đã có trong DB theo format khác, dùng MaKetQua để tránh trùng
        UPDATE kq
        SET kq.SoChungChi = CONCAT(@Prefix, RIGHT('0000' + CAST(@MaxSeq + e.RowNum AS VARCHAR(10)), 4)),
            kq.NgayCapChungChi = CAST(GETDATE() AS DATE),
            kq.KetQuaTotNghiep = N'Đã cấp chứng chỉ',
            kq.NgayCapNhat = GETDATE()
        FROM dbo.KetQuaHocTap kq
        INNER JOIN @Eligible e ON kq.MaKetQua = e.MaKetQua;

        -- Cập nhật trạng thái phiếu đăng ký thành Đã hoàn thành
        UPDATE p
        SET p.TrangThaiHoc = N'Đã hoàn thành'
        FROM dbo.PhieuDangKy p
        INNER JOIN @Eligible e ON p.MaPhieu = e.MaPhieu;

        INSERT INTO dbo.NhatKyHeThong (TenBang, HanhDong, MaBanGhi, NoiDung)
        VALUES (N'KetQuaHocTap', N'TRANSACTION', CAST(@MaLop AS NVARCHAR(50)),
                CONCAT(N'Cấp chứng chỉ hàng loạt cho lớp #', @MaLop, N': ', @SoLuongCap, N' học viên.'));

        COMMIT TRANSACTION;

        SELECT * FROM dbo.vw_BangDiemTongHop
        WHERE MaLop = @MaLop AND KetQuaTotNghiep = N'Đã cấp chứng chỉ';
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

/*------------------------------------------------------------------------------
  Cấp quyền TV4
------------------------------------------------------------------------------*/
IF DATABASE_PRINCIPAL_ID('role_GiamDoc') IS NOT NULL
BEGIN
    GRANT SELECT  ON dbo.vw_BangDiemTongHop       TO role_GiamDoc, role_GiaoVu, role_GiangVien, role_HocVien;
    GRANT SELECT  ON dbo.fn_TinhDiemTBVaXepLoai   TO role_GiamDoc, role_GiaoVu, role_GiangVien, role_HocVien;
    GRANT EXECUTE ON dbo.sp_NhapDiemThi           TO role_GiamDoc, role_GiaoVu, role_GiangVien;
    GRANT EXECUTE ON dbo.tran_CapChungChiHangLoat TO role_GiamDoc, role_GiaoVu;
END
GO

PRINT N'Hoàn tất tạo 5 đối tượng TV4 (Điểm thi & Chứng chỉ).';
GO
