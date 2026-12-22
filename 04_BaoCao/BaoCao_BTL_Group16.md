# BÁO CÁO BÀI TẬP LỚN MÔN HỆ QUẢN TRỊ CƠ SỞ DỮ LIỆU

- **Trường:** Đại học Thủy lợi (TLU) — Khoa Công nghệ Thông tin
- **Lớp học phần:** HQTCSDL - K66
- **Giảng viên hướng dẫn:** Lê Thị Tú Kiên
- **Nhóm thực hiện:** Group 16 (5 thành viên)
- **Đề tài:** **Hệ thống Quản lý Trung tâm Ngoại ngữ / Đào tạo**
- **Hệ quản trị CSDL:** Microsoft SQL Server (T-SQL)
- **Ứng dụng minh họa:** Node.js (Express + `mssql`) & HTML/CSS/JS (Bootstrap 5 + Chart.js)

---

## Phân công nhiệm vụ nhóm (Group 16)

| Thành viên | Phân hệ phụ trách | View | Stored Procedure | Function | Trigger | Transaction |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **TV1** | Khóa học & Xếp lớp | `vw_DanhSachLopMo` | `sp_MoLopHocMoi` | `fn_DemSoChoTrong` | `trg_KiemTraSiSoToiDa` | `tran_ChuyenLopHocVien` |
| **TV2** | Đăng ký học & Thu học phí | `vw_CongNoHocPhi` | `sp_XuatHoaDonHocPhi` | `fn_TinhHocPhiSauUuDai` | `trg_CapNhatTrangThaiDangKy` | `tran_DongHocPhiVaBaoLuu` |
| **TV3** | Điểm danh & Lịch giảng dạy | `vw_ThoiKhoaBieuChiTiet` | `sp_XepLichKiemTraTrung` | `fn_TinhTyLeChuyenCan` | `trg_CamDiemDanhQuaHan` | `tran_BaoNghiVaDayBu` |
| **TV4** | Điểm thi & Cấp chứng chỉ | `vw_BangDiemTongHop` | `sp_NhapDiemThi` | `fn_TinhDiemTBVaXepLoai` | `trg_TuDongXetTotNghiep` | `tran_CapChungChiHangLoat` |
| **TV5** | Lương giảng viên & Thống kê | `vw_BaoCaoTyLeDatChuan` | `sp_ThongKeDoanhThuThang` | `fn_TinhLuongGiangVien` | `trg_GhiLogChinhSuaLuong` | `tran_ChotLuongThang` |

---

# CHƯƠNG 1: TÓM TẮT PHÂN TÍCH & THIẾT KẾ HỆ THỐNG

## 1.1. Mô tả bài toán

Trung tâm Ngoại ngữ TLU cần xây dựng một hệ thống cơ sở dữ liệu tập trung nhằm số hóa toàn bộ quy trình vận hành đào tạo, tài chính và nhân sự, thay thế việc quản lý thủ công bằng bảng tính rời rạc.

### Các nghiệp vụ cốt lõi:
1. **Quản lý khóa học, phòng học và mở lớp (TV1):**
   - Quản lý danh mục khóa học ngoại ngữ (IELTS, TOEIC, Giao tiếp, Tiếng Nhật, Tiếng Hàn) với định mức số buổi, học phí gốc, điểm đạt chuẩn và tỷ lệ chuyên cần tối thiểu.
   - Mở lớp học mới có kiểm tra sức chứa phòng học và trạng thái giảng viên; tự động tính số chỗ trống; chặn đăng ký vượt sĩ số tối đa; hỗ trợ chuyển lớp nguyên tử trong cùng Transaction.
2. **Quản lý đăng ký học và thu học phí (TV2):**
   - Áp dụng chính sách ưu đãi học phí theo đối tượng (`Học sinh - Sinh viên` giảm 10%, `Học viên cũ` giảm 15%, `Nhóm 3+ người` giảm 8%, `Học bổng` giảm 25%).
   - Theo dõi công nợ học phí, tự động cập nhật trạng thái thanh toán (`Chưa đóng` / `Đóng một phần` / `Đã thanh toán`), xuất hóa đơn và xử lý đóng tiền kết hợp bảo lưu trong cùng Transaction.
3. **Quản lý lịch giảng dạy và điểm danh (TV3):**
   - Xếp thời khóa biểu 6 ca/ngày có kiểm tra xung đột phòng học, giảng viên và lớp học.
   - Điểm danh từng buổi học với quy định khóa chỉnh sửa nếu buổi học đã quá hạn 3 ngày hoặc đã báo nghỉ/hủy; hỗ trợ báo nghỉ và xếp dạy bù nguyên tử.
