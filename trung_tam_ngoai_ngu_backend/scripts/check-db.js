require('dotenv').config();
const db = require('../src/config/db');

const TABLES = [
  'NguoiDung', 'MonHoc', 'KhoaHoc', 'PhongHoc', 'GiaoVien', 'HocVien',
  'LopHoc', 'LichLop', 'GhiDanh', 'BuoiHoc', 'DiemDanh', 'DauDiem',
  'Diem', 'PhieuThu', 'ThongBaoLop'
];

async function main() {
  console.log('=== Kiem tra ket noi / du lieu that ===');
  const now = await db.query('SELECT current_database() AS db, current_user AS usr, now() AS now');
  console.log(now.rows[0]);

  console.log('\n=== So luong bang ===');
  for (const table of TABLES) {
    try {
      const r = await db.query(`SELECT COUNT(*)::int AS n FROM "${table}"`);
      console.log(`${table.padEnd(14)} ${r.rows[0].n}`);
    } catch (err) {
      console.log(`${table.padEnd(14)} LOI: ${err.message}`);
    }
  }

  console.log('\n=== Vai tro ===');
  const roles = await db.query(`
    SELECT "VaiTro", COUNT(*)::int AS so_luong
    FROM "NguoiDung" GROUP BY "VaiTro" ORDER BY "VaiTro"`);
  console.table(roles.rows);

  console.log('\n=== Dinh dang mat khau ===');
  const pw = await db.query(`
    SELECT COUNT(*)::int AS tong,
           COUNT(*) FILTER (WHERE "MatKhau" LIKE '$2%')::int AS bcrypt,
           COUNT(*) FILTER (WHERE "MatKhau" NOT LIKE '$2%')::int AS plain_text
    FROM "NguoiDung"`);
  console.log(pw.rows[0]);

  console.log('\n=== Tai khoan mau (neu co) ===');
  const demo = await db.query(`
    SELECT "NguoiDungId", "TenDangNhap", "VaiTro", "TrangThai",
           LEFT("MatKhau", 7) AS mat_khau_prefix
    FROM "NguoiDung"
    WHERE "TenDangNhap" IN ('admin','giaovien01','giaovien1','hocvien001','hocvien1','phuhuynh1')
    ORDER BY "TenDangNhap"`);
  console.table(demo.rows);

  console.log('\n=== Thu trong tuan (LichLop) ===');
  const days = await db.query(`
    SELECT MIN("ThuTrongTuan")::int AS min_thu, MAX("ThuTrongTuan")::int AS max_thu
    FROM "LichLop"`);
  console.log(days.rows[0]);

  console.log('\n=== Trang thai lop / ghi danh / buoi hoc ===');
  const status = await db.query(`
    SELECT 'LopHoc' AS bang, "TrangThai", COUNT(*)::int AS n FROM "LopHoc" GROUP BY "TrangThai"
    UNION ALL
    SELECT 'GhiDanh', "TrangThai", COUNT(*)::int FROM "GhiDanh" GROUP BY "TrangThai"
    UNION ALL
    SELECT 'BuoiHoc', "TrangThai", COUNT(*)::int FROM "BuoiHoc" GROUP BY "TrangThai"
    UNION ALL
    SELECT 'DiemDanh', "TrangThai", COUNT(*)::int FROM "DiemDanh" GROUP BY "TrangThai"
    ORDER BY 1, 2`);
  console.table(status.rows);

  await db.pool.end();
}

main().catch((err) => {
  console.error('Kiem tra that bai:', err.message);
  process.exit(1);
});
