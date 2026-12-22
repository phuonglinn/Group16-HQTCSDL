/* ==============================================================================
   GROUP 16 - HQTCSDL K66 (TLU) - FRONTEND APPLICATION
   Gọi trực tiếp REST API Backend -> 25 đối tượng SQL Server (RBAC động)
============================================================================== */

const state = {
  token: localStorage.getItem('g16_token') || null,
  user: JSON.parse(localStorage.getItem('g16_user') || 'null'),
  currentView: 'dashboard',
  meta: {
    khoaHoc: [],
    giangVien: [],
    phongHoc: [],
    hocVien: [],
    lopMo: [],
    congNo: [],
    tkb: [],
  },
  revenueChart: null,
  modalInstance: null,
};

const VIEW_META = {
  dashboard: { title: 'Bảng điều khiển', objects: 'Tổng quan hệ thống & ma trận 25 đối tượng SQL Server' },
  tv1: { title: 'TV1 · Khóa học & Xếp lớp', objects: 'vw_DanhSachLopMo · sp_MoLopHocMoi · fn_DemSoChoTrong · trg_KiemTraSiSoToiDa · tran_ChuyenLopHocVien' },
  tv2: { title: 'TV2 · Đăng ký học & Thu học phí', objects: 'vw_CongNoHocPhi · sp_XuatHoaDonHocPhi · fn_TinhHocPhiSauUuDai · trg_CapNhatTrangThaiDangKy · tran_DongHocPhiVaBaoLuu' },
  tv3: { title: 'TV3 · Điểm danh & Lịch giảng dạy', objects: 'vw_ThoiKhoaBieuChiTiet · sp_XepLichKiemTraTrung · fn_TinhTyLeChuyenCan · trg_CamDiemDanhQuaHan · tran_BaoNghiVaDayBu' },
  tv4: { title: 'TV4 · Điểm thi & Cấp chứng chỉ', objects: 'vw_BangDiemTongHop · sp_NhapDiemThi · fn_TinhDiemTBVaXepLoai · trg_TuDongXetTotNghiep · tran_CapChungChiHangLoat' },
  tv5: { title: 'TV5 · Lương giảng viên & Thống kê', objects: 'vw_BaoCaoTyLeDatChuan · sp_ThongKeDoanhThuThang · fn_TinhLuongGiangVien · trg_GhiLogChinhSuaLuong · tran_ChotLuongThang' },
  audit: { title: 'Nhật ký hệ thống (Audit Log)', objects: 'NhatKyHeThong · Ghi vết tự động từ Trigger, Transaction & Security' },
};

/* ==================== HELPERS ==================== */
function fmtMoney(n) {
  return Number(n || 0).toLocaleString('vi-VN') + ' đ';
}

function fmtDate(d) {
  if (!d) return '-';
  const dt = new Date(d);
  if (Number.isNaN(dt.getTime())) return String(d).slice(0, 10);
  return dt.toLocaleDateString('vi-VN');
}

function fmtDateInput(d) {
  if (!d) return '';
  return new Date(d).toISOString().slice(0, 10);
}

function esc(str) {
  return String(str ?? '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;');
}

function showToast(message, type = 'success', subtitle = '') {
  const container = document.getElementById('toastContainer');
  const bgMap = {
    success: 'text-bg-success',
    danger: 'text-bg-danger',
    warning: 'text-bg-warning',
    info: 'text-bg-primary',
  };
  const iconMap = {
    success: 'bi-check-circle-fill',
    danger: 'bi-exclamation-triangle-fill',
    warning: 'bi-exclamation-circle-fill',
    info: 'bi-info-circle-fill',
  };
  const el = document.createElement('div');
  el.className = `toast align-items-center ${bgMap[type] || 'text-bg-dark'} border-0 shadow`;
  el.setAttribute('role', 'alert');
  el.innerHTML = `
    <div class="d-flex">
      <div class="toast-body">
        <div class="fw-semibold"><i class="bi ${iconMap[type] || 'bi-bell'} me-2"></i>${esc(message)}</div>
        ${subtitle ? `<div class="small opacity-75 mt-1 font-monospace">${esc(subtitle)}</div>` : ''}
      </div>
      <button type="button" class="btn-close btn-close-white me-2 m-auto" data-bs-dismiss="toast"></button>
    </div>
  `;
  container.appendChild(el);
  const toast = new bootstrap.Toast(el, { delay: type === 'danger' ? 6500 : 4200 });
  el.addEventListener('hidden.bs.toast', () => el.remove());
  toast.show();
}

async function api(path, options = {}) {
  const headers = {
    'Content-Type': 'application/json',
    ...(options.headers || {}),
  };
  if (state.token) {
    headers.Authorization = `Bearer ${state.token}`;
  }

  const res = await fetch(path, { ...options, headers });
  const json = await res.json().catch(() => ({ success: false, message: 'Phản hồi máy chủ không hợp lệ.' }));

  if (!res.ok || json.success === false) {
    const err = new Error(json.message || `Lỗi HTTP ${res.status}`);
    err.code = json.code;
    err.status = res.status;
    throw err;
  }
  return json;
}

function showModal(title, bodyHtml, footerHtml = '') {
  document.getElementById('appModalTitle').innerHTML = title;
  document.getElementById('appModalBody').innerHTML = bodyHtml;
  document.getElementById('appModalFooter').innerHTML = footerHtml || '<button class="btn btn-secondary" data-bs-dismiss="modal">Đóng</button>';
  state.modalInstance.show();
}

function hideModal() {
  state.modalInstance?.hide();
}

/* ==================== INIT & AUTH ==================== */
async function checkDbHealth() {
  const badge = document.getElementById('dbHealthBadge');
  try {
    const res = await fetch('/api/health');
    const json = await res.json();
    if (res.ok && json.success) {
      badge.className = 'badge bg-success-subtle text-success-emphasis rounded-pill px-3 py-2';
      badge.innerHTML = `<i class="bi bi-circle-fill me-1 small"></i>Đã kết nối: ${esc(json.database)}`;
    } else {
      throw new Error(json.message || 'Offline');
    }
  } catch (err) {
    badge.className = 'badge bg-danger-subtle text-danger-emphasis rounded-pill px-3 py-2';
    badge.innerHTML = `<i class="bi bi-circle-fill me-1 small"></i>Chưa kết nối SQL Server`;
  }
}

async function loadDemoAccounts() {
  try {
    const json = await fetch('/api/auth/demo-accounts').then((r) => r.json());
    const box = document.getElementById('demoAccountsContainer');
    box.innerHTML = json.data
      .map(
        (acc) => `
        <div class="col-sm-6">
          <button type="button" class="btn demo-account-btn w-100" onclick="fillDemo('${acc.username}')">
            <div class="fw-semibold text-dark">${esc(acc.label)}</div>
            <div class="text-muted small"><code>${esc(acc.username)}</code> • <span class="text-primary">${esc(acc.sqlRole)}</span></div>
          </button>
        </div>`
      )
      .join('');
  } catch (_) {
    // ignore
  }
}

window.fillDemo = function (username) {
  document.getElementById('loginUsername').value = username;
  document.getElementById('loginPassword').value = '123456';
};

async function handleLogin(e) {
  e.preventDefault();
  const errBox = document.getElementById('loginError');
  errBox.classList.add('d-none');

  const username = document.getElementById('loginUsername').value.trim();
  const password = document.getElementById('loginPassword').value;
  const btn = document.getElementById('btnLogin');
  btn.disabled = true;

  try {
    const res = await fetch('/api/auth/login', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ username, password }),
    });
    const json = await res.json();
    if (!res.ok || !json.success) {
      throw new Error(json.message || 'Đăng nhập thất bại.');
    }

    state.token = json.token;
    state.user = json.user;
    localStorage.setItem('g16_token', json.token);
    localStorage.setItem('g16_user', JSON.stringify(json.user));

    showToast(json.message, 'success', json.roleConnectionStatus || '');
    enterApp();
  } catch (err) {
    errBox.textContent = err.message;
    errBox.classList.remove('d-none');
  } finally {
    btn.disabled = false;
  }
}