4. **Quản lý điểm thi và cấp chứng chỉ (TV4):**
   - Nhập điểm chuyên cần (20%), giữa kỳ (30%), cuối kỳ (50%). Tự động tính điểm trung bình, xếp loại học lực và xét điều kiện tốt nghiệp dựa trên cả điểm đạt chuẩn lẫn tỷ lệ chuyên cần.
   - Cấp chứng chỉ hàng loạt cho các học viên đủ điều kiện và đã hoàn tất học phí.
5. **Quản lý lương giảng viên, thống kê và nhật ký hệ thống (TV5):**
   - Tính lương tự động theo số buổi đã dạy, đơn giá buổi, hệ số thâm niên và phụ cấp bậc thang; chốt lương tháng nguyên tử; ghi vết toàn bộ thao tác chỉnh sửa bảng lương và chặn xóa bảng lương đã chốt/đã chi trả.
   - Báo cáo tỷ lệ đạt chuẩn theo lớp/khóa học và thống kê doanh thu, chi phí, lợi nhuận tạm tính theo tháng/năm.

### Yêu cầu phi chức năng:
- **Chuẩn hóa dữ liệu:** Thiết kế đạt chuẩn **3NF**, đầy đủ khóa chính (`PK`), khóa ngoại (`FK`), `CHECK`, `DEFAULT`, `UNIQUE` và filtered unique index.
- **Bảo toàn lịch sử:** Tuyệt đối **không dùng `ON DELETE CASCADE`** trên mọi khóa ngoại; lưu vết thay đổi quan trọng tại bảng `NhatKyHeThong`.
- **Bảo mật đa tầng:** Thực thi mô hình **RBAC** trực tiếp trong Microsoft SQL Server (5 SQL Role, 5 SQL Login/User) kết hợp xác thực JWT tại tầng ứng dụng web.

---

## 1.2. Các sơ đồ thiết kế hệ thống

### 1.2.1. Sơ đồ quy trình nghiệp vụ tổng thể (Swimlane Flowchart)

```mermaid
flowchart TD
    subgraph HV["Học viên"]
        A1["Chọn khóa học & đăng ký lớp"]
        A2["Đóng học phí / xin bảo lưu"]
        A3["Tham gia học & xem lịch / điểm"]
    end

    subgraph GVU["Giáo vụ"]
        B1["Mở lớp học mới (sp_MoLopHocMoi)"]
        B2["Xếp lịch không trùng (sp_XepLichKiemTraTrung)"]
        B3["Chuyển lớp (tran_ChuyenLopHocVien)"]
        B4["Cấp chứng chỉ hàng loạt (tran_CapChungChiHangLoat)"]
    end

    subgraph KT["Kế toán"]
        C1["Tính ưu đãi (fn_TinhHocPhiSauUuDai)"]
        C2["Thu học phí & xuất hóa đơn (tran_DongHocPhiVaBaoLuu)"]
        C3["Chốt lương GV tháng (tran_ChotLuongThang)"]
    end

    subgraph GV["Giảng viên"]
        D1["Điểm danh buổi học (trg_CamDiemDanhQuaHan)"]
        D2["Báo nghỉ & xếp dạy bù (tran_BaoNghiVaDayBu)"]
        D3["Nhập điểm thi (sp_NhapDiemThi)"]
    end

    subgraph GD["Giám đốc"]
        E1["Xem báo cáo doanh thu & tỷ lệ đạt chuẩn"]
        E2["Kiểm soát Audit Log (NhatKyHeThong)"]
    end




    B1 --> B2 --> A1
    A1 --> C1 --> C2 --> A2
    A1 -.->|"Đổi lịch"| B3
    B2 --> D1 --> A3
    D1 -.->|"Xin nghỉ"| D2
    D1 --> D3 -->|"trg_TuDongXetTotNghiep"| B4 --> A3
    D1 --> C3 --> E1
    C2 --> E1
    B4 --> E2
    C3 --> E2
```

### 1.2.2. Sơ đồ Use Case

```mermaid
flowchart LR
    GD(("Giám đốc"))
    GVU(("Giáo vụ"))
    GV(("Giảng viên"))
    KT(("Kế toán"))
    HV(("Học viên"))

    subgraph SYS["Hệ thống Quản lý Trung tâm Ngoại ngữ - Group 16"]
        UC1["UC1: Mở lớp học & kiểm tra chỗ trống"]
        UC2["UC2: Đăng ký học & chuyển lớp"]
        UC3["UC3: Quản lý công nợ, ưu đãi & xuất hóa đơn"]
        UC4["UC4: Đóng học phí & bảo lưu"]
        UC5["UC5: Xếp lịch học kiểm tra trùng"]
        UC6["UC6: Điểm danh buổi học"]
        UC7["UC7: Báo nghỉ & xếp dạy bù"]
        UC8["UC8: Nhập điểm thi & xét tốt nghiệp"]
        UC9["UC9: Cấp chứng chỉ hàng loạt"]
        UC10["UC10: Tính & chốt lương giảng viên"]
        UC11["UC11: Báo cáo doanh thu & tỷ lệ đạt chuẩn"]
        UC12["UC12: Giám sát nhật ký hệ thống"]
    end

    GVU --> UC1 & UC2 & UC5 & UC6 & UC7 & UC8 & UC9 & UC11
    KT  --> UC3 & UC4 & UC10 & UC11
    GV  --> UC6 & UC7 & UC8
    HV  --> UC1 & UC3 & UC5 & UC8
    GD  --> UC1 & UC2 & UC3 & UC4 & UC5 & UC6 & UC7 & UC8 & UC9 & UC10 & UC11 & UC12
```

