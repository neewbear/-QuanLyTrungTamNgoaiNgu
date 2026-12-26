const router = require('express').Router();
const db = require('../config/db');
const { authenticate, authorize } = require('../middleware/auth');
const asyncHandler = require('../utils/asyncHandler');
const { parsePositiveInt, getTeacherIdByUser, assertClassManageable } = require('../utils/access');

const VN_NOW = `(CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh')`;
const LOAI = ['PDF', 'BAI_DOC', 'VIDEO', 'BAI_TAP', 'KHAC'];

function validatePayload(body) {
  const tieuDe = String(body.tieu_de == null ? '' : body.tieu_de).trim();
  const moTa = String(body.mo_ta == null ? '' : body.mo_ta).trim();
  const loai = String(body.loai == null ? 'PDF' : body.loai).trim().toUpperCase();
  const dungLuong = String(body.dung_luong == null ? '' : body.dung_luong).trim();
  const duongDan = String(body.duong_dan == null ? '' : body.duong_dan).trim();
  if (tieuDe.length < 1 || tieuDe.length > 200) {
    return { error: 'Tiêu đề tài liệu phải từ 1 đến 200 ký tự' };
  }
  if (moTa.length > 500) return { error: 'Mô tả tài liệu tối đa 500 ký tự' };
  if (!LOAI.includes(loai)) {
    return { error: 'Loại tài liệu phải là PDF, BAI_DOC, VIDEO, BAI_TAP hoặc KHAC' };
  }
  if (dungLuong.length > 30) return { error: 'Dung lượng tối đa 30 ký tự' };
  if (duongDan.length > 500) return { error: 'Đường dẫn tối đa 500 ký tự' };
  if (duongDan && /\s/.test(duongDan)) return { error: 'Đường dẫn không được chứa khoảng trắng' };
  return {
    value: {
      tieuDe, moTa: moTa || null, loai,
      dungLuong: dungLuong || null, duongDan: duongDan || null
    }
  };
}

// Danh sách tài liệu của các lớp (ADMIN: tất cả; GIÁO VIÊN: lớp mình dạy). Lọc ?lop=<id>.
router.get('/', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  const params = [];
  const where = [];
  if (req.user.vai_tro === 'GIAO_VIEN') {
    const teacherId = await getTeacherIdByUser(req.user);
    if (!teacherId) return res.status(403).json({ message: 'Tài khoản giáo viên chưa liên kết hồ sơ giáo viên' });
    params.push(teacherId);
    where.push(`l."GiaoVienId"=$${params.length}`);
  }
  if (req.query.lop) {
    const lopId = parsePositiveInt(req.query.lop);
    if (!lopId) return res.status(400).json({ message: 'Mã lớp học không hợp lệ' });
    params.push(lopId);
    where.push(`tl."LopHocId"=$${params.length}`);
  }
  const whereSql = where.length ? `WHERE ${where.join(' AND ')}` : '';
  const r = await db.query(`
    SELECT tl."TaiLieuId" AS id, tl."LopHocId" AS lop_id, l."MaLop" AS ma_lop,
           l."TrangThai" AS trang_thai_lop, k."Ten" AS ten_khoa_hoc,
           g."HoTen" AS ten_giao_vien,
           tl."TieuDe" AS tieu_de, tl."MoTa" AS mo_ta, tl."Loai" AS loai,
           tl."DungLuong" AS dung_luong, tl."DuongDan" AS duong_dan,
           tl."NgayDang" AS ngay_dang
    FROM "TaiLieu" tl
    JOIN "LopHoc" l ON l."LopHocId" = tl."LopHocId"
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    JOIN "GiaoVien" g ON g."GiaoVienId" = l."GiaoVienId"
    ${whereSql}
    ORDER BY tl."NgayDang" DESC, tl."TaiLieuId" DESC`, params);
  res.json(r.rows);
}));