function logout() {
  state.token = null;
  state.user = null;
  localStorage.removeItem('g16_token');
  localStorage.removeItem('g16_user');
  document.getElementById('appShell').classList.add('d-none');
  document.getElementById('loginScreen').classList.remove('d-none');
}

function applyRbacVisibility() {
  const role = state.user?.role;
  const allowedModules = state.user?.modules || ['dashboard'];

  document.querySelectorAll('#sidebarNav .nav-item-btn').forEach((btn) => {
    const mod = btn.dataset.module;
    btn.classList.toggle('d-none', !allowedModules.includes(mod));
  });

  document.getElementById('adminSectionTitle').classList.toggle('d-none', !allowedModules.includes('audit'));

  // Ẩn/hiện các nút thao tác theo role
  document.querySelectorAll('[data-roles]').forEach((el) => {
    const roles = el.dataset.roles.split(',').map((s) => s.trim());
    el.classList.toggle('d-none', !roles.includes(role));
  });
}

async function preloadMeta() {
  const loaders = [
    api('/api/meta/khoa-hoc').then((r) => (state.meta.khoaHoc = r.data)).catch(() => []),
    api('/api/meta/giang-vien').then((r) => (state.meta.giangVien = r.data)).catch(() => []),
    api('/api/meta/phong-hoc').then((r) => (state.meta.phongHoc = r.data)).catch(() => []),
    api('/api/meta/hoc-vien').then((r) => (state.meta.hocVien = r.data)).catch(() => []),
    api('/api/tv1/lop-mo').then((r) => (state.meta.lopMo = r.data)).catch(() => []),
  ];
  await Promise.all(loaders);

  // Fill tháng/năm cho TV5
  const payMonth = document.getElementById('payMonth');
  if (!payMonth.options.length) {
    const curM = new Date().getMonth() + 1;
    for (let m = 1; m <= 12; m++) {
      payMonth.innerHTML += `<option value="${m}" ${m === curM ? 'selected' : ''}>Tháng ${m}</option>`;
    }
  }
  const curY = new Date().getFullYear();
  document.getElementById('payYear').value = curY;
  document.getElementById('tv5YearInput').value = curY;

  const gvSelect = document.getElementById('calcGVSelect');
  gvSelect.innerHTML = state.meta.giangVien
    .map((g) => `<option value="${g.MaGiangVien}">${esc(g.MaCodeGV)} - ${esc(g.HoTen)} (${esc(g.HocVi)})</option>`)
    .join('');
}

async function enterApp() {
  document.getElementById('loginScreen').classList.add('d-none');
  document.getElementById('appShell').classList.remove('d-none');
  document.getElementById('sidebarUserName').textContent = state.user.fullName;
  document.getElementById('sidebarRoleBadge').textContent = state.user.role;
  document.getElementById('sidebarSqlRole').textContent = state.user.sqlRole;

  applyRbacVisibility();
  await preloadMeta();
  switchView('dashboard');
}

async function switchView(view) {
  state.currentView = view;
  document.querySelectorAll('.nav-item-btn').forEach((b) => b.classList.toggle('active', b.dataset.view === view));
  document.querySelectorAll('.app-view').forEach((s) => s.classList.add('d-none'));
  document.getElementById(`view-${view}`).classList.remove('d-none');

  const meta = VIEW_META[view] || VIEW_META.dashboard;
  document.getElementById('topbarTitle').textContent = meta.title;
  document.getElementById('topbarObjects').textContent = meta.objects;

  applyRbacVisibility();

  switch (view) {
    case 'dashboard': await loadDashboard(); break;
    case 'tv1': await loadTV1(); break;
    case 'tv2': await loadTV2(); break;
    case 'tv3': await loadTV3(); break;
    case 'tv4': await loadTV4(); break;
    case 'tv5': await loadTV5(); break;
    case 'audit': await loadAudit(); break;
  }
}

/* ==================== DASHBOARD ==================== */
async function loadDashboard() {
  const kpiBox = document.getElementById('dashboardKpis');
  try {
    const res = await api('/api/meta/dashboard-summary');
    const d = res.data;
    const cards = [
      { label: 'Lớp đang mở / học', val: d.LopDangMo, icon: 'bi-journal-bookmark', bg: 'bg-primary-subtle text-primary' },
      { label: 'Học viên đang học', val: d.HocVienDangHoc, icon: 'bi-people', bg: 'bg-success-subtle text-success' },
      { label: 'Buổi học hôm nay', val: d.BuoiHocHomNay, icon: 'bi-calendar-event', bg: 'bg-info-subtle text-info-emphasis' },
      { label: 'Tổng học phí đã thu', val: fmtMoney(d.TongHocPhiDaThu), icon: 'bi-cash-stack', bg: 'bg-warning-subtle text-warning-emphasis' },
    ];
    kpiBox.innerHTML = cards
      .map(
        (c) => `
        <div class="col-md-6 col-xl-3">
          <div class="stat-card d-flex align-items-center justify-content-between">
            <div>
              <div class="small text-muted fw-semibold">${c.label}</div>
              <div class="fs-4 fw-bold mt-1">${c.val}</div>
            </div>
            <div class="stat-icon ${c.bg}"><i class="bi ${c.icon}"></i></div>
          </div>
        </div>`
      )
      .join('');
  } catch (err) {
    kpiBox.innerHTML = `<div class="col-12"><div class="alert alert-warning">${esc(err.message)}</div></div>`;
  }

  const u = state.user;
  document.getElementById('dashboardRoleInfo').innerHTML = `
    <div class="mb-2"><strong>Người dùng:</strong> ${esc(u.fullName)} (<code>${esc(u.username)}</code>)</div>
    <div class="mb-2"><strong>Vai trò ứng dụng:</strong> <span class="badge bg-primary">${esc(u.role)}</span></div>
    <div class="mb-2"><strong>SQL Server Role:</strong> <code class="fs-6">${esc(u.sqlRole)}</code></div>
    <div class="mb-3"><strong>Phân hệ được cấp quyền:</strong><br/>
      ${u.modules.map((m) => `<span class="badge bg-light text-dark border me-1 mt-1">${m.toUpperCase()}</span>`).join('')}
    </div>
    <div class="alert alert-info py-2 small mb-0">
      <i class="bi bi-info-circle me-1"></i>
      Gợi ý demo lỗi Trigger: vào <strong>TV1</strong> thử đăng ký vào lớp <code>TOEIC65-K03</code> (đã đầy 3/3), hoặc vào <strong>TV3</strong> thử điểm danh buổi học quá 3 ngày!
    </div>
  `;
}

