const router = require('express').Router();
const db = require('../config/db');
const { authenticate, authorize } = require('../middleware/auth');
const asyncHandler = require('../utils/asyncHandler');

router.get('/', authenticate, asyncHandler(async (req, res) => {
  const r = await db.query(`
    SELECT m."MonHocId" AS id, m."Ten" AS ten,
           COUNT(k."KhoaHocId")::int AS so_khoa_hoc
    FROM "MonHoc" m
    LEFT JOIN "KhoaHoc" k ON k."MonId" = m."MonHocId"
    GROUP BY m."MonHocId", m."Ten"
    ORDER BY m."Ten"`);
  res.json(r.rows);
}));

router.post('/', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const ten = (req.body.ten || '').trim();
  if (!ten) return res.status(400).json({ message: 'Tên môn học không được để trống' });
  const r = await db.query(
    'INSERT INTO "MonHoc"("Ten") VALUES($1) RETURNING "MonHocId" AS id, "Ten" AS ten',
    [ten]
  );
  res.status(201).json(r.rows[0]);
}));

router.put('/:id', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const ten = (req.body.ten || '').trim();
  if (!ten) return res.status(400).json({ message: 'Tên môn học không được để trống' });
  const r = await db.query(
    'UPDATE "MonHoc" SET "Ten"=$1 WHERE "MonHocId"=$2 RETURNING "MonHocId" AS id, "Ten" AS ten',
    [ten, req.params.id]
  );
  if (!r.rowCount) return res.status(404).json({ message: 'Không tìm thấy môn học' });
  res.json(r.rows[0]);
}));

router.delete('/:id', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  try {
    const r = await db.query('DELETE FROM "MonHoc" WHERE "MonHocId"=$1', [req.params.id]);
    if (!r.rowCount) return res.status(404).json({ message: 'Không tìm thấy môn học' });
    res.json({ message: 'Đã xóa môn học' });
  } catch (err) {
    if (err.code === '23503') return res.status(409).json({ message: 'Không thể xóa vì đang có khóa học sử dụng' });
    throw err;
  }
}));

module.exports = router;
