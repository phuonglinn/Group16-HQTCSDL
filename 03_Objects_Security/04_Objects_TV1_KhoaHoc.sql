/*==============================================================================
  BÀI TẬP LỚN HQTCSDL - GROUP 16 (K66, CNTT - TLU)
  PHÂN HỆ 1 (TV1): KHÓA HỌC & XẾP LỚP
  File: 03_Objects_Security/04_Objects_TV1_KhoaHoc.sql
  Gồm đúng 5 đối tượng:
    1. Function:    dbo.fn_DemSoChoTrong
    2. View:        dbo.vw_DanhSachLopMo
    3. Procedure:   dbo.sp_MoLopHocMoi
    4. Trigger:     dbo.trg_KiemTraSiSoToiDa
    5. Transaction: dbo.tran_ChuyenLopHocVien
==============================================================================*/

USE QuanLyTrungTamNgoaiNgu;
GO

/*------------------------------------------------------------------------------
  1. FUNCTION: fn_DemSoChoTrong
     Mục đích: Tính số chỗ trống còn lại của một lớp học dựa trên số phiếu
               đang hiệu lực (Đang học / Đã hoàn thành).
------------------------------------------------------------------------------*/
CREATE OR ALTER FUNCTION dbo.fn_DemSoChoTrong (
    @MaLop INT
)
RETURNS INT
AS
BEGIN
    DECLARE @SiSoToiDa INT = 0;
    DECLARE @DangHoc   INT = 0;

    SELECT @SiSoToiDa = SiSoToiDa
    FROM dbo.LopHoc
    WHERE MaLop = @MaLop;

    IF @SiSoToiDa IS NULL
        RETURN 0;

    SELECT @DangHoc = COUNT(*)
    FROM dbo.PhieuDangKy
    WHERE MaLop = @MaLop
      AND TrangThaiHoc IN (N'Đang học', N'Đã hoàn thành');

    RETURN CASE WHEN @SiSoToiDa - @DangHoc < 0 THEN 0 ELSE @SiSoToiDa - @DangHoc END;
END;
GO

/*------------------------------------------------------------------------------
  2. VIEW: vw_DanhSachLopMo
     Mục đích: Danh sách các lớp học kèm khóa học, giảng viên, phòng học,
               sĩ số thực tế và số chỗ trống.
------------------------------------------------------------------------------*/
CREATE OR ALTER VIEW dbo.vw_DanhSachLopMo
AS
SELECT
    l.MaLop,
    l.MaCodeLop,
    l.TenLop,
    kh.MaKhoaHoc,
    kh.MaCodeKH,
    kh.TenKhoaHoc,
    kh.NgonNgu,
    kh.TrinhDo,
    kh.SoBuoi,
    kh.HocPhiGoc,
    gv.MaGiangVien,
    gv.HoTen        AS TenGiangVien,
    gv.HocVi,
    p.MaPhong,
    p.TenPhong,
    p.CoSo,
    p.SucChua       AS SucChuaPhong,
    l.NgayKhaiGiang,
    l.NgayKetThucDuKien,
    l.SiSoToiDa,
    l.SiSoHienTai,
    dbo.fn_DemSoChoTrong(l.MaLop) AS SoChoTrong,
    l.TrangThai,
    CASE
        WHEN l.TrangThai IN (N'Đã kết thúc', N'Đã hủy') THEN N'Đã đóng'
        WHEN dbo.fn_DemSoChoTrong(l.MaLop) = 0 THEN N'Đã đầy'
        WHEN dbo.fn_DemSoChoTrong(l.MaLop) <= 3 THEN N'Sắp đầy'
        ELSE N'Còn chỗ'
    END AS TinhTrangCho
FROM dbo.LopHoc l
INNER JOIN dbo.KhoaHoc   kh ON l.MaKhoaHoc   = kh.MaKhoaHoc
INNER JOIN dbo.GiangVien gv ON l.MaGiangVien = gv.MaGiangVien
INNER JOIN dbo.PhongHoc  p  ON l.MaPhong     = p.MaPhong;
GO

