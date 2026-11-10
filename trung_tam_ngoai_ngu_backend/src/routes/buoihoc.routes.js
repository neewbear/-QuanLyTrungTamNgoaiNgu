const router = require('express').Router();
const db = require('../config/db');
const { authenticate, authorize } = require('../middleware/auth');
const asyncHandler = require('../utils/asyncHandler');

// Sinh buổi học từ lịch lớp (thứ + giờ) trong khoảng khai giảng - bế giảng.
router.post('/generate', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const lopId = req.body.lop_id;
  if (!lopId) return res.status(400).json({ message: 'Thiếu lop_id' });
  const cls = await db.query(`
    SELECT l."LopHocId", l."KhaiGiang", l."BeGiang", k."SoBuoi",
           array_agg(ll."ThuTrongTuan" - 1) AS cac_thu
    FROM "LopHoc" l
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    JOIN "LichLop" ll ON ll."LopHocId" = l."LopHocId"
    WHERE l."LopHocId"=$1
    GROUP BY l."LopHocId", k."SoBuoi"`, [lopId]);
  if (!cls.rowCount) return res.status(404).json({ message: 'Không tìm thấy lớp hoặc lớp chưa có lịch' });

  const { KhaiGiang, BeGiang, SoBuoi, cac_thu } = cls.rows[0];
  const start = new Date(KhaiGiang);
  const end = new Date(BeGiang);
  const days = new Set(cac_thu.map(Number));
  const dates = [];
  for (let d = new Date(start); d <= end && dates.length < SoBuoi; d.setDate(d.getDate() + 1)) {
    // JS: 0=CN, 1=T2 ... 6=T7. DB/API: 1=T2 ... 7=CN.
    const apiDay = d.getDay() === 0 ? 7 : d.getDay();
    if (days.has(apiDay)) dates.push(new Date(d));
  }
  if (dates.length < SoBuoi) {
    return res.status(400).json({ message: `Lịch chỉ đủ ${dates.length}/${SoBuoi} buổi. Hãy kiểm tra ngày khai giảng/bế giảng.` });
  }

  const client = await db.connect();
  try {
    await client.query('BEGIN');
    let inserted = 0;
    for (let i = 0; i < dates.length; i++) {
      const ngay = dates[i].toISOString().slice(0, 10);
      const r = await client.query(`
        INSERT INTO "BuoiHoc"("LopHocId","Ngay","SoThuTu","TrangThai")
        VALUES($1,$2,$3,'DaLenLich')
        ON CONFLICT ("LopHocId","Ngay") DO NOTHING`, [lopId, ngay, i + 1]);
      inserted += r.rowCount;
    }
    await client.query('COMMIT');
    res.status(201).json({ message: `Đã sinh ${inserted} buổi học`, so_buoi: dates.length });
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
}));

router.get('/', authenticate, asyncHandler(async (req, res) => {
  const { lop } = req.query;
  const params = [];
  let where = '';
  if (lop) { params.push(lop); where = 'WHERE b."LopHocId"=$1'; }
  const r = await db.query(`
    SELECT b."BuoiHocId" AS id, b."LopHocId" AS lop_id, b."Ngay" AS ngay,
           b."SoThuTu" AS so_thu_tu, b."TrangThai" AS trang_thai, b."GhiChu" AS ghi_chu,
           l."MaLop" AS ma_lop, k."Ten" AS ten_khoa_hoc, p."TenPhong" AS ten_phong,
           g."HoTen" AS ten_giao_vien
    FROM "BuoiHoc" b
    JOIN "LopHoc" l ON l."LopHocId" = b."LopHocId"
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    JOIN "PhongHoc" p ON p."PhongHocId" = l."PhongId"
    JOIN "GiaoVien" g ON g."GiaoVienId" = l."GiaoVienId"
    ${where}
    ORDER BY b."Ngay", b."SoThuTu"`, params);
  res.json(r.rows);
}));

router.patch('/:id/trang-thai', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  const allowed = ['DaLenLich', 'DaHoanThanh', 'Huy'];
  if (!allowed.includes(req.body.trang_thai)) {
    return res.status(400).json({ message: 'Trạng thái buổi học không hợp lệ' });
  }
  const r = await db.query(
    'UPDATE "BuoiHoc" SET "TrangThai"=$1 WHERE "BuoiHocId"=$2 RETURNING "BuoiHocId" AS id, "TrangThai" AS trang_thai',
    [req.body.trang_thai, req.params.id]
  );
  if (!r.rowCount) return res.status(404).json({ message: 'Không tìm thấy buổi học' });
  res.json(r.rows[0]);
}));

router.delete('/:id', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  try {
    const r = await db.query('DELETE FROM "BuoiHoc" WHERE "BuoiHocId"=$1', [req.params.id]);
    if (!r.rowCount) return res.status(404).json({ message: 'Không tìm thấy buổi học' });
    res.json({ message: 'Đã xóa buổi học' });
  } catch (err) {
    if (err.code === '23503') return res.status(409).json({ message: 'Không thể xóa vì buổi học đã có điểm danh' });
    throw err;
  }
}));

module.exports = router;
