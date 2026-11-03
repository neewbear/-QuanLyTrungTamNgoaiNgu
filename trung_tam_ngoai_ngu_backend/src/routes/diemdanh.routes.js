const router = require('express').Router();
const db = require('../config/db');
const { authenticate, authorize } = require('../middleware/auth');
const asyncHandler = require('../utils/asyncHandler');

router.post('/', authenticate, authorize('ADMIN','STAFF','TEACHER'), asyncHandler(async (req,res) => {
  const { buoi_hoc_id, danh_sach } = req.body;
  if (!buoi_hoc_id || !Array.isArray(danh_sach) || danh_sach.length === 0)
    return res.status(400).json({message:'Can buoi_hoc_id va danh_sach'});
  const allowed = ['CO_MAT','VANG_PHEP','VANG_KHONG_PHEP','DI_TRE'];
  const c = await db.connect();
  try {
    await c.query('BEGIN');
    const session = await c.query('SELECT id FROM buoi_hoc WHERE id=$1 FOR UPDATE',[buoi_hoc_id]);
    if (!session.rowCount) { await c.query('ROLLBACK'); return res.status(404).json({message:'Khong tim thay buoi hoc'}); }
    for (const item of danh_sach) {
      if (!item.hoc_vien_id || !allowed.includes(item.trang_thai)) {
        await c.query('ROLLBACK');
        return res.status(400).json({message:'Du lieu diem danh khong hop le'});
      }
      await c.query(`
        INSERT INTO diem_danh(buoi_hoc_id,hoc_vien_id,trang_thai,ghi_chu,nguoi_diem_danh)
        VALUES($1,$2,$3,$4,$5)
        ON CONFLICT(buoi_hoc_id,hoc_vien_id)
        DO UPDATE SET trang_thai=EXCLUDED.trang_thai, ghi_chu=EXCLUDED.ghi_chu,
                      nguoi_diem_danh=EXCLUDED.nguoi_diem_danh`,
      [buoi_hoc_id,item.hoc_vien_id,item.trang_thai,item.ghi_chu || null,req.user.id]);
    }
    await c.query('COMMIT');
    res.json({message:'Luu diem danh thanh cong',so_luong:danh_sach.length});
  } catch(err) {
    await c.query('ROLLBACK'); throw err;
  } finally { c.release(); }
}));

module.exports = router;
