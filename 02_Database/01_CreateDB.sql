/*==============================================================================
  BÀI TẬP LỚN MÔN HỆ QUẢN TRỊ CSDL (HQTCSDL - K66, KHOA CNTT - TLU)
  GVHD: Lê Thị Tú Kiên
  Nhóm: Group 16
  Đề tài: Hệ thống Quản lý Trung tâm Ngoại ngữ / Đào tạo
  File: 02_Database/01_CreateDB.sql
  Mô tả: Tạo database QuanLyTrungTamNgoaiNgu và 12 bảng chuẩn 3NF + bảng NhatKyHeThong.
         Đầy đủ PK, FK (KHÔNG dùng ON DELETE CASCADE), CHECK, DEFAULT, UNIQUE.
==============================================================================*/

USE master;
GO

-- Tạo mới Database nếu chưa tồn tại (chạy lại an toàn)
IF DB_ID(N'QuanLyTrungTamNgoaiNgu') IS NULL
BEGIN
    CREATE DATABASE QuanLyTrungTamNgoaiNgu;
    PRINT N'Đã tạo database QuanLyTrungTamNgoaiNgu thành công.';
END
ELSE
BEGIN
    PRINT N'Database QuanLyTrungTamNgoaiNgu đã tồn tại. Đang chuyển sang sử dụng...';
END
GO

USE QuanLyTrungTamNgoaiNgu;
GO

-- Xóa các bảng theo thứ tự phụ thuộc FK ngược nếu cần tạo lại sạch
IF OBJECT_ID(N'dbo.NhatKyHeThong', N'U') IS NOT NULL DROP TABLE dbo.NhatKyHeThong;
IF OBJECT_ID(N'dbo.BangLuong', N'U') IS NOT NULL DROP TABLE dbo.BangLuong;
IF OBJECT_ID(N'dbo.KetQuaHocTap', N'U') IS NOT NULL DROP TABLE dbo.KetQuaHocTap;
IF OBJECT_ID(N'dbo.DiemDanh', N'U') IS NOT NULL DROP TABLE dbo.DiemDanh;
IF OBJECT_ID(N'dbo.PhieuDangKy', N'U') IS NOT NULL DROP TABLE dbo.PhieuDangKy;
IF OBJECT_ID(N'dbo.LichHoc', N'U') IS NOT NULL DROP TABLE dbo.LichHoc;
IF OBJECT_ID(N'dbo.LopHoc', N'U') IS NOT NULL DROP TABLE dbo.LopHoc;
IF OBJECT_ID(N'dbo.PhongHoc', N'U') IS NOT NULL DROP TABLE dbo.PhongHoc;
IF OBJECT_ID(N'dbo.KhoaHoc', N'U') IS NOT NULL DROP TABLE dbo.KhoaHoc;
IF OBJECT_ID(N'dbo.GiangVien', N'U') IS NOT NULL DROP TABLE dbo.GiangVien;
IF OBJECT_ID(N'dbo.HocVien', N'U') IS NOT NULL DROP TABLE dbo.HocVien;
IF OBJECT_ID(N'dbo.NguoiDung', N'U') IS NOT NULL DROP TABLE dbo.NguoiDung;
IF OBJECT_ID(N'dbo.VaiTro', N'U') IS NOT NULL DROP TABLE dbo.VaiTro;
GO

/*------------------------------------------------------------------------------
  1. Bảng VaiTro - Lưu danh mục vai trò ứng dụng & ánh xạ SQL Role
------------------------------------------------------------------------------*/
CREATE TABLE dbo.VaiTro (
    MaVaiTro     INT IDENTITY(1,1) NOT NULL,
    TenVaiTro    NVARCHAR(50)      NOT NULL,
    SqlRoleName  VARCHAR(50)       NOT NULL,
    MoTa         NVARCHAR(255)     NULL,
    CONSTRAINT PK_VaiTro PRIMARY KEY (MaVaiTro),
    CONSTRAINT UQ_VaiTro_TenVaiTro UNIQUE (TenVaiTro),
    CONSTRAINT UQ_VaiTro_SqlRoleName UNIQUE (SqlRoleName)
);
GO

