const router = require('express').Router();
const db = require('../config/db');
const { authenticate, authorize } = require('../middleware/auth');
const asyncHandler = require('../utils/asyncHandler');

router.get('/', authenticate, authorize('ADMIN','STAFF','TEACHER'), asyncHandler(async (req,res) => {
  const r = await db.query('SELECT * FROM hoc_vien ORDER BY id DESC');
  res.json(r.rows);
}));

router.post('/ghi-danh', authenticate, authorize('ADMIN','STAFF'), asyncHandler(async (req,res) => {
  const { hoc_vien_id, lop_id } = req.body;
  if (!hoc_vien_id || !lop_id) return res.status(400).json({message:'Thieu hoc_vien_id hoac lop_id'});
  const c = await db.connect();
  try {
    await c.query('BEGIN');
    const cls = await c.query('SELECT * FROM lop_hoc WHERE id=$1 FOR UPDATE',[lop_id]);
    if (!cls.rowCount) { await c.query('ROLLBACK'); return res.status(404).json({message:'Khong tim thay lop'}); }
    const count = await c.query(
      "SELECT COUNT(*)::int AS total FROM ghi_danh WHERE lop_id=$1 AND trang_thai='DANG_HOC'",[lop_id]);
    if (count.rows[0].total >= cls.rows[0].si_so_toi_da) {
      await c.query('ROLLBACK');
      return res.status(409).json({message:'Lop da day si so toi da'});
    }
    const result = await c.query(
      "INSERT INTO ghi_danh(hoc_vien_id,lop_id) VALUES($1,$2) RETURNING *",
      [hoc_vien_id,lop_id]);
    await c.query('COMMIT');
    res.status(201).json(result.rows[0]);
  } catch(err) {
    await c.query('ROLLBACK');
    if (err.code === '23505') return res.status(409).json({message:'Hoc vien da ghi danh lop nay'});
    throw err;
  } finally { c.release(); }
}));

module.exports = router;
