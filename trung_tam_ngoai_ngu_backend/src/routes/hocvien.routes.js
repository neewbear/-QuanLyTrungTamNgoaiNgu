const router = require('express').Router();
const bcrypt = require('bcrypt');
const db = require('../config/db');
const { authenticate, authorize } = require('../middleware/auth');
const asyncHandler = require('../utils/asyncHandler');
const { findEnrollmentConflict } = require('../utils/scheduleConflict');

const STUDENT_SELECT = `
  SELECT hv."HocVienId" AS id, hv."NguoiDungId" AS nguoi_dung_id,
         hv."HoTen" AS ho_ten, hv."NgaySinh" AS ngay_sinh,
         hv."SoDienThoai" AS so_dien_thoai,
         hv."PhuHuynhNguoiDungId" AS phu_huynh_nguoi_dung_id,
         nd."TenDangNhap" AS ten_dang_nhap, nd."Email" AS email,
         nd."TrangThai" AS trang_thai,
         COUNT(gd."GhiDanhId")::int AS so_lop
  FROM "HocVien" hv
  JOIN "NguoiDung" nd ON nd."NguoiDungId" = hv."NguoiDungId"
  LEFT JOIN "GhiDanh" gd ON gd."HocVienId" = hv."HocVienId" AND gd."TrangThai" = 'DangHoc'`;

async function teacherIdOf(req) {
  if (req.user.vai_tro !== 'GIAO_VIEN') return null;
  const t = await db.query('SELECT "GiaoVienId" FROM "GiaoVien" WHERE "NguoiDungId"=$1', [req.user.id]);
  return t.rows[0]?.GiaoVienId || null;
}

async function teacherCanSeeStudent(req, hocVienId) {
  if (req.user.vai_tro !== 'GIAO_VIEN') return true;
  const teacherId = await teacherIdOf(req);
  if (!teacherId) return false;
  const r = await db.query(`
    SELECT 1 FROM "GhiDanh" gd
    JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
    WHERE gd."HocVienId"=$1 AND l."GiaoVienId"=$2 AND gd."TrangThai"='DangHoc'
    LIMIT 1`, [hocVienId, teacherId]);
  return r.rowCount > 0;
}

router.get('/', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  const { q } = req.query;
  const params = [];
  const conditions = [];
  if (q) {
    params.push(`%${q}%`);
    const n = params.length;
    conditions.push(`(hv."HoTen" ILIKE $${n} OR nd."TenDangNhap" ILIKE $${n} OR hv."SoDienThoai" ILIKE $${n})`);
  }
  const teacherId = await teacherIdOf(req);
  if (req.user.vai_tro === 'GIAO_VIEN') {
    if (!teacherId) return res.json([]);
    params.push(teacherId);
    const n = params.length;
    conditions.push(`EXISTS (
      SELECT 1 FROM "GhiDanh" gdx
      JOIN "LopHoc" lx ON lx."LopHocId" = gdx."LopHocId"
      WHERE gdx."HocVienId" = hv."HocVienId"
        AND lx."GiaoVienId" = $${n} AND gdx."TrangThai" = 'DangHoc')`);
  }
  const where = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';
  const r = await db.query(`
    ${STUDENT_SELECT}
    ${where}
    GROUP BY hv."HocVienId", nd."NguoiDungId"
    ORDER BY hv."HoTen"`, params);
  res.json(r.rows);
}));

