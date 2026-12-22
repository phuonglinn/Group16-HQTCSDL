const sql = require('mssql');

const pools = new Map();

function buildBaseConfig() {
  return {
    server: process.env.DB_SERVER || 'localhost',
    port: Number(process.env.DB_PORT || 1433),
    database: process.env.DB_NAME || 'QuanLyTrungTamNgoaiNgu',
    options: {
      encrypt: String(process.env.DB_ENCRYPT || 'false').toLowerCase() === 'true',
      trustServerCertificate: String(process.env.DB_TRUST_SERVER_CERTIFICATE || 'true').toLowerCase() !== 'false',
      enableArithAbort: true,
    },
    pool: {
      max: 10,
      min: 0,
      idleTimeoutMillis: 30000,
    },
  };
}

function getCredentialsForRole(roleName) {
  const useRoleLogins = String(process.env.DB_USE_ROLE_LOGINS || 'true').toLowerCase() === 'true';

  if (useRoleLogins && roleName) {
    const map = {
      GiamDoc: {
        user: process.env.DB_USER_GIAMDOC || 'login_GiamDoc',
        password: process.env.DB_PASS_GIAMDOC || 'G16_GiamDoc@2026',
      },
      GiaoVu: {
        user: process.env.DB_USER_GIAOVU || 'login_GiaoVu',
        password: process.env.DB_PASS_GIAOVU || 'G16_GiaoVu@2026',
      },
      GiangVien: {
        user: process.env.DB_USER_GIANGVIEN || 'login_GiangVien',
        password: process.env.DB_PASS_GIANGVIEN || 'G16_GiangVien@2026',
      },
      KeToan: {
        user: process.env.DB_USER_KETOAN || 'login_KeToan',
        password: process.env.DB_PASS_KETOAN || 'G16_KeToan@2026',
      },
      HocVien: {
        user: process.env.DB_USER_HOCVIEN || 'login_HocVien',
        password: process.env.DB_PASS_HOCVIEN || 'G16_HocVien@2026',
      },
    };
    if (map[roleName]) {
      return map[roleName];
    }
  }

  return {
    user: process.env.DB_USER || 'sa',
    password: process.env.DB_PASSWORD || '',
  };
}

/**
 * Lấy connection pool SQL Server tương ứng với vai trò người dùng.
 * Nếu role login chưa bật hoặc chưa cấu hình sẽ fallback về tài khoản DB chính.
 */
async function getPool(roleName = null) {
  const key = roleName && String(process.env.DB_USE_ROLE_LOGINS || 'true').toLowerCase() === 'true'
    ? `role:${roleName}`
    : 'default';

  if (pools.has(key)) {
    const existing = pools.get(key);
    if (existing.connected) return existing;
    pools.delete(key);
  }

  const creds = getCredentialsForRole(roleName);
  const config = {
    ...buildBaseConfig(),
    user: creds.user,
    password: creds.password,
  };

  try {
    const pool = await new sql.ConnectionPool(config).connect();
    pools.set(key, pool);
    return pool;
  } catch (err) {
    // Thông báo lỗi rõ ràng thay vì crash server
    console.error(`[DB] Lỗi kết nối SQL Server (${key} / user=${creds.user}):`, err.message);
    throw err;
  }
}

/**
 * Chuẩn hóa lỗi SQL Server (Trigger, THROW, CHECK, FK, UNIQUE, RBAC) thành thông điệp tiếng Việt.
 */
function formatSqlError(err) {
  const num = err?.number || err?.originalError?.info?.number;
  const rawMessage = err?.originalError?.info?.message || err?.message || 'Lỗi cơ sở dữ liệu không xác định.';

  // Lỗi từ THROW nghiệp vụ / Trigger tự định nghĩa (50000 - 59999)
  if (num >= 50000 && num <= 59999) {
    return { status: 400, code: num, message: rawMessage };
  }

  switch (num) {
    case 229:
    case 230:
    case 262:
      return {
        status: 403,
        code: num,
        message: `Từ chối quyền từ SQL Server (RBAC): ${rawMessage}`,
      };
    case 2627:
    case 2601:
      return {
        status: 409,
        code: num,
        message: `Dữ liệu bị trùng lặp (vi phạm ràng buộc UNIQUE): ${rawMessage}`,
      };
    case 547:
      return {
        status: 400,
        code: num,
        message: `Vi phạm ràng buộc khóa ngoại / CHECK dữ liệu: ${rawMessage}`,
      };
    case 515:
      return {
        status: 400,
        code: num,
        message: 'Thiếu trường dữ liệu bắt buộc (NOT NULL).',
      };
    case 8152:
    case 2628:
      return {
        status: 400,
        code: num,
        message: 'Dữ liệu nhập vào quá dài so với kích thước cột cho phép.',
      };
    default:
      if (err?.code === 'ESOCKET' || err?.code === 'ELOGIN' || err?.code === 'ECONNREFUSED') {
        return {
          status: 503,
          code: err.code,
          message: `Không kết nối được SQL Server (${process.env.DB_SERVER || 'localhost'}:${process.env.DB_PORT || 1433}/${process.env.DB_NAME || 'QuanLyTrungTamNgoaiNgu'}). Kiểm tra file .env và dịch vụ SQL Server.`,
        };
      }
      return {
        status: 500,
        code: num || 'SQL_ERROR',
        message: rawMessage,
      };
  }
}

async function closeAllPools() {
  for (const [, pool] of pools.entries()) {
    try {
      await pool.close();
    } catch (_) {
      // Bỏ qua lỗi khi đóng pool
    }
  }
  pools.clear();
}

module.exports = {
  sql,
  getPool,
  formatSqlError,
  closeAllPools,
};
