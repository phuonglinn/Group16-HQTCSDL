/*==============================================================================
  BÀI TẬP LỚN MÔN HỆ QUẢN TRỊ CSDL (HQTCSDL - K66, KHOA CNTT - TLU)
  GVHD: Lê Thị Tú Kiên
  Nhóm: Group 16
  File: 02_Database/02_InsertSampleData.sql
  Mô tả: Chèn dữ liệu mẫu thực tế, phong phú (neo ngày động theo GETDATE())
         để kiểm thử đầy đủ mọi nghiệp vụ và 25 đối tượng SQL Server.
  Mật khẩu mặc định cho tất cả tài khoản demo: 123456
==============================================================================*/

USE QuanLyTrungTamNgoaiNgu;
GO

SET NOCOUNT ON;
GO

/*------------------------------------------------------------------------------
  1. Dữ liệu bảng VaiTro (5 vai trò)
------------------------------------------------------------------------------*/
IF NOT EXISTS (SELECT 1 FROM dbo.VaiTro)
BEGIN
    INSERT INTO dbo.VaiTro (TenVaiTro, SqlRoleName, MoTa) VALUES
    (N'GiamDoc',   'role_GiamDoc',   N'Ban Giám đốc - Toàn quyền giám sát, xem báo cáo doanh thu, tỷ lệ đạt chuẩn, chốt lương'),
    (N'GiaoVu',    'role_GiaoVu',    N'Phòng Giáo vụ - Quản lý khóa học, mở lớp, xếp lịch, chuyển lớp, cấp chứng chỉ'),
    (N'GiangVien', 'role_GiangVien', N'Giảng viên - Xem lịch dạy, điểm danh, nhập điểm thi, báo nghỉ'),
    (N'KeToan',    'role_KeToan',    N'Phòng Kế toán - Thu học phí, xuất hóa đơn, công nợ, tính và chốt lương giảng viên'),
    (N'HocVien',   'role_HocVien',   N'Học viên - Xem thời khóa biểu, công nợ học phí và bảng điểm cá nhân');
END
GO