router.get('/:id/chuyen-can', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  const allowed = await teacherCanSeeStudent(req, req.params.id);
  if (!allowed) return res.status(403).json({ message: 'Ban khong co quyen xem hoc vien nay' });
  const { lop } = req.query;
  const params = [req.params.id];
  let filter = '';
  if (lop) { params.push(lop); filter = ' AND l."LopHocId"=$2'; }
  const r = await db.query(`
    SELECT l."LopHocId" AS lop_id, l."MaLop" AS ma_lop, k."Ten" AS ten_khoa_hoc,
           COUNT(dd."DiemDanhId")::int AS tong_buoi,
           COUNT(*) FILTER (WHERE dd."TrangThai" IN ('CoMat','DiMuon'))::int AS co_mat,
           COUNT(*) FILTER (WHERE dd."TrangThai" = 'VangCoPhep')::int AS vang_co_phep,
           COUNT(*) FILTER (WHERE dd."TrangThai" = 'VangKhongPhep')::int AS vang_khong_phep,
           ROUND(100.0 * COUNT(*) FILTER (WHERE dd."TrangThai" IN ('VangCoPhep','VangKhongPhep'))
                 / NULLIF(COUNT(dd."DiemDanhId"),0), 2) AS ty_le_vang,
           (COUNT(*) FILTER (WHERE dd."TrangThai" IN ('VangCoPhep','VangKhongPhep')) * 100.0
             / NULLIF(COUNT(dd."DiemDanhId"),0) > 20) AS canh_bao
    FROM "GhiDanh" gd
    JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    LEFT JOIN "BuoiHoc" b ON b."LopHocId" = l."LopHocId" AND b."TrangThai" <> 'Huy'
    LEFT JOIN "DiemDanh" dd ON dd."BuoiHocId" = b."BuoiHocId" AND dd."HocVienId" = gd."HocVienId"
    WHERE gd."HocVienId"=$1 AND gd."TrangThai"='DangHoc'${filter}
    GROUP BY l."LopHocId", k."Ten"
    ORDER BY l."MaLop"`, params);
  res.json(r.rows);
}));

router.get('/:id/bang-diem', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  const allowed = await teacherCanSeeStudent(req, req.params.id);
  if (!allowed) return res.status(403).json({ message: 'Ban khong co quyen xem hoc vien nay' });
  const { lop } = req.query;
  const params = [req.params.id];
  let filter = '';
  if (lop) { params.push(lop); filter = ' AND d."LopHocId"=$2'; }
  const r = await db.query(`
    SELECT d."HocVienId" AS hoc_vien_id, d."LopHocId" AS lop_id,
           dd."DauDiemId" AS dau_diem_id, dd."Ten" AS dau_diem,
           dd."HeSo" AS he_so, d."DiemSo" AS diem_so, d."CongBo" AS cong_bo,
           l."TrangThai" AS trang_thai_lop,
           (SELECT COUNT(*)::int FROM "DauDiem" dd2 WHERE dd2."KhoaHocId" = l."KhoaHocId") AS tong_dau_diem
    FROM "Diem" d
    JOIN "DauDiem" dd ON dd."DauDiemId" = d."DauDiemId"
    JOIN "LopHoc" l ON l."LopHocId" = d."LopHocId"
    WHERE d."HocVienId"=$1${filter}
    ORDER BY d."LopHocId", dd."DauDiemId"`, params);
  // Chỉ tính điểm tổng kết cho lớp đã kết thúc và học viên đã có đủ đầu điểm của khóa.
  const byClass = new Map();
  for (const row of r.rows) {
    if (!byClass.has(row.lop_id)) {
      byClass.set(row.lop_id, {
        trang_thai_lop: row.trang_thai_lop,
        tong_dau_diem: Number(row.tong_dau_diem) || 0,
        rows: []
      });
    }
    byClass.get(row.lop_id).rows.push(row);
  }
  let tongCacLop = 0;
  let soLopTinh = 0;
  for (const cls of byClass.values()) {
    if (cls.trang_thai_lop !== 'DA_KET_THUC' || cls.tong_dau_diem <= 0) continue;
    if (cls.rows.length < cls.tong_dau_diem) continue;
    const tongHeSo = cls.rows.reduce((s, x) => s + Number(x.he_so), 0);
    const tongDiem = cls.rows.reduce((s, x) => s + Number(x.diem_so) * Number(x.he_so), 0);
    if (tongHeSo > 0) {
      tongCacLop += tongDiem / tongHeSo;
      soLopTinh += 1;
    }
  }
  res.json({
    bang_diem: r.rows.map(({ trang_thai_lop, tong_dau_diem, ...rest }) => rest),
    diem_tong_ket: soLopTinh > 0 ? Number((tongCacLop / soLopTinh).toFixed(2)) : null
  });
}));