/*------------------------------------------------------------------------------
  3. STORED PROCEDURE: sp_MoLopHocMoi
     Mục đích: Mở lớp học mới có kiểm tra nghiệp vụ (khóa học đang mở,
               sức chứa phòng học >= sĩ số tối đa, ngày kết thúc hợp lệ).
------------------------------------------------------------------------------*/
CREATE OR ALTER PROCEDURE dbo.sp_MoLopHocMoi
    @MaCodeLop          VARCHAR(30),
    @TenLop             NVARCHAR(120),
    @MaKhoaHoc          INT,
    @MaGiangVien        INT,
    @MaPhong            INT,
    @NgayKhaiGiang      DATE,
    @NgayKetThucDuKien  DATE,
    @SiSoToiDa          INT,
    @MaLopMoi           INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    -- Kiểm tra trùng mã lớp
    IF EXISTS (SELECT 1 FROM dbo.LopHoc WHERE MaCodeLop = @MaCodeLop)
        THROW 51001, N'Mã lớp học đã tồn tại. Vui lòng nhập mã khác.', 1;

    -- Kiểm tra khóa học
    IF NOT EXISTS (SELECT 1 FROM dbo.KhoaHoc WHERE MaKhoaHoc = @MaKhoaHoc AND TrangThai = N'Đang mở')
        THROW 51002, N'Khóa học không tồn tại hoặc đã ngừng tuyển sinh.', 1;

    -- Kiểm tra giảng viên
    IF NOT EXISTS (SELECT 1 FROM dbo.GiangVien WHERE MaGiangVien = @MaGiangVien AND TrangThai = N'Đang giảng dạy')
        THROW 51003, N'Giảng viên không tồn tại hoặc không trong trạng thái giảng dạy.', 1;

    -- Kiểm tra phòng học và sức chứa
    DECLARE @SucChua INT, @TrangThaiPhong NVARCHAR(20);
    SELECT @SucChua = SucChua, @TrangThaiPhong = TrangThai
    FROM dbo.PhongHoc
    WHERE MaPhong = @MaPhong;

    IF @SucChua IS NULL
        THROW 51004, N'Phòng học không tồn tại.', 1;

    IF @TrangThaiPhong <> N'Sẵn sàng'
        THROW 51005, N'Phòng học hiện đang bảo trì hoặc ngừng sử dụng.', 1;

    IF @SiSoToiDa <= 0 OR @SiSoToiDa > @SucChua
    BEGIN
        DECLARE @MsgSucChua NVARCHAR(200) = CONCAT(N'Sĩ số tối đa (', @SiSoToiDa, N') phải lớn hơn 0 và không vượt quá sức chứa phòng (', @SucChua, N').');
        THROW 51006, @MsgSucChua, 1;
    END

    IF @NgayKetThucDuKien < @NgayKhaiGiang
        THROW 51007, N'Ngày kết thúc dự kiến không được nhỏ hơn ngày khai giảng.', 1;

    INSERT INTO dbo.LopHoc (
        MaCodeLop, TenLop, MaKhoaHoc, MaGiangVien, MaPhong,
        NgayKhaiGiang, NgayKetThucDuKien, SiSoToiDa, SiSoHienTai, TrangThai
    )
    VALUES (
        @MaCodeLop, @TenLop, @MaKhoaHoc, @MaGiangVien, @MaPhong,
        @NgayKhaiGiang, @NgayKetThucDuKien, @SiSoToiDa, 0, N'Đang tuyển sinh'
    );

    SET @MaLopMoi = SCOPE_IDENTITY();

    INSERT INTO dbo.NhatKyHeThong (TenBang, HanhDong, MaBanGhi, NoiDung)
    VALUES (N'LopHoc', N'INSERT', CAST(@MaLopMoi AS NVARCHAR(50)),
            CONCAT(N'Mở lớp học mới: ', @MaCodeLop, N' - ', @TenLop));
END;
GO