/*------------------------------------------------------------------------------
  2. Dữ liệu bảng NguoiDung (mật khẩu chung: 123456)
------------------------------------------------------------------------------*/
DECLARE @PwdHash VARCHAR(255) = LOWER(CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', '123456'), 2));

IF NOT EXISTS (SELECT 1 FROM dbo.NguoiDung)
BEGIN
    INSERT INTO dbo.NguoiDung (TenDangNhap, MatKhauHash, HoTen, Email, SoDienThoai, MaVaiTro, TrangThai) VALUES
    ('giamdoc',     @PwdHash, N'Nguyễn Văn Minh',   'giamdoc@tlu-lang.edu.vn',   '0901000001', 1, N'Hoạt động'),
    ('giaovu',      @PwdHash, N'Trần Thị Lan Anh',  'giaovu@tlu-lang.edu.vn',    '0901000002', 2, N'Hoạt động'),
    ('ketoan',      @PwdHash, N'Lê Hoàng Thu Trang','ketoan@tlu-lang.edu.vn',    '0901000003', 4, N'Hoạt động'),
    ('gv_hung',     @PwdHash, N'Phạm Quốc Hùng',    'hung.pq@tlu-lang.edu.vn',   '0902000001', 3, N'Hoạt động'),
    ('gv_mai',      @PwdHash, N'Đỗ Tuyết Mai',      'mai.dt@tlu-lang.edu.vn',    '0902000002', 3, N'Hoạt động'),
    ('gv_kenji',    @PwdHash, N'Takahashi Kenji',   'kenji.t@tlu-lang.edu.vn',   '0902000003', 3, N'Hoạt động'),
    ('gv_linh',     @PwdHash, N'Vũ Khánh Linh',     'linh.vk@tlu-lang.edu.vn',   '0902000004', 3, N'Hoạt động'),
    ('gv_jihoon',   @PwdHash, N'Park Ji-hoon',      'jihoon.p@tlu-lang.edu.vn',  '0902000005', 3, N'Hoạt động'),
    ('gv_nam',      @PwdHash, N'Hoàng Hải Nam',     'nam.hh@tlu-lang.edu.vn',    '0902000006', 3, N'Hoạt động'),
    ('hv_an',       @PwdHash, N'Nguyễn Gia An',     'an.ng@student.tlu.vn',      '0913000001', 5, N'Hoạt động'),
    ('hv_binh',     @PwdHash, N'Trần Đức Bình',     'binh.td@student.tlu.vn',    '0913000002', 5, N'Hoạt động'),
    ('hv_chi',      @PwdHash, N'Lê Bảo Chi',        'chi.lb@student.tlu.vn',     '0913000003', 5, N'Hoạt động');
END
GO

/*------------------------------------------------------------------------------
  3. Dữ liệu bảng HocVien (15 học viên)
------------------------------------------------------------------------------*/
IF NOT EXISTS (SELECT 1 FROM dbo.HocVien)
BEGIN
    DECLARE @Today DATE = CAST(GETDATE() AS DATE);
    INSERT INTO dbo.HocVien (MaCodeHV, MaNguoiDung, HoTen, NgaySinh, GioiTinh, SoDienThoai, Email, DiaChi, DoiTuongUuDai, NgayNhapHoc, TrangThai) VALUES
    ('HV001', (SELECT MaNguoiDung FROM dbo.NguoiDung WHERE TenDangNhap = 'hv_an'),   N'Nguyễn Gia An',       '2004-03-15', N'Nam',  '0913000001', 'an.ng@student.tlu.vn',     N'12 Chùa Bộc, Đống Đa, Hà Nội',       N'Học sinh - Sinh viên', DATEADD(DAY, -90, @Today), N'Đang học'),
    ('HV002', (SELECT MaNguoiDung FROM dbo.NguoiDung WHERE TenDangNhap = 'hv_binh'), N'Trần Đức Bình',       '2003-07-22', N'Nam',  '0913000002', 'binh.td@student.tlu.vn',   N'45 Tây Sơn, Đống Đa, Hà Nội',        N'Học viên cũ',          DATEADD(DAY, -120, @Today), N'Đang học'),
    ('HV003', (SELECT MaNguoiDung FROM dbo.NguoiDung WHERE TenDangNhap = 'hv_chi'),  N'Lê Bảo Chi',          '2005-11-08', N'Nữ',   '0913000003', 'chi.lb@student.tlu.vn',    N'88 Nguyễn Trãi, Thanh Xuân, Hà Nội', N'Học bổng',             DATEADD(DAY, -60, @Today), N'Đang học'),
    ('HV004', NULL, N'Phạm Minh Dũng',     '2004-01-19', N'Nam',  '0913000004', 'dung.pm@gmail.com',     N'23 Láng Hạ, Ba Đình, Hà Nội',        N'Nhóm 3+ người',        DATEADD(DAY, -55, @Today), N'Đang học'),
    ('HV005', NULL, N'Hoàng Ngọc Hà',      '2002-09-30', N'Nữ',   '0913000005', 'ha.hn@gmail.com',       N'101 Giải Phóng, Hai Bà Trưng, HN',   N'Không',                DATEADD(DAY, -50, @Today), N'Đang học'),
    ('HV006', NULL, N'Vũ Tuấn Kiệt',       '2003-05-12', N'Nam',  '0913000006', 'kiet.vt@gmail.com',     N'17 Thái Hà, Đống Đa, Hà Nội',        N'Học sinh - Sinh viên', DATEADD(DAY, -48, @Today), N'Đang học'),
    ('HV007', NULL, N'Đặng Thu Thảo',      '2001-12-03', N'Nữ',   '0913000007', 'thao.dt@gmail.com',     N'56 Cầu Giấy, Hà Nội',                N'Học viên cũ',          DATEADD(DAY, -45, @Today), N'Đang học'),
    ('HV008', NULL, N'Bùi Quang Huy',      '2004-06-25', N'Nam',  '0913000008', 'huy.bq@gmail.com',      N'209 Xuân Thủy, Cầu Giấy, Hà Nội',    N'Học sinh - Sinh viên', DATEADD(DAY, -40, @Today), N'Đang học'),
    ('HV009', NULL, N'Đỗ Khánh Vy',        '2005-02-14', N'Nữ',   '0913000009', 'vy.dk@gmail.com',       N'9 Trường Chinh, Thanh Xuân, Hà Nội', N'Nhóm 3+ người',        DATEADD(DAY, -38, @Today), N'Đang học'),
    ('HV010', NULL, N'Ngô Thành Đạt',      '2000-08-11', N'Nam',  '0913000010', 'dat.nt@gmail.com',      N'34 Minh Khai, Hai Bà Trưng, HN',     N'Không',                DATEADD(DAY, -35, @Today), N'Đang học'),
    ('HV011', NULL, N'Dương Phương Linh',  '2003-10-05', N'Nữ',   '0913000011', 'linh.dp@gmail.com',     N'72 Đội Cấn, Ba Đình, Hà Nội',        N'Học sinh - Sinh viên', DATEADD(DAY, -30, @Today), N'Đang học'),
    ('HV012', NULL, N'Trịnh Xuân Trường',  '2002-04-28', N'Nam',  '0913000012', 'truong.tx@gmail.com',   N'15 Khương Trung, Thanh Xuân, HN',    N'Không',                DATEADD(DAY, -28, @Today), N'Bảo lưu'),
    ('HV013', NULL, N'Mai Hồng Nhung',     '2004-09-17', N'Nữ',   '0913000013', 'nhung.mh@gmail.com',    N'61 Hoàng Quốc Việt, Cầu Giấy, HN',   N'Học viên cũ',          DATEADD(DAY, -20, @Today), N'Đang học'),
    ('HV014', NULL, N'Phan Gia Huy',       '2005-12-20', N'Nam',  '0913000014', 'huy.pg@gmail.com',      N'88 Kim Mã, Ba Đình, Hà Nội',         N'Học sinh - Sinh viên', DATEADD(DAY, -15, @Today), N'Đang học'),
    ('HV015', NULL, N'Lý Thanh Trúc',      '2003-03-09', N'Nữ',   '0913000015', 'truc.lt@gmail.com',     N'120 Nguyễn Chí Thanh, Đống Đa, HN',  N'Nhóm 3+ người',        DATEADD(DAY, -10, @Today), N'Đang học');
END
GO

/*------------------------------------------------------------------------------
  4. Dữ liệu bảng GiangVien (6 giảng viên)
------------------------------------------------------------------------------*/
IF NOT EXISTS (SELECT 1 FROM dbo.GiangVien)
BEGIN
    INSERT INTO dbo.GiangVien (MaCodeGV, MaNguoiDung, HoTen, HocVi, ChuyenMon, SoDienThoai, Email, DonGiaMotBuoi, HeSoThamNien, NgayVaoLam, TrangThai) VALUES
    ('GV001', (SELECT MaNguoiDung FROM dbo.NguoiDung WHERE TenDangNhap = 'gv_hung'),   N'Phạm Quốc Hùng',  N'Thạc sĩ', N'IELTS 6.5+ / Academic Writing', '0902000001', 'hung.pq@tlu-lang.edu.vn',  650000, 1.30, '2021-03-01', N'Đang giảng dạy'),
    ('GV002', (SELECT MaNguoiDung FROM dbo.NguoiDung WHERE TenDangNhap = 'gv_mai'),    N'Đỗ Tuyết Mai',    N'TESOL',   N'TOEIC / Giao tiếp phản xạ',     '0902000002', 'mai.dt@tlu-lang.edu.vn',   500000, 1.20, '2022-08-15', N'Đang giảng dạy'),
    ('GV003', (SELECT MaNguoiDung FROM dbo.NguoiDung WHERE TenDangNhap = 'gv_kenji'),  N'Takahashi Kenji', N'Bản ngữ', N'Tiếng Nhật JLPT N5 - N3',       '0902000003', 'kenji.t@tlu-lang.edu.vn',  700000, 1.25, '2022-01-10', N'Đang giảng dạy'),
    ('GV004', (SELECT MaNguoiDung FROM dbo.NguoiDung WHERE TenDangNhap = 'gv_linh'),   N'Vũ Khánh Linh',   N'CELTA',   N'IELTS Foundation / Speaking',   '0902000004', 'linh.vk@tlu-lang.edu.vn',  550000, 1.15, '2023-05-01', N'Đang giảng dạy'),
    ('GV005', (SELECT MaNguoiDung FROM dbo.NguoiDung WHERE TenDangNhap = 'gv_jihoon'), N'Park Ji-hoon',    N'Bản ngữ', N'Tiếng Hàn TOPIK I - II',        '0902000005', 'jihoon.p@tlu-lang.edu.vn', 680000, 1.10, '2024-02-01', N'Đang giảng dạy'),
    ('GV006', (SELECT MaNguoiDung FROM dbo.NguoiDung WHERE TenDangNhap = 'gv_nam'),    N'Hoàng Hải Nam',   N'Tiến sĩ', N'Ngôn ngữ học / Luyện thi cấp tốc','0902000006','nam.hh@tlu-lang.edu.vn', 750000, 1.40, '2020-09-01', N'Đang giảng dạy');
END
GO

/*------------------------------------------------------------------------------
  5. Dữ liệu bảng KhoaHoc (6 khóa học)
------------------------------------------------------------------------------*/
IF NOT EXISTS (SELECT 1 FROM dbo.KhoaHoc)
BEGIN
    INSERT INTO dbo.KhoaHoc (MaCodeKH, TenKhoaHoc, NgonNgu, TrinhDo, SoBuoi, HocPhiGoc, DiemDatChuan, TyLeChuyenCanToiThieu, MoTa, TrangThai) VALUES
    ('IELTS-F',  N'IELTS Foundation 4.5 - 5.5',     N'Tiếng Anh',  N'Trung cấp', 24, 5500000, 5.50, 80.00, N'Xây dựng nền tảng từ vựng, ngữ pháp học thuật và 4 kỹ năng IELTS.', N'Đang mở'),
    ('IELTS-65', N'IELTS Intensive 6.5+',           N'Tiếng Anh',  N'Luyện thi', 30, 8200000, 6.50, 80.00, N'Chiến thuật giải đề chuyên sâu hướng tới band 6.5+.', N'Đang mở'),
    ('TOEIC-65', N'TOEIC 650+ Cấp tốc',             N'Tiếng Anh',  N'Luyện thi', 20, 4200000, 5.50, 75.00, N'Luyện nghe đọc theo format TOEIC mới nhất cho sinh viên sắp ra trường.', N'Đang mở'),
    ('ENG-GT',   N'Tiếng Anh Giao tiếp Thực chiến', N'Tiếng Anh',  N'Giao tiếp', 18, 3800000, 5.00, 75.00, N'Thực hành phản xạ, phát âm chuẩn IPA, giao tiếp công sở.', N'Đang mở'),
    ('JPN-N4',   N'Tiếng Nhật JLPT N4',             N'Tiếng Nhật', N'Trung cấp', 28, 6000000, 6.00, 80.00, N'Ngữ pháp, Kanji và luyện nghe chuẩn kỳ thi JLPT N4.', N'Đang mở'),
    ('KOR-T2',   N'Tiếng Hàn Sơ cấp TOPIK 2',       N'Tiếng Hàn',  N'Sơ cấp',    24, 5200000, 5.50, 80.00, N'Giao tiếp cơ bản và luyện đề TOPIK I cấp 2.', N'Đang mở');
END
GO

/*------------------------------------------------------------------------------
  6. Dữ liệu bảng PhongHoc (6 phòng học)
------------------------------------------------------------------------------*/
IF NOT EXISTS (SELECT 1 FROM dbo.PhongHoc)
BEGIN
    INSERT INTO dbo.PhongHoc (TenPhong, CoSo, SucChua, LoaiPhong, TrangThai) VALUES
    (N'P101',      N'Cơ sở 1 - 175 Tây Sơn',  20, N'Phòng thường', N'Sẵn sàng'),
    (N'P102',      N'Cơ sở 1 - 175 Tây Sơn',  25, N'Phòng thường', N'Sẵn sàng'),
    (N'P201',      N'Cơ sở 1 - 175 Tây Sơn',  18, N'Phòng Lab',    N'Sẵn sàng'),
    (N'P301',      N'Cơ sở 2 - Cầu Giấy',     30, N'Hội trường',   N'Sẵn sàng'),
    (N'P302',      N'Cơ sở 2 - Cầu Giấy',     16, N'Phòng thường', N'Sẵn sàng'),
    (N'ONLINE-01', N'Hệ thống Zoom Edu',      40, N'Phòng Online', N'Sẵn sàng');
END
GO

/*------------------------------------------------------------------------------
  7. Dữ liệu bảng LopHoc (8 lớp học)
  Chú ý: Lớp TOEIC65-K03 cố ý đặt SiSoToiDa = 3 và đã có 3 HV để dễ test trg_KiemTraSiSoToiDa!
------------------------------------------------------------------------------*/
IF NOT EXISTS (SELECT 1 FROM dbo.LopHoc)
BEGIN
    DECLARE @Today DATE = CAST(GETDATE() AS DATE);
    INSERT INTO dbo.LopHoc (MaCodeLop, TenLop, MaKhoaHoc, MaGiangVien, MaPhong, NgayKhaiGiang, NgayKetThucDuKien, SiSoToiDa, SiSoHienTai, TrangThai) VALUES
    ('IELTSF-K01',  N'IELTS Foundation K01 (T2-T4-T6)', 1, 4, 1, DATEADD(DAY, -30, @Today), DATEADD(DAY, 30, @Today),  15, 0, N'Đang học'),
    ('IELTSF-K02',  N'IELTS Foundation K02 (T3-T5-T7)', 1, 1, 2, DATEADD(DAY, 7, @Today),   DATEADD(DAY, 67, @Today),  15, 0, N'Đang tuyển sinh'),
    ('IELTS65-K01', N'IELTS Intensive 6.5+ K01',        2, 1, 3, DATEADD(DAY, -40, @Today), DATEADD(DAY, 35, @Today),  12, 0, N'Đang học'),
    ('TOEIC65-K01', N'TOEIC 650+ K01 (Đã kết thúc)',    3, 2, 2, DATEADD(DAY, -70, @Today), DATEADD(DAY, -10, @Today), 20, 0, N'Đã kết thúc'),
    ('TOEIC65-K03', N'TOEIC 650+ K03 (Sắp đầy - Demo)', 3, 2, 5, DATEADD(DAY, -5, @Today),  DATEADD(DAY, 45, @Today),   3, 0, N'Đang tuyển sinh'),
    ('ENGGT-K02',   N'Giao tiếp Thực chiến K02',        4, 2, 6, DATEADD(DAY, -15, @Today), DATEADD(DAY, 30, @Today),  20, 0, N'Đang học'),
    ('JPNN4-K01',   N'Tiếng Nhật N4 K01 (Thầy Kenji)',  5, 3, 1, DATEADD(DAY, -25, @Today), DATEADD(DAY, 45, @Today),  15, 0, N'Đang học'),
    ('KORT2-K01',   N'Tiếng Hàn TOPIK 2 K01',           6, 5, 4, DATEADD(DAY, 10, @Today),  DATEADD(DAY, 70, @Today),  18, 0, N'Đang tuyển sinh');
END
GO

/*------------------------------------------------------------------------------
  8. Dữ liệu bảng LichHoc (buổi cũ > 3 ngày để test khóa điểm danh, buổi gần đây, buổi tương lai)
------------------------------------------------------------------------------*/
IF NOT EXISTS (SELECT 1 FROM dbo.LichHoc)
BEGIN
    DECLARE @Today DATE = CAST(GETDATE() AS DATE);
    INSERT INTO dbo.LichHoc (MaLop, MaGiangVien, MaPhong, SoThuTuBuoi, NgayHoc, CaHoc, GioBatDau, GioKetThuc, LoaiBuoi, TrangThaiBuoi, GhiChu) VALUES
    -- Lớp 1: IELTSF-K01 (GV 4, Phòng 1)
    (1, 4, 1, 1, DATEADD(DAY, -20, @Today), 5, '18:00', '20:00', N'Chính thức', N'Đã dạy',   N'Unit 1: Reading & Vocabulary'),
    (1, 4, 1, 2, DATEADD(DAY, -15, @Today), 5, '18:00', '20:00', N'Chính thức', N'Đã dạy',   N'Unit 2: Listening Part 1-2'),
    (1, 4, 1, 3, DATEADD(DAY, -10, @Today), 5, '18:00', '20:00', N'Chính thức', N'Đã dạy',   N'Unit 3: Writing Task 1 Overview'),
    (1, 4, 1, 4, DATEADD(DAY, -1,  @Today), 5, '18:00', '20:00', N'Chính thức', N'Đã dạy',   N'Unit 4: Speaking Part 1 Fluency'),
    (1, 4, 1, 5, @Today,                    5, '18:00', '20:00', N'Chính thức', N'Chưa học', N'Unit 5: Grammar Complex Sentences'),
    (1, 4, 1, 6, DATEADD(DAY, 2,   @Today), 5, '18:00', '20:00', N'Chính thức', N'Chưa học', N'Unit 6: Mock Quiz'),
    -- Lớp 3: IELTS65-K01 (GV 1, Phòng 3)
    (3, 1, 3, 1, DATEADD(DAY, -18, @Today), 5, '18:00', '20:00', N'Chính thức', N'Đã dạy',   N'Writing Task 2 Opinion Essay'),
    (3, 1, 3, 2, DATEADD(DAY, -12, @Today), 5, '18:00', '20:00', N'Chính thức', N'Đã dạy',   N'Reading Matching Headings'),
    (3, 1, 3, 3, DATEADD(DAY, -5,  @Today), 5, '18:00', '20:00', N'Chính thức', N'Đã dạy',   N'Speaking Part 2 Cue Cards'),
    (3, 1, 3, 4, @Today,                    6, '20:15', '22:15', N'Chính thức', N'Chưa học', N'Listening Map Labelling'),
    (3, 1, 3, 5, DATEADD(DAY, 3,   @Today), 5, '18:00', '20:00', N'Chính thức', N'Chưa học', N'Progress Test 1'),
    -- Lớp 4: TOEIC65-K01 (Đã kết thúc, GV 2, Phòng 2)
    (4, 2, 2, 1, DATEADD(DAY, -35, @Today), 3, '13:30', '15:30', N'Chính thức', N'Đã dạy',   N'TOEIC Part 1-2'),
    (4, 2, 2, 2, DATEADD(DAY, -28, @Today), 3, '13:30', '15:30', N'Chính thức', N'Đã dạy',   N'TOEIC Part 3-4'),
    (4, 2, 2, 3, DATEADD(DAY, -21, @Today), 3, '13:30', '15:30', N'Chính thức', N'Đã dạy',   N'TOEIC Part 5-6'),
    (4, 2, 2, 4, DATEADD(DAY, -14, @Today), 3, '13:30', '15:30', N'Kiểm tra',   N'Đã dạy',   N'Final Mock Test TOEIC'),
    -- Lớp 5: TOEIC65-K03 (GV 2, Phòng 5)
    (5, 2, 5, 1, DATEADD(DAY, -2,  @Today), 4, '15:45', '17:45', N'Chính thức', N'Đã dạy',   N'Khai giảng & Đánh giá đầu vào'),
    (5, 2, 5, 2, DATEADD(DAY, 1,   @Today), 4, '15:45', '17:45', N'Chính thức', N'Chưa học', N'Part 1 Photographs'),
    -- Lớp 6: ENGGT-K02 (GV 2, Phòng 6 - Online)
    (6, 2, 6, 1, DATEADD(DAY, -8,  @Today), 6, '20:15', '22:15', N'Chính thức', N'Đã dạy',   N'Small Talk & Networking'),
    (6, 2, 6, 2, DATEADD(DAY, 4,   @Today), 6, '20:15', '22:15', N'Chính thức', N'Chưa học', N'Presentation Skills'),
    -- Lớp 7: JPNN4-K01 (GV 3, Phòng 1)
    (7, 3, 1, 1, DATEADD(DAY, -16, @Today), 2, '09:45', '11:45', N'Chính thức', N'Đã dạy',   N'Kanji 1-20 & Kaiwa'),
    (7, 3, 1, 2, DATEADD(DAY, -9,  @Today), 2, '09:45', '11:45', N'Chính thức', N'Đã dạy',   N'Thể Te & Động từ cho nhận'),
    (7, 3, 1, 3, DATEADD(DAY, -1,  @Today), 2, '09:45', '11:45', N'Chính thức', N'Đã dạy',   N'Nghe hiểu JLPT N4 Mondai 1'),
    (7, 3, 1, 4, DATEADD(DAY, 5,   @Today), 2, '09:45', '11:45', N'Chính thức', N'Chưa học', N'Thể Bị động & Sai khiến');
END
GO

/*------------------------------------------------------------------------------
  9. Dữ liệu bảng PhieuDangKy (22 phiếu đăng ký phong phú)
------------------------------------------------------------------------------*/
IF NOT EXISTS (SELECT 1 FROM dbo.PhieuDangKy)
BEGIN
    DECLARE @Today DATE = CAST(GETDATE() AS DATE);
    INSERT INTO dbo.PhieuDangKy (MaCodePhieu, MaHocVien, MaLop, NgayDangKy, HocPhiGoc, TyLeUuDai, HocPhiPhaiDong, SoTienDaDong, TrangThaiThanhToan, TrangThaiHoc, NgayDongGanNhat, GhiChu) VALUES
    -- IELTSF-K01 (MaLop = 1): 5 HV
    ('PDK-001', 1, 1, DATEADD(DAY, -32, @Today), 5500000, 10, 4950000, 4950000, N'Đã thanh toán', N'Đang học', DATEADD(DAY, -31, @Today), N'Ưu đãi HSSV 10%'),
    ('PDK-002', 2, 1, DATEADD(DAY, -32, @Today), 5500000, 15, 4675000, 2500000, N'Đóng một phần', N'Đang học', DATEADD(DAY, -25, @Today), N'Học viên cũ giảm 15% - còn nợ 2.175.000'),
    ('PDK-003', 3, 1, DATEADD(DAY, -31, @Today), 5500000, 25, 4125000, 4125000, N'Đã thanh toán', N'Đang học', DATEADD(DAY, -30, @Today), N'Học bổng đầu vào 25%'),
    ('PDK-004', 4, 1, DATEADD(DAY, -30, @Today), 5500000,  8, 5060000, 0,       N'Chưa đóng',     N'Đang học', NULL,                      N'Đăng ký nhóm 3+ - chưa nộp tiền'),
    ('PDK-005', 5, 1, DATEADD(DAY, -29, @Today), 5500000,  0, 5500000, 5500000, N'Đã thanh toán', N'Đang học', DATEADD(DAY, -28, @Today), N'Thanh toán chuyển khoản'),
    -- IELTS65-K01 (MaLop = 3): 4 HV
    ('PDK-006', 6, 3, DATEADD(DAY, -42, @Today), 8200000, 10, 7380000, 7380000, N'Đã thanh toán', N'Đang học', DATEADD(DAY, -41, @Today), N'Ưu đãi HSSV 10%'),
    ('PDK-007', 7, 3, DATEADD(DAY, -41, @Today), 8200000, 15, 6970000, 4000000, N'Đóng một phần', N'Đang học', DATEADD(DAY, -35, @Today), N'Còn nợ đợt 2'),
    ('PDK-008', 8, 3, DATEADD(DAY, -40, @Today), 8200000, 10, 7380000, 7380000, N'Đã thanh toán', N'Đang học', DATEADD(DAY, -39, @Today), N'Đã nộp đủ'),
    ('PDK-009', 9, 3, DATEADD(DAY, -39, @Today), 8200000,  8, 7544000, 0,       N'Chưa đóng',     N'Đang học', NULL,                      N'Hẹn đóng cuối tuần'),
    -- TOEIC65-K01 (MaLop = 4 - Đã kết thúc): 5 HV
    ('PDK-010', 1, 4, DATEADD(DAY, -75, @Today), 4200000, 10, 3780000, 3780000, N'Đã thanh toán', N'Đã hoàn thành', DATEADD(DAY, -74, @Today), N'Hoàn thành khóa'),
    ('PDK-011', 2, 4, DATEADD(DAY, -75, @Today), 4200000, 15, 3570000, 3570000, N'Đã thanh toán', N'Đã hoàn thành', DATEADD(DAY, -73, @Today), N'Hoàn thành khóa'),
    ('PDK-012', 10,4, DATEADD(DAY, -74, @Today), 4200000,  0, 4200000, 4200000, N'Đã thanh toán', N'Đã hoàn thành', DATEADD(DAY, -72, @Today), N'Hoàn thành khóa'),
    ('PDK-013', 11,4, DATEADD(DAY, -74, @Today), 4200000, 10, 3780000, 3780000, N'Đã thanh toán', N'Đã hoàn thành', DATEADD(DAY, -71, @Today), N'Hoàn thành khóa'),
    ('PDK-014', 12,4, DATEADD(DAY, -73, @Today), 4200000,  0, 4200000, 4200000, N'Đã thanh toán', N'Đã hoàn thành', DATEADD(DAY, -70, @Today), N'Cần xét lại điểm'),
    -- TOEIC65-K03 (MaLop = 5 - SiSoToiDa = 3, ĐÃ ĐẦY 3/3 để demo trg_KiemTraSiSoToiDa!)
    ('PDK-015', 13,5, DATEADD(DAY, -6,  @Today), 4200000, 15, 3570000, 3570000, N'Đã thanh toán', N'Đang học', DATEADD(DAY, -5, @Today), N'HV 1/3'),
    ('PDK-016', 14,5, DATEADD(DAY, -6,  @Today), 4200000, 10, 3780000, 2000000, N'Đóng một phần', N'Đang học', DATEADD(DAY, -4, @Today), N'HV 2/3'),
    ('PDK-017', 15,5, DATEADD(DAY, -5,  @Today), 4200000,  8, 3864000, 3864000, N'Đã thanh toán', N'Đang học', DATEADD(DAY, -4, @Today), N'HV 3/3 - Lớp đủ chỗ'),
    -- ENGGT-K02 (MaLop = 6): 2 HV
    ('PDK-018', 3, 6, DATEADD(DAY, -16, @Today), 3800000, 25, 2850000, 2850000, N'Đã thanh toán', N'Đang học', DATEADD(DAY, -15, @Today), N'Học bổng'),
    ('PDK-019', 10,6, DATEADD(DAY, -15, @Today), 3800000,  0, 3800000, 1500000, N'Đóng một phần', N'Đang học', DATEADD(DAY, -10, @Today), N'Nợ đợt 2'),
    -- JPNN4-K01 (MaLop = 7): 3 HV
    ('PDK-020', 4, 7, DATEADD(DAY, -26, @Today), 6000000,  8, 5520000, 5520000, N'Đã thanh toán', N'Đang học', DATEADD(DAY, -25, @Today), N'Ưu đãi nhóm'),
    ('PDK-021', 11,7, DATEADD(DAY, -26, @Today), 6000000, 10, 5400000, 5400000, N'Đã thanh toán', N'Đang học', DATEADD(DAY, -24, @Today), N'Ưu đãi HSSV'),
    ('PDK-022', 13,7, DATEADD(DAY, -25, @Today), 6000000, 15, 5100000, 0,       N'Chưa đóng',     N'Bảo lưu',  NULL,                      N'Tạm bảo lưu 1 tháng');

    -- Đồng bộ SiSoHienTai trên LopHoc theo dữ liệu mẫu ban đầu
    UPDATE l
    SET l.SiSoHienTai = ISNULL(c.SoHV, 0)
    FROM dbo.LopHoc l
    LEFT JOIN (
        SELECT MaLop, COUNT(*) AS SoHV
        FROM dbo.PhieuDangKy
        WHERE TrangThaiHoc IN (N'Đang học', N'Đã hoàn thành')
        GROUP BY MaLop
    ) c ON l.MaLop = c.MaLop;
END
GO

/*------------------------------------------------------------------------------
  10. Dữ liệu bảng DiemDanh
------------------------------------------------------------------------------*/
IF NOT EXISTS (SELECT 1 FROM dbo.DiemDanh)
BEGIN
    DECLARE @Today DATE = CAST(GETDATE() AS DATE);
    INSERT INTO dbo.DiemDanh (MaLich, MaHocVien, TrangThai, GhiChu, NgayGhiNhan) VALUES
    -- Lớp 1 (IELTSF-K01) Buổi 1 (MaLich=1)
    (1, 1, N'Có mặt',          NULL,              DATEADD(DAY, -20, @Today)),
    (1, 2, N'Có mặt',          NULL,              DATEADD(DAY, -20, @Today)),
    (1, 3, N'Có mặt',          NULL,              DATEADD(DAY, -20, @Today)),
    (1, 4, N'Đi muộn',         N'Trễ 10 phút',    DATEADD(DAY, -20, @Today)),
    (1, 5, N'Vắng có phép',    N'Xin nghỉ ốm',    DATEADD(DAY, -20, @Today)),
    -- Buổi 2 (MaLich=2)
    (2, 1, N'Có mặt',          NULL,              DATEADD(DAY, -15, @Today)),
    (2, 2, N'Vắng không phép', NULL,              DATEADD(DAY, -15, @Today)),
    (2, 3, N'Có mặt',          NULL,              DATEADD(DAY, -15, @Today)),
    (2, 4, N'Có mặt',          NULL,              DATEADD(DAY, -15, @Today)),
    (2, 5, N'Có mặt',          NULL,              DATEADD(DAY, -15, @Today)),
    -- Buổi 3 (MaLich=3)
    (3, 1, N'Có mặt',          NULL,              DATEADD(DAY, -10, @Today)),
    (3, 2, N'Có mặt',          NULL,              DATEADD(DAY, -10, @Today)),
    (3, 3, N'Có mặt',          NULL,              DATEADD(DAY, -10, @Today)),
    (3, 4, N'Vắng không phép', NULL,              DATEADD(DAY, -10, @Today)),
    (3, 5, N'Có mặt',          NULL,              DATEADD(DAY, -10, @Today)),
    -- Buổi 4 (MaLich=4 - Hôm qua)
    (4, 1, N'Có mặt',          NULL,              DATEADD(DAY, -1, @Today)),
    (4, 2, N'Có mặt',          NULL,              DATEADD(DAY, -1, @Today)),
    (4, 3, N'Có mặt',          NULL,              DATEADD(DAY, -1, @Today)),
    -- Lớp 4 (TOEIC65-K01 - Đã kết thúc)
    (12, 1,  N'Có mặt',          NULL, DATEADD(DAY, -35, @Today)),
    (13, 1,  N'Có mặt',          NULL, DATEADD(DAY, -28, @Today)),
    (14, 1,  N'Có mặt',          NULL, DATEADD(DAY, -21, @Today)),
    (15, 1,  N'Có mặt',          NULL, DATEADD(DAY, -14, @Today)),
    (12, 2,  N'Có mặt',          NULL, DATEADD(DAY, -35, @Today)),
    (13, 2,  N'Có mặt',          NULL, DATEADD(DAY, -28, @Today)),
    (14, 2,  N'Đi muộn',         NULL, DATEADD(DAY, -21, @Today)),
    (15, 2,  N'Có mặt',          NULL, DATEADD(DAY, -14, @Today)),
    (12, 10, N'Có mặt',          NULL, DATEADD(DAY, -35, @Today)),
    (13, 10, N'Có mặt',          NULL, DATEADD(DAY, -28, @Today)),
    (14, 10, N'Có mặt',          NULL, DATEADD(DAY, -21, @Today)),
    (15, 10, N'Có mặt',          NULL, DATEADD(DAY, -14, @Today)),
    (12, 11, N'Có mặt',          NULL, DATEADD(DAY, -35, @Today)),
    (13, 11, N'Vắng có phép',    NULL, DATEADD(DAY, -28, @Today)),
    (14, 11, N'Có mặt',          NULL, DATEADD(DAY, -21, @Today)),
    (15, 11, N'Có mặt',          NULL, DATEADD(DAY, -14, @Today)),
    (12, 12, N'Vắng không phép', NULL, DATEADD(DAY, -35, @Today)),
    (13, 12, N'Vắng không phép', NULL, DATEADD(DAY, -28, @Today)),
    (14, 12, N'Có mặt',          NULL, DATEADD(DAY, -21, @Today)),
    (15, 12, N'Vắng có phép',    NULL, DATEADD(DAY, -14, @Today)),
    -- Lớp 7 (JPNN4-K01)
    (20, 4,  N'Có mặt', NULL, DATEADD(DAY, -16, @Today)),
    (21, 4,  N'Có mặt', NULL, DATEADD(DAY, -9,  @Today)),
    (22, 4,  N'Có mặt', NULL, DATEADD(DAY, -1,  @Today)),
    (20, 11, N'Có mặt', NULL, DATEADD(DAY, -16, @Today)),
    (21, 11, N'Đi muộn',NULL, DATEADD(DAY, -9,  @Today));
END
GO

/*------------------------------------------------------------------------------
  11. Dữ liệu bảng KetQuaHocTap
------------------------------------------------------------------------------*/
IF NOT EXISTS (SELECT 1 FROM dbo.KetQuaHocTap)
BEGIN
    DECLARE @Today DATE = CAST(GETDATE() AS DATE);
    INSERT INTO dbo.KetQuaHocTap (MaPhieu, DiemChuyenCan, DiemGiuaKy, DiemCuoiKy, DiemTrungBinh, XepLoai, KetQuaTotNghiep, SoChungChi, NgayCapChungChi) VALUES
    -- Lớp 4 (TOEIC65-K01) - PDK 10,11,12,13,14
    (10, 10.00, 8.50, 9.00, 8.95, N'Xuất sắc',   N'Đã cấp chứng chỉ', 'CC-TOEIC-2026-0001', DATEADD(DAY, -7, @Today)),
    (11,  9.50, 7.50, 8.00, 8.00, N'Giỏi',       N'Đủ điều kiện',     NULL, NULL),
    (12, 10.00, 7.00, 7.50, 7.60, N'Khá',        N'Đủ điều kiện',     NULL, NULL),
    (13,  8.00, 6.50, 7.00, 6.95, N'Khá',        N'Đủ điều kiện',     NULL, NULL),
    (14,  3.50, 4.00, 4.50, 4.20, N'Chưa đạt',   N'Không đạt',        NULL, NULL),
    -- Lớp 1 (IELTSF-K01) - Đang học
    (1, 10.00, 7.50, NULL, NULL, NULL, N'Chưa xét', NULL, NULL),
    (2,  7.50, 6.50, NULL, NULL, NULL, N'Chưa xét', NULL, NULL),
    (3, 10.00, 8.50, NULL, NULL, NULL, N'Chưa xét', NULL, NULL),
    -- Lớp 3 (IELTS65-K01) - Đang học
    (6,  9.00, 7.00, NULL, NULL, NULL, N'Chưa xét', NULL, NULL),
    (7,  8.50, 6.00, NULL, NULL, NULL, N'Chưa xét', NULL, NULL);
END
GO

/*------------------------------------------------------------------------------
  12. Dữ liệu bảng BangLuong (Tháng trước Đã chi trả, Tháng hiện tại Nháp)
------------------------------------------------------------------------------*/
IF NOT EXISTS (SELECT 1 FROM dbo.BangLuong)
BEGIN
    DECLARE @Today     DATE     = CAST(GETDATE() AS DATE);
    DECLARE @PrevThang TINYINT  = MONTH(DATEADD(MONTH, -1, @Today));
    DECLARE @PrevNam   SMALLINT = YEAR(DATEADD(MONTH, -1, @Today));

    INSERT INTO dbo.BangLuong (MaGiangVien, Thang, Nam, SoBuoiDaDay, DonGiaApDung, HeSoThamNienApDung, PhuCap, KhauTru, TongLuong, TrangThai, NgayChot, GhiChu) VALUES
    (1, @PrevThang, @PrevNam, 12, 650000, 1.30, 500000, 0,      10640000, N'Đã chi trả', DATEADD(DAY, -20, @Today), N'Lương tháng trước'),
    (2, @PrevThang, @PrevNam, 14, 500000, 1.20, 400000, 200000,  8600000, N'Đã chi trả', DATEADD(DAY, -20, @Today), N'Lương tháng trước'),
    (3, @PrevThang, @PrevNam, 10, 700000, 1.25, 600000, 0,       9350000, N'Đã chi trả', DATEADD(DAY, -20, @Today), N'Lương tháng trước'),
    (4, @PrevThang, @PrevNam, 11, 550000, 1.15, 300000, 0,       7257500, N'Đã chi trả', DATEADD(DAY, -20, @Today), N'Lương tháng trước'),
    (5, @PrevThang, @PrevNam,  8, 680000, 1.10, 300000, 0,       6284000, N'Đã chi trả', DATEADD(DAY, -20, @Today), N'Lương tháng trước');
END
GO

/*------------------------------------------------------------------------------
  13. Dữ liệu khởi tạo NhatKyHeThong
------------------------------------------------------------------------------*/
IF NOT EXISTS (SELECT 1 FROM dbo.NhatKyHeThong)
BEGIN
    INSERT INTO dbo.NhatKyHeThong (NguoiThucHien, TenBang, HanhDong, MaBanGhi, NoiDung) VALUES
    (N'sa', N'HE_THONG', N'INSERT', NULL, N'Khởi tạo dữ liệu mẫu hệ thống Quản lý Trung tâm Ngoại ngữ - Group 16.');
END
GO

PRINT N'Hoàn tất chèn dữ liệu mẫu thành công!';
GO
