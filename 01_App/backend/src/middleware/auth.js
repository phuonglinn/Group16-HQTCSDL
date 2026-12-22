const jwt = require('jsonwebtoken');

const JWT_SECRET = process.env.JWT_SECRET || 'Group16_HQTCSDL_TLU_K66_SuperSecretKey_2026';

function authenticateToken(req, res, next) {
  const authHeader = req.headers.authorization || '';
  const token = authHeader.startsWith('Bearer ') ? authHeader.slice(7) : null;

  if (!token) {
    return res.status(401).json({
      success: false,
      message: 'Vui lòng đăng nhập để sử dụng chức năng này.',
    });
  }

  try {
    const decoded = jwt.verify(token, JWT_SECRET);
    req.user = decoded;
    return next();
  } catch (err) {
    return res.status(401).json({
      success: false,
      message: 'Phiên đăng nhập đã hết hạn hoặc không hợp lệ.',
    });
  }
}

function requireRoles(...allowedRoles) {
  return (req, res, next) => {
    if (!req.user) {
      return res.status(401).json({ success: false, message: 'Chưa xác thực người dùng.' });
    }
    if (!allowedRoles.includes(req.user.role)) {
      return res.status(403).json({
        success: false,
        message: `Vai trò "${req.user.role}" không có quyền thực hiện thao tác này. Chỉ cho phép: ${allowedRoles.join(', ')}.`,
      });
    }
    return next();
  };
}

module.exports = {
  JWT_SECRET,
  authenticateToken,
  requireRoles,
};