router.post('/', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  const lopId = parsePositiveInt(req.body.lop_id);
  if (!lopId) return res.status(400).json({ message: 'Chọn lớp học hợp lệ' });
  const checked = validatePayload(req.body);
  if (checked.error) return res.status(400).json({ message: checked.error });
  const access = await assertClassManageable(db, req.user, lopId);
  if (!access.ok) return res.status(access.status).json({ message: access.message });
  if (access.cls.TrangThai === 'HUY') {
    return res.status(409).json({ message: 'Lớp học đã bị hủy, không thể thêm tài liệu' });
  }
  const v = checked.value;
  const r = await db.query(`
    INSERT INTO "TaiLieu"("LopHocId","TieuDe","MoTa","Loai","DungLuong","DuongDan","NgayDang")
    VALUES($1,$2,$3,$4,$5,$6, ${VN_NOW})
    RETURNING "TaiLieuId" AS id, "LopHocId" AS lop_id, "TieuDe" AS tieu_de, "MoTa" AS mo_ta,
              "Loai" AS loai, "DungLuong" AS dung_luong, "DuongDan" AS duong_dan, "NgayDang" AS ngay_dang`,
  [lopId, v.tieuDe, v.moTa, v.loai, v.dungLuong, v.duongDan]);
  res.status(201).json({
    ...r.rows[0],
    ma_lop: access.cls.MaLop,
    ten_khoa_hoc: access.cls.ten_khoa_hoc,
    message: 'Đã thêm tài liệu'
  });
}));

router.put('/:id', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  const id = parsePositiveInt(req.params.id);
  if (!id) return res.status(400).json({ message: 'Mã tài liệu không hợp lệ' });
  const cur = await db.query('SELECT "TaiLieuId", "LopHocId" FROM "TaiLieu" WHERE "TaiLieuId"=$1', [id]);
  if (!cur.rowCount) return res.status(404).json({ message: 'Không tìm thấy tài liệu' });
  const access = await assertClassManageable(db, req.user, cur.rows[0].LopHocId);
  if (!access.ok) return res.status(access.status).json({ message: access.message });
  if (access.cls.TrangThai === 'HUY') {
    return res.status(409).json({ message: 'Lớp học đã bị hủy, không thể sửa tài liệu' });
  }
  const checked = validatePayload(req.body);
  if (checked.error) return res.status(400).json({ message: checked.error });
  const v = checked.value;
  const r = await db.query(`
    UPDATE "TaiLieu"
    SET "TieuDe"=$2, "MoTa"=$3, "Loai"=$4, "DungLuong"=$5, "DuongDan"=$6
    WHERE "TaiLieuId"=$1
    RETURNING "TaiLieuId" AS id, "LopHocId" AS lop_id, "TieuDe" AS tieu_de, "MoTa" AS mo_ta,
              "Loai" AS loai, "DungLuong" AS dung_luong, "DuongDan" AS duong_dan, "NgayDang" AS ngay_dang`,
  [id, v.tieuDe, v.moTa, v.loai, v.dungLuong, v.duongDan]);
  res.json({
    ...r.rows[0],
    ma_lop: access.cls.MaLop,
    ten_khoa_hoc: access.cls.ten_khoa_hoc,
    message: 'Đã cập nhật tài liệu'
  });
}));

router.delete('/:id', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  const id = parsePositiveInt(req.params.id);
  if (!id) return res.status(400).json({ message: 'Mã tài liệu không hợp lệ' });
  const cur = await db.query('SELECT "TaiLieuId", "LopHocId" FROM "TaiLieu" WHERE "TaiLieuId"=$1', [id]);
  if (!cur.rowCount) return res.status(404).json({ message: 'Không tìm thấy tài liệu' });
  const access = await assertClassManageable(db, req.user, cur.rows[0].LopHocId);
  if (!access.ok) return res.status(access.status).json({ message: access.message });
  await db.query('DELETE FROM "TaiLieu" WHERE "TaiLieuId"=$1', [id]);
  res.json({ message: 'Đã xóa tài liệu' });
}));

module.exports = router;
