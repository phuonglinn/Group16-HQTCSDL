/*==============================================================================
  BÀI TẬP LỚN MÔN HỆ QUẢN TRỊ CSDL (HQTCSDL - K66, KHOA CNTT - TLU)
  GVHD: Lê Thị Tú Kiên
  Nhóm: Group 16
  File: 03_Objects_Security/03_PhanQuyen.sql
  Mô tả: Thiết kế bảo mật RBAC trực tiếp trong SQL Server gồm:
         - 5 SQL Role: role_GiamDoc, role_GiaoVu, role_GiangVien, role_KeToan, role_HocVien
         - 5 SQL Login & Database User tương ứng
         - Phân quyền chi tiết GRANT / REVOKE / DENY theo nguyên tắc tối thiểu đặc quyền
         Lưu ý: Chạy file này ở bước 03 (không lỗi dù chưa chạy 04). Các file 04
         cũng tự động GRANT quyền trên từng đối tượng vừa tạo. Có thể chạy lại
         file 03 sau khi chạy 04 để rà soát tập trung toàn bộ quyền.
==============================================================================*/

USE master;
GO

/*------------------------------------------------------------------------------
  1. Tạo 5 SQL Server Logins (hỗ trợ chạy lại an toàn)
------------------------------------------------------------------------------*/
IF SUSER_ID('login_GiamDoc') IS NULL
    CREATE LOGIN login_GiamDoc WITH PASSWORD = N'G16_GiamDoc@2026', CHECK_EXPIRATION = OFF, CHECK_POLICY = OFF;
IF SUSER_ID('login_GiaoVu') IS NULL
    CREATE LOGIN login_GiaoVu WITH PASSWORD = N'G16_GiaoVu@2026', CHECK_EXPIRATION = OFF, CHECK_POLICY = OFF;
IF SUSER_ID('login_GiangVien') IS NULL
    CREATE LOGIN login_GiangVien WITH PASSWORD = N'G16_GiangVien@2026', CHECK_EXPIRATION = OFF, CHECK_POLICY = OFF;
IF SUSER_ID('login_KeToan') IS NULL
    CREATE LOGIN login_KeToan WITH PASSWORD = N'G16_KeToan@2026', CHECK_EXPIRATION = OFF, CHECK_POLICY = OFF;
IF SUSER_ID('login_HocVien') IS NULL
    CREATE LOGIN login_HocVien WITH PASSWORD = N'G16_HocVien@2026', CHECK_EXPIRATION = OFF, CHECK_POLICY = OFF;
GO

USE QuanLyTrungTamNgoaiNgu;
GO

/*------------------------------------------------------------------------------
  2. Tạo 5 Database Roles
------------------------------------------------------------------------------*/
IF DATABASE_PRINCIPAL_ID('role_GiamDoc') IS NULL   CREATE ROLE role_GiamDoc;
IF DATABASE_PRINCIPAL_ID('role_GiaoVu') IS NULL    CREATE ROLE role_GiaoVu;
IF DATABASE_PRINCIPAL_ID('role_GiangVien') IS NULL CREATE ROLE role_GiangVien;
IF DATABASE_PRINCIPAL_ID('role_KeToan') IS NULL    CREATE ROLE role_KeToan;
IF DATABASE_PRINCIPAL_ID('role_HocVien') IS NULL   CREATE ROLE role_HocVien;
GO

/*------------------------------------------------------------------------------
  3. Tạo 5 Database Users và gán vào Role tương ứng
------------------------------------------------------------------------------*/
IF DATABASE_PRINCIPAL_ID('usr_GiamDoc') IS NULL   CREATE USER usr_GiamDoc   FOR LOGIN login_GiamDoc;
IF DATABASE_PRINCIPAL_ID('usr_GiaoVu') IS NULL    CREATE USER usr_GiaoVu    FOR LOGIN login_GiaoVu;
IF DATABASE_PRINCIPAL_ID('usr_GiangVien') IS NULL CREATE USER usr_GiangVien FOR LOGIN login_GiangVien;
IF DATABASE_PRINCIPAL_ID('usr_KeToan') IS NULL    CREATE USER usr_KeToan    FOR LOGIN login_KeToan;
IF DATABASE_PRINCIPAL_ID('usr_HocVien') IS NULL   CREATE USER usr_HocVien   FOR LOGIN login_HocVien;
GO

