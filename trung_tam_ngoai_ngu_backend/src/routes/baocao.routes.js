const router = require('express').Router();
const db = require('../config/db');
const { authenticate, authorize } = require('../middleware/auth');
const asyncHandler = require('../utils/asyncHandler');

router.get('/chuyen-can', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  const { tu, den } = req.query;
  const r = await db.query(`
    SELECT "LopHocId" AS lop_id, "MaLop" AS ma_lop,
           "TongLuotDiemDanh"::int AS tong_luot,
           "CoMat"::int AS co_mat, "DiMuon"::int AS di_muon,
           "VangCoPhep"::int AS vang_co_phep, "VangKhongPhep"::int AS vang_khong_phep,
           "TyLeChuyenCan" AS ty_le_chuyen_can
    FROM public."BaoCaoChuyenCan"($1::date, $2::date)`,
  [tu || null, den || null]);
  res.json(r.rows);
}));

router.get('/diem-trung-binh', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  const { lop, giaoVien } = req.query;
  const params = [];
  const where = [];
  if (lop) { params.push(lop); where.push(`l."LopHocId"=$${params.length}`); }
  if (giaoVien) { params.push(giaoVien); where.push(`g."GiaoVienId"=$${params.length}`); }
  const whereSql = where.length ? `WHERE ${where.join(' AND ')}` : '';
  const r = await db.query(`
    SELECT g."GiaoVienId" AS giao_vien_id, g."HoTen" AS ten_giao_vien,
           COUNT(DISTINCT l."LopHocId")::int AS so_lop,
           COUNT(d."DiemId")::int AS so_diem,
           ROUND(AVG(d."DiemSo")::numeric, 2) AS diem_trung_binh
    FROM "GiaoVien" g
    LEFT JOIN "LopHoc" l ON l."GiaoVienId" = g."GiaoVienId"
    LEFT JOIN "Diem" d ON d."LopHocId" = l."LopHocId"
    ${whereSql}
    GROUP BY g."GiaoVienId", g."HoTen"
    ORDER BY g."HoTen"`, params);
  res.json(r.rows);
}));

router.get('/doanh-thu', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const r = await db.query(`
    SELECT k."KhoaHocId" AS khoa_hoc_id, k."Ten" AS ten_khoa_hoc,
           COUNT(DISTINCT gd."GhiDanhId")::int AS so_ghi_danh,
           COALESCE(SUM(pt."SoTien"),0) AS doanh_thu
    FROM "KhoaHoc" k
    LEFT JOIN "LopHoc" l ON l."KhoaHocId" = k."KhoaHocId"
    LEFT JOIN "GhiDanh" gd ON gd."LopHocId" = l."LopHocId"
    LEFT JOIN "PhieuThu" pt ON pt."GhiDanhId" = gd."GhiDanhId"
    GROUP BY k."KhoaHocId", k."Ten"
    ORDER BY doanh_thu DESC`);
  res.json(r.rows);
}));

router.get('/thu-lao-giao-vien', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const r = await db.query(`
    SELECT "GiaoVienId" AS giao_vien_id, "HoTen" AS ten_giao_vien,
           "SoBuoiDaLenLich"::int AS so_buoi, "SoTietDuKien"::int AS so_tiet,
           "ThuLaoMoiTiet" AS thu_lao_moi_tiet, "TongThuLaoDuKien" AS tong_thu_lao
    FROM public."BaoCaoThuLaoGiaoVien"()`);
  res.json(r.rows);
}));

module.exports = router;
