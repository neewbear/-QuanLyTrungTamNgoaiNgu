require('dotenv').config();
const bcrypt = require('bcrypt');
const db = require('../src/config/db');

(async () => {
  const email = process.env.ADMIN_EMAIL || 'admin@trungtam.local';
  const password = process.env.ADMIN_PASSWORD || 'Admin@123';
  const hash = await bcrypt.hash(password, 10);
  await db.query(`
    INSERT INTO nguoi_dung(ho_ten,email,mat_khau_hash,vai_tro)
    VALUES($1,$2,$3,'ADMIN')
    ON CONFLICT(email) DO UPDATE
    SET mat_khau_hash=EXCLUDED.mat_khau_hash, trang_thai=TRUE
  `, ['Quan tri vien', email, hash]);
  console.log(`Da tao/cap nhat admin: ${email}`);
  await db.pool?.end?.();
  process.exit(0);
})().catch(err => {
  console.error(err);
  process.exit(1);
});
