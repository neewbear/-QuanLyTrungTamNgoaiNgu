const jwt = require('jsonwebtoken');

function authenticate(req, res, next) {
  const header = req.headers.authorization || '';
  const token = header.startsWith('Bearer ') ? header.slice(7) : null;
  if (!token) return res.status(401).json({ message: 'Vui long dang nhap' });

  try {
    req.user = jwt.verify(token, process.env.JWT_SECRET);
    next();
  } catch {
    return res.status(401).json({ message: 'Token khong hop le hoac da het han' });
  }
}

function authorize(...roles) {
  return (req, res, next) => {
    if (!req.user || !roles.includes(req.user.vai_tro)) {
      return res.status(403).json({ message: 'Ban khong co quyen thuc hien thao tac nay' });
    }
    next();
  };
}

module.exports = { authenticate, authorize };