router.post('/ghi-danh', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const { hoc_vien_id, lop_id } = req.body;
  if (!hoc_vien_id || !lop_id) return res.status(400).json({ message: 'Thiếu học viên hoặc lớp' });
  const client = await db.connect();
  try {
    await client.query('BEGIN');
    const cls = await client.query('SELECT "SiSoToiDa" FROM "LopHoc" WHERE "LopHocId"=$1 FOR UPDATE', [lop_id]);
    if (!cls.rowCount) {
      await client.query('ROLLBACK');
      return res.status(404).json({ message: 'Không tìm thấy lớp học' });
    }
    const count = await client.query(
      `SELECT COUNT(*)::int AS total FROM "GhiDanh" WHERE "LopHocId"=$1 AND "TrangThai"='DangHoc'`,
      [lop_id]
    );
    if (count.rows[0].total >= cls.rows[0].SiSoToiDa) {
      await client.query('ROLLBACK');
      return res.status(409).json({ message: 'Lớp đã đủ sĩ số tối đa' });
    }
    const existed = await client.query(
      'SELECT 1 FROM "GhiDanh" WHERE "HocVienId"=$1 AND "LopHocId"=$2',
      [hoc_vien_id, lop_id]
    );
    if (existed.rowCount) {
      await client.query('ROLLBACK');
      return res.status(409).json({ message: 'Học viên đã ghi danh lớp này' });
    }
    // Không ghi danh lớp trùng thứ + giờ + khoảng ngày với lớp học viên đang học / bảo lưu.
    const conflict = await findEnrollmentConflict(client, hoc_vien_id, lop_id);
    if (conflict) {
      await client.query('ROLLBACK');
      return res.status(409).json({ message: conflict.message, conflict });
    }
    const result = await client.query(`
      INSERT INTO "GhiDanh"("HocVienId","LopHocId","TrangThai")
      VALUES($1,$2,'DangHoc')
      RETURNING "GhiDanhId" AS id, "HocVienId" AS hoc_vien_id, "LopHocId" AS lop_id,
                "NgayGhiDanh" AS ngay_ghi_danh, "TrangThai" AS trang_thai`,
    [hoc_vien_id, lop_id]);
    await client.query('COMMIT');
    res.status(201).json(result.rows[0]);
  } catch (err) {
    await client.query('ROLLBACK');
    if (err.code === '23505') return res.status(409).json({ message: 'Học viên đã ghi danh lớp này' });
    if (err.code === 'P0001') return res.status(409).json({ message: err.message });
    throw err;
  } finally {
    client.release();
  }
}));

router.patch('/ghi-danh/:id/trang-thai', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const allowed = ['DangHoc', 'BaoLuu', 'HoanThanh', 'Huy'];
  if (!allowed.includes(req.body.trang_thai)) {
    return res.status(400).json({ message: 'Trạng thái ghi danh không hợp lệ' });
  }
  const r = await db.query(
    'UPDATE "GhiDanh" SET "TrangThai"=$1 WHERE "GhiDanhId"=$2 RETURNING "GhiDanhId" AS id, "TrangThai" AS trang_thai',
    [req.body.trang_thai, req.params.id]
  );
  if (!r.rowCount) return res.status(404).json({ message: 'Không tìm thấy ghi danh' });
  res.json(r.rows[0]);
}));

router.delete('/ghi-danh/:id', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  try {
    const r = await db.query('DELETE FROM "GhiDanh" WHERE "GhiDanhId"=$1', [req.params.id]);
    if (!r.rowCount) return res.status(404).json({ message: 'Không tìm thấy ghi danh' });
    res.json({ message: 'Đã xóa ghi danh' });
  } catch (err) {
    if (err.code === '23503') return res.status(409).json({ message: 'Không thể xóa vì đã có phiếu thu' });
    throw err;
  }
}));

router.get('/:id', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  const r = await db.query(`
    ${STUDENT_SELECT}
    WHERE hv."HocVienId"=$1
    GROUP BY hv."HocVienId", nd."NguoiDungId"`, [req.params.id]);
  if (!r.rowCount) return res.status(404).json({ message: 'Không tìm thấy học viên' });
  const lop = await db.query(`
    SELECT gd."GhiDanhId" AS ghi_danh_id, gd."TrangThai" AS trang_thai,
           gd."NgayGhiDanh" AS ngay_ghi_danh,
           l."LopHocId" AS lop_id, l."MaLop" AS ma_lop,
           k."Ten" AS ten_khoa_hoc, g."HoTen" AS ten_giao_vien
    FROM "GhiDanh" gd
    JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    JOIN "GiaoVien" g ON g."GiaoVienId" = l."GiaoVienId"
    WHERE gd."HocVienId"=$1 ORDER BY gd."NgayGhiDanh" DESC`, [req.params.id]);
  res.json({ ...r.rows[0], lop: lop.rows });
}));

