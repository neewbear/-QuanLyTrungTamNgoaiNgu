const router = require('express').Router();
const db = require('../config/db');
const { authenticate, authorize } = require('../middleware/auth');
const asyncHandler = require('../utils/asyncHandler');

// Trả về HocVienId của tài khoản đang đăng nhập (học viên hoặc phụ huynh).
async function resolveHocVien(req) {
  if (req.user.vai_tro === 'HOC_VIEN') {
    const r = await db.query('SELECT "HocVienId" FROM "HocVien" WHERE "NguoiDungId"=$1', [req.user.id]);
    return r.rows[0]?.HocVienId || null;
  }
  if (req.user.vai_tro === 'PHU_HUYNH') {
    const r = await db.query('SELECT "HocVienId" FROM "HocVien" WHERE "PhuHuynhNguoiDungId"=$1 LIMIT 1', [req.user.id]);
    return r.rows[0]?.HocVienId || null;
  }
  if (req.user.vai_tro === 'ADMIN' && req.query.hoc_vien_id) {
    return Number(req.query.hoc_vien_id);
  }
  return null;
}

router.get('/ho-so', authenticate, authorize('HOC_VIEN', 'PHU_HUYNH', 'ADMIN'), asyncHandler(async (req, res) => {
  const hocVienId = await resolveHocVien(req);
  if (!hocVienId) return res.status(404).json({ message: 'Tài khoản chưa liên kết học viên' });
  const r = await db.query(`
    SELECT hv."HocVienId" AS id, hv."HoTen" AS ho_ten, hv."NgaySinh" AS ngay_sinh,
           hv."SoDienThoai" AS so_dien_thoai, nd."TenDangNhap" AS ten_dang_nhap,
           nd."Email" AS email
    FROM "HocVien" hv JOIN "NguoiDung" nd ON nd."NguoiDungId" = hv."NguoiDungId"
    WHERE hv."HocVienId"=$1`, [hocVienId]);
  if (!r.rowCount) return res.status(404).json({ message: 'Không tìm thấy học viên' });
  res.json(r.rows[0]);
}));

router.get('/lop-cua-toi', authenticate, authorize('HOC_VIEN', 'PHU_HUYNH', 'ADMIN'), asyncHandler(async (req, res) => {
  const hocVienId = await resolveHocVien(req);
  if (!hocVienId) return res.status(404).json({ message: 'Tài khoản chưa liên kết học viên' });
  const r = await db.query(`
    SELECT gd."GhiDanhId" AS ghi_danh_id, gd."TrangThai" AS trang_thai,
           gd."NgayGhiDanh" AS ngay_ghi_danh,
           l."LopHocId" AS lop_id, l."MaLop" AS ma_lop,
           l."KhaiGiang" AS khai_giang, l."BeGiang" AS be_giang,
           k."Ten" AS ten_khoa_hoc, k."HocPhi" AS hoc_phi, k."SoBuoi" AS so_buoi,
           m."Ten" AS ten_mon, g."HoTen" AS ten_giao_vien, p."TenPhong" AS ten_phong,
           (SELECT COUNT(*)::int FROM "BuoiHoc" b WHERE b."LopHocId" = l."LopHocId") AS tong_buoi,
           (SELECT COUNT(*)::int FROM "DiemDanh" dd
             JOIN "BuoiHoc" b ON b."BuoiHocId" = dd."BuoiHocId"
             WHERE dd."HocVienId" = $1 AND b."LopHocId" = l."LopHocId"
               AND dd."TrangThai" IN ('CoMat','DiMuon')) AS co_mat
    FROM "GhiDanh" gd
    JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    JOIN "MonHoc" m ON m."MonHocId" = k."MonId"
    JOIN "GiaoVien" g ON g."GiaoVienId" = l."GiaoVienId"
    JOIN "PhongHoc" p ON p."PhongHocId" = l."PhongId"
    WHERE gd."HocVienId"=$1 AND gd."TrangThai"='DangHoc'
    ORDER BY l."KhaiGiang" DESC`, [hocVienId]);
  res.json(r.rows);
}));

