const router = require('express').Router();
const db = require('../config/db');
const { authenticate, authorize } = require('../middleware/auth');
const asyncHandler = require('../utils/asyncHandler');

const HINH_THUC = ['TIEN_MAT', 'CHUYEN_KHOAN', 'THE'];

router.post('/phieu-thu', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const { ghi_danh_id, so_tien, hinh_thuc } = req.body;
  if (!ghi_danh_id || !(Number(so_tien) > 0) || !HINH_THUC.includes(hinh_thuc)) {
    return res.status(400).json({ message: 'Thông tin phiếu thu không hợp lệ' });
  }
  const r = await db.query(`
    INSERT INTO "PhieuThu"("GhiDanhId","SoTien","HinhThuc","NguoiThuId")
    VALUES($1,$2,$3,$4)
    RETURNING "PhieuThuId" AS id, "GhiDanhId" AS ghi_danh_id, "SoTien" AS so_tien,
              "HinhThuc" AS hinh_thuc, "ThoiDiem" AS thoi_diem, "NguoiThuId" AS nguoi_thu_id`,
  [ghi_danh_id, so_tien, hinh_thuc, req.user.id]);
  res.status(201).json(r.rows[0]);
}));

router.get('/phieu-thu', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const { lop, hoc_vien } = req.query;
  const params = [];
  const where = [];
  if (lop) { params.push(lop); where.push(`l."LopHocId"=$${params.length}`); }
  if (hoc_vien) { params.push(hoc_vien); where.push(`hv."HocVienId"=$${params.length}`); }
  const whereSql = where.length ? `WHERE ${where.join(' AND ')}` : '';
  const r = await db.query(`
    SELECT pt."PhieuThuId" AS id, pt."GhiDanhId" AS ghi_danh_id,
           pt."SoTien" AS so_tien, pt."HinhThuc" AS hinh_thuc,
           pt."ThoiDiem" AS thoi_diem,
           hv."HocVienId" AS hoc_vien_id, hv."HoTen" AS ho_ten,
           l."MaLop" AS ma_lop, k."Ten" AS ten_khoa_hoc,
           nd."TenDangNhap" AS nguoi_thu
    FROM "PhieuThu" pt
    JOIN "GhiDanh" gd ON gd."GhiDanhId" = pt."GhiDanhId"
    JOIN "HocVien" hv ON hv."HocVienId" = gd."HocVienId"
    JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    LEFT JOIN "NguoiDung" nd ON nd."NguoiDungId" = pt."NguoiThuId"
    ${whereSql}
    ORDER BY pt."ThoiDiem" DESC`, params);
  res.json(r.rows);
}));

router.get('/cong-no', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const { lop, quaHan } = req.query;
  const params = [];
  const where = [`gd."TrangThai"='DangHoc'`];
  if (lop) { params.push(lop); where.push(`l."LopHocId"=$${params.length}`); }
  const r = await db.query(`
    SELECT gd."GhiDanhId" AS ghi_danh_id, hv."HocVienId" AS hoc_vien_id,
           hv."HoTen" AS ho_ten, l."MaLop" AS ma_lop, k."Ten" AS ten_khoa_hoc,
           k."HocPhi" AS hoc_phi, COALESCE(SUM(pt."SoTien"),0) AS da_dong,
           GREATEST(k."HocPhi" - COALESCE(SUM(pt."SoTien"),0),0) AS con_no,
           (gd."NgayGhiDanh" + INTERVAL '30 days')::date AS han_thanh_toan,
           ((gd."NgayGhiDanh" + INTERVAL '30 days')::date < CURRENT_DATE
             AND k."HocPhi" - COALESCE(SUM(pt."SoTien"),0) > 0) AS qua_han
    FROM "GhiDanh" gd
    JOIN "HocVien" hv ON hv."HocVienId" = gd."HocVienId"
    JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    LEFT JOIN "PhieuThu" pt ON pt."GhiDanhId" = gd."GhiDanhId"
    WHERE ${where.join(' AND ')}
    GROUP BY gd."GhiDanhId", hv."HocVienId", l."MaLop", k."Ten", k."HocPhi", gd."NgayGhiDanh"
    HAVING k."HocPhi" - COALESCE(SUM(pt."SoTien"),0) > 0
    ORDER BY con_no DESC`, params);
  res.json(quaHan === 'true' ? r.rows.filter(x => x.qua_han) : r.rows);
}));

router.get('/hoc-vien/:id/lich-su-dong-tien', authenticate, asyncHandler(async (req, res) => {
  const isStaff = ['ADMIN', 'GIAO_VIEN'].includes(req.user.vai_tro);
  if (!isStaff) {
    let own = null;
    if (req.user.vai_tro === 'HOC_VIEN') {
      const q = await db.query('SELECT "HocVienId" FROM "HocVien" WHERE "NguoiDungId"=$1', [req.user.id]);
      own = q.rows[0]?.HocVienId;
    } else if (req.user.vai_tro === 'PHU_HUYNH') {
      const q = await db.query('SELECT "HocVienId" FROM "HocVien" WHERE "PhuHuynhNguoiDungId"=$1 LIMIT 1', [req.user.id]);
      own = q.rows[0]?.HocVienId;
    }
    if (!own || Number(own) !== Number(req.params.id)) {
      return res.status(403).json({ message: 'Bạn không có quyền xem dữ liệu này' });
    }
  }
  const r = await db.query(`
    SELECT pt."PhieuThuId" AS id, pt."SoTien" AS so_tien, pt."HinhThuc" AS hinh_thuc,
           pt."ThoiDiem" AS thoi_diem, l."MaLop" AS ma_lop, k."Ten" AS ten_khoa_hoc
    FROM "PhieuThu" pt
    JOIN "GhiDanh" gd ON gd."GhiDanhId" = pt."GhiDanhId"
    JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    WHERE gd."HocVienId"=$1
    ORDER BY pt."ThoiDiem" DESC`, [req.params.id]);
  res.json(r.rows);
}));

module.exports = router;
