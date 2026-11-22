/**
 * Kiem tra nhanh bo du lieu mau trong database/seed.sql.
 * Chay voi PGlite demo:
 *   $env:USE_PGLITE="true"; npm run check-seed
 * Hoac voi PostgreSQL that:
 *   npm run check-seed
 */
require('dotenv').config();
const db = require('../src/config/db');

// So luong toi thieu theo yeu cau de bai.
const EXPECTED = {
  NguoiDung: 262,
  MonHoc: 6,
  KhoaHoc: 6,
  PhongHoc: 8,
  GiaoVien: 10,
  HocVien: 250,
  LopHoc: 20,
  LichLop: 40,
  GhiDanh: 250,
  BuoiHoc: 400,
  DiemDanh: 5000,
  DauDiem: 18,
  Diem: 390,
  PhieuThu: 250,
  ThongBaoLop: 40
};

(async () => {
  let failed = 0;
  console.log('=== Kiem tra du lieu mau ===');
  console.log('Bang'.padEnd(16) + 'Thuc te'.padStart(10) + 'Toi thieu'.padStart(12) + '  Ket qua');

  for (const [table, minimum] of Object.entries(EXPECTED)) {
    const result = await db.query(`SELECT COUNT(*)::int AS n FROM "${table}"`);
    const actual = result.rows[0].n;
    const ok = actual >= minimum;
    if (!ok) failed++;
    console.log(
      table.padEnd(16) +
      String(actual).padStart(10) +
      String(minimum).padStart(12) +
      (ok ? '  OK' : '  THIEU')
    );
  }

  const attendance = await db.query(
    `SELECT COUNT(DISTINCT "TrangThai")::int AS n FROM "DiemDanh"`
  );
  const graded = await db.query(
    `SELECT COUNT(DISTINCT "LopHocId")::int AS n FROM "Diem"`
  );

  console.log('\n=== Kiem tra nghiep vu ===');
  console.log(`So trang thai diem danh: ${attendance.rows[0].n}/4`);
  console.log(`So lop da co diem:      ${graded.rows[0].n}/10`);
  if (attendance.rows[0].n < 4) failed++;
  if (graded.rows[0].n < 10) failed++;

  await db.pool.end();

  if (failed) {
    console.error(`\nThat bai: ${failed} muc chua dat.`);
    process.exit(1);
  }
  console.log('\nDu lieu mau dat yeu cau.');
})().catch(async (err) => {
  console.error('Kiem tra du lieu mau that bai:', err.message);
  try {
    await db.pool.end();
  } catch (_) {
    // ignore
  }
  process.exit(1);
});