/*------------------------------------------------------------------------------
  2. Bảng NguoiDung - Tài khoản đăng nhập ứng dụng
------------------------------------------------------------------------------*/
CREATE TABLE dbo.NguoiDung (
    MaNguoiDung   INT IDENTITY(1,1) NOT NULL,
    TenDangNhap   VARCHAR(50)       NOT NULL,
    MatKhauHash   VARCHAR(255)      NOT NULL, -- SHA-256 hex (64 ký tự)
    HoTen         NVARCHAR(100)     NOT NULL,
    Email         VARCHAR(100)      NOT NULL,
    SoDienThoai   VARCHAR(15)       NULL,
    MaVaiTro      INT               NOT NULL,
    TrangThai     NVARCHAR(20)      NOT NULL CONSTRAINT DF_NguoiDung_TrangThai DEFAULT (N'Hoạt động'),
    NgayTao       DATETIME          NOT NULL CONSTRAINT DF_NguoiDung_NgayTao DEFAULT (GETDATE()),
    CONSTRAINT PK_NguoiDung PRIMARY KEY (MaNguoiDung),
    CONSTRAINT UQ_NguoiDung_TenDangNhap UNIQUE (TenDangNhap),
    CONSTRAINT UQ_NguoiDung_Email UNIQUE (Email),
    CONSTRAINT FK_NguoiDung_VaiTro FOREIGN KEY (MaVaiTro) REFERENCES dbo.VaiTro (MaVaiTro),
    CONSTRAINT CK_NguoiDung_TrangThai CHECK (TrangThai IN (N'Hoạt động', N'Tạm khóa', N'Ngừng sử dụng')),
    CONSTRAINT CK_NguoiDung_SDT CHECK (SoDienThoai IS NULL OR (LEN(SoDienThoai) BETWEEN 9 AND 15 AND SoDienThoai NOT LIKE '%[^0-9+]%'))
);
GO

-- Chỉ mục UNIQUE có lọc cho SoDienThoai khi khác NULL
CREATE UNIQUE NONCLUSTERED INDEX UX_NguoiDung_SoDienThoai
ON dbo.NguoiDung (SoDienThoai)
WHERE SoDienThoai IS NOT NULL;
GO

/*------------------------------------------------------------------------------
  3. Bảng HocVien - Hồ sơ học viên
------------------------------------------------------------------------------*/
CREATE TABLE dbo.HocVien (
    MaHocVien      INT IDENTITY(1,1) NOT NULL,
    MaCodeHV       VARCHAR(20)       NOT NULL,
    MaNguoiDung    INT               NULL,
    HoTen          NVARCHAR(100)     NOT NULL,
    NgaySinh       DATE              NOT NULL,
    GioiTinh       NVARCHAR(10)      NOT NULL,
    SoDienThoai    VARCHAR(15)       NOT NULL,
    Email          VARCHAR(100)      NULL,
    DiaChi         NVARCHAR(255)     NULL,
    DoiTuongUuDai  NVARCHAR(30)      NOT NULL CONSTRAINT DF_HocVien_UuDai DEFAULT (N'Không'),
    NgayNhapHoc    DATE              NOT NULL CONSTRAINT DF_HocVien_NgayNhapHoc DEFAULT (CAST(GETDATE() AS DATE)),
    TrangThai      NVARCHAR(20)      NOT NULL CONSTRAINT DF_HocVien_TrangThai DEFAULT (N'Đang học'),
    CONSTRAINT PK_HocVien PRIMARY KEY (MaHocVien),
    CONSTRAINT UQ_HocVien_MaCodeHV UNIQUE (MaCodeHV),
    CONSTRAINT UQ_HocVien_SoDienThoai UNIQUE (SoDienThoai),
    CONSTRAINT FK_HocVien_NguoiDung FOREIGN KEY (MaNguoiDung) REFERENCES dbo.NguoiDung (MaNguoiDung),
    CONSTRAINT CK_HocVien_NgaySinh CHECK (NgaySinh >= '1940-01-01' AND NgaySinh <= CAST(GETDATE() AS DATE)),
    CONSTRAINT CK_HocVien_GioiTinh CHECK (GioiTinh IN (N'Nam', N'Nữ', N'Khác')),
    CONSTRAINT CK_HocVien_UuDai CHECK (DoiTuongUuDai IN (N'Không', N'Học sinh - Sinh viên', N'Học viên cũ', N'Nhóm 3+ người', N'Học bổng')),
    CONSTRAINT CK_HocVien_TrangThai CHECK (TrangThai IN (N'Đang học', N'Bảo lưu', N'Đã tốt nghiệp', N'Nghỉ học')),
    CONSTRAINT CK_HocVien_SDT CHECK (LEN(SoDienThoai) BETWEEN 9 AND 15 AND SoDienThoai NOT LIKE '%[^0-9+]%')
);
GO