### 1.2.3. Sơ đồ luồng giao diện (UI Navigation Flow)

```mermaid
flowchart LR
    LOGIN["Trang Đăng nhập (/login)<br/>5 nút tài khoản demo"]
    SHELL["App Shell (Sidebar lọc theo RBAC)"]
    DASH["Bảng điều khiển<br/>KPI + Ma trận 25 đối tượng"]
    TV1["TV1: Khóa học & Lớp<br/>Mở lớp · Đăng ký · Chuyển lớp"]
    TV2["TV2: Học phí & Công nợ<br/>Ưu đãi · Thu tiền · In hóa đơn"]
    TV3["TV3: Lịch & Điểm danh<br/>Xếp lịch · Điểm danh · Báo nghỉ"]
    TV4["TV4: Điểm thi & Chứng chỉ<br/>Nhập điểm · Tính TB · Cấp CC"]
    TV5["TV5: Lương & Thống kê<br/>Chart.js Doanh thu · Chốt lương"]
    AUD["Nhật ký hệ thống<br/>(NhatKyHeThong)"]

    LOGIN -->|"JWT + SQL Role Pool"| SHELL
    SHELL --> DASH
    SHELL --> TV1
    SHELL --> TV2
    SHELL --> TV3
    SHELL --> TV4
    SHELL --> TV5
    SHELL --> AUD
```

### 1.2.4. Sơ đồ thực thể liên kết (ERD - 12 bảng chuẩn 3NF + `NhatKyHeThong`)

```mermaid
erDiagram
    VaiTro ||--o{ NguoiDung : "has"
    NguoiDung ||--o| HocVien : "links"
    NguoiDung ||--o| GiangVien : "links"
    KhoaHoc ||--o{ LopHoc : "defines"
    GiangVien ||--o{ LopHoc : "teaches"
    PhongHoc ||--o{ LopHoc : "hosts"
    LopHoc ||--o{ LichHoc : "schedules"
    GiangVien ||--o{ LichHoc : "assigned"
    PhongHoc ||--o{ LichHoc : "uses"
    HocVien ||--o{ PhieuDangKy : "enrolls"
    LopHoc ||--o{ PhieuDangKy : "contains"
    LichHoc ||--o{ DiemDanh : "records"
    HocVien ||--o{ DiemDanh : "attends"
    PhieuDangKy ||--o| KetQuaHocTap : "evaluates"
    GiangVien ||--o{ BangLuong : "paid"

    VaiTro {
        int MaVaiTro PK
        nvarchar TenVaiTro UK
        varchar SqlRoleName UK
    }
    NguoiDung {
        int MaNguoiDung PK
        varchar TenDangNhap UK
        varchar MatKhauHash
        nvarchar HoTen
        varchar Email UK
        int MaVaiTro FK
        nvarchar TrangThai
    }
    HocVien {
        int MaHocVien PK
        varchar MaCodeHV UK
        int MaNguoiDung FK
        nvarchar HoTen
        date NgaySinh
        nvarchar DoiTuongUuDai
        nvarchar TrangThai
    }
    GiangVien {
        int MaGiangVien PK
        varchar MaCodeGV UK
        int MaNguoiDung FK
        nvarchar HoTen
        nvarchar HocVi
        decimal DonGiaMotBuoi
        decimal HeSoThamNien
    }
    KhoaHoc {
        int MaKhoaHoc PK
        varchar MaCodeKH UK
        nvarchar TenKhoaHoc UK
        int SoBuoi
        decimal HocPhiGoc
        decimal DiemDatChuan
        decimal TyLeChuyenCanToiThieu
    }
    PhongHoc {
        int MaPhong PK
        nvarchar TenPhong UK
        int SucChua
        nvarchar LoaiPhong
        nvarchar TrangThai
    }
    LopHoc {
        int MaLop PK
        varchar MaCodeLop UK
        int MaKhoaHoc FK
        int MaGiangVien FK
        int MaPhong FK
        int SiSoToiDa
        int SiSoHienTai
        nvarchar TrangThai
    }
    LichHoc {
        int MaLich PK
        int MaLop FK
        int MaGiangVien FK
        int MaPhong FK
        date NgayHoc
        tinyint CaHoc
        nvarchar LoaiBuoi
        nvarchar TrangThaiBuoi
    }
    PhieuDangKy {
        int MaPhieu PK
        varchar MaCodePhieu UK
        int MaHocVien FK
        int MaLop FK
        decimal HocPhiPhaiDong
        decimal SoTienDaDong
        nvarchar TrangThaiThanhToan
        nvarchar TrangThaiHoc
    }
    DiemDanh {
        int MaDiemDanh PK
        int MaLich FK
        int MaHocVien FK
        nvarchar TrangThai
        datetime NgayGhiNhan
    }
    KetQuaHocTap {
        int MaKetQua PK
        int MaPhieu FK
        decimal DiemChuyenCan
        decimal DiemGiuaKy
        decimal DiemCuoiKy
        decimal DiemTrungBinh
        nvarchar XepLoai
        nvarchar KetQuaTotNghiep
        varchar SoChungChi
    }
    BangLuong {
        int MaBangLuong PK
        int MaGiangVien FK
        tinyint Thang
        smallint Nam
        int SoBuoiDaDay
        decimal TongLuong
        nvarchar TrangThai
    }
    NhatKyHeThong {
        int MaLog PK
        datetime ThoiGian
        nvarchar NguoiThucHien
        nvarchar TenBang
        nvarchar HanhDong
        nvarchar NoiDung
    }
```