/*------------------------------------------------------------------------------
  4. TRIGGER: trg_KiemTraSiSoToiDa
     Mục đích: Chặn ghi danh vượt sĩ số tối đa khi INSERT/UPDATE PhieuDangKy,
               đồng thời tự động đồng bộ lại cột LopHoc.SiSoHienTai.
------------------------------------------------------------------------------*/
CREATE OR ALTER TRIGGER dbo.trg_KiemTraSiSoToiDa
ON dbo.PhieuDangKy
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF TRIGGER_NESTLEVEL() > 1 RETURN;

    -- Tập hợp các lớp bị ảnh hưởng
    DECLARE @LopAnhHuong TABLE (MaLop INT PRIMARY KEY);
    INSERT INTO @LopAnhHuong (MaLop)
    SELECT DISTINCT MaLop FROM inserted
    UNION
    SELECT DISTINCT MaLop FROM deleted;

    -- Kiểm tra lớp nào vượt quá sĩ số tối đa
    DECLARE @TenLopDay NVARCHAR(120), @SiSoMax INT, @SiSoThuc INT;

    SELECT TOP 1
        @TenLopDay = l.TenLop,
        @SiSoMax   = l.SiSoToiDa,
        @SiSoThuc  = ISNULL(c.SoHV, 0)
    FROM @LopAnhHuong a
    INNER JOIN dbo.LopHoc l ON a.MaLop = l.MaLop
    OUTER APPLY (
        SELECT COUNT(*) AS SoHV
        FROM dbo.PhieuDangKy p
        WHERE p.MaLop = l.MaLop
          AND p.TrangThaiHoc IN (N'Đang học', N'Đã hoàn thành')
    ) c
    WHERE ISNULL(c.SoHV, 0) > l.SiSoToiDa;

    IF @TenLopDay IS NOT NULL
    BEGIN
        DECLARE @Err NVARCHAR(300) = CONCAT(
            N'Lớp "', @TenLopDay, N'" đã đạt sĩ số tối đa (', @SiSoMax,
            N' học viên). Không thể đăng ký/chuyển thêm (tổng sau thao tác: ', @SiSoThuc, N').'
        );
        ROLLBACK TRANSACTION;
        THROW 51101, @Err, 1;
    END

    -- Đồng bộ sĩ số hiện tại chính xác vào LopHoc
    UPDATE l
    SET l.SiSoHienTai = ISNULL(c.SoHV, 0)
    FROM dbo.LopHoc l
    INNER JOIN @LopAnhHuong a ON l.MaLop = a.MaLop
    OUTER APPLY (
        SELECT COUNT(*) AS SoHV
        FROM dbo.PhieuDangKy p
        WHERE p.MaLop = l.MaLop
          AND p.TrangThaiHoc IN (N'Đang học', N'Đã hoàn thành')
    ) c;
END;
GO

