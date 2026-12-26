const router = require('express').Router();
const bcrypt = require('bcrypt');
const jwt = require('jsonwebtoken');
const db = require('../config/db');
const config = require('../config/env');
const asyncHandler = require('../utils/asyncHandler');
const { authenticate } = require('../middleware/auth');
const {
  loginRateLimit,
  recordFailedLogin,
  clearLoginAttempts
} = require('../middleware/loginRateLimit');

const USER_QUERY = `
  SELECT nd."NguoiDungId" AS id,
         nd."TenDangNhap" AS ten_dang_nhap,
         nd."MatKhau" AS mat_khau,
         nd."Email" AS email,
         nd."VaiTro" AS vai_tro,
         nd."TrangThai" AS trang_thai,
         COALESCE(nd."HoTen", gv."HoTen", hv."HoTen", nd."TenDangNhap") AS ho_ten,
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

router.post('/dang-nhap', loginRateLimit, asyncHandler(async (req, res) => {
  const tenDangNhap = req.body.ten_dang_nhap || req.body.email;
  const matKhau = req.body.mat_khau;
  if (!tenDangNhap || !matKhau) {
    return res.status(400).json({ message: 'Nhập tên đăng nhập và mật khẩu' });
  }

  const result = await db.query(USER_QUERY, [tenDangNhap]);
  const user = result.rows[0];
  if (!user || !user.trang_thai || !(await verifyPassword(matKhau, user.mat_khau))) {
    recordFailedLogin(req);
    return res.status(401).json({ message: 'Tên đăng nhập hoặc mật khẩu không đúng' });
  }

  clearLoginAttempts(req);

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
    config.jwtSecret,
    { expiresIn: config.jwtExpiresIn }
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

// Dang ky tai khoan hoc vien tu app Client
router.post('/dang-ky', asyncHandler(async (req, res) => {
  const tenDangNhap = (req.body.ten_dang_nhap || '').trim();
  const matKhau = req.body.mat_khau || '';
  const hoTen = (req.body.ho_ten || '').trim();
  const email = (req.body.email || '').trim() || null;
  const soDienThoai = (req.body.so_dien_thoai || '').trim() || null;
  const ngaySinh = req.body.ngay_sinh || null;

  if (tenDangNhap.length < 4 || tenDangNhap.length > 50) {
    return res.status(400).json({ message: 'Ten dang nhap phai tu 4 den 50 ky tu' });
  }
  if (matKhau.length < 6) {
    return res.status(400).json({ message: 'Mat khau phai it nhat 6 ky tu' });
  }
  if (!hoTen) {
    return res.status(400).json({ message: 'Vui long nhap ho ten' });
  }

  const existed = await db.query(
    `SELECT 1 FROM "NguoiDung"
     WHERE "TenDangNhap"=$1 OR ($2::text IS NOT NULL AND "Email"=$2)
     LIMIT 1`,
    [tenDangNhap, email]
  );
  if (existed.rowCount) {
    return res.status(409).json({ message: 'Ten dang nhap hoac email da ton tai' });
  }

  const hash = await bcrypt.hash(matKhau, 10);
  const client = await db.connect();
  try {
    await client.query('BEGIN');
    const user = await client.query(`
      INSERT INTO "NguoiDung"("TenDangNhap","MatKhau","Email","VaiTro","HoTen","TrangThai")
      VALUES($1,$2,$3,'HOC_VIEN',$4,TRUE)
      RETURNING "NguoiDungId" AS id, "TenDangNhap" AS ten_dang_nhap,
                "Email" AS email, "VaiTro" AS vai_tro`,
    [tenDangNhap, hash, email, hoTen]);
    const userId = user.rows[0].id;

    const hv = await client.query(`
      INSERT INTO "HocVien"("NguoiDungId","HoTen","NgaySinh","SoDienThoai")
      VALUES($1,$2,$3,$4)
      RETURNING "HocVienId" AS id`,
    [userId, hoTen, ngaySinh, soDienThoai]);

    await client.query('COMMIT');

    const token = jwt.sign(
      {
        id: userId,
        ten_dang_nhap: tenDangNhap,
        vai_tro: 'HOC_VIEN',
        ho_ten: hoTen
      },
      config.jwtSecret,
      { expiresIn: config.jwtExpiresIn }
    );

    res.status(201).json({
      message: 'Dang ky thanh cong',
      token,
      user: {
        id: userId,
        ten_dang_nhap: tenDangNhap,
        ho_ten: hoTen,
        email,
        vai_tro: 'HOC_VIEN',
        giao_vien_id: null,
        hoc_vien_id: hv.rows[0].id
      }
    });
  } catch (err) {
    await client.query('ROLLBACK');
    if (err.code === '23505') {
      return res.status(409).json({ message: 'Ten dang nhap hoac email da ton tai' });
    }
    throw err;
  } finally {
    client.release();
  }
}));

router.get('/me', authenticate, asyncHandler(async (req, res) => {
  const result = await db.query(USER_QUERY, [req.user.ten_dang_nhap]);
  const user = result.rows[0];
  if (!user) return res.status(404).json({ message: 'Không tìm thấy tài khoản' });
  delete user.mat_khau;
  res.json(user);
}));

router.post('/doi-mat-khau', authenticate, asyncHandler(async (req, res) => {
  const matKhauCu = req.body.mat_khau_cu || '';
  const matKhauMoi = req.body.mat_khau_moi || '';

  if (!matKhauCu || !matKhauMoi) {
    return res.status(400).json({ message: 'Nhập mật khẩu cũ và mật khẩu mới' });
  }
  if (matKhauMoi.length < 8) {
    return res.status(400).json({ message: 'Mật khẩu mới phải có ít nhất 8 ký tự' });
  }
  if (matKhauMoi === matKhauCu) {
    return res.status(400).json({ message: 'Mật khẩu mới phải khác mật khẩu cũ' });
  }

  const result = await db.query(
    'SELECT "MatKhau" AS mat_khau FROM "NguoiDung" WHERE "NguoiDungId" = $1',
    [req.user.id]
  );
  const user = result.rows[0];
  if (!user) return res.status(404).json({ message: 'Không tìm thấy tài khoản' });
  if (!(await verifyPassword(matKhauCu, user.mat_khau))) {
    return res.status(401).json({ message: 'Mật khẩu cũ không đúng' });
  }

  const hash = await bcrypt.hash(matKhauMoi, 10);
  await db.query(
    'UPDATE "NguoiDung" SET "MatKhau" = $1 WHERE "NguoiDungId" = $2',
    [hash, req.user.id]
  );

  res.json({ message: 'Đổi mật khẩu thành công' });
}));

module.exports = router;
