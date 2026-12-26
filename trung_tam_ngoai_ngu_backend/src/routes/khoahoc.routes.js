const router = require('express').Router();
const db = require('../config/db');
const { authenticate, authorize } = require('../middleware/auth');
const asyncHandler = require('../utils/asyncHandler');

const SELECT = `
  SELECT k."KhoaHocId" AS id, k."MonId" AS mon_id, m."Ten" AS ten_mon,
         k."Ten" AS ten, k."TrinhDo" AS trinh_do, k."MoTa" AS mo_ta,
         k."SoBuoi" AS so_buoi, k."HocPhi" AS hoc_phi,
         COUNT(l."LopHocId")::int AS so_lop
  FROM "KhoaHoc" k
  JOIN "MonHoc" m ON m."MonHocId" = k."MonId"
  LEFT JOIN "LopHoc" l ON l."KhoaHocId" = k."KhoaHocId"`;

function normalizeMoTa(value) {
  if (value === undefined) return { present: false };
  if (value === null) return { present: true, value: null };
  const s = String(value).trim();
  if (s.length > 500) return { error: 'Mô tả khóa học tối đa 500 ký tự' };
  return { present: true, value: s || null };
}

router.get('/', authenticate, asyncHandler(async (req, res) => {
  const r = await db.query(`${SELECT} GROUP BY k."KhoaHocId", m."Ten" ORDER BY k."KhoaHocId" DESC`);
  res.json(r.rows);
}));

router.get('/:id', authenticate, asyncHandler(async (req, res) => {
  const r = await db.query(`${SELECT} WHERE k."KhoaHocId"=$1 GROUP BY k."KhoaHocId", m."Ten"`, [req.params.id]);
  if (!r.rowCount) return res.status(404).json({ message: 'Không tìm thấy khóa học' });
  res.json(r.rows[0]);
}));

// Danh sách lớp thuộc khóa học (dùng cho màn quản trị khóa học / lớp học).
router.get('/:id/lop', authenticate, asyncHandler(async (req, res) => {
  const course = await db.query('SELECT "KhoaHocId" FROM "KhoaHoc" WHERE "KhoaHocId"=$1', [req.params.id]);
  if (!course.rowCount) return res.status(404).json({ message: 'Không tìm thấy khóa học' });
  const r = await db.query(`
    SELECT l."LopHocId" AS id, l."KhoaHocId" AS khoa_hoc_id, l."MaLop" AS ma_lop,
           l."GiaoVienId" AS giao_vien_id, l."PhongId" AS phong_id,
           l."SiSoToiDa" AS si_so_toi_da, l."KhaiGiang" AS khai_giang, l."BeGiang" AS be_giang,
           l."TrangThai" AS trang_thai, l."HeSoKho" AS he_so_kho,
           g."HoTen" AS ten_giao_vien, p."TenPhong" AS ten_phong,
           k."Ten" AS ten_khoa_hoc, k."HocPhi" AS hoc_phi, k."SoBuoi" AS so_buoi,
           COALESCE((
             SELECT json_agg(json_build_object(
               'id', ll."LichLopId",
               'thu_trong_tuan', ll."ThuTrongTuan" - 1,
               'gio_bat_dau', ll."GioBatDau",
               'gio_ket_thuc', ll."GioKetThuc"
             ) ORDER BY ll."ThuTrongTuan", ll."GioBatDau")
             FROM "LichLop" ll WHERE ll."LopHocId" = l."LopHocId"
           ), '[]'::json) AS lich,
           COUNT(gd."GhiDanhId") FILTER (WHERE gd."TrangThai" = 'DangHoc')::int AS so_hoc_vien,
           (l."SiSoToiDa" - COUNT(gd."GhiDanhId") FILTER (WHERE gd."TrangThai" = 'DangHoc'))::int AS con_cho
    FROM "LopHoc" l
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    JOIN "GiaoVien" g ON g."GiaoVienId" = l."GiaoVienId"
    JOIN "PhongHoc" p ON p."PhongHocId" = l."PhongId"
    LEFT JOIN "GhiDanh" gd ON gd."LopHocId" = l."LopHocId"
    WHERE l."KhoaHocId"=$1
    GROUP BY l."LopHocId", k."KhoaHocId", g."HoTen", p."TenPhong"
    ORDER BY l."KhaiGiang", l."MaLop"`, [req.params.id]);
  res.json(r.rows);
}));