router.get('/lich-tuan', authenticate, authorize('HOC_VIEN', 'PHU_HUYNH', 'ADMIN'), asyncHandler(async (req, res) => {
  const hocVienId = await resolveHocVien(req);
  if (!hocVienId) return res.status(404).json({ message: 'Tài khoản chưa liên kết học viên' });
  const lich = await db.query(`
    SELECT l."LopHocId" AS lop_id, l."MaLop" AS ma_lop, k."Ten" AS ten_khoa_hoc,
           ll."ThuTrongTuan" - 1 AS thu_trong_tuan,
           ll."GioBatDau" AS gio_bat_dau, ll."GioKetThuc" AS gio_ket_thuc,
           p."TenPhong" AS ten_phong, g."HoTen" AS ten_giao_vien
    FROM "GhiDanh" gd
    JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    JOIN "LichLop" ll ON ll."LopHocId" = l."LopHocId"
    JOIN "PhongHoc" p ON p."PhongHocId" = l."PhongId"
    JOIN "GiaoVien" g ON g."GiaoVienId" = l."GiaoVienId"
    WHERE gd."HocVienId"=$1 AND gd."TrangThai"='DangHoc'
    ORDER BY ll."ThuTrongTuan", ll."GioBatDau"`, [hocVienId]);
  const buoi = await db.query(`
    SELECT b."BuoiHocId" AS id, b."Ngay" AS ngay, b."SoThuTu" AS so_thu_tu,
           b."TrangThai" AS trang_thai, l."MaLop" AS ma_lop, k."Ten" AS ten_khoa_hoc,
           p."TenPhong" AS ten_phong, g."HoTen" AS ten_giao_vien
    FROM "GhiDanh" gd
    JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    JOIN "BuoiHoc" b ON b."LopHocId" = l."LopHocId"
    JOIN "PhongHoc" p ON p."PhongHocId" = l."PhongId"
    JOIN "GiaoVien" g ON g."GiaoVienId" = l."GiaoVienId"
    WHERE gd."HocVienId"=$1 AND gd."TrangThai"='DangHoc'
      AND b."Ngay" BETWEEN CURRENT_DATE AND CURRENT_DATE + INTERVAL '14 days'
      AND b."TrangThai" <> 'Huy'
    ORDER BY b."Ngay", b."SoThuTu"`, [hocVienId]);
  res.json({ lich_tuan: lich.rows, buoi_sap_toi: buoi.rows });
}));

router.get('/chuyen-can', authenticate, authorize('HOC_VIEN', 'PHU_HUYNH', 'ADMIN'), asyncHandler(async (req, res) => {
  const hocVienId = await resolveHocVien(req);
  if (!hocVienId) return res.status(404).json({ message: 'Tài khoản chưa liên kết học viên' });
  const { lop } = req.query;
  const params = [hocVienId];
  let filter = '';
  if (lop) { params.push(lop); filter = ' AND l."LopHocId"=$2'; }
  const r = await db.query(`
    SELECT l."LopHocId" AS lop_id, l."MaLop" AS ma_lop, k."Ten" AS ten_khoa_hoc,
           COUNT(dd."DiemDanhId")::int AS tong_buoi,
           COUNT(*) FILTER (WHERE dd."TrangThai" IN ('CoMat','DiMuon'))::int AS co_mat,
           COUNT(*) FILTER (WHERE dd."TrangThai" = 'VangCoPhep')::int AS vang_co_phep,
           COUNT(*) FILTER (WHERE dd."TrangThai" = 'VangKhongPhep')::int AS vang_khong_phep,
           ROUND(100.0 * COUNT(*) FILTER (WHERE dd."TrangThai" IN ('VangCoPhep','VangKhongPhep'))
                 / NULLIF(COUNT(dd."DiemDanhId"),0), 2) AS ty_le_vang,
           (COUNT(*) FILTER (WHERE dd."TrangThai" IN ('VangCoPhep','VangKhongPhep')) * 100.0
             / NULLIF(COUNT(dd."DiemDanhId"),0) > 20) AS canh_bao
    FROM "GhiDanh" gd
    JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    LEFT JOIN "BuoiHoc" b ON b."LopHocId" = l."LopHocId"
    LEFT JOIN "DiemDanh" dd ON dd."BuoiHocId" = b."BuoiHocId" AND dd."HocVienId" = gd."HocVienId"
    WHERE gd."HocVienId"=$1 AND gd."TrangThai"='DangHoc'${filter}
    GROUP BY l."LopHocId", k."Ten"
    ORDER BY l."MaLop"`, params);
  res.json(r.rows);
}));

