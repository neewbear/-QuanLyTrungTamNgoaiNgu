const router = require('express').Router();
const db = require('../config/db');
const { authenticate, authorize } = require('../middleware/auth');
const asyncHandler = require('../utils/asyncHandler');

router.get('/', authenticate, asyncHandler(async (req, res) => {
  const r = await db.query(`
    SELECT p."PhongHocId" AS id, p."TenPhong" AS ten_phong, p."SucChua" AS suc_chua,
           COUNT(l."LopHocId")::int AS so_lop
    FROM "PhongHoc" p
    LEFT JOIN "LopHoc" l ON l."PhongId" = p."PhongHocId"
    GROUP BY p."PhongHocId"
    ORDER BY p."TenPhong"`);
  res.json(r.rows);
}));

router.post('/', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const { ten_phong, suc_chua } = req.body;
  if (!ten_phong || !(Number(suc_chua) > 0)) {
    return res.status(400).json({ message: 'Tên phòng và sức chứa (> 0) là bắt buộc' });
  }
  const r = await db.query(
    'INSERT INTO "PhongHoc"("TenPhong","SucChua") VALUES($1,$2) RETURNING "PhongHocId" AS id, "TenPhong" AS ten_phong, "SucChua" AS suc_chua',
    [ten_phong, suc_chua]
  );
  res.status(201).json(r.rows[0]);
}));

router.put('/:id', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const { ten_phong, suc_chua } = req.body;
  if (!ten_phong || !(Number(suc_chua) > 0)) {
    return res.status(400).json({ message: 'Tên phòng và sức chứa (> 0) là bắt buộc' });
  }
  const r = await db.query(
    'UPDATE "PhongHoc" SET "TenPhong"=$1, "SucChua"=$2 WHERE "PhongHocId"=$3 RETURNING "PhongHocId" AS id, "TenPhong" AS ten_phong, "SucChua" AS suc_chua',
    [ten_phong, suc_chua, req.params.id]
  );
  if (!r.rowCount) return res.status(404).json({ message: 'Không tìm thấy phòng học' });
  res.json(r.rows[0]);
}));

router.delete('/:id', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  try {
    const r = await db.query('DELETE FROM "PhongHoc" WHERE "PhongHocId"=$1', [req.params.id]);
    if (!r.rowCount) return res.status(404).json({ message: 'Không tìm thấy phòng học' });
    res.json({ message: 'Đã xóa phòng học' });
  } catch (err) {
    if (err.code === '23503') return res.status(409).json({ message: 'Không thể xóa vì đang có lớp học sử dụng' });
    throw err;
  }
}));

module.exports = router;
