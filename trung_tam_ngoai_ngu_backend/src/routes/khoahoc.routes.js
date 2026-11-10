const router = require('express').Router();
const db = require('../config/db');
const { authenticate, authorize } = require('../middleware/auth');
const asyncHandler = require('../utils/asyncHandler');

const SELECT = `
  SELECT k."KhoaHocId" AS id, k."MonId" AS mon_id, m."Ten" AS ten_mon,
         k."Ten" AS ten, k."TrinhDo" AS trinh_do, k."SoBuoi" AS so_buoi,
         k."HocPhi" AS hoc_phi,
         COUNT(l."LopHocId")::int AS so_lop
  FROM "KhoaHoc" k
  JOIN "MonHoc" m ON m."MonHocId" = k."MonId"
  LEFT JOIN "LopHoc" l ON l."KhoaHocId" = k."KhoaHocId"`;

router.get('/', authenticate, asyncHandler(async (req, res) => {
  const r = await db.query(`${SELECT} GROUP BY k."KhoaHocId", m."Ten" ORDER BY k."KhoaHocId" DESC`);
  res.json(r.rows);
}));

router.get('/:id', authenticate, asyncHandler(async (req, res) => {
  const r = await db.query(`${SELECT} WHERE k."KhoaHocId"=$1 GROUP BY k."KhoaHocId", m."Ten"`, [req.params.id]);
  if (!r.rowCount) return res.status(404).json({ message: 'Không tìm thấy khóa học' });
  res.json(r.rows[0]);
}));

router.post('/', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const { mon_id, ten, trinh_do, so_buoi, hoc_phi } = req.body;
  if (!mon_id || !ten || !so_buoi || hoc_phi === undefined) {
    return res.status(400).json({ message: 'Thiếu môn học, tên, số buổi hoặc học phí' });
  }
  if (!(Number(so_buoi) > 0) || !(Number(hoc_phi) >= 0)) {
    return res.status(400).json({ message: 'Số buổi phải > 0 và học phí phải >= 0' });
  }
  const r = await db.query(`
    INSERT INTO "KhoaHoc"("MonId","Ten","TrinhDo","SoBuoi","HocPhi")
    VALUES($1,$2,$3,$4,$5)
    RETURNING "KhoaHocId" AS id, "MonId" AS mon_id, "Ten" AS ten,
              "TrinhDo" AS trinh_do, "SoBuoi" AS so_buoi, "HocPhi" AS hoc_phi`,
  [mon_id, ten, trinh_do || null, so_buoi, hoc_phi]);
  res.status(201).json(r.rows[0]);
}));

router.put('/:id', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const { mon_id, ten, trinh_do, so_buoi, hoc_phi } = req.body;
  if (!mon_id || !ten || !so_buoi || hoc_phi === undefined) {
    return res.status(400).json({ message: 'Thiếu môn học, tên, số buổi hoặc học phí' });
  }
  const r = await db.query(`
    UPDATE "KhoaHoc"
    SET "MonId"=$1, "Ten"=$2, "TrinhDo"=$3, "SoBuoi"=$4, "HocPhi"=$5
    WHERE "KhoaHocId"=$6
    RETURNING "KhoaHocId" AS id, "MonId" AS mon_id, "Ten" AS ten,
              "TrinhDo" AS trinh_do, "SoBuoi" AS so_buoi, "HocPhi" AS hoc_phi`,
  [mon_id, ten, trinh_do || null, so_buoi, hoc_phi, req.params.id]);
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