/* ==================== TV1: KHÓA HỌC & XẾP LỚP ==================== */
async function loadTV1() {
  const tbody = document.getElementById('tv1TableBody');
  tbody.innerHTML = '<tr><td colspan="8" class="text-center py-4 text-muted">Đang tải dữ liệu...</td></tr>';
  try {
    const res = await api('/api/tv1/lop-mo');
    state.meta.lopMo = res.data;
    tbody.innerHTML = res.data
      .map((r) => {
        const seatBadge = r.TinhTrangCho === 'Đã đầy'
          ? 'bg-danger'
          : r.TinhTrangCho === 'Sắp đầy'
            ? 'bg-warning text-dark'
            : r.TinhTrangCho === 'Đã đóng'
              ? 'bg-secondary'
              : 'bg-success';
        return `
          <tr>
            <td><code class="fw-bold">${esc(r.MaCodeLop)}</code></td>
            <td>
              <div class="fw-semibold">${esc(r.TenLop)}</div>
              <div class="small text-muted">${esc(r.TenKhoaHoc)} · ${fmtMoney(r.HocPhiGoc)}</div>
            </td>
            <td>${esc(r.TenGiangVien)}<div class="small text-muted">${esc(r.HocVi)}</div></td>
            <td>${esc(r.TenPhong)}<div class="small text-muted">Sức chứa: ${r.SucChuaPhong}</div></td>
            <td>${fmtDate(r.NgayKhaiGiang)}</td>
            <td class="text-center fw-semibold">${r.SiSoHienTai} / ${r.SiSoToiDa}</td>
            <td class="text-center"><span class="badge ${seatBadge}">${r.SoChoTrong} (${esc(r.TinhTrangCho)})</span></td>
            <td><span class="badge bg-light text-dark border">${esc(r.TrangThai)}</span></td>
          </tr>`;
      })
      .join('');
  } catch (err) {
    tbody.innerHTML = `<tr><td colspan="8" class="text-center text-danger py-4">${esc(err.message)}</td></tr>`;
    showToast(err.message, 'danger');
  }
}

window.openMoLopModal = function () {
  const today = new Date().toISOString().slice(0, 10);
  const end = new Date(Date.now() + 60 * 86400000).toISOString().slice(0, 10);
  showModal(
    'Mở lớp học mới <span class="db-chip ms-2">sp_MoLopHocMoi</span>',
    `
      <div class="row g-3">
        <div class="col-md-4"><label class="form-label small fw-semibold">Mã lớp *</label><input id="mlCode" class="form-control" placeholder="VD: IELTSF-K09" /></div>
        <div class="col-md-8"><label class="form-label small fw-semibold">Tên lớp *</label><input id="mlName" class="form-control" placeholder="VD: IELTS Foundation K09" /></div>
        <div class="col-md-4"><label class="form-label small fw-semibold">Khóa học</label><select id="mlKH" class="form-select">${state.meta.khoaHoc.map((k) => `<option value="${k.MaKhoaHoc}">${esc(k.TenKhoaHoc)}</option>`).join('')}</select></div>
        <div class="col-md-4"><label class="form-label small fw-semibold">Giảng viên</label><select id="mlGV" class="form-select">${state.meta.giangVien.map((g) => `<option value="${g.MaGiangVien}">${esc(g.HoTen)}</option>`).join('')}</select></div>
        <div class="col-md-4"><label class="form-label small fw-semibold">Phòng học</label><select id="mlPhong" class="form-select">${state.meta.phongHoc.map((p) => `<option value="${p.MaPhong}">${esc(p.TenPhong)} (SC: ${p.SucChua})</option>`).join('')}</select></div>
        <div class="col-md-4"><label class="form-label small fw-semibold">Ngày khai giảng</label><input type="date" id="mlStart" class="form-control" value="${today}" /></div>
        <div class="col-md-4"><label class="form-label small fw-semibold">Ngày kết thúc dự kiến</label><input type="date" id="mlEnd" class="form-control" value="${end}" /></div>
        <div class="col-md-4"><label class="form-label small fw-semibold">Sĩ số tối đa</label><input type="number" id="mlMax" class="form-control" value="15" min="1" max="100" /></div>
      </div>
    `,
    `<button class="btn btn-secondary" data-bs-dismiss="modal">Hủy</button>
     <button class="btn btn-primary" onclick="submitMoLop()"><i class="bi bi-check2 me-1"></i>Tạo lớp</button>`
  );
};

window.submitMoLop = async function () {
  try {
    const res = await api('/api/tv1/mo-lop', {
      method: 'POST',
      body: JSON.stringify({
        maCodeLop: document.getElementById('mlCode').value.trim(),
        tenLop: document.getElementById('mlName').value.trim(),
        maKhoaHoc: document.getElementById('mlKH').value,
        maGiangVien: document.getElementById('mlGV').value,
        maPhong: document.getElementById('mlPhong').value,
        ngayKhaiGiang: document.getElementById('mlStart').value,
        ngayKetThucDuKien: document.getElementById('mlEnd').value,
        siSoToiDa: document.getElementById('mlMax').value,
      }),
    });
    hideModal();
    showToast(res.message, 'success', res.object);
    loadTV1();
  } catch (err) {
    showToast(err.message, 'danger', `SQL Code: ${err.code || ''}`);
  }
};

window.openDangKyModal = function () {
  showModal(
    'Đăng ký học viên vào lớp <span class="db-chip ms-2">trg_KiemTraSiSoToiDa</span>',
    `
      <div class="alert alert-warning small py-2">
        <i class="bi bi-lightning me-1"></i>Mẹo test Trigger: Chọn lớp <strong>TOEIC65-K03</strong> (đã đầy 3/3) để xem SQL Server tự động ROLLBACK và trả về lỗi tiếng Việt!
      </div>
      <div class="row g-3">
        <div class="col-md-6"><label class="form-label small fw-semibold">Học viên</label><select id="dkHV" class="form-select">${state.meta.hocVien.map((h) => `<option value="${h.MaHocVien}">${esc(h.MaCodeHV)} - ${esc(h.HoTen)} (${esc(h.DoiTuongUuDai)})</option>`).join('')}</select></div>
        <div class="col-md-6"><label class="form-label small fw-semibold">Lớp học</label><select id="dkLop" class="form-select">${state.meta.lopMo.filter((l) => l.TrangThai === 'Đang tuyển sinh' || l.TrangThai === 'Đang học').map((l) => `<option value="${l.MaLop}">${esc(l.MaCodeLop)} - ${esc(l.TenLop)} (${l.SiSoHienTai}/${l.SiSoToiDa})</option>`).join('')}</select></div>
        <div class="col-md-6"><label class="form-label small fw-semibold">% ưu đãi tùy chỉnh (để trống = theo đối tượng)</label><input type="number" id="dkRate" class="form-control" min="0" max="100" /></div>
        <div class="col-md-6"><label class="form-label small fw-semibold">Số tiền đóng trước (VNĐ)</label><input type="number" id="dkPaid" class="form-control" value="0" min="0" /></div>
        <div class="col-12"><label class="form-label small fw-semibold">Ghi chú</label><input id="dkNote" class="form-control" placeholder="VD: Đăng ký qua web demo" /></div>
      </div>
    `,
    `<button class="btn btn-secondary" data-bs-dismiss="modal">Hủy</button>
     <button class="btn btn-success" onclick="submitDangKy()"><i class="bi bi-check2 me-1"></i>Ghi danh</button>`
  );
};

window.submitDangKy = async function () {
  try {
    const res = await api('/api/tv1/dang-ky-lop', {
      method: 'POST',
      body: JSON.stringify({
        maHocVien: document.getElementById('dkHV').value,
        maLop: document.getElementById('dkLop').value,
        tyLeUuDai: document.getElementById('dkRate').value,
        soTienDaDong: document.getElementById('dkPaid').value,
        ghiChu: document.getElementById('dkNote').value,
      }),
    });
    hideModal();
    showToast(res.message, 'success', res.object);
    loadTV1();
  } catch (err) {
    showToast(err.message, 'danger', `SQL Code: ${err.code || ''}`);
  }
};

