# HƯỚNG DẪN CÀI ĐẶT & CHẠY ỨNG DỤNG WEB (`01_App`)

Ứng dụng gồm **Backend Node.js (Express + `mssql`)** phục vụ cả REST API lẫn **Frontend HTML/CSS/JS (Bootstrap 5 + Chart.js)** trên cùng một cổng `http://localhost:3000`.

## 1. Yêu cầu môi trường
- **Node.js** >= 18 LTS (đã kiểm thử với Node.js v22)
- **Microsoft SQL Server** 2019 / 2022 (hoặc Express) đã bật **TCP/IP** và **SQL Server Authentication**
- Đã chạy các script SQL theo đúng thứ tự (`01` -> `02` -> `03` -> `04`)

## 2. Cấu hình kết nối SQL Server
Mở terminal tại thư mục `01_App/backend/`:

```powershell
cd 01_App\backend
Copy-Item .env.example .env
```

Mở file `.env` và cập nhật thông số máy bạn:
- `DB_SERVER` (VD: `localhost` hoặc `.\SQLEXPRESS`)
- `DB_PORT` (`1433`)
- `DB_NAME` (`QuanLyTrungTamNgoaiNgu`)
- `DB_USER` / `DB_PASSWORD` (tài khoản xác thực đăng nhập ban đầu, VD `sa`)
- `DB_USE_ROLE_LOGINS=true` (mặc định bật để Backend mở **connection pool riêng** theo đúng 5 SQL Login `login_GiamDoc`, `login_GiaoVu`, `login_GiangVien`, `login_KeToan`, `login_HocVien` đã tạo trong `03_PhanQuyen.sql`).

> **Lưu ý:** Nếu dùng `SQLEXPRESS` với port động, kiểm tra port TCP/IP trong **SQL Server Configuration Manager** hoặc để `DB_PORT=1433` sau khi cấu hình cổng tĩnh.

## 3. Cài đặt thư viện & chạy ứng dụng
```powershell
cd 01_App\backend
npm install
npm start
```

Mở trình duyệt tại: **http://localhost:3000**

## 4. Tài khoản demo theo 5 vai trò (mật khẩu chung: `123456`)

| Vai trò | Tên đăng nhập | SQL Role tương ứng | Phân hệ hiển thị |
| :--- | :--- | :--- | :--- |
| Giám đốc | `giamdoc` | `role_GiamDoc` | Tất cả + Nhật ký hệ thống |
| Giáo vụ | `giaovu` | `role_GiaoVu` | Dashboard, TV1, TV2, TV3, TV4 |
| Giảng viên | `gv_hung` | `role_GiangVien` | Dashboard, TV1, TV3, TV4 |
| Kế toán | `ketoan` | `role_KeToan` | Dashboard, TV1, TV2, TV5 |
| Học viên | `hv_an` | `role_HocVien` | Dashboard, TV1, TV2, TV3, TV4 (xem cá nhân) |

## 5. Gợi ý kịch bản demo ấn tượng trên lớp
1. **Demo Trigger chặn vượt sĩ số (`trg_KiemTraSiSoToiDa`):** Đăng nhập `giaovu` → vào **TV1** → **Đăng ký học viên** → chọn lớp `TOEIC65-K03` (đã đầy 3/3) → nhấn **Ghi danh** → hệ thống trả Toast lỗi đỏ tiếng Việt từ SQL Server.
2. **Demo Transaction chuyển lớp (`tran_ChuyenLopHocVien`):** Tại **TV1** → **Chuyển lớp** → chọn phiếu đang học chuyển sang lớp còn chỗ.
3. **Demo Trigger cập nhật thanh toán + Xuất hóa đơn (`trg_CapNhatTrangThaiDangKy`, `sp_XuatHoaDonHocPhi`):** Đăng nhập `ketoan` → vào **TV2** → nhấn **Thu / Bảo lưu** → xem hóa đơn & in thử.
4. **Demo Trigger khóa điểm danh quá hạn (`trg_CamDiemDanhQuaHan`):** Đăng nhập `gv_hung` → vào **TV3** → mở buổi học có nhãn **Khóa (>3 ngày)** → nhấn **Lưu** → Trigger chặn và trả thông báo tiếng Việt.
5. **Demo Transaction báo nghỉ & dạy bù (`tran_BaoNghiVaDayBu`):** Tại **TV3** → chọn 1 buổi `Chưa học` → **Báo nghỉ** → thử chọn ngày/ca trùng phòng (rollback sạch) rồi chọn ca trống (thành công).
6. **Demo Trigger tự xét tốt nghiệp & Cấp chứng chỉ hàng loạt (`trg_TuDongXetTotNghiep`, `tran_CapChungChiHangLoat`):** Đăng nhập `giaovu` → vào **TV4** → lọc lớp `TOEIC65-K01` → nhấn **Cấp chứng chỉ hàng loạt**.
7. **Demo Biểu đồ doanh thu, Chốt lương & Audit Log (`sp_ThongKeDoanhThuThang`, `tran_ChotLuongThang`, `trg_GhiLogChinhSuaLuong`):** Đăng nhập `giamdoc` → vào **TV5** → xem biểu đồ Chart.js → **Chốt lương tháng** → thử **Xóa** bảng lương đã chốt/chi trả (Trigger chặn) → mở **Nhật ký hệ thống** xem toàn bộ vết!
