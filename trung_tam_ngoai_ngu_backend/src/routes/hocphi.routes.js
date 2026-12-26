const router = require('express').Router();
const db = require('../config/db');
const { authenticate, authorize } = require('../middleware/auth');
const asyncHandler = require('../utils/asyncHandler');
const { tuitionLockedSql, studyEligibleSql } = require('../utils/tuition');

const HINH_THUC = ['TIEN_MAT', 'CHUYEN_KHOAN', 'THE'];
const VN_NOW = `(CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh')`;
const VN_TODAY = `((${VN_NOW})::date)`;

// Ghi nhận phiếu thu học phí: chỉ cho ghi danh hợp lệ, không thu vượt học phí còn phải thu.
router.post('/phieu-thu', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const ghiDanhId = Number(req.body.ghi_danh_id);
  const soTien = Number(req.body.so_tien);
  const hinhThuc = String(req.body.hinh_thuc || '').trim().toUpperCase();
  if (!Number.isInteger(ghiDanhId) || ghiDanhId <= 0
      || !Number.isFinite(soTien) || soTien <= 0
      || !HINH_THUC.includes(hinhThuc)) {
    return res.status(400).json({ message: 'Thông tin phiếu thu không hợp lệ' });
  }
  const client = await db.connect();
  try {
    await client.query('BEGIN');
    const gd = await client.query(`
      SELECT gd."GhiDanhId", gd."TrangThai", k."HocPhi", k."Ten" AS ten_khoa_hoc,
             l."TrangThai" AS trang_thai_lop, l."KhaiGiang" AS khai_giang,
             COALESCE((
               SELECT SUM(pt."SoTien") FROM "PhieuThu" pt WHERE pt."GhiDanhId" = gd."GhiDanhId"
             ), 0) AS da_dong
      FROM "GhiDanh" gd
      JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
      JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
      WHERE gd."GhiDanhId"=$1
      FOR UPDATE OF gd`, [ghiDanhId]);
    if (!gd.rowCount) {
      await client.query('ROLLBACK');
      return res.status(404).json({ message: 'Không tìm thấy đăng ký học viên' });
    }
    const info = gd.rows[0];
    if (info.TrangThai === 'Huy') {
      await client.query('ROLLBACK');
      return res.status(409).json({ message: 'Đăng ký đã bị hủy, không thể thu học phí' });
    }
    const conNo = Math.round((Number(info.HocPhi) - Number(info.da_dong)) * 100) / 100;
    if (conNo <= 0) {
      await client.query('ROLLBACK');
      return res.status(409).json({ message: 'Học phí của đăng ký này đã được đóng đủ' });
    }
    if (soTien > conNo + 0.001) {
      await client.query('ROLLBACK');
      return res.status(409).json({
        message: `Số tiền thu vượt quá học phí còn phải thu (${conNo})`,
        con_no: conNo
      });
    }
    const r = await client.query(`
      INSERT INTO "PhieuThu"("GhiDanhId","SoTien","HinhThuc","NguoiThuId")
      VALUES($1,$2,$3,$4)
      RETURNING "PhieuThuId" AS id, "GhiDanhId" AS ghi_danh_id, "SoTien" AS so_tien,
                "HinhThuc" AS hinh_thuc, "ThoiDiem" AS thoi_diem, "NguoiThuId" AS nguoi_thu_id`,
    [ghiDanhId, Math.round(soTien * 100) / 100, hinhThuc, req.user.id]);
    const tongRes = await client.query(
      'SELECT COALESCE(SUM("SoTien"), 0) AS da_dong FROM "PhieuThu" WHERE "GhiDanhId"=$1',
      [ghiDanhId]
    );
    const hocPhi = Number(info.HocPhi) || 0;
    const daDongSau = Number(tongRes.rows[0].da_dong) || 0;
    const conNoSau = Math.max(0, Math.round((hocPhi - daDongSau) * 100) / 100);
    const daDongDu = conNoSau <= 0;
    // Ngày hôm nay theo giờ VN (UTC+7) để xác định lớp đã tới ngày khai giảng chưa.
    const homNayVn = new Date(Date.now() + 7 * 3600000).toISOString().slice(0, 10);
    const daKhaiGiang = ['SAP_KHAI_GIANG', 'DANG_HOC'].includes(info.trang_thai_lop)
      && String(info.khai_giang).slice(0, 10) <= homNayVn;
    const biKhoa = daKhaiGiang && !daDongDu;
    await client.query('COMMIT');
    res.status(201).json({
      ...r.rows[0],
      hoc_phi: hocPhi,
      da_dong: daDongSau,
      con_no: conNoSau,
      da_dong_du: daDongDu,
      bi_khoa_hoc_phi: biKhoa,
      du_dieu_kien_hoc: !biKhoa,
      message: daDongDu
        ? (daKhaiGiang ? 'Đã hoàn tất học phí – học viên được mở khóa học ngay' : 'Đã hoàn tất học phí')
        : 'Đã ghi nhận phiếu thu'
    });
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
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

// Công nợ học phí: học phí phải đóng đủ trước ngày khai giảng của lớp.
// Lớp đã tới ngày khai giảng mà còn nợ: quá hạn và học viên chưa đủ điều kiện học (bị khóa học).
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
           l."KhaiGiang" AS han_thanh_toan,
           (l."KhaiGiang" <= ${VN_TODAY}
             AND k."HocPhi" - COALESCE(SUM(pt."SoTien"),0) > 0) AS qua_han,
           (${tuitionLockedSql('gd', 'k', 'l')}) AS bi_khoa_hoc_phi,
           (${studyEligibleSql('gd', 'k', 'l')}) AS du_dieu_kien_hoc
    FROM "GhiDanh" gd
    JOIN "HocVien" hv ON hv."HocVienId" = gd."HocVienId"
    JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    LEFT JOIN "PhieuThu" pt ON pt."GhiDanhId" = gd."GhiDanhId"
    WHERE ${where.join(' AND ')}
    GROUP BY gd."GhiDanhId", hv."HocVienId", hv."HoTen", l."MaLop", l."TrangThai", l."KhaiGiang", k."Ten", k."HocPhi"
    HAVING k."HocPhi" - COALESCE(SUM(pt."SoTien"),0) > 0
    ORDER BY qua_han DESC, l."KhaiGiang", con_no DESC`, params);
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
    SELECT pt."PhieuThuId" AS id, pt."GhiDanhId" AS ghi_danh_id,
           pt."SoTien" AS so_tien, pt."HinhThuc" AS hinh_thuc,
           pt."ThoiDiem" AS thoi_diem, l."MaLop" AS ma_lop, l."KhaiGiang" AS khai_giang,
           k."Ten" AS ten_khoa_hoc, nd."HoTen" AS nguoi_thu
    FROM "PhieuThu" pt
    JOIN "GhiDanh" gd ON gd."GhiDanhId" = pt."GhiDanhId"
    JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    LEFT JOIN "NguoiDung" nd ON nd."NguoiDungId" = pt."NguoiThuId"
    WHERE gd."HocVienId"=$1
    ORDER BY pt."ThoiDiem" DESC`, [req.params.id]);
  res.json(r.rows);
}));

module.exports = router;