router.post('/', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const { mon_id, ten, trinh_do, so_buoi, hoc_phi } = req.body;
  if (!mon_id || !ten || !so_buoi || hoc_phi === undefined) {
    return res.status(400).json({ message: 'Thiếu môn học, tên, số buổi hoặc học phí' });
  }
  if (!(Number(so_buoi) > 0) || !(Number(hoc_phi) >= 0)) {
    return res.status(400).json({ message: 'Số buổi phải > 0 và học phí phải >= 0' });
  }
  const moTa = normalizeMoTa(req.body.mo_ta);
  if (moTa.error) return res.status(400).json({ message: moTa.error });
  const r = await db.query(`
    INSERT INTO "KhoaHoc"("MonId","Ten","TrinhDo","MoTa","SoBuoi","HocPhi")
    VALUES($1,$2,$3,$4,$5,$6)
    RETURNING "KhoaHocId" AS id, "MonId" AS mon_id, "Ten" AS ten,
              "TrinhDo" AS trinh_do, "MoTa" AS mo_ta,
              "SoBuoi" AS so_buoi, "HocPhi" AS hoc_phi`,
  [mon_id, ten, trinh_do || null, moTa.value ?? null, so_buoi, hoc_phi]);
  res.status(201).json(r.rows[0]);
}));

router.put('/:id', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const { mon_id, ten, trinh_do, so_buoi, hoc_phi } = req.body;
  if (!mon_id || !ten || !so_buoi || hoc_phi === undefined) {
    return res.status(400).json({ message: 'Thiếu môn học, tên, số buổi hoặc học phí' });
  }
  if (!(Number(so_buoi) > 0) || !(Number(hoc_phi) >= 0)) {
    return res.status(400).json({ message: 'Số buổi phải > 0 và học phí phải >= 0' });
  }
  const moTa = normalizeMoTa(req.body.mo_ta);
  if (moTa.error) return res.status(400).json({ message: moTa.error });
  const r = await db.query(`
    UPDATE "KhoaHoc"
    SET "MonId"=$1, "Ten"=$2, "TrinhDo"=$3, "SoBuoi"=$4, "HocPhi"=$5,
        "MoTa"=CASE WHEN $7::boolean THEN $6 ELSE "MoTa" END
    WHERE "KhoaHocId"=$8
    RETURNING "KhoaHocId" AS id, "MonId" AS mon_id, "Ten" AS ten,
              "TrinhDo" AS trinh_do, "MoTa" AS mo_ta,
              "SoBuoi" AS so_buoi, "HocPhi" AS hoc_phi`,
  [mon_id, ten, trinh_do || null, so_buoi, hoc_phi, moTa.present ? moTa.value : null, moTa.present, req.params.id]);
  if (!r.rowCount) return res.status(404).json({ message: 'Không tìm thấy khóa học' });
  res.json(r.rows[0]);
}));

router.delete('/:id', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  try {
    const r = await db.query('DELETE FROM "KhoaHoc" WHERE "KhoaHocId"=$1', [req.params.id]);
    if (!r.rowCount) return res.status(404).json({ message: 'Không tìm thấy khóa học' });
    res.json({ message: 'Đã xóa khóa học' });
  } catch (err) {
    if (err.code === '23503') return res.status(409).json({ message: 'Không thể xóa vì đang có lớp học' });
    throw err;
  }
}));

module.exports = router;