router.get('/diem', authenticate, authorize('HOC_VIEN', 'PHU_HUYNH', 'ADMIN'), asyncHandler(async (req, res) => {
  const hocVienId = await resolveHocVien(req);
  if (!hocVienId) return res.status(404).json({ message: 'Tài khoản chưa liên kết học viên' });
  const { lop } = req.query;
  const params = [hocVienId];
  let filter = '';
  if (lop) { params.push(lop); filter = ' AND d."LopHocId"=$2'; }
  const r = await db.query(`
    SELECT d."LopHocId" AS lop_id, l."MaLop" AS ma_lop, k."Ten" AS ten_khoa_hoc,
           dd."Ten" AS dau_diem, dd."HeSo" AS he_so, d."DiemSo" AS diem_so
    FROM "Diem" d
    JOIN "DauDiem" dd ON dd."DauDiemId" = d."DauDiemId"
    JOIN "LopHoc" l ON l."LopHocId" = d."LopHocId"
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    WHERE d."HocVienId"=$1 AND d."CongBo"=TRUE${filter}
    ORDER BY d."LopHocId", dd."DauDiemId"`, params);
  const byClass = {};
  for (const row of r.rows) {
    if (!byClass[row.lop_id]) {
      byClass[row.lop_id] = { lop_id: row.lop_id, ma_lop: row.ma_lop, ten_khoa_hoc: row.ten_khoa_hoc, bang_diem: [] };
    }
    byClass[row.lop_id].bang_diem.push(row);
  }
  const result = Object.values(byClass).map(c => {
    const tongHeSo = c.bang_diem.reduce((s, x) => s + Number(x.he_so), 0);
    const tongDiem = c.bang_diem.reduce((s, x) => s + Number(x.diem_so) * Number(x.he_so), 0);
    return { ...c, diem_tong_ket: tongHeSo > 0 ? Number((tongDiem / tongHeSo).toFixed(2)) : null };
  });
  res.json(result);
}));

router.get('/cong-no', authenticate, authorize('HOC_VIEN', 'PHU_HUYNH', 'ADMIN'), asyncHandler(async (req, res) => {
  const hocVienId = await resolveHocVien(req);
  if (!hocVienId) return res.status(404).json({ message: 'Tài khoản chưa liên kết học viên' });
  const r = await db.query(`
    SELECT gd."GhiDanhId" AS ghi_danh_id, l."MaLop" AS ma_lop, k."Ten" AS ten_khoa_hoc,
           k."HocPhi" AS hoc_phi, COALESCE(SUM(pt."SoTien"),0) AS da_dong,
           GREATEST(k."HocPhi" - COALESCE(SUM(pt."SoTien"),0),0) AS con_no,
           (gd."NgayGhiDanh" + INTERVAL '30 days')::date AS han_thanh_toan,
           ((gd."NgayGhiDanh" + INTERVAL '30 days')::date < CURRENT_DATE
             AND k."HocPhi" - COALESCE(SUM(pt."SoTien"),0) > 0) AS qua_han
    FROM "GhiDanh" gd
    JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    LEFT JOIN "PhieuThu" pt ON pt."GhiDanhId" = gd."GhiDanhId"
    WHERE gd."HocVienId"=$1 AND gd."TrangThai"='DangHoc'
    GROUP BY gd."GhiDanhId", l."MaLop", k."Ten", k."HocPhi", gd."NgayGhiDanh"
    ORDER BY gd."NgayGhiDanh" DESC`, [hocVienId]);
  res.json(r.rows);
}));

