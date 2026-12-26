const router = require('express').Router();
const db = require('../config/db');
const { authenticate, authorize } = require('../middleware/auth');
const asyncHandler = require('../utils/asyncHandler');
const { tuitionLockedSql } = require('../utils/tuition');

const VN_NOW = `(CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh')`;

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
           dd."TrangThai" AS trang_thai, dd."GhiChu" AS ghi_chu,
           (gd."GhiDanhId" IS NOT NULL AND ${tuitionLockedSql('gd', 'k', 'l')}) AS bi_khoa_hoc_phi,
           GREATEST(k."HocPhi" - COALESCE((SELECT SUM(pt."SoTien") FROM "PhieuThu" pt WHERE pt."GhiDanhId" = gd."GhiDanhId"), 0), 0) AS con_no
    FROM "DiemDanh" dd
    JOIN "HocVien" hv ON hv."HocVienId" = dd."HocVienId"
    JOIN "BuoiHoc" b ON b."BuoiHocId" = dd."BuoiHocId"
    JOIN "LopHoc" l ON l."LopHocId" = b."LopHocId"
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    LEFT JOIN "GhiDanh" gd ON gd."LopHocId" = l."LopHocId" AND gd."HocVienId" = dd."HocVienId"
      AND gd."TrangThai" IN ('DangHoc', 'HoanThanh')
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
      `SELECT b."BuoiHocId", b."LopHocId", b."TrangThai",
              ll."GioKetThuc",
              ((b."Ngay" + ll."GioKetThuc") <= ${VN_NOW}) AS da_ket_thuc
       FROM "BuoiHoc" b
       JOIN LATERAL (
         SELECT x."GioKetThuc" FROM "LichLop" x
         WHERE x."LopHocId" = b."LopHocId"
           AND x."ThuTrongTuan" = EXTRACT(ISODOW FROM b."Ngay")::int + 1
         ORDER BY x."GioBatDau" LIMIT 1
       ) ll ON TRUE
       WHERE b."BuoiHocId"=$1
       FOR UPDATE OF b`,
      [buoi_hoc_id]
    );
    if (!session.rowCount) {
      await client.query('ROLLBACK');
      return res.status(404).json({ message: 'Không tìm thấy buổi học' });
    }
    if (session.rows[0].TrangThai === 'Huy') {
      await client.query('ROLLBACK');
      return res.status(409).json({ message: 'Buổi học đã bị hủy, không thể điểm danh' });
    }
    if (session.rows[0].da_ket_thuc !== true) {
      await client.query('ROLLBACK');
      return res.status(409).json({ message: 'Buổi học chưa kết thúc, chưa thể điểm danh' });
    }
    const lopId = session.rows[0].LopHocId;

    for (const item of danh_sach) {
      const status = STATUS_MAP[item.trang_thai];
      if (!item.hoc_vien_id || !status) {
        await client.query('ROLLBACK');
        return res.status(400).json({ message: 'Dữ liệu điểm danh không hợp lệ' });
      }
      const enrolled = await client.query(`
        SELECT hv."HoTen" AS ho_ten, l."MaLop" AS ma_lop,
               (${tuitionLockedSql('gd', 'k', 'l')}) AS bi_khoa_hoc_phi
        FROM "GhiDanh" gd
        JOIN "HocVien" hv ON hv."HocVienId" = gd."HocVienId"
        JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
        JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
        WHERE gd."HocVienId"=$1 AND gd."LopHocId"=$2 AND gd."TrangThai"='DangHoc'`,
      [item.hoc_vien_id, lopId]);
      if (!enrolled.rowCount) {
        await client.query('ROLLBACK');
        return res.status(400).json({ message: `Học viên ${item.hoc_vien_id} không thuộc lớp này` });
      }
      if (enrolled.rows[0].bi_khoa_hoc_phi === true) {
        await client.query('ROLLBACK');
        return res.status(409).json({
          message: `Học viên ${enrolled.rows[0].ho_ten} (${enrolled.rows[0].ma_lop}) chưa hoàn tất học phí nên chưa đủ điều kiện điểm danh. Vui lòng thu học phí trước.`,
          hoc_vien_id: item.hoc_vien_id,
          bi_khoa_hoc_phi: true
        });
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
