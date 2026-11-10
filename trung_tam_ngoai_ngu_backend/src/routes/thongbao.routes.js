const router = require('express').Router();
const db = require('../config/db');
const { authenticate, authorize } = require('../middleware/auth');
const asyncHandler = require('../utils/asyncHandler');

router.get('/', authenticate, asyncHandler(async (req, res) => {
  const { lop } = req.query;
  const params = [];
  let where = '';
  if (lop) { params.push(lop); where = 'WHERE t."LopHocId"=$1'; }
  const r = await db.query(`
    SELECT t."ThongBaoId" AS id, t."LopHocId" AS lop_id,
           t."TieuDe" AS tieu_de, t."NoiDung" AS noi_dung, t."DangLuc" AS dang_luc,
           l."MaLop" AS ma_lop, k."Ten" AS ten_khoa_hoc
    FROM "ThongBaoLop" t
    JOIN "LopHoc" l ON l."LopHocId" = t."LopHocId"
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    ${where}
    ORDER BY t."DangLuc" DESC`, params);
  res.json(r.rows);
}));

router.post('/', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  const { lop_id, tieu_de, noi_dung } = req.body;
  if (!lop_id || !tieu_de || !noi_dung) {
    return res.status(400).json({ message: 'Thiếu lớp, tiêu đề hoặc nội dung' });
  }
  const r = await db.query(`
    INSERT INTO "ThongBaoLop"("LopHocId","TieuDe","NoiDung")
    VALUES($1,$2,$3)
    RETURNING "ThongBaoId" AS id, "LopHocId" AS lop_id, "TieuDe" AS tieu_de,
              "NoiDung" AS noi_dung, "DangLuc" AS dang_luc`,
  [lop_id, tieu_de, noi_dung]);
  res.status(201).json(r.rows[0]);
}));

router.delete('/:id', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  const r = await db.query('DELETE FROM "ThongBaoLop" WHERE "ThongBaoId"=$1', [req.params.id]);
  if (!r.rowCount) return res.status(404).json({ message: 'Không tìm thấy thông báo' });
  res.json({ message: 'Đã xóa thông báo' });
}));

module.exports = router;
