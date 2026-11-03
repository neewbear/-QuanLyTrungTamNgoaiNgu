const router = require('express').Router();
const bcrypt = require('bcrypt');
const jwt = require('jsonwebtoken');
const db = require('../config/db');
const asyncHandler = require('../utils/asyncHandler');

router.post('/dang-nhap', asyncHandler(async (req, res) => {
  const { email, mat_khau } = req.body;
  if (!email || !mat_khau) return res.status(400).json({ message: 'Nhap email va mat khau' });

  const result = await db.query(
    'SELECT id, ho_ten, email, mat_khau_hash, vai_tro, trang_thai FROM nguoi_dung WHERE email=$1',
    [email]
  );
  const user = result.rows[0];
  if (!user || !user.trang_thai || !(await bcrypt.compare(mat_khau, user.mat_khau_hash))) {
    return res.status(401).json({ message: 'Email hoac mat khau khong dung' });
  }

  const token = jwt.sign(
    { id: user.id, email: user.email, ho_ten: user.ho_ten, vai_tro: user.vai_tro },
    process.env.JWT_SECRET,
    { expiresIn: process.env.JWT_EXPIRES_IN || '8h' }
  );

  res.json({
    message: 'Dang nhap thanh cong',
    token,
    user: { id: user.id, ho_ten: user.ho_ten, email: user.email, vai_tro: user.vai_tro }
  });
}));

module.exports = router;
