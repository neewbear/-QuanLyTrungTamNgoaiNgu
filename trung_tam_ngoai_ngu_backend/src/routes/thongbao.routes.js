const router = require('express').Router();
const db = require('../config/db');
const { authenticate, authorize } = require('../middleware/auth');
const asyncHandler = require('../utils/asyncHandler');
const { parsePositiveInt, getTeacherIdByUser, assertClassManageable } = require('../utils/access');

const VN_NOW = `(CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh')`;

// Danh sách thông báo lớp cho ADMIN / GIÁO VIÊN.
// ADMIN thấy tất cả; GIÁO VIÊN chỉ thấy thông báo của lớp mình dạy. Lọc ?lop=<id>.
router.get('/', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  const params = [];
  const where = [];
  let teacherId = null;
  if (req.user.vai_tro === 'GIAO_VIEN') {
    teacherId = await getTeacherIdByUser(req.user);
    if (!teacherId) {
      return res.status(403).json({ message: 'Tài khoản giáo viên chưa liên kết hồ sơ giáo viên' });
    }
    params.push(teacherId);
    where.push(`l."GiaoVienId"=$${params.length}`);
  }
  if (req.query.lop) {
    const lopId = parsePositiveInt(req.query.lop);
    if (!lopId) return res.status(400).json({ message: 'Mã lớp học không hợp lệ' });
    params.push(lopId);
    where.push(`t."LopHocId"=$${params.length}`);
  }
  const whereSql = where.length ? `WHERE ${where.join(' AND ')}` : '';
  const r = await db.query(`
    SELECT t."ThongBaoId" AS id, t."LopHocId" AS lop_id,
           t."TieuDe" AS tieu_de, t."NoiDung" AS noi_dung, t."DangLuc" AS dang_luc,
           l."MaLop" AS ma_lop, k."Ten" AS ten_khoa_hoc,
           (SELECT COUNT(*)::int FROM "ThongBaoDaDoc" x WHERE x."ThongBaoId" = t."ThongBaoId") AS so_da_doc
    FROM "ThongBaoLop" t
    JOIN "LopHoc" l ON l."LopHocId" = t."LopHocId"
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    ${whereSql}
    ORDER BY t."DangLuc" DESC, t."ThongBaoId" DESC`, params);
  res.json(r.rows);
}));

// Đăng thông báo lớp mới: bắt buộc tiêu đề 3..200 ký tự, nội dung 5..1000 ký tự;
// lớp phải tồn tại, chưa bị hủy; giáo viên chỉ đăng được cho lớp mình dạy.
router.post('/', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  const lopId = parsePositiveInt(req.body.lop_id);
  if (!lopId) return res.status(400).json({ message: 'Chọn lớp học hợp lệ' });
  const tieuDe = String(req.body.tieu_de == null ? '' : req.body.tieu_de).trim();
  const noiDung = String(req.body.noi_dung == null ? '' : req.body.noi_dung).trim();
  if (tieuDe.length < 3 || tieuDe.length > 200) {
    return res.status(400).json({ message: 'Tiêu đề thông báo phải từ 3 đến 200 ký tự' });
  }
  if (noiDung.length < 5 || noiDung.length > 1000) {
    return res.status(400).json({ message: 'Nội dung thông báo phải từ 5 đến 1000 ký tự' });
  }
  const access = await assertClassManageable(db, req.user, lopId);
  if (!access.ok) return res.status(access.status).json({ message: access.message });
  if (access.cls.TrangThai === 'HUY') {
    return res.status(409).json({ message: 'Lớp học đã bị hủy, không thể đăng thông báo' });
  }
  const r = await db.query(`
    INSERT INTO "ThongBaoLop"("LopHocId","TieuDe","NoiDung","DangLuc")
    VALUES($1,$2,$3, ${VN_NOW})
    RETURNING "ThongBaoId" AS id, "LopHocId" AS lop_id, "TieuDe" AS tieu_de,
              "NoiDung" AS noi_dung, "DangLuc" AS dang_luc`,
  [lopId, tieuDe, noiDung]);
  res.status(201).json({
    ...r.rows[0],
    ma_lop: access.cls.MaLop,
    ten_khoa_hoc: access.cls.ten_khoa_hoc,
    so_da_doc: 0,
    message: 'Đã đăng thông báo lớp'
  });
}));

// Xóa thông báo: ADMIN xóa mọi thông báo; GIÁO VIÊN chỉ xóa thông báo lớp mình dạy.
router.delete('/:id', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  const id = parsePositiveInt(req.params.id);
  if (!id) return res.status(400).json({ message: 'Mã thông báo không hợp lệ' });
  const cur = await db.query(
    `SELECT t."ThongBaoId", t."LopHocId", l."GiaoVienId"
     FROM "ThongBaoLop" t JOIN "LopHoc" l ON l."LopHocId" = t."LopHocId"
     WHERE t."ThongBaoId"=$1`, [id]
  );
  if (!cur.rowCount) return res.status(404).json({ message: 'Không tìm thấy thông báo' });
  if (req.user.vai_tro === 'GIAO_VIEN') {
    const teacherId = await getTeacherIdByUser(req.user);
    if (!teacherId || Number(cur.rows[0].GiaoVienId) !== teacherId) {
      return res.status(403).json({ message: 'Bạn chỉ được xóa thông báo của lớp mình dạy' });
    }
  }
  await db.query('DELETE FROM "ThongBaoLop" WHERE "ThongBaoId"=$1', [id]);
  res.json({ message: 'Đã xóa thông báo' });
}));

module.exports = router;
