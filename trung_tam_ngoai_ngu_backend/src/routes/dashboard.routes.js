const router = require('express').Router();
const db = require('../config/db');
const { authenticate, authorize } = require('../middleware/auth');
const asyncHandler = require('../utils/asyncHandler');

const VN_NOW = `(CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh')`;
const VN_TODAY = `((${VN_NOW})::date)`;

router.get('/', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  let teacherId = null;
  if (req.user.vai_tro === 'GIAO_VIEN') {
    const t = await db.query('SELECT "GiaoVienId" FROM "GiaoVien" WHERE "NguoiDungId"=$1', [req.user.id]);
    if (!t.rowCount) return res.status(403).json({ message: 'Tai khoan giao vien chua duoc gan ho so' });
    teacherId = t.rows[0].GiaoVienId;
  }

  if (!teacherId) {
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
        WHERE date_trunc('month', "ThoiDiem") = date_trunc('month', ${VN_NOW})`),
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
        WHERE b."Ngay" >= ${VN_TODAY} AND b."TrangThai" <> 'Huy'
        ORDER BY b."Ngay", b."SoThuTu" LIMIT 5`)
    ]);

    return res.json({
      ...counts.rows[0],
      doanh_thu_thang: revenue.rows[0].doanh_thu_thang,
      ty_le_chuyen_can: attendance.rows[0].ty_le_chuyen_can,
      lop_gan_day: recentClasses.rows,
      buoi_sap_toi: upcoming.rows
    });
  }

  const [counts, revenue, attendance, recentClasses, upcoming] = await Promise.all([
    db.query(`
      SELECT
        (SELECT COUNT(DISTINCT gd."HocVienId")::int
           FROM "GhiDanh" gd JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
          WHERE l."GiaoVienId"=$1 AND gd."TrangThai"='DangHoc') AS tong_hoc_vien,
        1 AS tong_giao_vien,
        (SELECT COUNT(DISTINCT l."KhoaHocId")::int FROM "LopHoc" l WHERE l."GiaoVienId"=$1) AS tong_khoa_hoc,
        (SELECT COUNT(*)::int FROM "LopHoc"
          WHERE "GiaoVienId"=$1 AND "TrangThai" IN ('SAP_KHAI_GIANG','DANG_HOC')) AS lop_dang_mo`,
    [teacherId]),
    db.query(`
      SELECT COALESCE(SUM(pt."SoTien"),0) AS doanh_thu_thang
      FROM "PhieuThu" pt
      JOIN "GhiDanh" gd ON gd."GhiDanhId" = pt."GhiDanhId"
      JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
      WHERE l."GiaoVienId"=$1
        AND date_trunc('month', pt."ThoiDiem") = date_trunc('month', ${VN_NOW})`,
    [teacherId]),
    db.query(`
      SELECT ROUND(100.0 * COUNT(*) FILTER (WHERE dd."TrangThai" IN ('CoMat','DiMuon'))
             / NULLIF(COUNT(*),0), 2) AS ty_le_chuyen_can
      FROM "DiemDanh" dd
      JOIN "BuoiHoc" b ON b."BuoiHocId" = dd."BuoiHocId"
      JOIN "LopHoc" l ON l."LopHocId" = b."LopHocId"
      WHERE l."GiaoVienId"=$1`,
    [teacherId]),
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
      WHERE l."GiaoVienId"=$1
      GROUP BY l."LopHocId", k."Ten", g."HoTen", p."TenPhong"
      ORDER BY l."KhaiGiang" DESC LIMIT 5`,
    [teacherId]),
    db.query(`
      SELECT b."BuoiHocId" AS id, b."Ngay" AS ngay, b."SoThuTu" AS so_thu_tu,
             l."MaLop" AS ma_lop, k."Ten" AS ten_khoa_hoc,
             p."TenPhong" AS ten_phong, g."HoTen" AS ten_giao_vien
      FROM "BuoiHoc" b
      JOIN "LopHoc" l ON l."LopHocId" = b."LopHocId"
      JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
      JOIN "PhongHoc" p ON p."PhongHocId" = l."PhongId"
      JOIN "GiaoVien" g ON g."GiaoVienId" = l."GiaoVienId"
      WHERE l."GiaoVienId"=$1 AND b."Ngay" >= ${VN_TODAY} AND b."TrangThai" <> 'Huy'
      ORDER BY b."Ngay", b."SoThuTu" LIMIT 5`,
    [teacherId])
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