CREATE UNIQUE NONCLUSTERED INDEX UX_HocVien_MaNguoiDung
ON dbo.HocVien (MaNguoiDung)
WHERE MaNguoiDung IS NOT NULL;
GO

CREATE UNIQUE NONCLUSTERED INDEX UX_HocVien_Email
ON dbo.HocVien (Email)
WHERE Email IS NOT NULL;
GO

/*------------------------------------------------------------------------------
  4. Bảng GiangVien - Hồ sơ giảng viên & định mức lương
------------------------------------------------------------------------------*/
CREATE TABLE dbo.GiangVien (
    MaGiangVien     INT IDENTITY(1,1) NOT NULL,
    MaCodeGV        VARCHAR(20)       NOT NULL,
    MaNguoiDung     INT               NULL,
    HoTen           NVARCHAR(100)     NOT NULL,
    HocVi           NVARCHAR(50)      NOT NULL,
    ChuyenMon       NVARCHAR(100)     NOT NULL,
    SoDienThoai     VARCHAR(15)       NOT NULL,
    Email           VARCHAR(100)      NOT NULL,
    DonGiaMotBuoi   DECIMAL(18,2)     NOT NULL,
    HeSoThamNien    DECIMAL(4,2)      NOT NULL CONSTRAINT DF_GiangVien_HeSo DEFAULT (1.00),
    NgayVaoLam      DATE              NOT NULL CONSTRAINT DF_GiangVien_NgayVaoLam DEFAULT (CAST(GETDATE() AS DATE)),
    TrangThai       NVARCHAR(20)      NOT NULL CONSTRAINT DF_GiangVien_TrangThai DEFAULT (N'Đang giảng dạy'),
    CONSTRAINT PK_GiangVien PRIMARY KEY (MaGiangVien),
    CONSTRAINT UQ_GiangVien_MaCodeGV UNIQUE (MaCodeGV),
    CONSTRAINT UQ_GiangVien_SoDienThoai UNIQUE (SoDienThoai),
    CONSTRAINT UQ_GiangVien_Email UNIQUE (Email),
    CONSTRAINT FK_GiangVien_NguoiDung FOREIGN KEY (MaNguoiDung) REFERENCES dbo.NguoiDung (MaNguoiDung),
    CONSTRAINT CK_GiangVien_HocVi CHECK (HocVi IN (N'Cử nhân', N'Thạc sĩ', N'Tiến sĩ', N'TESOL', N'CELTA', N'Bản ngữ')),
    CONSTRAINT CK_GiangVien_DonGia CHECK (DonGiaMotBuoi > 0),
    CONSTRAINT CK_GiangVien_HeSo CHECK (HeSoThamNien >= 1.00 AND HeSoThamNien <= 3.00),
    CONSTRAINT CK_GiangVien_TrangThai CHECK (TrangThai IN (N'Đang giảng dạy', N'Tạm nghỉ', N'Đã nghỉ việc'))
);
GO

CREATE UNIQUE NONCLUSTERED INDEX UX_GiangVien_MaNguoiDung
ON dbo.GiangVien (MaNguoiDung)
WHERE MaNguoiDung IS NOT NULL;
GO