router.get('/thong-bao', authenticate, authorize('HOC_VIEN', 'PHU_HUYNH', 'ADMIN'), asyncHandler(async (req, res) => {
  const hocVienId = await resolveHocVien(req);
  if (!hocVienId) return res.status(404).json({ message: 'Tài khoản chưa liên kết học viên' });
  const r = await db.query(`
    SELECT t."ThongBaoId" AS id, t."TieuDe" AS tieu_de, t."NoiDung" AS noi_dung,
           t."DangLuc" AS dang_luc, l."MaLop" AS ma_lop, k."Ten" AS ten_khoa_hoc
    FROM "ThongBaoLop" t
    JOIN "LopHoc" l ON l."LopHocId" = t."LopHocId"
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    JOIN "GhiDanh" gd ON gd."LopHocId" = l."LopHocId"
    WHERE gd."HocVienId"=$1 AND gd."TrangThai"='DangHoc'
    ORDER BY t."DangLuc" DESC`, [hocVienId]);
  res.json(r.rows);
}));

router.get('/lop-con-cho', authenticate, authorize('HOC_VIEN', 'PHU_HUYNH', 'ADMIN'), asyncHandler(async (req, res) => {
  const hocVienId = await resolveHocVien(req);
  const { khoaHoc } = req.query;
  const params = [];
  const where = [`l."TrangThai" IN ('SAP_KHAI_GIANG','DANG_HOC')`];
  if (khoaHoc) { params.push(khoaHoc); where.push(`l."KhoaHocId"=$${params.length}`); }
  if (hocVienId) {
    params.push(hocVienId);
    where.push(`NOT EXISTS (SELECT 1 FROM "GhiDanh" g WHERE g."LopHocId"=l."LopHocId" AND g."HocVienId"=$${params.length})`);
  }
  const r = await db.query(`
    SELECT l."LopHocId" AS lop_id, l."MaLop" AS ma_lop, l."KhaiGiang" AS khai_giang,
           l."BeGiang" AS be_giang, l."SiSoToiDa" AS si_so_toi_da,
           k."Ten" AS ten_khoa_hoc, k."HocPhi" AS hoc_phi,
           g."HoTen" AS ten_giao_vien, p."TenPhong" AS ten_phong,
           COUNT(gd."GhiDanhId") FILTER (WHERE gd."TrangThai"='DangHoc')::int AS so_hoc_vien,
           (l."SiSoToiDa" - COUNT(gd."GhiDanhId") FILTER (WHERE gd."TrangThai"='DangHoc'))::int AS con_cho
    FROM "LopHoc" l
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    JOIN "GiaoVien" g ON g."GiaoVienId" = l."GiaoVienId"
    JOIN "PhongHoc" p ON p."PhongHocId" = l."PhongId"
    LEFT JOIN "GhiDanh" gd ON gd."LopHocId" = l."LopHocId"
    WHERE ${where.join(' AND ')}
    GROUP BY l."LopHocId", k."Ten", k."HocPhi", g."HoTen", p."TenPhong"
    HAVING l."SiSoToiDa" - COUNT(gd."GhiDanhId") FILTER (WHERE gd."TrangThai"='DangHoc') > 0
    ORDER BY l."KhaiGiang"`, params);
  res.json(r.rows);
}));