IF IS_ROLEMEMBER('role_GiamDoc', 'usr_GiamDoc') = 0     ALTER ROLE role_GiamDoc   ADD MEMBER usr_GiamDoc;
IF IS_ROLEMEMBER('role_GiaoVu', 'usr_GiaoVu') = 0       ALTER ROLE role_GiaoVu    ADD MEMBER usr_GiaoVu;
IF IS_ROLEMEMBER('role_GiangVien', 'usr_GiangVien') = 0 ALTER ROLE role_GiangVien ADD MEMBER usr_GiangVien;
IF IS_ROLEMEMBER('role_KeToan', 'usr_KeToan') = 0       ALTER ROLE role_KeToan    ADD MEMBER usr_KeToan;
IF IS_ROLEMEMBER('role_HocVien', 'usr_HocVien') = 0     ALTER ROLE role_HocVien   ADD MEMBER usr_HocVien;
GO

/*------------------------------------------------------------------------------
  4. PHÂN QUYỀN TRÊN CÁC BẢNG (GRANT / REVOKE / DENY)
------------------------------------------------------------------------------*/

-- === 4.1. role_GiamDoc: Toàn quyền giám sát dữ liệu, KHÔNG cho phép xóa cứng lịch sử ===
GRANT SELECT, INSERT, UPDATE ON dbo.VaiTro        TO role_GiamDoc;
GRANT SELECT, INSERT, UPDATE ON dbo.NguoiDung     TO role_GiamDoc;
GRANT SELECT, INSERT, UPDATE ON dbo.HocVien       TO role_GiamDoc;
GRANT SELECT, INSERT, UPDATE ON dbo.GiangVien     TO role_GiamDoc;
GRANT SELECT, INSERT, UPDATE ON dbo.KhoaHoc       TO role_GiamDoc;
GRANT SELECT, INSERT, UPDATE ON dbo.PhongHoc      TO role_GiamDoc;
GRANT SELECT, INSERT, UPDATE ON dbo.LopHoc        TO role_GiamDoc;
GRANT SELECT, INSERT, UPDATE ON dbo.LichHoc       TO role_GiamDoc;
GRANT SELECT, INSERT, UPDATE ON dbo.PhieuDangKy   TO role_GiamDoc;
GRANT SELECT, INSERT, UPDATE ON dbo.DiemDanh      TO role_GiamDoc;
GRANT SELECT, INSERT, UPDATE ON dbo.KetQuaHocTap  TO role_GiamDoc;
GRANT SELECT, INSERT, UPDATE ON dbo.BangLuong     TO role_GiamDoc;
GRANT SELECT, INSERT         ON dbo.NhatKyHeThong TO role_GiamDoc;
-- Bảo toàn lịch sử: chặn xóa bảng nhật ký và bảng lương
DENY DELETE ON dbo.NhatKyHeThong TO role_GiamDoc;
DENY DELETE ON dbo.BangLuong     TO role_GiamDoc;

