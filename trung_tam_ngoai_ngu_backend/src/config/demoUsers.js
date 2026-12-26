const bcrypt = require('bcrypt');

async function upsertUser(client, { ten_dang_nhap, mat_khau, email, vai_tro, ho_ten }) {
  const hash = await bcrypt.hash(mat_khau, 10);
  const r = await client.query(`
    INSERT INTO "NguoiDung"("TenDangNhap","MatKhau","Email","VaiTro","HoTen","TrangThai")
    VALUES($1,$2,$3,$4,$5,TRUE)
    ON CONFLICT ("TenDangNhap") DO UPDATE
    SET "MatKhau" = EXCLUDED."MatKhau",
        "Email" = COALESCE(EXCLUDED."Email", "NguoiDung"."Email"),
        "VaiTro" = EXCLUDED."VaiTro",
        "HoTen" = COALESCE(EXCLUDED."HoTen", "NguoiDung"."HoTen"),
        "TrangThai" = TRUE
    RETURNING "NguoiDungId" AS id`,
  [ten_dang_nhap, hash, email || null, vai_tro, ho_ten || null]);
  return r.rows[0].id;
}

/**
 * Tạo/cập nhật 4 tài khoản demo trên một kết nối đã mở.
 * Dùng chung cho script create-demo-users và chế độ PGlite tự chứa.
 */
async function seedDemoUsers(client) {
  const adminId = await upsertUser(client, {
    ten_dang_nhap: 'admin', mat_khau: 'Admin@123',
    email: 'admin@saola.edu.vn', vai_tro: 'ADMIN', ho_ten: 'Nguyễn Quốc Việt'
  });

  const gvUserId = await upsertUser(client, {
    ten_dang_nhap: 'giaovien01', mat_khau: 'GiaoVien@123',
    email: 'thuha.nguyen@saola.edu.vn', vai_tro: 'GIAO_VIEN', ho_ten: 'Nguyễn Thị Thu Hà'
  });
  const gv = await client.query(`
    INSERT INTO "GiaoVien"("NguoiDungId","HoTen","ChuyenMon","ThuLaoMoiTiet")
    VALUES($1,'Nguyễn Thị Thu Hà','Tiếng Anh',180000)
    ON CONFLICT ("NguoiDungId") DO UPDATE
    SET "HoTen"=EXCLUDED."HoTen", "ChuyenMon"=EXCLUDED."ChuyenMon",
        "ThuLaoMoiTiet"=EXCLUDED."ThuLaoMoiTiet"
    RETURNING "GiaoVienId" AS id`, [gvUserId]);

  const parentId = await upsertUser(client, {
    ten_dang_nhap: 'phuhuynh1', mat_khau: 'PhuHuynh@123',
    email: 'hongnhung.nguyen@saola.edu.vn', vai_tro: 'PHU_HUYNH', ho_ten: 'Nguyễn Thị Hồng Nhung'
  });

  const hvUserId = await upsertUser(client, {
    ten_dang_nhap: 'hocvien001', mat_khau: 'HocVien@123',
    email: 'minhanh.nguyen@saola.edu.vn', vai_tro: 'HOC_VIEN', ho_ten: 'Nguyễn Minh Anh'
  });
  const hv = await client.query(`
    INSERT INTO "HocVien"("NguoiDungId","HoTen","NgaySinh","SoDienThoai","PhuHuynhNguoiDungId")
    VALUES($1,'Nguyễn Minh Anh','2006-03-18','0935128467',$2)
    ON CONFLICT ("NguoiDungId") DO UPDATE
    SET "HoTen"=EXCLUDED."HoTen", "NgaySinh"=EXCLUDED."NgaySinh",
        "SoDienThoai"=EXCLUDED."SoDienThoai",
        "PhuHuynhNguoiDungId"=EXCLUDED."PhuHuynhNguoiDungId"
    RETURNING "HocVienId" AS id`, [hvUserId, parentId]);
  await client.query(
    'UPDATE "NguoiDung" SET "HoTen"=$1, "Email"=$2 WHERE "NguoiDungId"=$3',
    ['Nguyễn Minh Anh', 'minhanh.nguyen@saola.edu.vn', hvUserId]
  );

  return {
    adminId,
    giaoVienId: gv.rows[0].id,
    hocVienId: hv.rows[0].id,
    phuHuynhId: parentId
  };
}

module.exports = { seedDemoUsers };
