const router = require('express').Router();
const db = require('../config/db');
const { authenticate, authorize } = require('../middleware/auth');
const asyncHandler = require('../utils/asyncHandler');

router.get('/', authenticate, asyncHandler(async (req, res) => {
  const { khoaHoc } = req.query;
  const params = [];
  let where = '';
  if (khoaHoc) { params.push(khoaHoc); where = 'WHERE dd."KhoaHocId"=$1'; }
  const r = await db.query(`
    SELECT dd."DauDiemId" AS id, dd."KhoaHocId" AS khoa_hoc_id,
           dd."Ten" AS ten, dd."HeSo" AS he_so,
           k."Ten" AS ten_khoa_hoc
    FROM "DauDiem" dd
    JOIN "KhoaHoc" k ON k."KhoaHocId" = dd."KhoaHocId"
    ${where}
    ORDER BY dd."KhoaHocId", dd."DauDiemId"`, params);
  res.json(r.rows);
}));

router.post('/', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const { khoa_hoc_id, ten, he_so } = req.body;
  if (!khoa_hoc_id || !ten || !(Number(he_so) > 0)) {
    return res.status(400).json({ message: 'Thiếu khóa học, tên đầu điểm hoặc hệ số > 0' });
  }
  const r = await db.query(`
    INSERT INTO "DauDiem"("KhoaHocId","Ten","HeSo")
    VALUES($1,$2,$3)
    RETURNING "DauDiemId" AS id, "KhoaHocId" AS khoa_hoc_id, "Ten" AS ten, "HeSo" AS he_so`,
  [khoa_hoc_id, ten, he_so]);
  res.status(201).json(r.rows[0]);
}));

router.put('/:id', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const { ten, he_so } = req.body;
  if (!ten || !(Number(he_so) > 0)) {
    return res.status(400).json({ message: 'Tên và hệ số > 0 là bắt buộc' });
  }
  const r = await db.query(
    'UPDATE "DauDiem" SET "Ten"=$1, "HeSo"=$2 WHERE "DauDiemId"=$3 RETURNING "DauDiemId" AS id, "Ten" AS ten, "HeSo" AS he_so',
    [ten, he_so, req.params.id]
  );
  if (!r.rowCount) return res.status(404).json({ message: 'Không tìm thấy đầu điểm' });
  res.json(r.rows[0]);
}));

router.delete('/:id', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  try {
    const r = await db.query('DELETE FROM "DauDiem" WHERE "DauDiemId"=$1', [req.params.id]);
    if (!r.rowCount) return res.status(404).json({ message: 'Không tìm thấy đầu điểm' });
    res.json({ message: 'Đã xóa đầu điểm' });
  } catch (err) {
    if (err.code === '23503') return res.status(409).json({ message: 'Không thể xóa vì đã có điểm' });
    throw err;
  }
}));

module.exports = router;