/*------------------------------------------------------------------------------
  5. Bảng KhoaHoc - Danh mục khóa học ngoại ngữ
------------------------------------------------------------------------------*/
CREATE TABLE dbo.KhoaHoc (
    MaKhoaHoc              INT IDENTITY(1,1) NOT NULL,
    MaCodeKH               VARCHAR(20)       NOT NULL,
    TenKhoaHoc             NVARCHAR(120)     NOT NULL,
    NgonNgu                NVARCHAR(50)      NOT NULL CONSTRAINT DF_KhoaHoc_NgonNgu DEFAULT (N'Tiếng Anh'),
    TrinhDo                NVARCHAR(50)      NOT NULL,
    SoBuoi                 INT               NOT NULL,
    HocPhiGoc              DECIMAL(18,2)     NOT NULL,
    DiemDatChuan           DECIMAL(4,2)      NOT NULL CONSTRAINT DF_KhoaHoc_DiemDat DEFAULT (5.00),
    TyLeChuyenCanToiThieu  DECIMAL(5,2)      NOT NULL CONSTRAINT DF_KhoaHoc_CC DEFAULT (80.00),
    MoTa                   NVARCHAR(500)     NULL,
    TrangThai              NVARCHAR(20)      NOT NULL CONSTRAINT DF_KhoaHoc_TrangThai DEFAULT (N'Đang mở'),
    CONSTRAINT PK_KhoaHoc PRIMARY KEY (MaKhoaHoc),
    CONSTRAINT UQ_KhoaHoc_MaCodeKH UNIQUE (MaCodeKH),
    CONSTRAINT UQ_KhoaHoc_TenKhoaHoc UNIQUE (TenKhoaHoc),
    CONSTRAINT CK_KhoaHoc_TrinhDo CHECK (TrinhDo IN (N'Sơ cấp', N'Trung cấp', N'Cao cấp', N'Luyện thi', N'Giao tiếp')),
    CONSTRAINT CK_KhoaHoc_SoBuoi CHECK (SoBuoi > 0 AND SoBuoi <= 200),
    CONSTRAINT CK_KhoaHoc_HocPhi CHECK (HocPhiGoc >= 0),
    CONSTRAINT CK_KhoaHoc_DiemDat CHECK (DiemDatChuan >= 0 AND DiemDatChuan <= 10),
    CONSTRAINT CK_KhoaHoc_CC CHECK (TyLeChuyenCanToiThieu >= 0 AND TyLeChuyenCanToiThieu <= 100),
    CONSTRAINT CK_KhoaHoc_TrangThai CHECK (TrangThai IN (N'Đang mở', N'Ngừng tuyển sinh'))
);
GO

/*------------------------------------------------------------------------------
  6. Bảng PhongHoc - Danh mục phòng học
------------------------------------------------------------------------------*/
CREATE TABLE dbo.PhongHoc (
    MaPhong    INT IDENTITY(1,1) NOT NULL,
    TenPhong   NVARCHAR(50)      NOT NULL,
    CoSo       NVARCHAR(100)     NOT NULL CONSTRAINT DF_PhongHoc_CoSo DEFAULT (N'Cơ sở 1 - 175 Tây Sơn'),
    SucChua    INT               NOT NULL,
    LoaiPhong  NVARCHAR(30)      NOT NULL CONSTRAINT DF_PhongHoc_LoaiPhong DEFAULT (N'Phòng thường'),
    TrangThai  NVARCHAR(20)      NOT NULL CONSTRAINT DF_PhongHoc_TrangThai DEFAULT (N'Sẵn sàng'),
    CONSTRAINT PK_PhongHoc PRIMARY KEY (MaPhong),
    CONSTRAINT UQ_PhongHoc_TenPhong UNIQUE (TenPhong),
    CONSTRAINT CK_PhongHoc_SucChua CHECK (SucChua > 0 AND SucChua <= 200),
    CONSTRAINT CK_PhongHoc_LoaiPhong CHECK (LoaiPhong IN (N'Phòng thường', N'Phòng Lab', N'Hội trường', N'Phòng Online')),
    CONSTRAINT CK_PhongHoc_TrangThai CHECK (TrangThai IN (N'Sẵn sàng', N'Bảo trì', N'Ngừng sử dụng'))
);
GO