router.post('/', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const { ho_ten, ngay_sinh, so_dien_thoai, ten_dang_nhap, mat_khau, email,
          phu_huynh_nguoi_dung_id } = req.body;
  if (!ho_ten || !ten_dang_nhap) {
    return res.status(400).json({ message: 'Họ tên và tên đăng nhập là bắt buộc' });
  }
  const password = mat_khau || 'HocVien@123';
  const hash = await bcrypt.hash(password, 10);
  const client = await db.connect();
  try {
    await client.query('BEGIN');
    const user = await client.query(`
      INSERT INTO "NguoiDung"("TenDangNhap","MatKhau","Email","VaiTro")
      VALUES($1,$2,$3,'HOC_VIEN') RETURNING "NguoiDungId" AS id`,
    [ten_dang_nhap, hash, email || null]);
    const hv = await client.query(`
      INSERT INTO "HocVien"("NguoiDungId","HoTen","NgaySinh","SoDienThoai","PhuHuynhNguoiDungId")
      VALUES($1,$2,$3,$4,$5)
      RETURNING "HocVienId" AS id, "HoTen" AS ho_ten, "NgaySinh" AS ngay_sinh,
                "SoDienThoai" AS so_dien_thoai`,
    [user.rows[0].id, ho_ten, ngay_sinh || null, so_dien_thoai || null,
      phu_huynh_nguoi_dung_id || null]);
    await client.query('COMMIT');
    res.status(201).json({ ...hv.rows[0], nguoi_dung_id: user.rows[0].id, ten_dang_nhap });
  } catch (err) {
    await client.query('ROLLBACK');
    if (err.code === '23505') return res.status(409).json({ message: 'Tên đăng nhập đã tồn tại' });
    throw err;
  } finally {
    client.release();
  }
}));

router.put('/:id', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const { ho_ten, ngay_sinh, so_dien_thoai, email, trang_thai, phu_huynh_nguoi_dung_id } = req.body;
  if (!ho_ten) return res.status(400).json({ message: 'Họ tên là bắt buộc' });
  const client = await db.connect();
  try {
    await client.query('BEGIN');
    const hv = await client.query(`
      UPDATE "HocVien" SET "HoTen"=$1, "NgaySinh"=$2, "SoDienThoai"=$3,
        "PhuHuynhNguoiDungId"=$4
      WHERE "HocVienId"=$5
      RETURNING "HocVienId" AS id, "NguoiDungId" AS nguoi_dung_id,
                "HoTen" AS ho_ten, "NgaySinh" AS ngay_sinh, "SoDienThoai" AS so_dien_thoai`,
    [ho_ten, ngay_sinh || null, so_dien_thoai || null, phu_huynh_nguoi_dung_id || null, req.params.id]);
    if (!hv.rowCount) {
      await client.query('ROLLBACK');
      return res.status(404).json({ message: 'Không tìm thấy học viên' });
    }
    await client.query(
      'UPDATE "NguoiDung" SET "Email"=COALESCE($1,"Email"), "TrangThai"=COALESCE($2,"TrangThai") WHERE "NguoiDungId"=$3',
      [email || null, trang_thai === undefined ? null : trang_thai, hv.rows[0].nguoi_dung_id]
    );
    await client.query('COMMIT');
    res.json(hv.rows[0]);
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
  const hv = await db.query('SELECT "NguoiDungId" FROM "HocVien" WHERE "HocVienId"=$1', [req.params.id]);
  if (!hv.rowCount) return res.status(404).json({ message: 'Không tìm thấy học viên' });
  const hash = await bcrypt.hash(mat_khau, 10);
  await db.query('UPDATE "NguoiDung" SET "MatKhau"=$1 WHERE "NguoiDungId"=$2', [hash, hv.rows[0].NguoiDungId]);
  res.json({ message: 'Đã đổi mật khẩu học viên' });
}));

module.exports = router;