-- === 4.2. role_GiaoVu: Khóa học, phòng học, lớp học, lịch học, học viên, chứng chỉ ===
GRANT SELECT                         ON dbo.VaiTro        TO role_GiaoVu;
GRANT SELECT                         ON dbo.NguoiDung     TO role_GiaoVu;
GRANT SELECT, INSERT, UPDATE         ON dbo.HocVien       TO role_GiaoVu;
GRANT SELECT                         ON dbo.GiangVien     TO role_GiaoVu;
GRANT SELECT, INSERT, UPDATE         ON dbo.KhoaHoc       TO role_GiaoVu;
GRANT SELECT, INSERT, UPDATE         ON dbo.PhongHoc      TO role_GiaoVu;
GRANT SELECT, INSERT, UPDATE         ON dbo.LopHoc        TO role_GiaoVu;
GRANT SELECT, INSERT, UPDATE         ON dbo.LichHoc       TO role_GiaoVu;
GRANT SELECT, INSERT, UPDATE         ON dbo.PhieuDangKy   TO role_GiaoVu;
GRANT SELECT, INSERT, UPDATE         ON dbo.DiemDanh      TO role_GiaoVu;
GRANT SELECT, INSERT, UPDATE         ON dbo.KetQuaHocTap  TO role_GiaoVu;
GRANT SELECT, INSERT                 ON dbo.NhatKyHeThong TO role_GiaoVu;
-- DENY bảng lương đối với Giáo vụ (bảo mật thông tin thu nhập)
DENY SELECT, INSERT, UPDATE, DELETE  ON dbo.BangLuong     TO role_GiaoVu;

-- === 4.3. role_GiangVien: Lịch dạy, điểm danh, kết quả học tập ===
GRANT SELECT                         ON dbo.KhoaHoc       TO role_GiangVien;
GRANT SELECT                         ON dbo.PhongHoc      TO role_GiangVien;
GRANT SELECT                         ON dbo.LopHoc        TO role_GiangVien;
GRANT SELECT, UPDATE                 ON dbo.LichHoc       TO role_GiangVien;
GRANT SELECT                         ON dbo.HocVien       TO role_GiangVien;
GRANT SELECT                         ON dbo.PhieuDangKy   TO role_GiangVien;
GRANT SELECT                         ON dbo.GiangVien     TO role_GiangVien;
GRANT SELECT, INSERT, UPDATE         ON dbo.DiemDanh      TO role_GiangVien;
GRANT SELECT, INSERT, UPDATE         ON dbo.KetQuaHocTap  TO role_GiangVien;
GRANT INSERT                         ON dbo.NhatKyHeThong TO role_GiangVien;
-- Cấm giảng viên truy cập bảng lương tổng thể, tài khoản hệ thống và sửa học phí
DENY SELECT, INSERT, UPDATE, DELETE  ON dbo.BangLuong     TO role_GiangVien;
DENY SELECT, INSERT, UPDATE, DELETE  ON dbo.NguoiDung     TO role_GiangVien;
DENY INSERT, UPDATE, DELETE          ON dbo.PhieuDangKy   TO role_GiangVien;
DENY SELECT, UPDATE, DELETE          ON dbo.NhatKyHeThong TO role_GiangVien;

-- === 4.4. role_KeToan: Thu học phí, công nợ, tính và chốt lương ===
GRANT SELECT                         ON dbo.HocVien       TO role_KeToan;
GRANT SELECT                         ON dbo.GiangVien     TO role_KeToan;
GRANT SELECT                         ON dbo.KhoaHoc       TO role_KeToan;
GRANT SELECT                         ON dbo.LopHoc        TO role_KeToan;
GRANT SELECT                         ON dbo.LichHoc       TO role_KeToan;
GRANT SELECT, INSERT, UPDATE         ON dbo.PhieuDangKy   TO role_KeToan;
GRANT SELECT, INSERT, UPDATE         ON dbo.BangLuong     TO role_KeToan;
GRANT SELECT, INSERT                 ON dbo.NhatKyHeThong TO role_KeToan;
-- Minh họa REVOKE rồi DENY: Kế toán không được sửa điểm thi hoặc điểm danh
REVOKE INSERT, UPDATE, DELETE        ON dbo.KetQuaHocTap  FROM role_KeToan;
DENY   INSERT, UPDATE, DELETE        ON dbo.KetQuaHocTap  TO role_KeToan;
DENY   INSERT, UPDATE, DELETE        ON dbo.DiemDanh      TO role_KeToan;
DENY   DELETE                        ON dbo.BangLuong     TO role_KeToan;