window.openChuyenLopModal = async function () {
  if (!state.meta.congNo.length) {
    await api('/api/tv2/cong-no').then((r) => (state.meta.congNo = r.data)).catch(() => {});
  }
  const activePDK = state.meta.congNo.filter((p) => p.TrangThaiHoc === 'Đang học' || p.TrangThaiHoc === 'Bảo lưu');
  showModal(
    'Chuyển lớp học viên <span class="db-chip ms-2">tran_ChuyenLopHocVien</span>',
    `
      <div class="row g-3">
        <div class="col-12"><label class="form-label small fw-semibold">Phiếu đăng ký hiện tại</label><select id="clPhieu" class="form-select">${activePDK.map((p) => `<option value="${p.MaPhieu}">${esc(p.MaCodePhieu)} - ${esc(p.TenHocVien)} (Lớp ${esc(p.MaCodeLop)} · Đã đóng ${fmtMoney(p.SoTienDaDong)})</option>`).join('')}</select></div>
        <div class="col-12"><label class="form-label small fw-semibold">Lớp chuyển đến</label><select id="clLopMoi" class="form-select">${state.meta.lopMo.filter((l) => l.TrangThai === 'Đang tuyển sinh' || l.TrangThai === 'Đang học').map((l) => `<option value="${l.MaLop}">${esc(l.MaCodeLop)} - ${esc(l.TenLop)} (Trống: ${l.SoChoTrong})</option>`).join('')}</select></div>
        <div class="col-12"><label class="form-label small fw-semibold">Lý do chuyển lớp</label><input id="clLyDo" class="form-control" value="Chuyển lịch học phù hợp hơn" /></div>
      </div>
    `,
    `<button class="btn btn-secondary" data-bs-dismiss="modal">Hủy</button>
     <button class="btn btn-warning" onclick="submitChuyenLop()"><i class="bi bi-arrow-left-right me-1"></i>Thực hiện Transaction</button>`
  );
};

window.submitChuyenLop = async function () {
  try {
    const res = await api('/api/tv1/chuyen-lop', {
      method: 'POST',
      body: JSON.stringify({
        maPhieuCu: document.getElementById('clPhieu').value,
        maLopMoi: document.getElementById('clLopMoi').value,
        lyDo: document.getElementById('clLyDo').value,
      }),
    });
    hideModal();
    showToast(res.message, 'success', res.object);
    loadTV1();
  } catch (err) {
    showToast(err.message, 'danger', `SQL Code: ${err.code || ''}`);
  }
};

/* ==================== TV2: HỌC PHÍ & CÔNG NỢ ==================== */
window.calcDiscountFee = async function () {
  try {
    const qs = new URLSearchParams({
      hocPhiGoc: document.getElementById('calcFeeBase').value,
      doiTuongUuDai: document.getElementById('calcFeeType').value,
      tyLeTuyChinh: document.getElementById('calcFeeCustom').value,
    });
    const res = await api(`/api/tv2/tinh-uu-dai?${qs.toString()}`);
    document.getElementById('calcFeeResult').textContent = fmtMoney(res.data.HocPhiSauUuDai);
  } catch (err) {
    showToast(err.message, 'danger');
  }
};

async function loadTV2() {
  const tbody = document.getElementById('tv2TableBody');
  tbody.innerHTML = '<tr><td colspan="9" class="text-center py-4 text-muted">Đang tải dữ liệu...</td></tr>';
  const tt = document.getElementById('tv2FilterStatus').value;
  try {
    const res = await api(`/api/tv2/cong-no${tt ? `?trangThai=${encodeURIComponent(tt)}` : ''}`);
    state.meta.congNo = res.data;
    const canCollect = ['GiamDoc', 'KeToan'].includes(state.user.role);

    tbody.innerHTML = res.data
      .map((r) => {
        const payBadge = r.TrangThaiThanhToan === 'Đã thanh toán'
          ? 'bg-success'
          : r.TrangThaiThanhToan === 'Đóng một phần'
            ? 'bg-warning text-dark'
            : 'bg-danger';
        return `
          <tr>
            <td><code>${esc(r.MaCodePhieu)}</code></td>
            <td><div class="fw-semibold">${esc(r.TenHocVien)}</div><div class="small text-muted">${esc(r.DoiTuongUuDai)} (-${r.TyLeUuDai}%)</div></td>
            <td>${esc(r.MaCodeLop)}</td>
            <td class="text-end">${fmtMoney(r.HocPhiPhaiDong)}</td>
            <td class="text-end text-success fw-semibold">${fmtMoney(r.SoTienDaDong)}</td>
            <td class="text-end text-danger fw-semibold">${fmtMoney(r.SoTienConNo)}</td>
            <td><span class="badge ${payBadge}">${esc(r.TrangThaiThanhToan)}</span></td>
            <td><span class="badge bg-light text-dark border">${esc(r.TrangThaiHoc)}</span></td>
            <td class="text-end text-nowrap">
              ${canCollect && r.TrangThaiHoc !== 'Đã chuyển lớp' && r.TrangThaiHoc !== 'Đã hủy'
                ? `<button class="btn btn-sm btn-outline-success me-1" onclick="openThuHocPhiModal(${r.MaPhieu}, ${r.SoTienConNo}, '${esc(r.MaCodePhieu)}')">Thu / Bảo lưu</button>`
                : ''}
              <button class="btn btn-sm btn-outline-primary" onclick="showInvoice(${r.MaPhieu})"><i class="bi bi-receipt"></i></button>
            </td>
          </tr>`;
      })
      .join('');
  } catch (err) {
    tbody.innerHTML = `<tr><td colspan="9" class="text-center text-danger py-4">${esc(err.message)}</td></tr>`;
  }
}

window.openThuHocPhiModal = function (maPhieu, conNo, code) {
  showModal(
    `Thu học phí / Bảo lưu <span class="db-chip ms-2">tran_DongHocPhiVaBaoLuu</span>`,
    `
      <div class="mb-2">Phiếu đăng ký: <strong>${code}</strong> &nbsp;|&nbsp; Công nợ còn lại: <strong class="text-danger">${fmtMoney(conNo)}</strong></div>
      <div class="mb-3">
        <label class="form-label small fw-semibold">Số tiền đóng lần này (VNĐ)</label>
        <input type="number" id="thpAmount" class="form-control" value="${Math.max(0, conNo)}" min="0" />
      </div>
      <div class="form-check mb-3">
        <input class="form-check-input" type="checkbox" id="thpBaoLuu" />
        <label class="form-check-label fw-semibold" for="thpBaoLuu">Chuyển đồng thời trạng thái sang <span class="text-warning">Bảo lưu</span></label>
      </div>
      <div class="mb-2">
        <label class="form-label small fw-semibold">Ghi chú</label>
        <input id="thpNote" class="form-control" placeholder="VD: Thu chuyển khoản VietQR" />
      </div>
    `,
    `<button class="btn btn-secondary" data-bs-dismiss="modal">Hủy</button>
     <button class="btn btn-success" onclick="submitThuHocPhi(${maPhieu})"><i class="bi bi-check2-circle me-1"></i>Xác nhận Transaction</button>`
  );
};

window.submitThuHocPhi = async function (maPhieu) {
  try {
    const res = await api('/api/tv2/dong-hoc-phi', {
      method: 'POST',
      body: JSON.stringify({
        maPhieu,
        soTienDong: document.getElementById('thpAmount').value,
        baoLuu: document.getElementById('thpBaoLuu').checked,
        ghiChu: document.getElementById('thpNote').value,
      }),
    });
    hideModal();
    showToast(res.message, 'success', res.object);
    loadTV2();
  } catch (err) {
    showToast(err.message, 'danger', `SQL Code: ${err.code || ''}`);
  }
};