/*------------------------------------------------------------------------------
  7. Bảng LopHoc - Các lớp học được mở theo khóa học
------------------------------------------------------------------------------*/
CREATE TABLE dbo.LopHoc (
    MaLop              INT IDENTITY(1,1) NOT NULL,
    MaCodeLop          VARCHAR(30)       NOT NULL,
    TenLop             NVARCHAR(120)     NOT NULL,
    MaKhoaHoc          INT               NOT NULL,
    MaGiangVien        INT               NOT NULL,
    MaPhong            INT               NOT NULL,
    NgayKhaiGiang      DATE              NOT NULL,
    NgayKetThucDuKien  DATE              NOT NULL,
    SiSoToiDa          INT               NOT NULL,
    SiSoHienTai        INT               NOT NULL CONSTRAINT DF_LopHoc_SiSoHienTai DEFAULT (0),
    TrangThai          NVARCHAR(20)      NOT NULL CONSTRAINT DF_LopHoc_TrangThai DEFAULT (N'Đang tuyển sinh'),
    CONSTRAINT PK_LopHoc PRIMARY KEY (MaLop),
    CONSTRAINT UQ_LopHoc_MaCodeLop UNIQUE (MaCodeLop),
    CONSTRAINT FK_LopHoc_KhoaHoc FOREIGN KEY (MaKhoaHoc) REFERENCES dbo.KhoaHoc (MaKhoaHoc),
    CONSTRAINT FK_LopHoc_GiangVien FOREIGN KEY (MaGiangVien) REFERENCES dbo.GiangVien (MaGiangVien),
    CONSTRAINT FK_LopHoc_PhongHoc FOREIGN KEY (MaPhong) REFERENCES dbo.PhongHoc (MaPhong),
    CONSTRAINT CK_LopHoc_Ngay CHECK (NgayKetThucDuKien >= NgayKhaiGiang),
    CONSTRAINT CK_LopHoc_SiSoToiDa CHECK (SiSoToiDa > 0 AND SiSoToiDa <= 100),
    CONSTRAINT CK_LopHoc_SiSoHienTai CHECK (SiSoHienTai >= 0 AND SiSoHienTai <= SiSoToiDa),
    CONSTRAINT CK_LopHoc_TrangThai CHECK (TrangThai IN (N'Đang tuyển sinh', N'Đang học', N'Đã kết thúc', N'Đã hủy'))
);
GO

/*------------------------------------------------------------------------------
  8. Bảng LichHoc - Lịch giảng dạy chi tiết từng buổi học
------------------------------------------------------------------------------*/
CREATE TABLE dbo.LichHoc (
    MaLich         INT IDENTITY(1,1) NOT NULL,
    MaLop          INT               NOT NULL,
    MaGiangVien    INT               NOT NULL,
    MaPhong        INT               NOT NULL,
    SoThuTuBuoi    INT               NOT NULL,
    NgayHoc        DATE              NOT NULL,
    CaHoc          TINYINT           NOT NULL,
    GioBatDau      TIME(0)           NOT NULL,
    GioKetThuc     TIME(0)           NOT NULL,
    LoaiBuoi       NVARCHAR(20)      NOT NULL CONSTRAINT DF_LichHoc_LoaiBuoi DEFAULT (N'Chính thức'),
    TrangThaiBuoi  NVARCHAR(20)      NOT NULL CONSTRAINT DF_LichHoc_TrangThai DEFAULT (N'Chưa học'),
    GhiChu         NVARCHAR(255)     NULL,
    CONSTRAINT PK_LichHoc PRIMARY KEY (MaLich),
    CONSTRAINT FK_LichHoc_LopHoc FOREIGN KEY (MaLop) REFERENCES dbo.LopHoc (MaLop),
    CONSTRAINT FK_LichHoc_GiangVien FOREIGN KEY (MaGiangVien) REFERENCES dbo.GiangVien (MaGiangVien),
    CONSTRAINT FK_LichHoc_PhongHoc FOREIGN KEY (MaPhong) REFERENCES dbo.PhongHoc (MaPhong),
    CONSTRAINT CK_LichHoc_SoThuTuBuoi CHECK (SoThuTuBuoi > 0),
    CONSTRAINT CK_LichHoc_CaHoc CHECK (CaHoc BETWEEN 1 AND 6),
    CONSTRAINT CK_LichHoc_Gio CHECK (GioKetThuc > GioBatDau),
    CONSTRAINT CK_LichHoc_LoaiBuoi CHECK (LoaiBuoi IN (N'Chính thức', N'Dạy bù', N'Kiểm tra')),
    CONSTRAINT CK_LichHoc_TrangThai CHECK (TrangThaiBuoi IN (N'Chưa học', N'Đã dạy', N'Báo nghỉ', N'Đã hủy'))
);
GO