### 1.2.5. Mô tả tóm tắt 12 bảng nghiệp vụ + bảng Audit Log

| STT | Tên bảng | Khóa chính | Khóa ngoại / Ràng buộc nổi bật |
| :---: | :--- | :--- | :--- |
| 1 | `VaiTro` | `MaVaiTro` | `UNIQUE(TenVaiTro)`, `UNIQUE(SqlRoleName)` |
| 2 | `NguoiDung` | `MaNguoiDung` | `FK(MaVaiTro)`, `UNIQUE(TenDangNhap, Email)`, filtered unique `SoDienThoai`, `CHECK(TrangThai)` |
| 3 | `HocVien` | `MaHocVien` | `FK(MaNguoiDung)`, `UNIQUE(MaCodeHV, SoDienThoai)`, `CHECK(DoiTuongUuDai, GioiTinh, NgaySinh)` |
| 4 | `GiangVien` | `MaGiangVien` | `FK(MaNguoiDung)`, `UNIQUE(MaCodeGV, SoDienThoai, Email)`, `CHECK(DonGiaMotBuoi > 0, HeSoThamNien 1..3)` |
| 5 | `KhoaHoc` | `MaKhoaHoc` | `UNIQUE(MaCodeKH, TenKhoaHoc)`, `CHECK(SoBuoi, HocPhiGoc, DiemDatChuan, TyLeChuyenCanToiThieu)` |
| 6 | `PhongHoc` | `MaPhong` | `UNIQUE(TenPhong)`, `CHECK(SucChua 1..200, LoaiPhong, TrangThai)` |
| 7 | `LopHoc` | `MaLop` | `FK(MaKhoaHoc, MaGiangVien, MaPhong)`, `CHECK(NgayKetThuc >= NgayKhaiGiang, SiSoHienTai <= SiSoToiDa)` |
| 8 | `LichHoc` | `MaLich` | `FK(MaLop, MaGiangVien, MaPhong)`, `CHECK(CaHoc 1..6, GioKetThuc > GioBatDau, LoaiBuoi, TrangThaiBuoi)` |
| 9 | `PhieuDangKy` | `MaPhieu` | `FK(MaHocVien, MaLop)`, filtered unique index `(MaHocVien, MaLop)` cho phiếu hiệu lực, `CHECK` tiền đóng |
| 10 | `DiemDanh` | `MaDiemDanh` | `FK(MaLich, MaHocVien)`, `UNIQUE(MaLich, MaHocVien)`, `CHECK(TrangThai)` |
| 11 | `KetQuaHocTap` | `MaKetQua` | `FK(MaPhieu)`, `UNIQUE(MaPhieu)`, filtered unique `SoChungChi`, `CHECK` điểm 0..10 |
| 12 | `BangLuong` | `MaBangLuong` | `FK(MaGiangVien)`, `UNIQUE(MaGiangVien, Thang, Nam)`, `CHECK(Thang 1..12, TongLuong >= 0)` |
| 13 | `NhatKyHeThong` | `MaLog` | Lưu `ThoiGian`, `NguoiThucHien`, `TenBang`, `HanhDong`, `GiaTriCu`, `GiaTriMoi`, `NoiDung` |

---

# CHƯƠNG 2: THIẾT KẾ PHÂN QUYỀN ỨNG DỤNG

## 2.1. Tổng quan các mô hình phân quyền