-- === 4.5. role_HocVien: Chỉ xem thông tin học tập cá nhân ===
GRANT SELECT                         ON dbo.KhoaHoc       TO role_HocVien;
GRANT SELECT                         ON dbo.PhongHoc      TO role_HocVien;
GRANT SELECT                         ON dbo.LopHoc        TO role_HocVien;
GRANT SELECT                         ON dbo.LichHoc       TO role_HocVien;
GRANT SELECT                         ON dbo.HocVien       TO role_HocVien;
GRANT SELECT                         ON dbo.PhieuDangKy   TO role_HocVien;
GRANT SELECT                         ON dbo.DiemDanh      TO role_HocVien;
GRANT SELECT                         ON dbo.KetQuaHocTap  TO role_HocVien;
-- Chặn tuyệt đối các thao tác ghi dữ liệu và xem lương / nhật ký / tài khoản khác
DENY INSERT, UPDATE, DELETE          ON dbo.LopHoc        TO role_HocVien;
DENY INSERT, UPDATE, DELETE          ON dbo.LichHoc       TO role_HocVien;
DENY INSERT, UPDATE, DELETE          ON dbo.PhieuDangKy   TO role_HocVien;
DENY INSERT, UPDATE, DELETE          ON dbo.DiemDanh      TO role_HocVien;
DENY INSERT, UPDATE, DELETE          ON dbo.KetQuaHocTap  TO role_HocVien;
DENY SELECT, INSERT, UPDATE, DELETE  ON dbo.BangLuong     TO role_HocVien;
DENY SELECT, INSERT, UPDATE, DELETE  ON dbo.NhatKyHeThong TO role_HocVien;
DENY SELECT, INSERT, UPDATE, DELETE  ON dbo.NguoiDung     TO role_HocVien;
GO

/*------------------------------------------------------------------------------
  5. PHÂN QUYỀN TRÊN 25 ĐỐI TƯỢNG (VIEWS, FUNCTIONS, PROCEDURES, TRANSACTIONS)
     Được kiểm tra tồn tại bằng OBJECT_ID để chạy an toàn theo thứ tự 03 -> 04
     và cũng có thể chạy lại 03 sau 04.
------------------------------------------------------------------------------*/
DECLARE @Grants TABLE (SqlCmd NVARCHAR(400), ObjName NVARCHAR(200));

