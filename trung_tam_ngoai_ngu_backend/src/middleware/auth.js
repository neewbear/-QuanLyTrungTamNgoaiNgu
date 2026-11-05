const jwt = require('jsonwebtoken');
const config = require('../config/env');

// DB dùng các vai trò: ADMIN, GIAO_VIEN, HOC_VIEN, PHU_HUYNH.
// Các route cũ có thể còn gọi STAFF/TEACHER/STUDENT/PARENT, nên map tương thích.
const ROLE_ALIASES = {
  ADMIN: 'ADMIN',
  STAFF: 'ADMIN',
  TEACHER: 'GIAO_VIEN',
  GIAO_VIEN: 'GIAO_VIEN',
  STUDENT: 'HOC_VIEN',
  HOC_VIEN: 'HOC_VIEN',
  PARENT: 'PHU_HUYNH',
  PHU_HUYNH: 'PHU_HUYNH'
};

function authenticate(req, res, next) {
  const header = req.headers.authorization || '';
  const token = header.startsWith('Bearer ') ? header.slice(7) : null;
  if (!token) return res.status(401).json({ message: 'Vui lòng đăng nhập' });

  try {
    req.user = jwt.verify(token, config.jwtSecret);
    next();
  } catch {
    return res.status(401).json({ message: 'Token không hợp lệ hoặc đã hết hạn' });
  }
}

function authorize(...roles) {
  const allowed = roles.map(r => ROLE_ALIASES[r] || r);
  return (req, res, next) => {
    if (!req.user || !allowed.includes(req.user.vai_tro)) {
      return res.status(403).json({ message: 'Bạn không có quyền thực hiện thao tác này' });
    }
    next();
  };
}

function isAdmin(user) {
  return user && user.vai_tro === 'ADMIN';
}

function isTeacher(user) {
  return user && ['ADMIN', 'GIAO_VIEN'].includes(user.vai_tro);
}

module.exports = { authenticate, authorize, isAdmin, isTeacher, ROLE_ALIASES };
