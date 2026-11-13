require('dotenv').config();
const db = require('../src/config/db');
const { seedDemoUsers } = require('../src/config/demoUsers');

async function main() {
  const client = await db.connect();
  try {
    await client.query('BEGIN');
    const ids = await seedDemoUsers(client);
    await client.query('COMMIT');
    console.log('Đã tạo/cập nhật tài khoản demo:');
    console.log('  ADMIN     : admin / Admin@123');
    console.log('  GIÁO VIÊN : giaovien01 / GiaoVien@123  (GiaoVienId=' + ids.giaoVienId + ')');
    console.log('  HỌC VIÊN  : hocvien001 / HocVien@123    (HocVienId=' + ids.hocVienId + ')');
    console.log('  PHỤ HUYNH : phuhuynh1 / PhuHuynh@123');
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
    await db.pool.end();
  }
}

main().catch(err => {
  console.error(err);
  process.exit(1);
});