CREATE NONCLUSTERED INDEX IX_LichHoc_NgayHoc_CaHoc
ON dbo.LichHoc (NgayHoc, CaHoc, MaPhong, MaGiangVien);
GO

/*------------------------------------------------------------------------------
  9. Bảng PhieuDangKy - Đăng ký lớp học và công nợ học phí
------------------------------------------------------------------------------*/
CREATE TABLE dbo.PhieuDangKy (
    MaPhieu               INT IDENTITY(1,1) NOT NULL,
    MaCodePhieu           VARCHAR(30)       NOT NULL,
    MaHocVien             INT               NOT NULL,
    MaLop                 INT               NOT NULL,
    NgayDangKy            DATETIME          NOT NULL CONSTRAINT DF_PhieuDangKy_NgayDK DEFAULT (GETDATE()),
    HocPhiGoc             DECIMAL(18,2)     NOT NULL,
    TyLeUuDai             DECIMAL(5,2)      NOT NULL CONSTRAINT DF_PhieuDangKy_UuDai DEFAULT (0),
    HocPhiPhaiDong        DECIMAL(18,2)     NOT NULL,
    SoTienDaDong          DECIMAL(18,2)     NOT NULL CONSTRAINT DF_PhieuDangKy_DaDong DEFAULT (0),
    TrangThaiThanhToan    NVARCHAR(20)      NOT NULL CONSTRAINT DF_PhieuDangKy_TTThanhToan DEFAULT (N'Chưa đóng'),
    TrangThaiHoc          NVARCHAR(20)      NOT NULL CONSTRAINT DF_PhieuDangKy_TTHoc DEFAULT (N'Đang học'),
    NgayDongGanNhat       DATETIME          NULL,
    GhiChu                NVARCHAR(255)     NULL,
    CONSTRAINT PK_PhieuDangKy PRIMARY KEY (MaPhieu),
    CONSTRAINT UQ_PhieuDangKy_MaCodePhieu UNIQUE (MaCodePhieu),
    CONSTRAINT FK_PhieuDangKy_HocVien FOREIGN KEY (MaHocVien) REFERENCES dbo.HocVien (MaHocVien),
    CONSTRAINT FK_PhieuDangKy_LopHoc FOREIGN KEY (MaLop) REFERENCES dbo.LopHoc (MaLop),
    CONSTRAINT CK_PhieuDangKy_HocPhiGoc CHECK (HocPhiGoc >= 0),
    CONSTRAINT CK_PhieuDangKy_TyLeUuDai CHECK (TyLeUuDai >= 0 AND TyLeUuDai <= 100),
    CONSTRAINT CK_PhieuDangKy_HocPhiPhaiDong CHECK (HocPhiPhaiDong >= 0 AND HocPhiPhaiDong <= HocPhiGoc),
    CONSTRAINT CK_PhieuDangKy_SoTienDaDong CHECK (SoTienDaDong >= 0 AND SoTienDaDong <= HocPhiPhaiDong),
    CONSTRAINT CK_PhieuDangKy_TTThanhToan CHECK (TrangThaiThanhToan IN (N'Chưa đóng', N'Đóng một phần', N'Đã thanh toán', N'Đã hoàn tiền')),
    CONSTRAINT CK_PhieuDangKy_TTHoc CHECK (TrangThaiHoc IN (N'Đang học', N'Bảo lưu', N'Đã chuyển lớp', N'Đã hoàn thành', N'Đã hủy'))
);
GO

-- Đảm bảo 1 học viên không đăng ký trùng cùng 1 lớp đang hiệu lực
CREATE UNIQUE NONCLUSTERED INDEX UX_PhieuDangKy_HV_Lop_Active
ON dbo.PhieuDangKy (MaHocVien, MaLop)
WHERE TrangThaiHoc IN (N'Đang học', N'Bảo lưu', N'Đã hoàn thành');
GO