/*------------------------------------------------------------------------------
  5. TRANSACTION: tran_ChuyenLopHocVien
     Mục đích: Chuyển học viên từ phiếu đăng ký hiện tại sang lớp mới trong
               cùng 1 giao dịch nguyên tử (ATOMIC):
               - Kiểm tra phiếu cũ hợp lệ & lớp mới còn chỗ
               - Đánh dấu phiếu cũ = 'Đã chuyển lớp'
               - Tạo phiếu mới kế thừa số tiền đã đóng & ưu đãi
               - Ghi nhật ký hệ thống
------------------------------------------------------------------------------*/
CREATE OR ALTER PROCEDURE dbo.tran_ChuyenLopHocVien
    @MaPhieuCu   INT,
    @MaLopMoi    INT,
    @LyDo        NVARCHAR(255) = N'Chuyển lớp theo nguyện vọng học viên',
    @MaPhieuMoi  INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @MaHocVien INT, @MaLopCu INT, @TrangThaiHoc NVARCHAR(20);
        DECLARE @TyLeUuDai DECIMAL(5,2), @SoTienDaDong DECIMAL(18,2);

        SELECT
            @MaHocVien    = MaHocVien,
            @MaLopCu      = MaLop,
            @TrangThaiHoc = TrangThaiHoc,
            @TyLeUuDai    = TyLeUuDai,
            @SoTienDaDong = SoTienDaDong
        FROM dbo.PhieuDangKy WITH (UPDLOCK, HOLDLOCK)
        WHERE MaPhieu = @MaPhieuCu;

        IF @MaHocVien IS NULL
            THROW 51201, N'Không tìm thấy phiếu đăng ký cần chuyển lớp.', 1;

        IF @TrangThaiHoc NOT IN (N'Đang học', N'Bảo lưu')
            THROW 51202, N'Chỉ được chuyển lớp cho học viên đang học hoặc đang bảo lưu.', 1;

        IF @MaLopCu = @MaLopMoi
            THROW 51203, N'Lớp mới phải khác lớp hiện tại.', 1;

        -- Khóa dòng lớp mới để tránh race condition khi kiểm tra chỗ trống
        DECLARE @TrangThaiLopMoi NVARCHAR(20), @HocPhiGocMoi DECIMAL(18,2);
        SELECT @TrangThaiLopMoi = l.TrangThai, @HocPhiGocMoi = kh.HocPhiGoc
        FROM dbo.LopHoc l WITH (UPDLOCK, HOLDLOCK)
        INNER JOIN dbo.KhoaHoc kh ON l.MaKhoaHoc = kh.MaKhoaHoc
        WHERE l.MaLop = @MaLopMoi;

        IF @TrangThaiLopMoi IS NULL
            THROW 51204, N'Lớp học chuyển đến không tồn tại.', 1;

        IF @TrangThaiLopMoi NOT IN (N'Đang tuyển sinh', N'Đang học')
            THROW 51205, N'Lớp học chuyển đến đã kết thúc hoặc đã hủy.', 1;

        IF dbo.fn_DemSoChoTrong(@MaLopMoi) <= 0
            THROW 51206, N'Lớp học chuyển đến đã đầy, không còn chỗ trống.', 1;

        IF EXISTS (
            SELECT 1 FROM dbo.PhieuDangKy
            WHERE MaHocVien = @MaHocVien
              AND MaLop = @MaLopMoi
              AND TrangThaiHoc IN (N'Đang học', N'Bảo lưu', N'Đã hoàn thành')
        )
            THROW 51207, N'Học viên đã có phiếu đăng ký hiệu lực ở lớp mới.', 1;

        -- Tính học phí lớp mới (áp dụng tỷ lệ ưu đãi cũ)
        DECLARE @HocPhiPhaiDongMoi DECIMAL(18,2) = ROUND(@HocPhiGocMoi * (100 - @TyLeUuDai) / 100.0, 0);
        DECLARE @TienChuyenSang DECIMAL(18,2) = CASE
            WHEN @SoTienDaDong > @HocPhiPhaiDongMoi THEN @HocPhiPhaiDongMoi
            ELSE @SoTienDaDong
        END;

        DECLARE @TrangThaiTT NVARCHAR(20) = CASE
            WHEN @TienChuyenSang = 0 THEN N'Chưa đóng'
            WHEN @TienChuyenSang >= @HocPhiPhaiDongMoi THEN N'Đã thanh toán'
            ELSE N'Đóng một phần'
        END;

        -- 1. Cập nhật phiếu cũ thành 'Đã chuyển lớp'
        UPDATE dbo.PhieuDangKy
        SET TrangThaiHoc = N'Đã chuyển lớp',
            GhiChu = CONCAT(ISNULL(GhiChu, N''), N' | Đã chuyển sang MaLop=', @MaLopMoi, N' (', @LyDo, N')')
        WHERE MaPhieu = @MaPhieuCu;

        -- 2. Tạo phiếu mới
        DECLARE @MaCodeMoi VARCHAR(30) = CONCAT('PDK-CL-', FORMAT(GETDATE(), 'yyMMddHHmmss'), '-', @MaHocVien);

        INSERT INTO dbo.PhieuDangKy (
            MaCodePhieu, MaHocVien, MaLop, HocPhiGoc, TyLeUuDai,
            HocPhiPhaiDong, SoTienDaDong, TrangThaiThanhToan, TrangThaiHoc,
            NgayDongGanNhat, GhiChu
        )
        VALUES (
            @MaCodeMoi, @MaHocVien, @MaLopMoi, @HocPhiGocMoi, @TyLeUuDai,
            @HocPhiPhaiDongMoi, @TienChuyenSang, @TrangThaiTT, N'Đang học',
            CASE WHEN @TienChuyenSang > 0 THEN GETDATE() ELSE NULL END,
            CONCAT(N'Chuyển từ phiếu #', @MaPhieuCu, N' - ', @LyDo)
        );

        SET @MaPhieuMoi = SCOPE_IDENTITY();

        -- 3. Ghi log giao dịch
        INSERT INTO dbo.NhatKyHeThong (TenBang, HanhDong, MaBanGhi, GiaTriCu, GiaTriMoi, NoiDung)
        VALUES (
            N'PhieuDangKy', N'TRANSACTION', CAST(@MaPhieuMoi AS NVARCHAR(50)),
            CONCAT(N'MaPhieuCu=', @MaPhieuCu, N'; MaLopCu=', @MaLopCu),
            CONCAT(N'MaPhieuMoi=', @MaPhieuMoi, N'; MaLopMoi=', @MaLopMoi, N'; TienChuyen=', @TienChuyenSang),
            CONCAT(N'Chuyển lớp thành công cho học viên #', @MaHocVien, N'. Lý do: ', @LyDo)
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
  Cấp quyền TV1 cho các SQL Role (nếu đã tạo trong 03_PhanQuyen.sql)
------------------------------------------------------------------------------*/
IF DATABASE_PRINCIPAL_ID('role_GiamDoc') IS NOT NULL
BEGIN
    GRANT SELECT  ON dbo.vw_DanhSachLopMo      TO role_GiamDoc, role_GiaoVu, role_GiangVien, role_KeToan, role_HocVien;
    GRANT EXECUTE ON dbo.fn_DemSoChoTrong      TO role_GiamDoc, role_GiaoVu, role_GiangVien, role_KeToan, role_HocVien;
    GRANT EXECUTE ON dbo.sp_MoLopHocMoi        TO role_GiamDoc, role_GiaoVu;
    GRANT EXECUTE ON dbo.tran_ChuyenLopHocVien TO role_GiamDoc, role_GiaoVu;
END
GO

PRINT N'Hoàn tất tạo 5 đối tượng TV1 (Khóa học & Xếp lớp).';
GO
