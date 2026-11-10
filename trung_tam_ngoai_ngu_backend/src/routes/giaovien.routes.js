const router = require('express').Router();
const bcrypt = require('bcrypt');
const db = require('../config/db');
const { authenticate, authorize } = require('../middleware/auth');
const asyncHandler = require('../utils/asyncHandler');

router.get('/', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  const r = await db.query(`
    SELECT g."GiaoVienId" AS id, g."NguoiDungId" AS nguoi_dung_id,
           g."HoTen" AS ho_ten, g."ChuyenMon" AS chuyen_mon,
           g."ThuLaoMoiTiet" AS thu_lao_moi_tiet,
           nd."TenDangNhap" AS ten_dang_nhap, nd."Email" AS email,
           nd."TrangThai" AS trang_thai,
           COUNT(l."LopHocId")::int AS so_lop
    FROM "GiaoVien" g
    JOIN "NguoiDung" nd ON nd."NguoiDungId" = g."NguoiDungId"
    LEFT JOIN "LopHoc" l ON l."GiaoVienId" = g."GiaoVienId"
    GROUP BY g."GiaoVienId", nd."NguoiDungId"
    ORDER BY g."HoTen"`);
  res.json(r.rows);
}));

router.post('/', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const { ho_ten, chuyen_mon, thu_lao_moi_tiet, ten_dang_nhap, mat_khau, email } = req.body;
  if (!ho_ten || !ten_dang_nhap) {
    return res.status(400).json({ message: 'Họ tên và tên đăng nhập là bắt buộc' });
  }
  const password = mat_khau || 'GiaoVien@123';
  const hash = await bcrypt.hash(password, 10);
  const client = await db.connect();
  try {
    await client.query('BEGIN');
    const user = await client.query(`
      INSERT INTO "NguoiDung"("TenDangNhap","MatKhau","Email","VaiTro")
      VALUES($1,$2,$3,'GIAO_VIEN')
      RETURNING "NguoiDungId" AS id`,
    [ten_dang_nhap, hash, email || null]);
    const gv = await client.query(`
      INSERT INTO "GiaoVien"("NguoiDungId","HoTen","ChuyenMon","ThuLaoMoiTiet")
      VALUES($1,$2,$3,$4)
      RETURNING "GiaoVienId" AS id, "HoTen" AS ho_ten, "ChuyenMon" AS chuyen_mon,
                "ThuLaoMoiTiet" AS thu_lao_moi_tiet`,
    [user.rows[0].id, ho_ten, chuyen_mon || null, thu_lao_moi_tiet || 0]);
    await client.query('COMMIT');
    res.status(201).json({ ...gv.rows[0], nguoi_dung_id: user.rows[0].id, ten_dang_nhap });
  } catch (err) {
    await client.query('ROLLBACK');
    if (err.code === '23505') return res.status(409).json({ message: 'Tên đăng nhập đã tồn tại' });
    throw err;
  } finally {
    client.release();
  }
}));

router.put('/:id', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const { ho_ten, chuyen_mon, thu_lao_moi_tiet, email, trang_thai } = req.body;
  if (!ho_ten) return res.status(400).json({ message: 'Họ tên là bắt buộc' });
  const client = await db.connect();
  try {
    await client.query('BEGIN');
    const gv = await client.query(`
      UPDATE "GiaoVien" SET "HoTen"=$1, "ChuyenMon"=$2, "ThuLaoMoiTiet"=$3
      WHERE "GiaoVienId"=$4
      RETURNING "GiaoVienId" AS id, "NguoiDungId" AS nguoi_dung_id,
                "HoTen" AS ho_ten, "ChuyenMon" AS chuyen_mon, "ThuLaoMoiTiet" AS thu_lao_moi_tiet`,
    [ho_ten, chuyen_mon || null, thu_lao_moi_tiet || 0, req.params.id]);
    if (!gv.rowCount) {
      await client.query('ROLLBACK');
      return res.status(404).json({ message: 'Không tìm thấy giáo viên' });
    }
    await client.query(
      'UPDATE "NguoiDung" SET "Email"=COALESCE($1,"Email"), "TrangThai"=COALESCE($2,"TrangThai") WHERE "NguoiDungId"=$3',
      [email || null, trang_thai === undefined ? null : trang_thai, gv.rows[0].nguoi_dung_id]
    );
    await client.query('COMMIT');
    res.json(gv.rows[0]);
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
}));

router.patch('/:id/mat-khau', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const mat_khau = req.body.mat_khau;
  if (!mat_khau || mat_khau.length < 6) {
    return res.status(400).json({ message: 'Mật khẩu phải có ít nhất 6 ký tự' });
  }
  const gv = await db.query('SELECT "NguoiDungId" FROM "GiaoVien" WHERE "GiaoVienId"=$1', [req.params.id]);
  if (!gv.rowCount) return res.status(404).json({ message: 'Không tìm thấy giáo viên' });
  const hash = await bcrypt.hash(mat_khau, 10);
  await db.query('UPDATE "NguoiDung" SET "MatKhau"=$1 WHERE "NguoiDungId"=$2', [hash, gv.rows[0].NguoiDungId]);
  res.json({ message: 'Đã đổi mật khẩu giáo viên' });
}));

router.get('/:id/lich-day', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  const r = await db.query(`
    SELECT l."LopHocId" AS lop_id, l."MaLop" AS ma_lop,
           k."Ten" AS ten_khoa_hoc, p."TenPhong" AS ten_phong,
           ll."ThuTrongTuan" - 1 AS thu_trong_tuan,
           ll."GioBatDau" AS gio_bat_dau, ll."GioKetThuc" AS gio_ket_thuc,
           l."KhaiGiang" AS khai_giang, l."BeGiang" AS be_giang
    FROM "LichLop" ll
    JOIN "LopHoc" l ON l."LopHocId" = ll."LopHocId"
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    JOIN "PhongHoc" p ON p."PhongHocId" = l."PhongId"
    WHERE l."GiaoVienId"=$1 AND l."TrangThai" <> 'HUY'
    ORDER BY ll."ThuTrongTuan", ll."GioBatDau"`, [req.params.id]);
  res.json(r.rows);
}));

router.get('/:id/thu-lao', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  const r = await db.query(`
    SELECT "GiaoVienId" AS giao_vien_id, "HoTen" AS ho_ten,
           "SoBuoiDaLenLich"::int AS so_buoi, "SoTietDuKien"::int AS so_tiet,
           "ThuLaoMoiTiet" AS thu_lao_moi_tiet, "TongThuLaoDuKien" AS tong_thu_lao
    FROM public."BaoCaoThuLaoGiaoVien"()
    WHERE "GiaoVienId"=$1`, [req.params.id]);
  res.json(r.rows[0] || { message: 'Chưa có dữ liệu thù lao' });
}));

router.delete('/:id', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  try {
    const r = await db.query('DELETE FROM "GiaoVien" WHERE "GiaoVienId"=$1', [req.params.id]);
    if (!r.rowCount) return res.status(404).json({ message: 'Không tìm thấy giáo viên' });
    res.json({ message: 'Đã xóa giáo viên' });
  } catch (err) {
    if (err.code === '23503') return res.status(409).json({ message: 'Không thể xóa vì giáo viên đang dạy lớp' });
    throw err;
  }
}));

module.exports = router;