/*------------------------------------------------------------------------------
  10. Bảng DiemDanh - Điểm danh từng học viên theo từng buổi học
------------------------------------------------------------------------------*/
CREATE TABLE dbo.DiemDanh (
    MaDiemDanh      INT IDENTITY(1,1) NOT NULL,
    MaLich          INT               NOT NULL,
    MaHocVien       INT               NOT NULL,
    TrangThai       NVARCHAR(20)      NOT NULL,
    GhiChu          NVARCHAR(255)     NULL,
    NgayGhiNhan     DATETIME          NOT NULL CONSTRAINT DF_DiemDanh_NgayGhi DEFAULT (GETDATE()),
    NguoiDiemDanh   NVARCHAR(100)     NOT NULL CONSTRAINT DF_DiemDanh_Nguoi DEFAULT (SUSER_SNAME()),
    CONSTRAINT PK_DiemDanh PRIMARY KEY (MaDiemDanh),
    CONSTRAINT UQ_DiemDanh_Lich_HV UNIQUE (MaLich, MaHocVien),
    CONSTRAINT FK_DiemDanh_LichHoc FOREIGN KEY (MaLich) REFERENCES dbo.LichHoc (MaLich),
    CONSTRAINT FK_DiemDanh_HocVien FOREIGN KEY (MaHocVien) REFERENCES dbo.HocVien (MaHocVien),
    CONSTRAINT CK_DiemDanh_TrangThai CHECK (TrangThai IN (N'Có mặt', N'Vắng có phép', N'Vắng không phép', N'Đi muộn'))
);
GO

/*------------------------------------------------------------------------------
  11. Bảng KetQuaHocTap - Điểm thi, xếp loại và thông tin chứng chỉ
------------------------------------------------------------------------------*/
CREATE TABLE dbo.KetQuaHocTap (
    MaKetQua          INT IDENTITY(1,1) NOT NULL,
    MaPhieu           INT               NOT NULL,
    DiemChuyenCan     DECIMAL(4,2)      NULL,
    DiemGiuaKy        DECIMAL(4,2)      NULL,
    DiemCuoiKy        DECIMAL(4,2)      NULL,
    DiemTrungBinh     DECIMAL(4,2)      NULL,
    XepLoai           NVARCHAR(20)      NULL,
    KetQuaTotNghiep   NVARCHAR(30)      NOT NULL CONSTRAINT DF_KetQua_TotNghiep DEFAULT (N'Chưa xét'),
    SoChungChi        VARCHAR(50)       NULL,
    NgayCapChungChi   DATE              NULL,
    NgayCapNhat       DATETIME          NOT NULL CONSTRAINT DF_KetQua_NgayCapNhat DEFAULT (GETDATE()),
    CONSTRAINT PK_KetQuaHocTap PRIMARY KEY (MaKetQua),
    CONSTRAINT UQ_KetQuaHocTap_MaPhieu UNIQUE (MaPhieu),
    CONSTRAINT FK_KetQuaHocTap_PhieuDangKy FOREIGN KEY (MaPhieu) REFERENCES dbo.PhieuDangKy (MaPhieu),
    CONSTRAINT CK_KetQua_CC CHECK (DiemChuyenCan IS NULL OR (DiemChuyenCan >= 0 AND DiemChuyenCan <= 10)),
    CONSTRAINT CK_KetQua_GK CHECK (DiemGiuaKy IS NULL OR (DiemGiuaKy >= 0 AND DiemGiuaKy <= 10)),
    CONSTRAINT CK_KetQua_CK CHECK (DiemCuoiKy IS NULL OR (DiemCuoiKy >= 0 AND DiemCuoiKy <= 10)),
    CONSTRAINT CK_KetQua_TB CHECK (DiemTrungBinh IS NULL OR (DiemTrungBinh >= 0 AND DiemTrungBinh <= 10)),
    CONSTRAINT CK_KetQua_XepLoai CHECK (XepLoai IS NULL OR XepLoai IN (N'Xuất sắc', N'Giỏi', N'Khá', N'Trung bình', N'Chưa đạt')),
    CONSTRAINT CK_KetQua_TotNghiep CHECK (KetQuaTotNghiep IN (N'Chưa xét', N'Đủ điều kiện', N'Không đạt', N'Đã cấp chứng chỉ'))
);
GO

CREATE UNIQUE NONCLUSTERED INDEX UX_KetQuaHocTap_SoChungChi
ON dbo.KetQuaHocTap (SoChungChi)
WHERE SoChungChi IS NOT NULL;
GO

