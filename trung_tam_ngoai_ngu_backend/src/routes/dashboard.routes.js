const router = require('express').Router();
const db = require('../config/db');
const { authenticate, authorize } = require('../middleware/auth');
const asyncHandler = require('../utils/asyncHandler');

router.get('/', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const [counts, revenue, attendance, recentClasses, upcoming] = await Promise.all([
    db.query(`
      SELECT
        (SELECT COUNT(*)::int FROM "HocVien") AS tong_hoc_vien,
        (SELECT COUNT(*)::int FROM "GiaoVien") AS tong_giao_vien,
        (SELECT COUNT(*)::int FROM "KhoaHoc") AS tong_khoa_hoc,
        (SELECT COUNT(*)::int FROM "LopHoc" WHERE "TrangThai" IN ('SAP_KHAI_GIANG','DANG_HOC')) AS lop_dang_mo`),
    db.query(`
      SELECT COALESCE(SUM("SoTien"),0) AS doanh_thu_thang
      FROM "PhieuThu"
      WHERE date_trunc('month', "ThoiDiem") = date_trunc('month', CURRENT_DATE)`),
    db.query(`
      SELECT ROUND(100.0 * COUNT(*) FILTER (WHERE "TrangThai" IN ('CoMat','DiMuon'))
             / NULLIF(COUNT(*),0), 2) AS ty_le_chuyen_can
      FROM "DiemDanh"`),
    db.query(`
      SELECT l."LopHocId" AS id, l."MaLop" AS ma_lop, k."Ten" AS ten_khoa_hoc,
             g."HoTen" AS ten_giao_vien, p."TenPhong" AS ten_phong,
             l."KhaiGiang" AS khai_giang, l."TrangThai" AS trang_thai,
             COUNT(gd."GhiDanhId") FILTER (WHERE gd."TrangThai"='DangHoc')::int AS so_hoc_vien,
             l."SiSoToiDa" AS si_so_toi_da
      FROM "LopHoc" l
      JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
      JOIN "GiaoVien" g ON g."GiaoVienId" = l."GiaoVienId"
      JOIN "PhongHoc" p ON p."PhongHocId" = l."PhongId"
      LEFT JOIN "GhiDanh" gd ON gd."LopHocId" = l."LopHocId"
      GROUP BY l."LopHocId", k."Ten", g."HoTen", p."TenPhong"
      ORDER BY l."KhaiGiang" DESC LIMIT 5`),
    db.query(`
      SELECT b."BuoiHocId" AS id, b."Ngay" AS ngay, b."SoThuTu" AS so_thu_tu,
             l."MaLop" AS ma_lop, k."Ten" AS ten_khoa_hoc,
             p."TenPhong" AS ten_phong, g."HoTen" AS ten_giao_vien
      FROM "BuoiHoc" b
      JOIN "LopHoc" l ON l."LopHocId" = b."LopHocId"
      JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
      JOIN "PhongHoc" p ON p."PhongHocId" = l."PhongId"
      JOIN "GiaoVien" g ON g."GiaoVienId" = l."GiaoVienId"
      WHERE b."Ngay" >= CURRENT_DATE AND b."TrangThai" <> 'Huy'
      ORDER BY b."Ngay", b."SoThuTu" LIMIT 5`)
  ]);

  res.json({
    ...counts.rows[0],
    doanh_thu_thang: revenue.rows[0].doanh_thu_thang,
    ty_le_chuyen_can: attendance.rows[0].ty_le_chuyen_can,
    lop_gan_day: recentClasses.rows,
    buoi_sap_toi: upcoming.rows
  });
}));

module.exports = router;