Trong quản trị an toàn cơ sở dữ liệu, bốn mô hình kiểm soát truy cập phổ biến gồm:
- **DAC (Discretionary Access Control):** Chủ sở hữu đối tượng tự quyết định cấp/thu hồi quyền cho người dùng khác. Dễ triển khai nhưng khó kiểm soát khi số lượng nhân sự lớn.
- **MAC (Mandatory Access Control):** Phân quyền cứng theo mức độ mật/nhãn an ninh (thường dùng trong quốc phòng, chính phủ).
- **RBAC (Role-Based Access Control):** Phân quyền dựa trên **vai trò công việc** (Giám đốc, Giáo vụ, Giảng viên, Kế toán, Học viên). Quyền được gán cho **Role**, người dùng được gán vào Role tương ứng. Dễ mở rộng, tuân thủ nguyên tắc *tối thiểu đặc quyền (Least Privilege)* và rất phù hợp với hệ thống doanh nghiệp/trường học.
- **ABAC (Attribute-Based Access Control):** Phân quyền động dựa trên thuộc tính (vai trò, thời gian, IP, phòng ban...).

**Lựa chọn của Group 16:** Triển khai **RBAC trực tiếp ở tầng SQL Server** (file `03_Objects_Security/03_PhanQuyen.sql`) kết hợp kiểm soát vai trò (JWT + SQL Login pool động) tại Backend Node.js. Nhờ đó, ngay cả khi kẻ tấn công bỏ qua tầng giao diện web để kết nối trực tiếp vào SQL Server bằng Login của vai trò thấp, SQL Server vẫn tự động chặn bằng `DENY`.

## 2.2. Ma trận phân quyền & giải thích code SQL Server cho 5 Role

### 2.2.1. Bảng ánh xạ SQL Login — Database User — SQL Role

| Vai trò ứng dụng | SQL Server Login | Database User | SQL Server Role | Tài khoản Web Demo (`123456`) |
| :--- | :--- | :--- | :--- | :--- |
| Giám đốc | `login_GiamDoc` | `usr_GiamDoc` | `role_GiamDoc` | `giamdoc` |
| Giáo vụ | `login_GiaoVu` | `usr_GiaoVu` | `role_GiaoVu` | `giaovu` |
| Giảng viên | `login_GiangVien` | `usr_GiangVien` | `role_GiangVien` | `gv_hung` |
| Kế toán | `login_KeToan` | `usr_KeToan` | `role_KeToan` | `ketoan` |
| Học viên | `login_HocVien` | `usr_HocVien` | `role_HocVien` | `hv_an` |

### 2.2.2. Ma trận phân quyền trên bảng dữ liệu

*(Ký hiệu: `S` = SELECT, `I` = INSERT, `U` = UPDATE, `D` = DELETE, `DENY` = Cấm tường minh)*

| Bảng | `role_GiamDoc` | `role_GiaoVu` | `role_GiangVien` | `role_KeToan` | `role_HocVien` |
| :--- | :---: | :---: | :---: | :---: | :---: |
| `VaiTro`, `NguoiDung` | S, I, U | S | **DENY** | — | **DENY** |
| `HocVien` | S, I, U | S, I, U | S | S | S |
| `GiangVien` | S, I, U | S | S | S | — |
| `KhoaHoc`, `PhongHoc`, `LopHoc` | S, I, U | S, I, U | S | S | S (DENY ghi) |
| `LichHoc` | S, I, U | S, I, U | S, U | S | S (DENY ghi) |
| `PhieuDangKy` | S, I, U | S, I, U | S (DENY ghi) | S, I, U | S (DENY ghi) |
| `DiemDanh` | S, I, U | S, I, U | S, I, U | **DENY ghi** | S (DENY ghi) |
| `KetQuaHocTap` | S, I, U | S, I, U | S, I, U | **REVOKE+DENY ghi** | S (DENY ghi) |
| `BangLuong` | S, I, U (**DENY D**) | **DENY tất cả** | **DENY tất cả** | S, I, U (**DENY D**) | **DENY tất cả** |
| `NhatKyHeThong` | S, I (**DENY D**) | S, I | I (**DENY S,U,D**) | S, I | **DENY tất cả** |

### 2.2.3. Giải thích các lệnh SQL Server cốt lõi trong `03_PhanQuyen.sql`
- **`CREATE LOGIN ... WITH PASSWORD = ..., CHECK_EXPIRATION = OFF, CHECK_POLICY = OFF`:** Tạo tài khoản xác thực cấp Server để ứng dụng Backend mở kết nối riêng theo từng vai trò.
- **`CREATE ROLE role_...` và `ALTER ROLE role_... ADD MEMBER usr_...`:** Nhóm quyền theo vai trò chuẩn RBAC.
- **`GRANT SELECT/INSERT/UPDATE/EXECUTE`:** Cấp đúng quyền tối thiểu trên từng bảng, View, Stored Procedure, Function và Transaction.
- **`REVOKE` kết hợp `DENY`:** Ví dụ `REVOKE INSERT, UPDATE, DELETE ON dbo.KetQuaHocTap FROM role_KeToan; DENY INSERT, UPDATE, DELETE ON dbo.KetQuaHocTap TO role_KeToan;` đảm bảo Kế toán **tuyệt đối không thể** sửa điểm thi ngay cả khi sau này vô tình được gán thêm role khác.
- **Bảo mật dữ liệu nhạy cảm:** `role_HocVien`, `role_GiangVien`, `role_GiaoVu` đều bị `DENY SELECT` trên `dbo.BangLuong`, còn `role_GiamDoc` và `role_KeToan` bị `DENY DELETE` trên `dbo.BangLuong` và `dbo.NhatKyHeThong` để bảo toàn lịch sử tài chính và vết kiểm toán.