window.showInvoice = async function (maPhieu) {
  try {
    const res = await api(`/api/tv2/hoa-don/${maPhieu}`);
    const inv = res.data;
    showModal(
      `Biên lai học phí <span class="db-chip ms-2">sp_XuatHoaDonHocPhi</span>`,
      `
        <div id="invoicePrintArea" class="p-3 border rounded bg-white">
          <div class="text-center border-bottom pb-3 mb-3">
            <h5 class="fw-bold mb-1">${esc(inv.TenDonVi)}</h5>
            <div class="small text-muted">${esc(inv.DiaChiDonVi)}</div>
            <h6 class="fw-bold text-primary mt-2 mb-0">HÓA ĐƠN THU HỌC PHÍ — ${esc(inv.SoHoaDon)}</h6>
            <div class="small text-muted">Ngày xuất: ${fmtDate(inv.NgayXuatHoaDon)}</div>
          </div>
          <div class="row g-2 small mb-3">
            <div class="col-6"><strong>Học viên:</strong> ${esc(inv.TenHocVien)} (${esc(inv.MaCodeHV)})</div>
            <div class="col-6"><strong>SĐT:</strong> ${esc(inv.SoDienThoai)}</div>
            <div class="col-6"><strong>Khóa học:</strong> ${esc(inv.TenKhoaHoc)}</div>
            <div class="col-6"><strong>Lớp:</strong> ${esc(inv.MaCodeLop)} - ${esc(inv.TenLop)}</div>
            <div class="col-6"><strong>Đối tượng ưu đãi:</strong> ${esc(inv.DoiTuongUuDai)} (${inv.TyLeUuDai}%)</div>
            <div class="col-6"><strong>Trạng thái:</strong> <span class="badge bg-info text-dark">${esc(inv.TrangThaiThanhToan)}</span></div>
          </div>
          <table class="table table-sm table-bordered mb-0">
            <tbody>
              <tr><td>Học phí gốc</td><td class="text-end">${fmtMoney(inv.HocPhiGoc)}</td></tr>
              <tr><td>Giảm trừ ưu đãi (${inv.TyLeUuDai}%)</td><td class="text-end text-success">- ${fmtMoney(inv.SoTienUuDai)}</td></tr>
              <tr class="fw-bold"><td>Học phí phải đóng</td><td class="text-end">${fmtMoney(inv.HocPhiPhaiDong)}</td></tr>
              <tr><td>Số tiền đã đóng</td><td class="text-end text-success fw-semibold">${fmtMoney(inv.SoTienDaDong)}</td></tr>
              <tr class="table-warning fw-bold"><td>Còn nợ</td><td class="text-end text-danger">${fmtMoney(inv.SoTienConNo)}</td></tr>
            </tbody>
          </table>
        </div>
      `,
      `<button class="btn btn-secondary" data-bs-dismiss="modal">Đóng</button>
       <button class="btn btn-primary" onclick="window.print()"><i class="bi bi-printer me-1"></i>In hóa đơn</button>`
    );
  } catch (err) {
    showToast(err.message, 'danger');
  }
};

/* ==================== TV3: LỊCH & ĐIỂM DANH ==================== */
async function loadTV3() {
  const tbody = document.getElementById('tv3TableBody');
  tbody.innerHTML = '<tr><td colspan="10" class="text-center py-4 text-muted">Đang tải dữ liệu...</td></tr>';
  try {
    const res = await api('/api/tv3/thoi-khoa-bieu');
    state.meta.tkb = res.data;
    const canAttend = ['GiamDoc', 'GiaoVu', 'GiangVien'].includes(state.user.role);

    tbody.innerHTML = res.data
      .map((r) => {
        const allowBadge = r.ChoPhepDiemDanh
          ? '<span class="badge bg-success-subtle text-success-emphasis">Còn hạn</span>'
          : '<span class="badge bg-danger-subtle text-danger-emphasis">Khóa (&gt;3 ngày)</span>';
        const stBadge = r.TrangThaiBuoi === 'Đã dạy'
          ? 'bg-success'
          : r.TrangThaiBuoi === 'Báo nghỉ'
            ? 'bg-warning text-dark'
            : r.TrangThaiBuoi === 'Đã hủy'
              ? 'bg-secondary'
              : 'bg-primary';
        return `
          <tr>
            <td>#${r.MaLich}</td>
            <td><div class="fw-semibold">${esc(r.MaCodeLop)}</div><div class="small text-muted">Buổi ${r.SoThuTuBuoi}</div></td>
            <td>${esc(r.TenGiangVien)}</td>
            <td>${esc(r.TenPhong)}</td>
            <td>${fmtDate(r.NgayHoc)}</td>
            <td>Ca ${r.CaHoc}<div class="small text-muted">${String(r.GioBatDau).slice(11, 16) || String(r.GioBatDau).slice(0, 5)} - ${String(r.GioKetThuc).slice(11, 16) || String(r.GioKetThuc).slice(0, 5)}</div></td>
            <td><span class="badge bg-light text-dark border">${esc(r.LoaiBuoi)}</span></td>
            <td><span class="badge ${stBadge}">${esc(r.TrangThaiBuoi)}</span></td>
            <td>${allowBadge}</td>
            <td class="text-end text-nowrap">
              ${canAttend ? `<button class="btn btn-sm btn-outline-primary me-1" onclick="openDiemDanhModal(${r.MaLich}, '${esc(r.MaCodeLop)}')">Điểm danh</button>` : ''}
              ${canAttend && r.TrangThaiBuoi === 'Chưa học' ? `<button class="btn btn-sm btn-outline-warning" onclick="openBaoNghiModal(${r.MaLich}, '${esc(r.MaCodeLop)}')">Báo nghỉ</button>` : ''}
            </td>
          </tr>`;
      })
      .join('');
  } catch (err) {
    tbody.innerHTML = `<tr><td colspan="10" class="text-center text-danger py-4">${esc(err.message)}</td></tr>`;
  }
}

window.openXepLichModal = function () {
  const next = new Date(Date.now() + 7 * 86400000).toISOString().slice(0, 10);
  showModal(
    'Xếp lịch học kiểm tra trùng <span class="db-chip ms-2">sp_XepLichKiemTraTrung</span>',
    `
      <div class="row g-3">
        <div class="col-md-4"><label class="form-label small fw-semibold">Lớp học</label><select id="xlLop" class="form-select">${state.meta.lopMo.filter((l) => l.TrangThai === 'Đang tuyển sinh' || l.TrangThai === 'Đang học').map((l) => `<option value="${l.MaLop}">${esc(l.MaCodeLop)} - ${esc(l.TenLop)}</option>`).join('')}</select></div>
        <div class="col-md-4"><label class="form-label small fw-semibold">Giảng viên</label><select id="xlGV" class="form-select">${state.meta.giangVien.map((g) => `<option value="${g.MaGiangVien}">${esc(g.HoTen)}</option>`).join('')}</select></div>
        <div class="col-md-4"><label class="form-label small fw-semibold">Phòng học</label><select id="xlPhong" class="form-select">${state.meta.phongHoc.map((p) => `<option value="${p.MaPhong}">${esc(p.TenPhong)}</option>`).join('')}</select></div>
        <div class="col-md-4"><label class="form-label small fw-semibold">Ngày học</label><input type="date" id="xlNgay" class="form-control" value="${next}" /></div>
        <div class="col-md-4"><label class="form-label small fw-semibold">Ca học</label><select id="xlCa" class="form-select"><option value="1">Ca 1 (07:30-09:30)</option><option value="2">Ca 2 (09:45-11:45)</option><option value="3">Ca 3 (13:30-15:30)</option><option value="4">Ca 4 (15:45-17:45)</option><option value="5" selected>Ca 5 (18:00-20:00)</option><option value="6">Ca 6 (20:15-22:15)</option></select></div>
        <div class="col-md-4"><label class="form-label small fw-semibold">Loại buổi</label><select id="xlLoai" class="form-select"><option>Chính thức</option><option>Kiểm tra</option><option>Dạy bù</option></select></div>
        <div class="col-12"><label class="form-label small fw-semibold">Nội dung / Ghi chú</label><input id="xlNote" class="form-control" placeholder="VD: Speaking Practice" /></div>
      </div>
    `,
    `<button class="btn btn-secondary" data-bs-dismiss="modal">Hủy</button>
     <button class="btn btn-primary" onclick="submitXepLich()"><i class="bi bi-calendar-check me-1"></i>Xếp lịch</button>`
  );
};