INSERT INTO @Grants (ObjName, SqlCmd) VALUES
-- TV1: Khóa học & Xếp lớp
(N'dbo.vw_DanhSachLopMo',      N'GRANT SELECT  ON dbo.vw_DanhSachLopMo      TO role_GiamDoc, role_GiaoVu, role_GiangVien, role_KeToan, role_HocVien;'),
(N'dbo.fn_DemSoChoTrong',      N'GRANT EXECUTE ON dbo.fn_DemSoChoTrong      TO role_GiamDoc, role_GiaoVu, role_GiangVien, role_KeToan, role_HocVien;'),
(N'dbo.sp_MoLopHocMoi',        N'GRANT EXECUTE ON dbo.sp_MoLopHocMoi        TO role_GiamDoc, role_GiaoVu;'),
(N'dbo.tran_ChuyenLopHocVien', N'GRANT EXECUTE ON dbo.tran_ChuyenLopHocVien TO role_GiamDoc, role_GiaoVu;'),
-- TV2: Đăng ký & Học phí
(N'dbo.vw_CongNoHocPhi',       N'GRANT SELECT  ON dbo.vw_CongNoHocPhi       TO role_GiamDoc, role_GiaoVu, role_KeToan, role_HocVien;'),
(N'dbo.fn_TinhHocPhiSauUuDai', N'GRANT EXECUTE ON dbo.fn_TinhHocPhiSauUuDai TO role_GiamDoc, role_GiaoVu, role_KeToan, role_HocVien;'),
(N'dbo.sp_XuatHoaDonHocPhi',   N'GRANT EXECUTE ON dbo.sp_XuatHoaDonHocPhi   TO role_GiamDoc, role_KeToan, role_HocVien;'),
(N'dbo.tran_DongHocPhiVaBaoLuu',N'GRANT EXECUTE ON dbo.tran_DongHocPhiVaBaoLuu TO role_GiamDoc, role_KeToan;'),
-- TV3: Điểm danh & Lịch dạy
(N'dbo.vw_ThoiKhoaBieuChiTiet',N'GRANT SELECT  ON dbo.vw_ThoiKhoaBieuChiTiet TO role_GiamDoc, role_GiaoVu, role_GiangVien, role_KeToan, role_HocVien;'),
(N'dbo.fn_TinhTyLeChuyenCan',  N'GRANT EXECUTE ON dbo.fn_TinhTyLeChuyenCan  TO role_GiamDoc, role_GiaoVu, role_GiangVien, role_HocVien;'),
(N'dbo.sp_XepLichKiemTraTrung',N'GRANT EXECUTE ON dbo.sp_XepLichKiemTraTrung TO role_GiamDoc, role_GiaoVu;'),
(N'dbo.tran_BaoNghiVaDayBu',   N'GRANT EXECUTE ON dbo.tran_BaoNghiVaDayBu   TO role_GiamDoc, role_GiaoVu, role_GiangVien;'),
-- TV4: Điểm thi & Chứng chỉ
(N'dbo.vw_BangDiemTongHop',    N'GRANT SELECT  ON dbo.vw_BangDiemTongHop    TO role_GiamDoc, role_GiaoVu, role_GiangVien, role_HocVien;'),
(N'dbo.fn_TinhDiemTBVaXepLoai',N'GRANT SELECT  ON dbo.fn_TinhDiemTBVaXepLoai TO role_GiamDoc, role_GiaoVu, role_GiangVien, role_HocVien;'),
(N'dbo.sp_NhapDiemThi',        N'GRANT EXECUTE ON dbo.sp_NhapDiemThi        TO role_GiamDoc, role_GiaoVu, role_GiangVien;'),
(N'dbo.tran_CapChungChiHangLoat',N'GRANT EXECUTE ON dbo.tran_CapChungChiHangLoat TO role_GiamDoc, role_GiaoVu;'),
-- TV5: Lương & Thống kê
(N'dbo.vw_BaoCaoTyLeDatChuan', N'GRANT SELECT  ON dbo.vw_BaoCaoTyLeDatChuan TO role_GiamDoc, role_GiaoVu, role_KeToan;'),
(N'dbo.fn_TinhLuongGiangVien', N'GRANT SELECT  ON dbo.fn_TinhLuongGiangVien TO role_GiamDoc, role_KeToan;'),
(N'dbo.sp_ThongKeDoanhThuThang',N'GRANT EXECUTE ON dbo.sp_ThongKeDoanhThuThang TO role_GiamDoc, role_KeToan;'),
(N'dbo.tran_ChotLuongThang',   N'GRANT EXECUTE ON dbo.tran_ChotLuongThang   TO role_GiamDoc, role_KeToan;');

DECLARE @obj NVARCHAR(200), @sql NVARCHAR(400);
DECLARE cur CURSOR LOCAL FAST_FORWARD FOR SELECT ObjName, SqlCmd FROM @Grants;
OPEN cur;
FETCH NEXT FROM cur INTO @obj, @sql;
WHILE @@FETCH_STATUS = 0
BEGIN
    IF OBJECT_ID(@obj) IS NOT NULL
        EXEC sp_executesql @sql;
    FETCH NEXT FROM cur INTO @obj, @sql;
END
CLOSE cur;
DEALLOCATE cur;
GO

/*------------------------------------------------------------------------------
  6. Ghi log thiết lập bảo mật
------------------------------------------------------------------------------*/
INSERT INTO dbo.NhatKyHeThong (TenBang, HanhDong, NoiDung)
VALUES (N'SECURITY_RBAC', N'SECURITY', N'Thiết lập 5 SQL Role, 5 Login/User và ma trận phân quyền GRANT/REVOKE/DENY.');
GO

PRINT N'Hoàn tất thiết lập phân quyền RBAC (03_PhanQuyen.sql)!';
GO