---

# CHƯƠNG 3: THIẾT KẾ CÁC ĐỐI TƯỢNG DỮ LIỆU

## 3.1. Thiết kế View (5 Views)

1. **`vw_DanhSachLopMo` (TV1):** Tổng hợp thông tin lớp học từ `LopHoc`, `KhoaHoc`, `GiangVien`, `PhongHoc`, gọi trực tiếp hàm `fn_DemSoChoTrong(MaLop)` để hiển thị số chỗ trống và phân loại `Còn chỗ` / `Sắp đầy` / `Đã đầy` / `Đã đóng`.
2. **`vw_CongNoHocPhi` (TV2):** Hiển thị chi tiết từng phiếu đăng ký với `HocPhiGoc`, `TyLeUuDai`, `SoTienGiam`, `HocPhiPhaiDong`, `SoTienDaDong`, `SoTienConNo` và trạng thái thanh toán/học tập.
3. **`vw_ThoiKhoaBieuChiTiet` (TV3):** Trình bày lịch học chi tiết từng buổi kèm cờ `ChoPhepDiemDanh` (`0/1`) dựa trên điều kiện buổi học chưa báo nghỉ/hủy và không quá hạn 3 ngày.
4. **`vw_BangDiemTongHop` (TV4):** Kết hợp `PhieuDangKy`, `HocVien`, `LopHoc`, `KhoaHoc`, `KetQuaHocTap` cùng tỷ lệ chuyên cần động từ `fn_TinhTyLeChuyenCan` và số chứng chỉ đã cấp.
5. **`vw_BaoCaoTyLeDatChuan` (TV5):** Thống kê theo từng lớp học tổng số học viên, số đã có điểm, số đạt chuẩn, số đã cấp chứng chỉ, tỷ lệ đạt chuẩn (%) và điểm trung bình toàn lớp.

## 3.2. Thiết kế Stored Procedure (5 Procedures)

1. **`sp_MoLopHocMoi` (TV1):** Kiểm tra mã lớp không trùng, khóa học đang mở, giảng viên đang hoạt động, phòng học sẵn sàng, `SiSoToiDa <= PhongHoc.SucChua`, ngày kết thúc >= ngày khai giảng; trả về `@MaLopMoi OUTPUT` và ghi log.
2. **`sp_XuatHoaDonHocPhi` (TV2):** Kiểm tra phiếu tồn tại, xuất biên lai thu học phí chuẩn hóa kèm đối chiếu số tiền ưu đãi bằng `fn_TinhHocPhiSauUuDai` và ghi log xuất hóa đơn.
3. **`sp_XepLichKiemTraTrung` (TV3):** Xác định khung giờ chuẩn theo `CaHoc (1..6)`, kiểm tra đồng thời 3 điều kiện xung đột: **trùng phòng**, **trùng giảng viên**, **trùng lịch lớp** trong cùng ngày/ca.
4. **`sp_NhapDiemThi` (TV4):** Upsert điểm thi vào `KetQuaHocTap`; tự động quy đổi điểm chuyên cần từ tỷ lệ chuyên cần nếu bỏ trống; chặn sửa điểm nếu đã cấp chứng chỉ hoặc điểm nằm ngoài `[0, 10]`.
5. **`sp_ThongKeDoanhThuThang` (TV5):** Dùng CTE tạo danh sách 12 tháng, tổng hợp số phiếu đăng ký, phải thu, đã thu, công nợ, chi lương giảng viên và lợi nhuận tạm tính theo năm (hoặc 1 tháng cụ thể).

## 3.3. Thiết kế Function (5 Functions)