window.submitXepLich = async function () {
  try {
    const res = await api('/api/tv3/xep-lich', {
      method: 'POST',
      body: JSON.stringify({
        maLop: document.getElementById('xlLop').value,
        maGiangVien: document.getElementById('xlGV').value,
        maPhong: document.getElementById('xlPhong').value,
        ngayHoc: document.getElementById('xlNgay').value,
        caHoc: document.getElementById('xlCa').value,
        loaiBuoi: document.getElementById('xlLoai').value,
        ghiChu: document.getElementById('xlNote').value,
      }),
    });
    hideModal();
    showToast(res.message, 'success', res.object);
    loadTV3();
  } catch (err) {
    showToast(err.message, 'danger', `SQL Code: ${err.code || ''}`);
  }
};

window.openDiemDanhModal = async function (maLich, codeLop) {
  try {
    const res = await api(`/api/tv3/diem-danh/${maLich}`);
    const rows = res.data;
    const html = `
      <div class="alert alert-info py-2 small">
        <i class="bi bi-shield-exclamation me-1"></i>Lưu điểm danh sẽ kích hoạt <code>trg_CamDiemDanhQuaHan</code> (chặn buổi học &gt; 3 ngày hoặc đã Báo nghỉ).
      </div>
      <div class="table-responsive">
        <table class="table table-sm align-middle">
          <thead><tr><th>Học viên</th><th class="text-center">CC%</th><th>Trạng thái điểm danh</th><th class="text-end">Lưu</th></tr></thead>
          <tbody>
            ${rows.map((h) => `
              <tr>
                <td><strong>${esc(h.MaCodeHV)}</strong> - ${esc(h.HoTen)}</td>
                <td class="text-center"><span class="badge bg-light text-dark border">${h.TyLeChuyenCan}%</span></td>
                <td>
                  <select id="dd_${h.MaHocVien}" class="form-select form-select-sm">
                    ${['Có mặt', 'Đi muộn', 'Vắng có phép', 'Vắng không phép'].map((st) => `<option ${h.TrangThaiDiemDanh === st ? 'selected' : ''}>${st}</option>`).join('')}
                  </select>
                </td>
                <td class="text-end">
                  <button class="btn btn-sm btn-primary" onclick="saveOneAttendance(${maLich}, ${h.MaHocVien})">Lưu</button>
                </td>
              </tr>`).join('')}
          </tbody>
        </table>
      </div>
    `;
    showModal(`Điểm danh buổi #${maLich} — ${esc(codeLop)}`, html);
  } catch (err) {
    showToast(err.message, 'danger');
  }
};

window.saveOneAttendance = async function (maLich, maHocVien) {
  const trangThai = document.getElementById(`dd_${maHocVien}`).value;
  try {
    const res = await api('/api/tv3/diem-danh', {
      method: 'POST',
      body: JSON.stringify({ maLich, maHocVien, trangThai }),
    });
    showToast(res.message, 'success', res.object);
  } catch (err) {
    showToast(err.message, 'danger', `SQL Code: ${err.code || ''}`);
  }
};

window.openBaoNghiModal = function (maLichGoc, codeLop) {
  const next = new Date(Date.now() + 10 * 86400000).toISOString().slice(0, 10);
  showModal(
    `Báo nghỉ &amp; xếp dạy bù (#${maLichGoc} - ${esc(codeLop)}) <span class="db-chip ms-2">tran_BaoNghiVaDayBu</span>`,
    `
      <div class="row g-3">
        <div class="col-12"><label class="form-label small fw-semibold">Lý do báo nghỉ *</label><input id="bnLyDo" class="form-control" value="Giảng viên đi công tác đột xuất" /></div>
        <div class="col-md-6"><label class="form-label small fw-semibold">Ngày dạy bù</label><input type="date" id="bnNgayBu" class="form-control" value="${next}" /></div>
        <div class="col-md-6"><label class="form-label small fw-semibold">Ca dạy bù</label><select id="bnCaBu" class="form-select"><option value="1">Ca 1</option><option value="2">Ca 2</option><option value="3">Ca 3</option><option value="4">Ca 4</option><option value="5">Ca 5</option><option value="6" selected>Ca 6</option></select></div>
        <div class="col-md-6"><label class="form-label small fw-semibold">Phòng dạy bù (mặc định giữ nguyên)</label><select id="bnPhongBu" class="form-select"><option value="">-- Giữ phòng cũ --</option>${state.meta.phongHoc.map((p) => `<option value="${p.MaPhong}">${esc(p.TenPhong)}</option>`).join('')}</select></div>
        <div class="col-md-6"><label class="form-label small fw-semibold">Giảng viên dạy bù</label><select id="bnGVBu" class="form-select"><option value="">-- Giữ GV cũ --</option>${state.meta.giangVien.map((g) => `<option value="${g.MaGiangVien}">${esc(g.HoTen)}</option>`).join('')}</select></div>
      </div>
    `,
    `<button class="btn btn-secondary" data-bs-dismiss="modal">Hủy</button>
     <button class="btn btn-warning" onclick="submitBaoNghi(${maLichGoc})"><i class="bi bi-arrow-repeat me-1"></i>Thực hiện Transaction</button>`
  );
};

window.submitBaoNghi = async function (maLichGoc) {
  try {
    const res = await api('/api/tv3/bao-nghi-day-bu', {
      method: 'POST',
      body: JSON.stringify({
        maLichGoc,
        lyDoNghi: document.getElementById('bnLyDo').value,
        ngayDayBu: document.getElementById('bnNgayBu').value,
        caDayBu: document.getElementById('bnCaBu').value,
        maPhongBu: document.getElementById('bnPhongBu').value || null,
        maGiangVienBu: document.getElementById('bnGVBu').value || null,
      }),
    });
    hideModal();
    showToast(res.message, 'success', res.object);
    loadTV3();
  } catch (err) {
    showToast(err.message, 'danger', `SQL Code: ${err.code || ''}`);
  }
};

/* ==================== TV4: ĐIỂM THI & CHỨNG CHỈ ==================== */
window.calcScorePreview = async function () {
  try {
    const qs = new URLSearchParams({
      cc: document.getElementById('calcCC').value,
      gk: document.getElementById('calcGK').value,
      ck: document.getElementById('calcCK').value,
    });
    const res = await api(`/api/tv4/tinh-diem-tb?${qs.toString()}`);
    const d = res.data;
    document.getElementById('calcScoreResult').textContent = `Điểm TB: ${d.DiemTrungBinh ?? '-'}  |  Xếp loại: ${d.XepLoai ?? '-'}`;
  } catch (err) {
    showToast(err.message, 'danger');
  }
};

