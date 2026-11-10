const router = require('express').Router();
const bcrypt = require('bcrypt');
const jwt = require('jsonwebtoken');
const db = require('../config/db');
const asyncHandler = require('../utils/asyncHandler');
const { authenticate } = require('../middleware/auth');

const USER_QUERY = `
  SELECT nd."NguoiDungId" AS id,
         nd."TenDangNhap" AS ten_dang_nhap,
         nd."MatKhau" AS mat_khau,
         nd."Email" AS email,
         nd."VaiTro" AS vai_tro,
         nd."TrangThai" AS trang_thai,
         COALESCE(gv."HoTen", hv."HoTen", nd."TenDangNhap") AS ho_ten,
         gv."GiaoVienId" AS giao_vien_id,
         hv."HocVienId" AS hoc_vien_id
  FROM "NguoiDung" nd
  LEFT JOIN "GiaoVien" gv ON gv."NguoiDungId" = nd."NguoiDungId"
  LEFT JOIN "HocVien" hv ON hv."NguoiDungId" = nd."NguoiDungId"
  WHERE nd."TenDangNhap" = $1 OR nd."Email" = $1
  LIMIT 1`;

async function verifyPassword(plain, stored) {
  if (!stored) return false;
  if (/^\$2[aby]\$/.test(stored)) return bcrypt.compare(plain, stored);
  // Dữ liệu cũ có thể đang lưu mật khẩu dạng văn bản. Nếu khớp, nâng cấp sang bcrypt.
  if (stored === plain) return true;
  return false;
}

router.post('/dang-nhap', asyncHandler(async (req, res) => {
  const tenDangNhap = req.body.ten_dang_nhap || req.body.email;
  const matKhau = req.body.mat_khau;
  if (!tenDangNhap || !matKhau) {
    return res.status(400).json({ message: 'Nhập tên đăng nhập và mật khẩu' });
  }

  const result = await db.query(USER_QUERY, [tenDangNhap]);
  const user = result.rows[0];
  if (!user || !user.trang_thai || !(await verifyPassword(matKhau, user.mat_khau))) {
    return res.status(401).json({ message: 'Tên đăng nhập hoặc mật khẩu không đúng' });
  }

  // Nếu mật khẩu cũ là văn bản, tự động băm lại bằng bcrypt.
  if (!/^\$2[aby]\$/.test(user.mat_khau || '')) {
    const hash = await bcrypt.hash(matKhau, 10);
    await db.query('UPDATE "NguoiDung" SET "MatKhau"=$1 WHERE "NguoiDungId"=$2', [hash, user.id]);
  }

  const token = jwt.sign(
    {
      id: user.id,
      ten_dang_nhap: user.ten_dang_nhap,
      vai_tro: user.vai_tro,
      ho_ten: user.ho_ten
    },
    process.env.JWT_SECRET,
    { expiresIn: process.env.JWT_EXPIRES_IN || '8h' }
  );

  res.json({
    message: 'Đăng nhập thành công',
    token,
    user: {
      id: user.id,
      ten_dang_nhap: user.ten_dang_nhap,
      ho_ten: user.ho_ten,
      email: user.email,
      vai_tro: user.vai_tro,
      giao_vien_id: user.giao_vien_id,
      hoc_vien_id: user.hoc_vien_id
    }
  });
}));

router.get('/me', authenticate, asyncHandler(async (req, res) => {
  const result = await db.query(USER_QUERY, [req.user.ten_dang_nhap]);
  const user = result.rows[0];
  if (!user) return res.status(404).json({ message: 'Không tìm thấy tài khoản' });
  delete user.mat_khau;
  res.json(user);
}));

module.exports = router;