1. **`fn_DemSoChoTrong(@MaLop)` (TV1 — Scalar):** Trả về số chỗ trống còn lại (`SiSoToiDa - số phiếu Đang học/Đã hoàn thành`), đảm bảo không âm.
2. **`fn_TinhHocPhiSauUuDai(@HocPhiGoc, @DoiTuongUuDai, @TyLeTuyChinh)` (TV2 — Scalar):** Tự động áp dụng tỷ lệ giảm giá theo chính sách (25%, 15%, 10%, 8%, 0%) hoặc tỷ lệ tùy chỉnh.
3. **`fn_TinhTyLeChuyenCan(@MaHocVien, @MaLop)` (TV3 — Scalar):** Quy đổi trọng số điểm danh (`Có mặt = 1.0`, `Đi muộn = 0.75`, `Vắng có phép = 0.5`, `Vắng không phép = 0.0`) thành phần trăm chuyên cần.
4. **`fn_TinhDiemTBVaXepLoai(@DiemCC, @DiemGK, @DiemCK)` (TV4 — Inline TVF):** Tính điểm TB theo trọng số `20% CC + 30% GK + 50% CK` và trả về cùng lúc hai cột `DiemTrungBinh` và `XepLoai` (`Xuất sắc`, `Giỏi`, `Khá`, `Trung bình`, `Chưa đạt`).
5. **`fn_TinhLuongGiangVien(@MaGiangVien, @Thang, @Nam)` (TV5 — Inline TVF):** Đếm số buổi trạng thái `Đã dạy` trong tháng, nhân `DonGiaMotBuoi * HeSoThamNien`, cộng phụ cấp bậc thang (`>=15 buổi: 800k`, `>=10 buổi: 500k`, `>=5 buổi: 300k`).

## 3.4. Thiết kế Trigger (5 Triggers)

1. **`trg_KiemTraSiSoToiDa` (TV1 — trên `PhieuDangKy`):** Kích hoạt `AFTER INSERT, UPDATE, DELETE`. Kiểm tra nếu bất kỳ lớp nào có số học viên hiệu lực vượt quá `SiSoToiDa` thì `ROLLBACK` và `THROW 51101` tiếng Việt; nếu hợp lệ thì tự động đồng bộ `LopHoc.SiSoHienTai`.
2. **`trg_CapNhatTrangThaiDangKy` (TV2 — trên `PhieuDangKy`):** Tự động cập nhật `TrangThaiThanhToan` (`Chưa đóng` / `Đóng một phần` / `Đã thanh toán`) và `NgayDongGanNhat` mỗi khi số tiền đóng hoặc học phí phải đóng thay đổi (có chống đệ quy bằng `TRIGGER_NESTLEVEL()`).
3. **`trg_CamDiemDanhQuaHan` (TV3 — trên `DiemDanh`):** Chặn thêm/sửa/xóa điểm danh cho buổi học đã `Báo nghỉ`/`Đã hủy` (`THROW 53101`) hoặc đã quá hạn **> 3 ngày** kể từ `NgayHoc` (`THROW 53102`).
4. **`trg_TuDongXetTotNghiep` (TV4 — trên `KetQuaHocTap`):** Tự động gọi `CROSS APPLY dbo.fn_TinhDiemTBVaXepLoai(...)` để cập nhật `DiemTrungBinh`, `XepLoai` và xét `KetQuaTotNghiep` (`Đủ điều kiện` khi đạt cả điểm chuẩn lẫn tỷ lệ chuyên cần tối thiểu; không ghi đè hồ sơ đã cấp chứng chỉ).
5. **`trg_GhiLogChinhSuaLuong` (TV5 — trên `BangLuong`):** Tự động ghi nhận giá trị cũ/mới của mọi thao tác `INSERT/UPDATE/DELETE` vào `NhatKyHeThong`; đồng thời chặn xóa bảng lương có trạng thái `Đã chốt` hoặc `Đã chi trả` (`THROW 55101`).

## 3.5. Thiết kế Transaction (5 Transactions)

Tất cả Transaction đều sử dụng `SET XACT_ABORT ON`, `BEGIN TRY ... BEGIN TRANSACTION ... COMMIT ... END TRY BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION; THROW; END CATCH` kết hợp khóa dòng `UPDLOCK, HOLDLOCK` để đảm bảo tính **ACID**.

1. **`tran_ChuyenLopHocVien` (TV1):** Khóa phiếu cũ và lớp mới → kiểm tra chỗ trống lớp mới → chuyển phiếu cũ sang `Đã chuyển lớp` → tạo phiếu mới kế thừa tiền đã đóng & ưu đãi → ghi log. Lỗi ở bất kỳ bước nào sẽ rollback toàn bộ.
2. **`tran_DongHocPhiVaBaoLuu` (TV2):** Kiểm tra không đóng vượt công nợ → cập nhật `SoTienDaDong` (trigger tự đổi trạng thái thanh toán) → tùy chọn chuyển trạng thái `Bảo lưu` trên cả `PhieuDangKy` và `HocVien` nếu không còn lớp khác đang học → ghi log.
3. **`tran_BaoNghiVaDayBu` (TV3):** Cập nhật buổi gốc thành `Báo nghỉ` → gọi `sp_XepLichKiemTraTrung` để tạo buổi `Dạy bù`. Nếu buổi dạy bù bị trùng phòng/giảng viên/lớp, toàn bộ giao dịch rollback nên buổi gốc không bị treo ở trạng thái `Báo nghỉ`.
4. **`tran_CapChungChiHangLoat` (TV4):** Chọn danh sách học viên `Đủ điều kiện`, chưa có chứng chỉ và **đã thanh toán đủ học phí** → sinh mã chứng chỉ duy nhất theo format `CC-{MaKH}-{Nam}-{STT}` → cập nhật `KetQuaHocTap` và `PhieuDangKy` thành `Đã hoàn thành` → ghi log.
5. **`tran_ChotLuongThang` (TV5):** Gọi `fn_TinhLuongGiangVien` cho toàn bộ giảng viên → upsert vào `BangLuong` với trạng thái `Đã chốt` (giữ nguyên các bản ghi `Đã chi trả`) → trigger tự ghi chi tiết từng dòng + transaction ghi log tổng quỹ lương.