async function loadTV4() {
  const filterSel = document.getElementById('tv4FilterClass');
  if (!filterSel.options.length) {
    filterSel.innerHTML = `<option value="">-- Tất cả các lớp --</option>` +
      state.meta.lopMo.map((l) => `<option value="${l.MaLop}">${esc(l.MaCodeLop)} - ${esc(l.TenLop)}</option>`).join('');
  }
  const maLop = filterSel.value;
  const tbody = document.getElementById('tv4TableBody');
  tbody.innerHTML = '<tr><td colspan="11" class="text-center py-4 text-muted">Đang tải dữ liệu...</td></tr>';

  try {
    const res = await api(`/api/tv4/bang-diem${maLop ? `?maLop=${maLop}` : ''}`);
    const canGrade = ['GiamDoc', 'GiaoVu', 'GiangVien'].includes(state.user.role);

    tbody.innerHTML = res.data
      .map((r) => {
        const tnBadge = r.KetQuaTotNghiep === 'Đã cấp chứng chỉ'
          ? 'bg-success'
          : r.KetQuaTotNghiep === 'Đủ điều kiện'
            ? 'bg-info text-dark'
            : r.KetQuaTotNghiep === 'Không đạt'
              ? 'bg-danger'
              : 'bg-secondary';
        return `
          <tr>
            <td><code>${esc(r.MaCodePhieu)}</code></td>
            <td><div class="fw-semibold">${esc(r.TenHocVien)}</div><div class="small text-muted">${esc(r.MaCodeHV)}</div></td>
            <td>${esc(r.MaCodeLop)}</td>
            <td class="text-center">${r.TyLeChuyenCan}%</td>
            <td class="text-center">${r.DiemChuyenCan ?? '-'}</td>
            <td class="text-center">${r.DiemGiuaKy ?? '-'}</td>
            <td class="text-center">${r.DiemCuoiKy ?? '-'}</td>
            <td class="text-center fw-bold text-primary">${r.DiemTrungBinh ?? '-'}</td>
            <td>${r.XepLoai ? `<span class="badge bg-light text-dark border">${esc(r.XepLoai)}</span>` : '-'}</td>
            <td>
              <span class="badge ${tnBadge}">${esc(r.KetQuaTotNghiep)}</span>
              ${r.SoChungChi ? `<div class="small font-monospace text-success mt-1">${esc(r.SoChungChi)}</div>` : ''}
            </td>
            <td class="text-end">
              ${canGrade ? `<button class="btn btn-sm btn-outline-primary" onclick="openNhapDiemModal(${r.MaPhieu}, '${esc(r.TenHocVien)}', '${r.DiemChuyenCan ?? ''}', '${r.DiemGiuaKy ?? ''}', '${r.DiemCuoiKy ?? ''}')">Nhập điểm</button>` : ''}
            </td>
          </tr>`;
      })
      .join('');
  } catch (err) {
    tbody.innerHTML = `<tr><td colspan="11" class="text-center text-danger py-4">${esc(err.message)}</td></tr>`;
  }
}

window.openNhapDiemModal = function (maPhieu, tenHV, cc, gk, ck) {
  showModal(
    `Nhập điểm — ${esc(tenHV)} <span class="db-chip ms-2">sp_NhapDiemThi + trg_TuDongXetTotNghiep</span>`,
    `
      <div class="row g-3">
        <div class="col-md-4"><label class="form-label small fw-semibold">Chuyên cần (bỏ trống = tự tính)</label><input type="number" step="0.1" min="0" max="10" id="ndCC" class="form-control" value="${cc}" /></div>
        <div class="col-md-4"><label class="form-label small fw-semibold">Giữa kỳ</label><input type="number" step="0.1" min="0" max="10" id="ndGK" class="form-control" value="${gk}" /></div>
        <div class="col-md-4"><label class="form-label small fw-semibold">Cuối kỳ</label><input type="number" step="0.1" min="0" max="10" id="ndCK" class="form-control" value="${ck}" /></div>
      </div>
    `,
    `<button class="btn btn-secondary" data-bs-dismiss="modal">Hủy</button>
     <button class="btn btn-primary" onclick="submitNhapDiem(${maPhieu})"><i class="bi bi-save me-1"></i>Lưu điểm</button>`
  );
};

window.submitNhapDiem = async function (maPhieu) {
  try {
    const res = await api('/api/tv4/nhap-diem', {
      method: 'POST',
      body: JSON.stringify({
        maPhieu,
        diemChuyenCan: document.getElementById('ndCC').value,
        diemGiuaKy: document.getElementById('ndGK').value,
        diemCuoiKy: document.getElementById('ndCK').value,
      }),
    });
    hideModal();
    showToast(res.message, 'success', res.object);
    loadTV4();
  } catch (err) {
    showToast(err.message, 'danger', `SQL Code: ${err.code || ''}`);
  }
};

window.issueCertificatesBatch = async function () {
  const maLop = document.getElementById('tv4FilterClass').value;
  if (!maLop) {
    showToast('Vui lòng chọn 1 lớp cụ thể ở ô lọc bên cạnh trước khi cấp chứng chỉ hàng loạt (gợi ý: TOEIC65-K01).', 'warning');
    return;
  }
  try {
    const res = await api('/api/tv4/cap-chung-chi', {
      method: 'POST',
      body: JSON.stringify({ maLop }),
    });
    showToast(res.message, 'success', res.object);
    loadTV4();
  } catch (err) {
    showToast(err.message, 'danger', `SQL Code: ${err.code || ''}`);
  }
};

/* ==================== TV5: LƯƠNG & THỐNG KÊ ==================== */
async function loadTV5() {
  await Promise.all([loadTV5Revenue(), loadTV5PassRate(), loadTV5Payroll()]);
}

window.loadTV5Revenue = async function () {
  const nam = document.getElementById('tv5YearInput').value || new Date().getFullYear();
  try {
    const res = await api(`/api/tv5/doanh-thu-thang?nam=${nam}`);
    const rows = res.data;

    document.getElementById('tv5RevenueBody').innerHTML = rows
      .map(
        (r) => `
        <tr>
          <td class="fw-semibold">Tháng ${r.Thang}/${r.Nam}</td>
          <td class="text-center">${r.SoPhieuDangKy}</td>
          <td class="text-end">${fmtMoney(r.TongPhaiThu)}</td>
          <td class="text-end text-success fw-semibold">${fmtMoney(r.TongDaThu)}</td>
          <td class="text-end text-danger">${fmtMoney(r.TongCongNo)}</td>
          <td class="text-end text-warning-emphasis">${fmtMoney(r.TongChiLuong)}</td>
          <td class="text-end fw-bold ${r.LoiNhuanTamTinh >= 0 ? 'text-primary' : 'text-danger'}">${fmtMoney(r.LoiNhuanTamTinh)}</td>
        </tr>`
      )
      .join('');

    const ctx = document.getElementById('revenueChart').getContext('2d');
    if (state.revenueChart) state.revenueChart.destroy();
    state.revenueChart = new Chart(ctx, {
      type: 'bar',
      data: {
        labels: rows.map((r) => `T${r.Thang}`),
        datasets: [
          {
            label: 'Đã thu học phí (VNĐ)',
            data: rows.map((r) => r.TongDaThu),
            backgroundColor: 'rgba(79, 70, 229, 0.8)',
            borderRadius: 6,
          },
          {
            label: 'Chi lương GV (VNĐ)',
            data: rows.map((r) => r.TongChiLuong),
            backgroundColor: 'rgba(245, 158, 11, 0.8)',
            borderRadius: 6,
          },
          {
            label: 'Lợi nhuận tạm tính',
            data: rows.map((r) => r.LoiNhuanTamTinh),
            type: 'line',
            borderColor: '#10b981',
            backgroundColor: '#10b981',
            tension: 0.3,
          },
        ],
      },
      options: {
        responsive: true,
        plugins: { legend: { position: 'top' } },
        scales: { y: { beginAtZero: true } },
      },
    });
  } catch (err) {
    showToast(err.message, 'danger');
  }
};

async function loadTV5PassRate() {
  try {
    const res = await api('/api/tv5/ty-le-dat-chuan');
    document.getElementById('tv5PassRateBody').innerHTML = res.data
      .map(
        (r) => `
        <tr>
          <td><code>${esc(r.MaCodeLop)}</code></td>
          <td>${esc(r.TenKhoaHoc)}</td>
          <td>${esc(r.TenGiangVien)}</td>
          <td class="text-center">${r.TongSoHocVien}</td>
          <td class="text-center">${r.SoDaCoDiem}</td>
          <td class="text-center text-success fw-semibold">${r.SoDatChuan}</td>
          <td class="text-center">${r.SoDaCapChungChi}</td>
          <td class="text-center"><span class="badge ${r.TyLeDatChuanPhanTram >= 70 ? 'bg-success' : 'bg-warning text-dark'}">${r.TyLeDatChuanPhanTram}%</span></td>
          <td class="text-center fw-bold">${r.DiemTrungBinhLop}</td>
        </tr>`
      )
      .join('');
  } catch (err) {
    document.getElementById('tv5PassRateBody').innerHTML = `<tr><td colspan="9" class="text-danger text-center">${esc(err.message)}</td></tr>`;
  }
}

