# Group 16 — Hệ thống Quản lý Trung tâm Ngoại ngữ / Đào tạo

Bài tập lớn môn **Hệ quản trị Cơ sở dữ liệu (HQTCSDL - K66)** — Khoa Công nghệ Thông tin, Trường Đại học Thủy lợi (TLU).
- **Giảng viên hướng dẫn:** Lê Thị Tú Kiên
- **Nhóm thực hiện:** Group 16 (5 thành viên)
- **Hệ quản trị CSDL:** Microsoft SQL Server (T-SQL)
- **Công nghệ Web:** Node.js (Express + `mssql`) + HTML/CSS/JS (Bootstrap 5 + Chart.js)

## Cấu trúc thư mục

```text
Group16-HQTCSDL/
├── 01_App/
│   ├── backend/          # Express API, kết nối SQL Server động theo Role/Login
│   ├── frontend/         # Giao diện Web Bootstrap 5 cho 5 phân hệ + Đăng nhập
│   └── README_APP.md     # Hướng dẫn cài đặt & kịch bản demo ứng dụng
├── 02_Database/
│   ├── 01_CreateDB.sql           # Tạo database QuanLyTrungTamNgoaiNgu & 12 bảng chuẩn 3NF + NhatKyHeThong
│   └── 02_InsertSampleData.sql   # Dữ liệu mẫu thực tế (neo ngày động theo GETDATE())
├── 03_Objects_Security/
│   ├── 03_PhanQuyen.sql          # RBAC: 5 SQL Role, 5 Login/User, GRANT/REVOKE/DENY
│   ├── 04_Objects_TV1_KhoaHoc.sql
│   ├── 04_Objects_TV2_HocPhi.sql
│   ├── 04_Objects_TV3_DiemDanh.sql
│   ├── 04_Objects_TV4_DiemThi.sql
│   ├── 04_Objects_TV5_LuongThongKe.sql
│   └── 05_TestCases.sql          # Kiểm thử toàn bộ 25 đối tượng + RBAC
├── 04_BaoCao/
│   └── BaoCao_BTL_Group16.md     # Báo cáo 3 chương kèm sơ đồ Mermaid (sẵn sàng xuất Word/PDF)
└── README.md
```

## Thứ tự chạy script SQL Server (bắt buộc đúng thứ tự `01 → 02 → 03 → 04 → 05`)

Chạy trong **SSMS** hoặc `sqlcmd`:
1. `02_Database/01_CreateDB.sql`
2. `02_Database/02_InsertSampleData.sql`
3. `03_Objects_Security/03_PhanQuyen.sql`
4. `03_Objects_Security/04_Objects_TV1_KhoaHoc.sql`
5. `03_Objects_Security/04_Objects_TV2_HocPhi.sql`
6. `03_Objects_Security/04_Objects_TV3_DiemDanh.sql`
7. `03_Objects_Security/04_Objects_TV4_DiemThi.sql`
8. `03_Objects_Security/04_Objects_TV5_LuongThongKe.sql`
9. `03_Objects_Security/05_TestCases.sql`

> **Lưu ý:** Có thể chạy lại `03_PhanQuyen.sql` sau bước 04 để rà soát tập trung quyền; bản thân từng file `04_Objects_TV*.sql` cũng tự động cấp quyền cho các role đã tạo ở bước 03.

## Chạy nhanh ứng dụng Web
Xem chi tiết tại [01_App/README_APP.md](01_App/README_APP.md):
```powershell
cd 01_App\backend
Copy-Item .env.example .env   # điền DB_SERVER, DB_USER, DB_PASSWORD
npm install
npm start
```
Truy cập `http://localhost:3000`. Mật khẩu mặc định của 5 tài khoản demo (`giamdoc`, `giaovu`, `gv_hung`, `ketoan`, `hv_an`) là `123456`.

## Báo cáo học phần
Xem toàn bộ nội dung báo cáo 3 chương (có sơ đồ Mermaid Swimlane, Use Case, Luồng giao diện, ERD) tại [04_BaoCao/BaoCao_BTL_Group16.md](04_BaoCao/BaoCao_BTL_Group16.md).