## 3.6. Ứng dụng đối tượng dữ liệu vào giao diện web

Ứng dụng Web (`01_App/`) **không viết câu lệnh SQL CRUD chay đơn thuần**, mà ánh xạ trực tiếp 1-1 tới 25 đối tượng SQL Server thông qua REST API Node.js (Express + `mssql`):

| Màn hình Web | Endpoint API Backend | Đối tượng SQL Server được gọi trực tiếp |
| :--- | :--- | :--- |
| Đăng nhập | `POST /api/auth/login` | Xác thực `NguoiDung` + mở pool riêng theo `login_<Role>` |
| TV1 · Khóa học & Lớp | `GET /api/tv1/lop-mo`, `POST /mo-lop`, `POST /dang-ky-lop`, `POST /chuyen-lop` | `vw_DanhSachLopMo`, `fn_DemSoChoTrong`, `sp_MoLopHocMoi`, `trg_KiemTraSiSoToiDa`, `tran_ChuyenLopHocVien` |
| TV2 · Học phí & Công nợ | `GET /api/tv2/cong-no`, `GET /tinh-uu-dai`, `GET /hoa-don/:id`, `POST /dong-hoc-phi` | `vw_CongNoHocPhi`, `fn_TinhHocPhiSauUuDai`, `sp_XuatHoaDonHocPhi`, `trg_CapNhatTrangThaiDangKy`, `tran_DongHocPhiVaBaoLuu` |
| TV3 · Lịch & Điểm danh | `GET /api/tv3/thoi-khoa-bieu`, `POST /xep-lich`, `POST /diem-danh`, `POST /bao-nghi-day-bu` | `vw_ThoiKhoaBieuChiTiet`, `fn_TinhTyLeChuyenCan`, `sp_XepLichKiemTraTrung`, `trg_CamDiemDanhQuaHan`, `tran_BaoNghiVaDayBu` |
| TV4 · Điểm thi & Chứng chỉ | `GET /api/tv4/bang-diem`, `GET /tinh-diem-tb`, `POST /nhap-diem`, `POST /cap-chung-chi` | `vw_BangDiemTongHop`, `fn_TinhDiemTBVaXepLoai`, `sp_NhapDiemThi`, `trg_TuDongXetTotNghiep`, `tran_CapChungChiHangLoat` |
| TV5 · Lương & Thống kê | `GET /api/tv5/ty-le-dat-chuan`, `GET /doanh-thu-thang`, `GET /tinh-luong`, `PUT/DELETE /bang-luong/:id`, `POST /chot-luong` | `vw_BaoCaoTyLeDatChuan`, `sp_ThongKeDoanhThuThang`, `fn_TinhLuongGiangVien`, `trg_GhiLogChinhSuaLuong`, `tran_ChotLuongThang` |
| Nhật ký hệ thống | `GET /api/tv5/nhat-ky` | `NhatKyHeThong` |

### Xử lý lỗi từ Trigger/RBAC hiển thị tiếng Việt lên giao diện:
Hàm `formatSqlError()` tại `01_App/backend/src/config/db.js` phân loại mã lỗi SQL Server:
- Mã lỗi `50000–59999` (từ `THROW` trong Trigger/SP/Transaction) → HTTP `400` kèm nguyên văn thông báo tiếng Việt hiển thị trên Toast (ví dụ: *"Lớp TOEIC 650+ K03 đã đạt sĩ số tối đa..."*, *"Quá hạn điểm danh! Buổi học #1 đã vượt quá 3 ngày..."*).
- Mã lỗi `229 / 230 / 262` (từ chối quyền RBAC từ SQL Server) → HTTP `403` thông báo từ chối quyền trực tiếp từ CSDL.
- Mã lỗi `2627 / 2601` (trùng `UNIQUE`) → HTTP `409`.
- Mã lỗi `547` (vi phạm `FK / CHECK`) → HTTP `400`.
