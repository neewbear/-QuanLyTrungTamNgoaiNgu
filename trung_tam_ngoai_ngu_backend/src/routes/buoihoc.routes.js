const router = require('express').Router();
const db = require('../config/db');
const { authenticate, authorize } = require('../middleware/auth');
const asyncHandler = require('../utils/asyncHandler');

const VN_NOW = `(CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh')`;

// Sinh buổi học từ lịch lớp (thứ + giờ) trong khoảng khai giảng - bế giảng.
// Chỉ sinh cho lớp đang mở/chưa kết thúc, đã có lịch; bỏ qua ngày đã có buổi học.
router.post('/generate', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const lopId = Number(req.body.lop_id);
  if (!Number.isInteger(lopId) || lopId <= 0) {
    return res.status(400).json({ message: 'Thiếu hoặc sai lop_id' });
  }
  const cls = await db.query(`
    SELECT l."LopHocId", l."KhaiGiang", l."BeGiang", l."TrangThai", k."SoBuoi"
    FROM "LopHoc" l
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    WHERE l."LopHocId"=$1`, [lopId]);
  if (!cls.rowCount) return res.status(404).json({ message: 'Không tìm thấy lớp học' });

  const { KhaiGiang, BeGiang, TrangThai, SoBuoi } = cls.rows[0];
  if (TrangThai === 'HUY') {
    return res.status(409).json({ message: 'Lớp học đã bị hủy, không thể sinh buổi học' });
  }
  if (TrangThai === 'DA_KET_THUC') {
    return res.status(409).json({ message: 'Lớp học đã kết thúc, không thể sinh buổi học' });
  }
  const lich = await db.query(
    'SELECT "ThuTrongTuan" - 1 AS thu FROM "LichLop" WHERE "LopHocId"=$1 ORDER BY "ThuTrongTuan"',
    [lopId]
  );
  if (!lich.rowCount) {
    return res.status(400).json({ message: 'Lớp học chưa có lịch học, không thể sinh buổi học' });
  }

  const start = new Date(`${KhaiGiang}T00:00:00Z`);
  const end = new Date(`${BeGiang}T00:00:00Z`);
  const days = new Set(lich.rows.map((x) => Number(x.thu)).filter((n) => n >= 1 && n <= 7));
  const dates = [];
  for (let d = new Date(start); d <= end && dates.length < SoBuoi; d.setUTCDate(d.getUTCDate() + 1)) {
    // JS UTC: 0=CN, 1=T2 ... 6=T7. API/DB: 1=T2 ... 7=CN.
    const apiDay = d.getUTCDay() === 0 ? 7 : d.getUTCDay();
    if (days.has(apiDay)) dates.push(d.toISOString().slice(0, 10));
  }
  if (dates.length < SoBuoi) {
    return res.status(400).json({ message: `Lịch chỉ đủ ${dates.length}/${SoBuoi} buổi. Hãy kiểm tra ngày khai giảng/bế giảng.` });
  }

  const client = await db.connect();
  try {
    await client.query('BEGIN');
    let inserted = 0;
    for (let i = 0; i < dates.length; i++) {
      const r = await client.query(`
        INSERT INTO "BuoiHoc"("LopHocId","Ngay","SoThuTu","TrangThai")
        VALUES($1,$2,$3,'DaLenLich')
        ON CONFLICT ("LopHocId","Ngay") DO NOTHING`, [lopId, dates[i], i + 1]);
      inserted += r.rowCount;
    }
    await client.query('COMMIT');
    res.status(201).json({
      message: `Đã sinh ${inserted} buổi học`,
      so_buoi: dates.length,
      da_co: dates.length - inserted
    });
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
           g."HoTen" AS ten_giao_vien,
           ll."GioKetThuc" AS gio_ket_thuc,
           CASE WHEN b."TrangThai" = 'Huy' THEN FALSE
                ELSE COALESCE((b."Ngay" + ll."GioKetThuc") <= ${VN_NOW}, FALSE) END AS da_ket_thuc
    FROM "BuoiHoc" b
    JOIN "LopHoc" l ON l."LopHocId" = b."LopHocId"
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    JOIN "PhongHoc" p ON p."PhongHocId" = l."PhongId"
    JOIN "GiaoVien" g ON g."GiaoVienId" = l."GiaoVienId"
    LEFT JOIN LATERAL (
      SELECT x."GioKetThuc" FROM "LichLop" x
      WHERE x."LopHocId" = b."LopHocId"
        AND x."ThuTrongTuan" = EXTRACT(ISODOW FROM b."Ngay")::int + 1
      ORDER BY x."GioBatDau" LIMIT 1
    ) ll ON TRUE
    ${where}
    ORDER BY b."Ngay", b."SoThuTu"`, params);
  res.json(r.rows);
}));

// Không cho chuyển buổi học sang "DaHoanThanh" khi buổi học chưa kết thúc theo giờ VN.
function parseStatus(value) {
  return value === undefined || value === null ? null : String(value).trim();
}

router.patch('/:id/trang-thai', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  const allowed = ['DaLenLich', 'DaHoanThanh', 'Huy'];
  const trangThai = parseStatus(req.body.trang_thai);
  if (!allowed.includes(trangThai)) {
    return res.status(400).json({ message: 'Trạng thái buổi học không hợp lệ' });
  }
  const info = await db.query(`
    SELECT b."BuoiHocId", b."TrangThai", l."TrangThai" AS trang_thai_lop,
           COALESCE((b."Ngay" + ll."GioKetThuc") <= ${VN_NOW}, FALSE) AS da_ket_thuc
    FROM "BuoiHoc" b
    JOIN "LopHoc" l ON l."LopHocId" = b."LopHocId"
    LEFT JOIN LATERAL (
      SELECT x."GioKetThuc" FROM "LichLop" x
      WHERE x."LopHocId" = b."LopHocId"
        AND x."ThuTrongTuan" = EXTRACT(ISODOW FROM b."Ngay")::int + 1
      ORDER BY x."GioBatDau" LIMIT 1
    ) ll ON TRUE
    WHERE b."BuoiHocId"=$1`, [req.params.id]);
  if (!info.rowCount) return res.status(404).json({ message: 'Không tìm thấy buổi học' });
  const session = info.rows[0];
  if (session.trang_thai_lop === 'HUY') {
    return res.status(409).json({ message: 'Lớp học đã bị hủy, không thể cập nhật buổi học' });
  }
  if (trangThai === 'DaHoanThanh' && session.da_ket_thuc !== true) {
    return res.status(409).json({ message: 'Buổi học chưa kết thúc, chưa thể đánh dấu hoàn thành' });
  }
  const r = await db.query(
    'UPDATE "BuoiHoc" SET "TrangThai"=$1 WHERE "BuoiHocId"=$2 RETURNING "BuoiHocId" AS id, "TrangThai" AS trang_thai',
    [trangThai, req.params.id]
  );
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
