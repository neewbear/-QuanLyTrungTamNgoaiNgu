require('dotenv').config();
const bcrypt = require('bcrypt');
const db = require('../src/config/db');

async function upsertUser(client, { ten_dang_nhap, mat_khau, email, vai_tro }) {
  const hash = await bcrypt.hash(mat_khau, 10);
  const r = await client.query(`
    INSERT INTO "NguoiDung"("TenDangNhap","MatKhau","Email","VaiTro","TrangThai")
    VALUES($1,$2,$3,$4,TRUE)
    ON CONFLICT ("TenDangNhap") DO UPDATE
    SET "MatKhau" = EXCLUDED."MatKhau",
        "Email" = COALESCE(EXCLUDED."Email", "NguoiDung"."Email"),
        "VaiTro" = EXCLUDED."VaiTro",
        "TrangThai" = TRUE
    RETURNING "NguoiDungId" AS id`,
  [ten_dang_nhap, hash, email || null, vai_tro]);
  return r.rows[0].id;
}

async function main() {
  const client = await db.connect();
  try {
    await client.query('BEGIN');

    const adminId = await upsertUser(client, {
      ten_dang_nhap: 'admin', mat_khau: 'Admin@123',
      email: 'admin@trungtam.local', vai_tro: 'ADMIN'
    });

    const gvUserId = await upsertUser(client, {
      ten_dang_nhap: 'giaovien01', mat_khau: 'GiaoVien@123',
      email: 'giaovien01@trungtam.local', vai_tro: 'GIAO_VIEN'
    });
    const gv = await client.query(`
      INSERT INTO "GiaoVien"("NguoiDungId","HoTen","ChuyenMon","ThuLaoMoiTiet")
      VALUES($1,'Nguyễn Văn Giáo','Tiếng Anh',180000)
      ON CONFLICT ("NguoiDungId") DO UPDATE
      SET "HoTen"=EXCLUDED."HoTen", "ChuyenMon"=EXCLUDED."ChuyenMon",
          "ThuLaoMoiTiet"=EXCLUDED."ThuLaoMoiTiet"
      RETURNING "GiaoVienId" AS id`, [gvUserId]);

    const parentId = await upsertUser(client, {
      ten_dang_nhap: 'phuhuynh1', mat_khau: 'PhuHuynh@123',
      email: 'phuhuynh1@trungtam.local', vai_tro: 'PHU_HUYNH'
    });

    const hvUserId = await upsertUser(client, {
      ten_dang_nhap: 'hocvien001', mat_khau: 'HocVien@123',
      email: 'hocvien001@trungtam.local', vai_tro: 'HOC_VIEN'
    });
    const hv = await client.query(`
      INSERT INTO "HocVien"("NguoiDungId","HoTen","NgaySinh","SoDienThoai","PhuHuynhNguoiDungId")
      VALUES($1,'Trần Thị Học Viên','2005-05-15','0901234567',$2)
      ON CONFLICT ("NguoiDungId") DO UPDATE
      SET "HoTen"=EXCLUDED."HoTen", "NgaySinh"=EXCLUDED."NgaySinh",
          "SoDienThoai"=EXCLUDED."SoDienThoai",
          "PhuHuynhNguoiDungId"=EXCLUDED."PhuHuynhNguoiDungId"
      RETURNING "HocVienId" AS id`, [hvUserId, parentId]);

    await client.query('COMMIT');
    console.log('Đã tạo/cập nhật tài khoản demo:');
    console.log('  ADMIN     : admin / Admin@123');
    console.log('  GIÁO VIÊN : giaovien01 / GiaoVien@123  (GiaoVienId=' + gv.rows[0].id + ')');
    console.log('  HỌC VIÊN  : hocvien001 / HocVien@123    (HocVienId=' + hv.rows[0].id + ')');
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