async function loadTV5Payroll() {
  try {
    const res = await api('/api/tv5/bang-luong');
    document.getElementById('tv5PayrollBody').innerHTML = res.data
      .map(
        (r) => `
        <tr>
          <td><strong>${r.Thang}/${r.Nam}</strong></td>
          <td>${esc(r.TenGiangVien)}<div class="small text-muted">${esc(r.MaCodeGV)}</div></td>
          <td class="text-center">${r.SoBuoiDaDay}</td>
          <td class="text-end">${fmtMoney(r.DonGiaApDung)}</td>
          <td class="text-center">${r.HeSoThamNienApDung}</td>
          <td class="text-end">${fmtMoney(r.PhuCap)}</td>
          <td class="text-end">${fmtMoney(r.KhauTru)}</td>
          <td class="text-end fw-bold text-primary">${fmtMoney(r.TongLuong)}</td>
          <td><span class="badge ${r.TrangThai === 'Đã chi trả' ? 'bg-success' : r.TrangThai === 'Đã chốt' ? 'bg-info text-dark' : 'bg-secondary'}">${esc(r.TrangThai)}</span></td>
          <td class="text-end text-nowrap">
            <button class="btn btn-sm btn-outline-primary me-1" onclick="openEditSalary(${r.MaBangLuong}, ${r.PhuCap}, ${r.KhauTru}, '${esc(r.TrangThai)}')"><i class="bi bi-pencil"></i></button>
            <button class="btn btn-sm btn-outline-danger" onclick="deleteSalary(${r.MaBangLuong})"><i class="bi bi-trash"></i></button>
          </td>
        </tr>`
      )
      .join('');
  } catch (err) {
    document.getElementById('tv5PayrollBody').innerHTML = `<tr><td colspan="10" class="text-danger text-center">${esc(err.message)}</td></tr>`;
  }
}

window.previewLecturerSalary = async function () {
  const maGV = document.getElementById('calcGVSelect').value;
  const thang = document.getElementById('payMonth').value;
  const nam = document.getElementById('payYear').value;
  try {
    const res = await api(`/api/tv5/tinh-luong?maGiangVien=${maGV}&thang=${thang}&nam=${nam}`);
    const d = res.data;
    document.getElementById('calcGVResult').innerHTML = `
      <strong>${esc(d.HoTen)}</strong> (${thang}/${nam}):
      <strong>${d.SoBuoiDaDay}</strong> buổi × ${fmtMoney(d.DonGiaMotBuoi)} × ${d.HeSoThamNien}
      + Phụ cấp ${fmtMoney(d.PhuCapDuKien)}
      = <strong class="text-primary">${fmtMoney(d.TongLuongDuKien)}</strong>
    `;
  } catch (err) {
    showToast(err.message, 'danger');
  }
};

window.chotLuongThang = async function () {
  const thang = document.getElementById('payMonth').value;
  const nam = document.getElementById('payYear').value;
  try {
    const res = await api('/api/tv5/chot-luong', {
      method: 'POST',
      body: JSON.stringify({ thang, nam }),
    });
    showToast(res.message, 'success', res.object);
    loadTV5Payroll();
    loadTV5Revenue();
  } catch (err) {
    showToast(err.message, 'danger', `SQL Code: ${err.code || ''}`);
  }
};

window.openEditSalary = function (id, phuCap, khauTru, trangThai) {
  showModal(
    `Chỉnh sửa bảng lương #${id} <span class="db-chip ms-2">trg_GhiLogChinhSuaLuong</span>`,
    `
      <div class="row g-3">
        <div class="col-md-4"><label class="form-label small fw-semibold">Phụ cấp</label><input type="number" id="esPC" class="form-control" value="${phuCap}" min="0" /></div>
        <div class="col-md-4"><label class="form-label small fw-semibold">Khấu trừ</label><input type="number" id="esKT" class="form-control" value="${khauTru}" min="0" /></div>
        <div class="col-md-4"><label class="form-label small fw-semibold">Trạng thái</label><select id="esTT" class="form-select">${['Nháp', 'Đã chốt', 'Đã chi trả'].map((s) => `<option ${s === trangThai ? 'selected' : ''}>${s}</option>`).join('')}</select></div>
        <div class="col-12"><label class="form-label small fw-semibold">Ghi chú</label><input id="esNote" class="form-control" value="Điều chỉnh phụ cấp/khấu trừ từ giao diện Web" /></div>
      </div>
    `,
    `<button class="btn btn-secondary" data-bs-dismiss="modal">Hủy</button>
     <button class="btn btn-primary" onclick="submitEditSalary(${id})">Lưu &amp; Ghi log</button>`
  );
};

window.submitEditSalary = async function (id) {
  try {
    const res = await api(`/api/tv5/bang-luong/${id}`, {
      method: 'PUT',
      body: JSON.stringify({
        phuCap: document.getElementById('esPC').value,
        khauTru: document.getElementById('esKT').value,
        trangThai: document.getElementById('esTT').value,
        ghiChu: document.getElementById('esNote').value,
      }),
    });
    hideModal();
    showToast(res.message, 'success', res.object);
    loadTV5Payroll();
  } catch (err) {
    showToast(err.message, 'danger', `SQL Code: ${err.code || ''}`);
  }
};

window.deleteSalary = async function (id) {
  if (!confirm(`Thử xóa bảng lương #${id}? (Nếu Đã chốt/Đã chi trả, Trigger trg_GhiLogChinhSuaLuong sẽ chặn!)`)) return;
  try {
    const res = await api(`/api/tv5/bang-luong/${id}`, { method: 'DELETE' });
    showToast(res.message, 'success', res.object);
    loadTV5Payroll();
  } catch (err) {
    showToast(err.message, 'danger', `SQL Code: ${err.code || ''}`);
  }
};

/* ==================== AUDIT LOG ==================== */
async function loadAudit() {
  const tbody = document.getElementById('auditTableBody');
  try {
    const res = await api('/api/tv5/nhat-ky');
    tbody.innerHTML = res.data
      .map(
        (r) => `
        <tr>
          <td>#${r.MaLog}</td>
          <td class="text-nowrap">${new Date(r.ThoiGian).toLocaleString('vi-VN')}</td>
          <td><code>${esc(r.NguoiThucHien)}</code></td>
          <td><code>${esc(r.TenBang)}</code></td>
          <td><span class="badge ${r.HanhDong === 'TRANSACTION' ? 'bg-primary' : r.HanhDong === 'DELETE' ? 'bg-danger' : r.HanhDong === 'SECURITY' ? 'bg-warning text-dark' : 'bg-secondary'}">${esc(r.HanhDong)}</span></td>
          <td>${esc(r.MaBanGhi || '-')}</td>
          <td>${esc(r.NoiDung)}</td>
        </tr>`
      )
      .join('');
  } catch (err) {
    tbody.innerHTML = `<tr><td colspan="7" class="text-danger text-center">${esc(err.message)}</td></tr>`;
  }
}

/* ==================== BOOTSTRAP APP ==================== */
document.addEventListener('DOMContentLoaded', () => {
  state.modalInstance = new bootstrap.Modal(document.getElementById('appModal'));

  document.getElementById('loginForm').addEventListener('submit', handleLogin);
  document.getElementById('btnLogout').addEventListener('click', logout);
  document.getElementById('btnRefreshView').addEventListener('click', () => switchView(state.currentView));

  document.querySelectorAll('#sidebarNav .nav-item-btn').forEach((btn) => {
    btn.addEventListener('click', () => switchView(btn.dataset.view));
  });

  checkDbHealth();
  loadDemoAccounts();

  if (state.token && state.user) {
    api('/api/auth/me')
      .then((res) => {
        state.user = res.user;
        enterApp();
      })
      .catch(() => logout());
  }
});
