const router = require('express').Router();
const db = require('../config/db');
const { authenticate, authorize } = require('../middleware/auth');
const asyncHandler = require('../utils/asyncHandler');

const STATUS_MAP = {
  CO_MAT: 'CoMat', CoMat: 'CoMat',
  DI_TRE: 'DiMuon', DiMuon: 'DiMuon',
  VANG_PHEP: 'VangCoPhep', VangCoPhep: 'VangCoPhep',
  VANG_KHONG_PHEP: 'VangKhongPhep', VangKhongPhep: 'VangKhongPhep'
};

router.get('/', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  const { buoi_hoc_id } = req.query;
  if (!buoi_hoc_id) return res.status(400).json({ message: 'Thiếu buoi_hoc_id' });
  const r = await db.query(`
    SELECT dd."DiemDanhId" AS id, dd."BuoiHocId" AS buoi_hoc_id,
           dd."HocVienId" AS hoc_vien_id, hv."HoTen" AS ho_ten,
           dd."TrangThai" AS trang_thai, dd."GhiChu" AS ghi_chu
    FROM "DiemDanh" dd
    JOIN "HocVien" hv ON hv."HocVienId" = dd."HocVienId"
    WHERE dd."BuoiHocId"=$1
    ORDER BY hv."HoTen"`, [buoi_hoc_id]);
  res.json(r.rows);
}));

router.post('/', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  const { buoi_hoc_id, danh_sach } = req.body;
  if (!buoi_hoc_id || !Array.isArray(danh_sach) || danh_sach.length === 0) {
    return res.status(400).json({ message: 'Cần buoi_hoc_id và danh_sach' });
  }
  const client = await db.connect();
  try {
    await client.query('BEGIN');
    const session = await client.query(
      'SELECT "BuoiHocId", "LopHocId" FROM "BuoiHoc" WHERE "BuoiHocId"=$1 FOR UPDATE',
      [buoi_hoc_id]
    );
    if (!session.rowCount) {
      await client.query('ROLLBACK');
      return res.status(404).json({ message: 'Không tìm thấy buổi học' });
    }
    const lopId = session.rows[0].LopHocId;

    for (const item of danh_sach) {
      const status = STATUS_MAP[item.trang_thai];
      if (!item.hoc_vien_id || !status) {
        await client.query('ROLLBACK');
        return res.status(400).json({ message: 'Dữ liệu điểm danh không hợp lệ' });
      }
      const enrolled = await client.query(`
        SELECT 1 FROM "GhiDanh"
        WHERE "HocVienId"=$1 AND "LopHocId"=$2 AND "TrangThai"='DangHoc'`,
      [item.hoc_vien_id, lopId]);
      if (!enrolled.rowCount) {
        await client.query('ROLLBACK');
        return res.status(400).json({ message: `Học viên ${item.hoc_vien_id} không thuộc lớp này` });
      }
      await client.query(`
        INSERT INTO "DiemDanh"("BuoiHocId","HocVienId","TrangThai","GhiChu")
        VALUES($1,$2,$3,$4)
        ON CONFLICT ("BuoiHocId","HocVienId")
        DO UPDATE SET "TrangThai"=EXCLUDED."TrangThai", "GhiChu"=EXCLUDED."GhiChu"`,
      [buoi_hoc_id, item.hoc_vien_id, status, item.ghi_chu || null]);
    }
    await client.query('COMMIT');
    res.json({ message: 'Lưu điểm danh thành công', so_luong: danh_sach.length });
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
}));

module.exports = router;