/*------------------------------------------------------------------------------
  12. Bảng BangLuong - Bảng lương giảng viên theo tháng/năm
------------------------------------------------------------------------------*/
CREATE TABLE dbo.BangLuong (
    MaBangLuong          INT IDENTITY(1,1) NOT NULL,
    MaGiangVien          INT               NOT NULL,
    Thang                TINYINT           NOT NULL,
    Nam                  SMALLINT          NOT NULL,
    SoBuoiDaDay          INT               NOT NULL CONSTRAINT DF_BangLuong_SoBuoi DEFAULT (0),
    DonGiaApDung         DECIMAL(18,2)     NOT NULL,
    HeSoThamNienApDung   DECIMAL(4,2)      NOT NULL CONSTRAINT DF_BangLuong_HeSo DEFAULT (1.00),
    PhuCap               DECIMAL(18,2)     NOT NULL CONSTRAINT DF_BangLuong_PhuCap DEFAULT (0),
    KhauTru              DECIMAL(18,2)     NOT NULL CONSTRAINT DF_BangLuong_KhauTru DEFAULT (0),
    TongLuong            DECIMAL(18,2)     NOT NULL,
    TrangThai            NVARCHAR(20)      NOT NULL CONSTRAINT DF_BangLuong_TrangThai DEFAULT (N'Nháp'),
    NgayChot             DATETIME          NULL,
    GhiChu               NVARCHAR(255)     NULL,
    CONSTRAINT PK_BangLuong PRIMARY KEY (MaBangLuong),
    CONSTRAINT UQ_BangLuong_GV_Thang_Nam UNIQUE (MaGiangVien, Thang, Nam),
    CONSTRAINT FK_BangLuong_GiangVien FOREIGN KEY (MaGiangVien) REFERENCES dbo.GiangVien (MaGiangVien),
    CONSTRAINT CK_BangLuong_Thang CHECK (Thang BETWEEN 1 AND 12),
    CONSTRAINT CK_BangLuong_Nam CHECK (Nam BETWEEN 2020 AND 2100),
    CONSTRAINT CK_BangLuong_SoBuoi CHECK (SoBuoiDaDay >= 0),
    CONSTRAINT CK_BangLuong_DonGia CHECK (DonGiaApDung >= 0),
    CONSTRAINT CK_BangLuong_HeSo CHECK (HeSoThamNienApDung >= 1.00),
    CONSTRAINT CK_BangLuong_PhuCap CHECK (PhuCap >= 0),
    CONSTRAINT CK_BangLuong_KhauTru CHECK (KhauTru >= 0),
    CONSTRAINT CK_BangLuong_TongLuong CHECK (TongLuong >= 0),
    CONSTRAINT CK_BangLuong_TrangThai CHECK (TrangThai IN (N'Nháp', N'Đã chốt', N'Đã chi trả'))
);
GO

/*------------------------------------------------------------------------------
  13. Bảng NhatKyHeThong - Audit Log ghi vết thay đổi dữ liệu & bảo mật
------------------------------------------------------------------------------*/
CREATE TABLE dbo.NhatKyHeThong (
    MaLog          INT IDENTITY(1,1) NOT NULL,
    ThoiGian       DATETIME          NOT NULL CONSTRAINT DF_NhatKy_ThoiGian DEFAULT (GETDATE()),
    NguoiThucHien  NVARCHAR(100)     NOT NULL CONSTRAINT DF_NhatKy_Nguoi DEFAULT (SUSER_SNAME()),
    TenBang        NVARCHAR(100)     NOT NULL,
    HanhDong       NVARCHAR(30)      NOT NULL,
    MaBanGhi       NVARCHAR(50)      NULL,
    GiaTriCu       NVARCHAR(MAX)     NULL,
    GiaTriMoi      NVARCHAR(MAX)     NULL,
    NoiDung        NVARCHAR(500)     NOT NULL,
    CONSTRAINT PK_NhatKyHeThong PRIMARY KEY (MaLog),
    CONSTRAINT CK_NhatKy_HanhDong CHECK (HanhDong IN (N'INSERT', N'UPDATE', N'DELETE', N'SECURITY', N'TRANSACTION', N'ERROR'))
);
GO

PRINT N'Hoàn tất tạo 12 bảng nghiệp vụ chuẩn 3NF + bảng NhatKyHeThong.';
GO