router.post('/dang-ky', authenticate, authorize('HOC_VIEN', 'PHU_HUYNH'), asyncHandler(async (req, res) => {
  const hocVienId = await resolveHocVien(req);
  if (!hocVienId) return res.status(404).json({ message: 'Tài khoản chưa liên kết học viên' });
  const lopId = req.body.lop_id;
  if (!lopId) return res.status(400).json({ message: 'Thiếu lop_id' });
  const client = await db.connect();
  try {
    await client.query('BEGIN');
    const cls = await client.query('SELECT "SiSoToiDa" FROM "LopHoc" WHERE "LopHocId"=$1 FOR UPDATE', [lopId]);
    if (!cls.rowCount) {
      await client.query('ROLLBACK');
      return res.status(404).json({ message: 'Không tìm thấy lớp học' });
    }
    const count = await client.query(
      `SELECT COUNT(*)::int AS total FROM "GhiDanh" WHERE "LopHocId"=$1 AND "TrangThai"='DangHoc'`,
      [lopId]
    );
    if (count.rows[0].total >= cls.rows[0].SiSoToiDa) {
      await client.query('ROLLBACK');
      return res.status(409).json({ message: 'Lớp đã đủ sĩ số' });
    }
    const existed = await client.query(
      'SELECT 1 FROM "GhiDanh" WHERE "HocVienId"=$1 AND "LopHocId"=$2',
      [hocVienId, lopId]
    );
    if (existed.rowCount) {
      await client.query('ROLLBACK');
      return res.status(409).json({ message: 'Bạn đã đăng ký lớp này' });
    }
    const r = await client.query(`
      INSERT INTO "GhiDanh"("HocVienId","LopHocId","TrangThai")
      VALUES($1,$2,'DangHoc')
      RETURNING "GhiDanhId" AS id, "HocVienId" AS hoc_vien_id, "LopHocId" AS lop_id`,
    [hocVienId, lopId]);
    await client.query('COMMIT');
    res.status(201).json(r.rows[0]);
  } catch (err) {
    await client.query('ROLLBACK');
    if (err.code === '23505') return res.status(409).json({ message: 'Bạn đã đăng ký lớp này' });
    if (err.code === 'P0001') return res.status(409).json({ message: err.message });
    throw err;
  } finally {
    client.release();
  }
}));

// Huy dang ky lop (ho tro nut Hoan tac tren app Client)
router.delete('/dang-ky/:id', authenticate, authorize('HOC_VIEN', 'PHU_HUYNH'), asyncHandler(async (req, res) => {
  const hocVienId = await resolveHocVien(req);
  if (!hocVienId) return res.status(404).json({ message: 'Tai khoan chua lien ket hoc vien' });
  const gd = await db.query(
    `SELECT gd."GhiDanhId", gd."TrangThai",
            (SELECT COUNT(*)::int FROM "PhieuThu" pt WHERE pt."GhiDanhId"=gd."GhiDanhId") AS so_phieu_thu
     FROM "GhiDanh" gd
     WHERE gd."GhiDanhId"=$1 AND gd."HocVienId"=$2`,
    [req.params.id, hocVienId]
  );
  if (!gd.rowCount) return res.status(404).json({ message: 'Khong tim thay dang ky cua ban' });
  if (gd.rows[0].so_phieu_thu > 0) {
    return res.status(409).json({ message: 'Da co phieu thu, khong the huy dang ky' });
  }
  await db.query('DELETE FROM "GhiDanh" WHERE "GhiDanhId"=$1', [req.params.id]);
  res.json({ message: 'Da huy dang ky lop', id: Number(req.params.id) });
}));

router.get('/lich-su-dong-tien', authenticate, authorize('HOC_VIEN', 'PHU_HUYNH', 'ADMIN'), asyncHandler(async (req, res) => {
  const hocVienId = await resolveHocVien(req);
  if (!hocVienId) return res.status(404).json({ message: 'Tài khoản chưa liên kết học viên' });
  const r = await db.query(`
    SELECT pt."PhieuThuId" AS id, pt."SoTien" AS so_tien, pt."HinhThuc" AS hinh_thuc,
           pt."ThoiDiem" AS thoi_diem, l."MaLop" AS ma_lop, k."Ten" AS ten_khoa_hoc
    FROM "PhieuThu" pt
    JOIN "GhiDanh" gd ON gd."GhiDanhId" = pt."GhiDanhId"
    JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    WHERE gd."HocVienId"=$1
    ORDER BY pt."ThoiDiem" DESC`, [hocVienId]);
  res.json(r.rows);
}));

module.exports = router;
