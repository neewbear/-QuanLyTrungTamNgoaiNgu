const router = require('express').Router();
const db = require('../config/db');
const { authenticate, authorize } = require('../middleware/auth');
const asyncHandler = require('../utils/asyncHandler');
const { findEnrollmentConflict } = require('../utils/scheduleConflict');
const { tuitionLockedSql, studyEligibleSql } = require('../utils/tuition');

// =====================================================================
// QUY ƯỚC THỜI GIAN
// - Các cột timestamp trong DB lưu giờ tường Việt Nam (wall-clock VN).
// - "Bây giờ" theo giờ VN: (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh')
//   trả về timestamp không kèm múi giờ, so sánh trực tiếp với cột timestamp.
// - Ngày hôm nay theo giờ VN: (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh')::date
//   (không dùng CURRENT_DATE vì PGlite/Postgres có thể chạy múi giờ UTC).
// =====================================================================
const VN_NOW = `(CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh')`;
const VN_TODAY = `((${VN_NOW})::date)`;
const VN_OFFSET_MS = 7 * 60 * 60 * 1000;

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

function parseId(value) {
  const n = Number.parseInt(value, 10);
  return Number.isInteger(n) && n > 0 ? n : null;
}

function isDateStr(value) {
  if (typeof value !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(value)) return false;
  const d = new Date(`${value}T00:00:00Z`);
  return !Number.isNaN(d.getTime()) && d.toISOString().slice(0, 10) === value;
}

// Ngày dạng YYYY-MM-DD theo giờ Việt Nam (UTC+7, không có DST).
function localDateStr(offsetDays = 0) {
  const d = new Date(Date.now() + VN_OFFSET_MS + offsetDays * 86400000);
  const y = d.getUTCFullYear();
  const m = String(d.getUTCMonth() + 1).padStart(2, '0');
  const day = String(d.getUTCDate()).padStart(2, '0');
  return `${y}-${m}-${day}`;
}

// Thời điểm bắt đầu / kết thúc thực tế của lớp (buổi học đầu / cuối chưa hủy).
function classStartExpr(alias = 'l') {
  return `(
    SELECT MIN(b."Ngay" + ll."GioBatDau")
    FROM "BuoiHoc" b
    JOIN "LichLop" ll ON ll."LopHocId" = b."LopHocId"
      AND ll."ThuTrongTuan" = EXTRACT(ISODOW FROM b."Ngay")::int + 1
    WHERE b."LopHocId" = ${alias}."LopHocId" AND b."TrangThai" <> 'Huy'
  )`;
}

function classEndExpr(alias = 'l') {
  return `(
    SELECT MAX(b."Ngay" + ll."GioKetThuc")
    FROM "BuoiHoc" b
    JOIN "LichLop" ll ON ll."LopHocId" = b."LopHocId"
      AND ll."ThuTrongTuan" = EXTRACT(ISODOW FROM b."Ngay")::int + 1
    WHERE b."LopHocId" = ${alias}."LopHocId" AND b."TrangThai" <> 'Huy'
  )`;
}

// Lớp còn mở đăng ký: chưa hủy/kết thúc và buổi học đầu tiên thực tế chưa bắt đầu
// (chỉ được đăng ký trước giờ khai giảng, không nhận đăng ký lớp đã khai giảng).
function classOpenExpr(alias = 'l') {
  return `(${alias}."TrangThai" IN ('SAP_KHAI_GIANG', 'DANG_HOC')
    AND COALESCE(${classStartExpr(alias)}, ${alias}."KhaiGiang"::timestamp) > ${VN_NOW})`;
}

// Danh sách lớp của học viên (dùng chung cho /lop-cua-toi và /tong-quan).
const MY_CLASS_SELECT = `
  SELECT gd."GhiDanhId" AS ghi_danh_id, gd."TrangThai" AS trang_thai,
         gd."NgayGhiDanh" AS ngay_ghi_danh,
         l."LopHocId" AS lop_id, l."MaLop" AS ma_lop, l."TrangThai" AS trang_thai_lop,
         l."KhaiGiang" AS khai_giang, l."BeGiang" AS be_giang, l."SiSoToiDa" AS si_so_toi_da,
         k."KhoaHocId" AS khoa_hoc_id, k."Ten" AS ten_khoa_hoc, k."TrinhDo" AS trinh_do,
         k."MoTa" AS mo_ta, k."HocPhi" AS hoc_phi, k."SoBuoi" AS so_buoi,
         m."Ten" AS ten_mon, g."HoTen" AS ten_giao_vien, p."TenPhong" AS ten_phong,
         (SELECT COUNT(*)::int FROM "BuoiHoc" b
           WHERE b."LopHocId" = l."LopHocId" AND b."TrangThai" <> 'Huy') AS tong_buoi,
         (SELECT COUNT(*)::int FROM "DiemDanh" dd
           JOIN "BuoiHoc" b ON b."BuoiHocId" = dd."BuoiHocId"
           JOIN "LichLop" ll ON ll."LopHocId" = b."LopHocId"
             AND ll."ThuTrongTuan" = EXTRACT(ISODOW FROM b."Ngay")::int + 1
           WHERE dd."HocVienId" = $1 AND b."LopHocId" = l."LopHocId"
             AND b."TrangThai" <> 'Huy'
             AND (b."Ngay" + ll."GioKetThuc") <= ${VN_NOW}) AS da_hoc,
         (SELECT COUNT(*)::int FROM "DiemDanh" dd
           JOIN "BuoiHoc" b ON b."BuoiHocId" = dd."BuoiHocId"
           WHERE dd."HocVienId" = $1 AND b."LopHocId" = l."LopHocId"
             AND dd."TrangThai" IN ('CoMat','DiMuon')) AS co_mat,
         (SELECT COUNT(*)::int FROM "PhieuThu" pt WHERE pt."GhiDanhId" = gd."GhiDanhId") AS so_phieu_thu,
         (SELECT COALESCE(SUM(pt."SoTien"), 0) FROM "PhieuThu" pt WHERE pt."GhiDanhId" = gd."GhiDanhId") AS da_dong,
         GREATEST(k."HocPhi" - (SELECT COALESCE(SUM(pt."SoTien"), 0) FROM "PhieuThu" pt WHERE pt."GhiDanhId" = gd."GhiDanhId"), 0) AS con_no,
         (GREATEST(k."HocPhi" - (SELECT COALESCE(SUM(pt."SoTien"), 0) FROM "PhieuThu" pt WHERE pt."GhiDanhId" = gd."GhiDanhId"), 0) = 0) AS da_dong_du,
         (${tuitionLockedSql('gd', 'k', 'l')}) AS bi_khoa_hoc_phi,
         (${studyEligibleSql('gd', 'k', 'l')}) AS du_dieu_kien_hoc,
         (${classStartExpr('l')}) AS bat_dau_lop,
         (${classEndExpr('l')}) AS ket_thuc_lop,
         (COALESCE(${classStartExpr('l')}, l."KhaiGiang"::timestamp) <= ${VN_NOW}) AS da_khai_giang,
         (COALESCE(${classEndExpr('l')}, l."BeGiang"::timestamp) <= ${VN_NOW}) AS da_ket_thuc,
         (gd."TrangThai" = 'DangHoc'
           AND COALESCE(${classStartExpr('l')}, l."KhaiGiang"::timestamp) > ${VN_NOW}
           AND COALESCE(${classEndExpr('l')}, l."BeGiang"::timestamp) > ${VN_NOW}) AS co_the_huy,
         yc."YeuCauHuyId" AS yeu_cau_huy_id,
         yc."TrangThai" AS yeu_cau_huy_trang_thai,
         yc."LyDo" AS yeu_cau_huy_ly_do,
         yc."PhanHoi" AS yeu_cau_huy_phan_hoi,
         yc."NgayTao" AS yeu_cau_huy_ngay_tao,
         yc."NgayXuLy" AS yeu_cau_huy_ngay_xu_ly,
         (gd."TrangThai" = 'DangHoc'
           AND COALESCE(${classStartExpr('l')}, l."KhaiGiang"::timestamp) > ${VN_NOW}
           AND COALESCE(${classEndExpr('l')}, l."BeGiang"::timestamp) > ${VN_NOW}
           AND COALESCE(yc."TrangThai", '') <> 'ChoDuyet') AS co_the_yeu_cau_huy
  FROM "GhiDanh" gd
  JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
  JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
  JOIN "MonHoc" m ON m."MonHocId" = k."MonId"
  JOIN "GiaoVien" g ON g."GiaoVienId" = l."GiaoVienId"
  JOIN "PhongHoc" p ON p."PhongHocId" = l."PhongId"
  LEFT JOIN LATERAL (
    SELECT y."YeuCauHuyId", y."TrangThai", y."LyDo", y."PhanHoi", y."NgayTao", y."NgayXuLy"
    FROM "YeuCauHuyDangKy" y
    WHERE y."GhiDanhId" = gd."GhiDanhId"
    ORDER BY y."NgayTao" DESC, y."YeuCauHuyId" DESC
    LIMIT 1
  ) yc ON TRUE
  WHERE gd."HocVienId" = $1
`;

// Bài tập nhìn theo học viên: trạng thái mở/đóng, còn hạn/quá hạn tính động theo giờ VN.
const ASSIGNMENT_SELECT = `
  SELECT bt."BaiTapId" AS id, bt."LopHocId" AS lop_id, l."MaLop" AS ma_lop,
         k."Ten" AS ten_khoa_hoc, bt."TieuDe" AS tieu_de, bt."MoTa" AS mo_ta,
         bt."Loai" AS loai, bt."HanNop" AS han_nop, bt."DiemToiDa" AS diem_toi_da,
         CASE WHEN bt."TrangThai" <> 'DangMo' THEN 'DaDong'
              WHEN bt."HanNop" IS NULL OR bt."HanNop" >= ${VN_NOW} THEN 'DangMo'
              ELSE 'DaDong' END AS trang_thai,
         bt."TrangThai" AS trang_thai_bai_tap,
         bt."NgayTao" AS ngay_tao,
         bl."BaiLamId" AS bai_lam_id, bl."NoiDung" AS noi_dung, bl."Diem" AS diem,
         bl."NhanXet" AS nhan_xet, bl."TrangThai" AS bai_lam_trang_thai,
         bl."NgayNop" AS ngay_nop,
         (bt."TrangThai" = 'DangMo' AND (bt."HanNop" IS NULL OR bt."HanNop" >= ${VN_NOW})) AS con_han,
         (bt."TrangThai" <> 'DangMo' OR (bt."HanNop" IS NOT NULL AND bt."HanNop" < ${VN_NOW})) AS qua_han,
         (${tuitionLockedSql('gd', 'k', 'l')}) AS bi_khoa_hoc_phi
  FROM "BaiTap" bt
  JOIN "LopHoc" l ON l."LopHocId" = bt."LopHocId"
  JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
  JOIN "GhiDanh" gd ON gd."LopHocId" = l."LopHocId" AND gd."HocVienId" = $1
    AND gd."TrangThai" IN ('DangHoc', 'HoanThanh')
  LEFT JOIN "BaiLam" bl ON bl."BaiTapId" = bt."BaiTapId" AND bl."HocVienId" = $1
  WHERE TRUE
`;

function mapAssignmentRow(row) {
  let tinhTrang;
  if (row.bai_lam_id) {
    tinhTrang = row.bai_lam_trang_thai === 'DaCham' ? 'DaCham' : 'DaNop';
  } else {
    tinhTrang = row.con_han ? 'ChuaNop' : 'QuaHan';
  }
  return {
    ...row,
    tinh_trang: tinhTrang,
    co_the_nop: row.con_han === true && row.bai_lam_trang_thai !== 'DaCham'
  };
}

// Các lớp học viên đang bị khóa học do lớp đã khai giảng nhưng chưa hoàn tất học phí.
async function getLockedClassIds(hocVienId) {
  const r = await db.query(`
    SELECT l."LopHocId" AS lop_id
    FROM "GhiDanh" gd
    JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    WHERE gd."HocVienId"=$1 AND gd."TrangThai" IN ('DangHoc', 'HoanThanh')
      AND ${tuitionLockedSql('gd', 'k', 'l')}`, [hocVienId]);
  return new Set(r.rows.map((x) => Number(x.lop_id)));
}

function vnDateText(value) {
  if (!value) return '';
  const parts = String(value).slice(0, 10).split('-');
  return parts.length === 3 ? `${parts[2]}/${parts[1]}/${parts[0]}` : String(value);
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

// Mặc định trả các lớp đang theo học (gồm cả lớp sắp khai giảng).
// ?trang_thai=da_ket_thuc | tat_ca để xem lịch sử / tất cả.
router.get('/lop-cua-toi', authenticate, authorize('HOC_VIEN', 'PHU_HUYNH', 'ADMIN'), asyncHandler(async (req, res) => {
  const hocVienId = await resolveHocVien(req);
  if (!hocVienId) return res.status(404).json({ message: 'Tài khoản chưa liên kết học viên' });
  const loc = String(req.query.trang_thai || 'dang_hoc').toLowerCase();
  let filter = ` AND gd."TrangThai" = 'DangHoc'`;
  if (loc === 'da_ket_thuc' || loc === 'hoan_thanh' || loc === 'lich_su') {
    filter = ` AND gd."TrangThai" = 'HoanThanh'`;
  } else if (loc === 'tat_ca' || loc === 'all') {
    filter = ` AND gd."TrangThai" IN ('DangHoc', 'HoanThanh')`;
  } else if (loc !== 'dang_hoc') {
    return res.status(400).json({ message: 'Bộ lọc trạng thái lớp không hợp lệ' });
  }
  const r = await db.query(
    `${MY_CLASS_SELECT}${filter}
     ORDER BY (l."TrangThai" = 'DA_KET_THUC'), l."KhaiGiang" DESC, l."MaLop"`,
    [hocVienId]
  );
  res.json(r.rows);
}));

// Lịch cố định theo tuần + các buổi sắp tới (chưa bắt đầu, chưa hủy, trong 14 ngày tới).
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
      AND l."TrangThai" <> 'DA_KET_THUC'
      AND COALESCE(${classEndExpr('l')}, l."BeGiang"::timestamp) > ${VN_NOW}
    ORDER BY ll."ThuTrongTuan", ll."GioBatDau"`, [hocVienId]);
  const buoi = await db.query(`
    SELECT b."BuoiHocId" AS id, b."Ngay" AS ngay, b."SoThuTu" AS so_thu_tu,
           b."TrangThai" AS trang_thai, l."LopHocId" AS lop_id, l."MaLop" AS ma_lop,
           k."Ten" AS ten_khoa_hoc, p."TenPhong" AS ten_phong, g."HoTen" AS ten_giao_vien,
           ll."GioBatDau" AS gio_bat_dau, ll."GioKetThuc" AS gio_ket_thuc
    FROM "GhiDanh" gd
    JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    JOIN "BuoiHoc" b ON b."LopHocId" = l."LopHocId"
    JOIN LATERAL (
      SELECT x."GioBatDau", x."GioKetThuc" FROM "LichLop" x
      WHERE x."LopHocId" = l."LopHocId"
        AND x."ThuTrongTuan" = EXTRACT(ISODOW FROM b."Ngay")::int + 1
      ORDER BY x."GioBatDau" LIMIT 1
    ) ll ON TRUE
    JOIN "PhongHoc" p ON p."PhongHocId" = l."PhongId"
    JOIN "GiaoVien" g ON g."GiaoVienId" = l."GiaoVienId"
    WHERE gd."HocVienId"=$1 AND gd."TrangThai"='DangHoc'
      AND b."TrangThai" <> 'Huy'
      AND (b."Ngay" + ll."GioBatDau") >= ${VN_NOW}
      AND b."Ngay" <= ${VN_TODAY} + 14
    ORDER BY (b."Ngay" + ll."GioBatDau")`, [hocVienId]);
  res.json({ lich_tuan: lich.rows, buoi_sap_toi: buoi.rows });
}));

router.get('/chuyen-can', authenticate, authorize('HOC_VIEN', 'PHU_HUYNH', 'ADMIN'), asyncHandler(async (req, res) => {
  const hocVienId = await resolveHocVien(req);
  if (!hocVienId) return res.status(404).json({ message: 'Tài khoản chưa liên kết học viên' });
  const { lop } = req.query;
  const params = [hocVienId];
  let filter = '';
  if (lop) {
    const lopId = parseId(lop);
    if (!lopId) return res.status(400).json({ message: 'Mã lớp học không hợp lệ' });
    params.push(lopId);
    filter = ' AND l."LopHocId"=$2';
  }
  const lockedIds = await getLockedClassIds(hocVienId);
  const r = await db.query(`
    SELECT l."LopHocId" AS lop_id, l."MaLop" AS ma_lop, l."TrangThai" AS trang_thai_lop,
           k."Ten" AS ten_khoa_hoc,
           COUNT(dd."DiemDanhId")::int AS tong_buoi,
           COUNT(dd."DiemDanhId") FILTER (WHERE dd."TrangThai" IN ('CoMat','DiMuon'))::int AS co_mat,
           COUNT(dd."DiemDanhId") FILTER (WHERE dd."TrangThai" = 'VangCoPhep')::int AS vang_co_phep,
           COUNT(dd."DiemDanhId") FILTER (WHERE dd."TrangThai" = 'VangKhongPhep')::int AS vang_khong_phep,
           ROUND(100.0 * COUNT(dd."DiemDanhId") FILTER (WHERE dd."TrangThai" IN ('VangCoPhep','VangKhongPhep'))
                 / NULLIF(COUNT(dd."DiemDanhId"),0), 2) AS ty_le_vang,
           COALESCE(COUNT(dd."DiemDanhId") FILTER (WHERE dd."TrangThai" IN ('VangCoPhep','VangKhongPhep')) * 100.0
             / NULLIF(COUNT(dd."DiemDanhId"),0) > 20, FALSE) AS canh_bao
    FROM "GhiDanh" gd
    JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    LEFT JOIN "BuoiHoc" b ON b."LopHocId" = l."LopHocId" AND b."TrangThai" <> 'Huy'
    LEFT JOIN "DiemDanh" dd ON dd."BuoiHocId" = b."BuoiHocId" AND dd."HocVienId" = gd."HocVienId"
    WHERE gd."HocVienId"=$1 AND gd."TrangThai" IN ('DangHoc', 'HoanThanh')${filter}
    GROUP BY l."LopHocId", l."MaLop", l."TrangThai", k."Ten"
    ORDER BY (l."TrangThai" = 'DA_KET_THUC'), l."MaLop"`, params);

  // Chi tiết từng buổi học kèm trạng thái điểm danh của học viên.
  const paramsBuoi = [hocVienId];
  let filterBuoi = '';
  if (lop) {
    paramsBuoi.push(parseId(lop));
    filterBuoi = ` AND l."LopHocId"=$2`;
  }
  const buoiRes = await db.query(`
    SELECT b."LopHocId" AS lop_id, b."BuoiHocId" AS id, b."Ngay" AS ngay,
           b."SoThuTu" AS so_thu_tu,
           EXTRACT(ISODOW FROM b."Ngay")::int AS thu_trong_tuan,
           ll."GioBatDau" AS gio_bat_dau, ll."GioKetThuc" AS gio_ket_thuc,
           b."TrangThai" AS trang_thai_buoi,
           (b."TrangThai" <> 'Huy' AND (b."Ngay" + ll."GioKetThuc") <= ${VN_NOW}) AS da_hoc,
           dd."TrangThai" AS diem_danh, dd."GhiChu" AS ghi_chu
    FROM "GhiDanh" gd
    JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
    JOIN "BuoiHoc" b ON b."LopHocId" = l."LopHocId"
    JOIN LATERAL (
      SELECT x."GioBatDau", x."GioKetThuc" FROM "LichLop" x
      WHERE x."LopHocId" = l."LopHocId"
        AND x."ThuTrongTuan" = EXTRACT(ISODOW FROM b."Ngay")::int + 1
      ORDER BY x."GioBatDau" LIMIT 1
    ) ll ON TRUE
    LEFT JOIN "DiemDanh" dd ON dd."BuoiHocId" = b."BuoiHocId" AND dd."HocVienId" = gd."HocVienId"
    WHERE gd."HocVienId"=$1 AND gd."TrangThai" IN ('DangHoc', 'HoanThanh')${filterBuoi}
    ORDER BY b."Ngay", ll."GioBatDau"`, paramsBuoi);

  const byClass = new Map();
  for (const x of buoiRes.rows) {
    if (!byClass.has(x.lop_id)) byClass.set(x.lop_id, []);
    const { lop_id, ...item } = x;
    byClass.get(x.lop_id).push(item);
  }
  res.json(r.rows.map((row) => {
    const chiTiet = byClass.get(row.lop_id) || [];
    const tongKeHoach = chiTiet.length;
    const daHoc = chiTiet.filter((x) => x.da_hoc === true).length;
    const daDiemDanh = Number(row.tong_buoi) || 0;
    const biKhoa = lockedIds.has(Number(row.lop_id));
    return {
      ...row,
      bi_khoa_hoc_phi: biKhoa,
      du_dieu_kien_hoc: !biKhoa,
      // Tổng buổi theo kế hoạch (không gồm buổi hủy), số buổi đã học và số buổi còn lại.
      tong_buoi_ke_hoach: tongKeHoach,
      so_buoi_da_hoc: daHoc,
      so_buoi_con_lai: Math.max(tongKeHoach - daHoc, 0),
      so_buoi_da_diem_danh: daDiemDanh,
      chi_tiet_buoi: chiTiet
    };
  }));
}));

router.get('/diem', authenticate, authorize('HOC_VIEN', 'PHU_HUYNH', 'ADMIN'), asyncHandler(async (req, res) => {
  const hocVienId = await resolveHocVien(req);
  if (!hocVienId) return res.status(404).json({ message: 'Tài khoản chưa liên kết học viên' });
  const { lop } = req.query;
  const params = [hocVienId];
  let filter = '';
  if (lop) {
    const lopId = parseId(lop);
    if (!lopId) return res.status(400).json({ message: 'Mã lớp học không hợp lệ' });
    params.push(lopId);
    filter = ' AND d."LopHocId"=$2';
  }
  const r = await db.query(`
    SELECT d."LopHocId" AS lop_id, l."MaLop" AS ma_lop, l."TrangThai" AS trang_thai_lop,
           k."Ten" AS ten_khoa_hoc,
           dd."Ten" AS dau_diem, dd."HeSo" AS he_so, d."DiemSo" AS diem_so,
           (SELECT COUNT(*)::int FROM "DauDiem" dd2 WHERE dd2."KhoaHocId" = l."KhoaHocId") AS tong_dau_diem
    FROM "Diem" d
    JOIN "DauDiem" dd ON dd."DauDiemId" = d."DauDiemId"
    JOIN "LopHoc" l ON l."LopHocId" = d."LopHocId"
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    WHERE d."HocVienId"=$1 AND d."CongBo"=TRUE${filter}
    ORDER BY (l."TrangThai" = 'DA_KET_THUC'), d."LopHocId", dd."DauDiemId"`, params);
  const byClass = {};
  for (const row of r.rows) {
    const { tong_dau_diem, ...score } = row;
    if (!byClass[row.lop_id]) {
      byClass[row.lop_id] = {
        lop_id: row.lop_id,
        ma_lop: row.ma_lop,
        trang_thai_lop: row.trang_thai_lop,
        ten_khoa_hoc: row.ten_khoa_hoc,
        tong_dau_diem: Number(tong_dau_diem) || 0,
        bang_diem: []
      };
    }
    byClass[row.lop_id].bang_diem.push(score);
  }
  // Chỉ tính điểm tổng kết khi lớp đã kết thúc và học viên đã có đủ đầu điểm.
  const result = Object.values(byClass).map(({ tong_dau_diem, ...c }) => {
    const tongHeSo = c.bang_diem.reduce((s, x) => s + Number(x.he_so), 0);
    const tongDiem = c.bang_diem.reduce((s, x) => s + Number(x.diem_so) * Number(x.he_so), 0);
    const duDauDiem = tong_dau_diem > 0 && c.bang_diem.length >= tong_dau_diem
      && c.bang_diem.every((x) => x.diem_so !== null && x.diem_so !== undefined);
    const tinhTongKet = c.trang_thai_lop === 'DA_KET_THUC' && duDauDiem && tongHeSo > 0;
    return {
      ...c,
      tong_dau_diem,
      diem_tong_ket: tinhTongKet ? Number((tongDiem / tongHeSo).toFixed(2)) : null
    };
  });
  res.json(result);
}));

// Công nợ học phí: học phí phải đóng đủ đầu kỳ (hạn = ngày khai giảng), không cho ghi nợ.
router.get('/cong-no', authenticate, authorize('HOC_VIEN', 'PHU_HUYNH', 'ADMIN'), asyncHandler(async (req, res) => {
  const hocVienId = await resolveHocVien(req);
  if (!hocVienId) return res.status(404).json({ message: 'Tài khoản chưa liên kết học viên' });
  const r = await db.query(`
    SELECT gd."GhiDanhId" AS ghi_danh_id, l."LopHocId" AS lop_id, l."MaLop" AS ma_lop,
           l."TrangThai" AS trang_thai_lop, gd."TrangThai" AS trang_thai_ghi_danh,
           gd."NgayGhiDanh" AS ngay_ghi_danh, l."KhaiGiang" AS khai_giang,
           k."Ten" AS ten_khoa_hoc, k."HocPhi" AS hoc_phi, COALESCE(SUM(pt."SoTien"),0) AS da_dong,
           GREATEST(k."HocPhi" - COALESCE(SUM(pt."SoTien"),0),0) AS con_no,
           (GREATEST(k."HocPhi" - COALESCE(SUM(pt."SoTien"),0),0) = 0) AS da_dong_du,
           l."KhaiGiang" AS han_thanh_toan,
           (l."KhaiGiang" <= ${VN_TODAY}
             AND k."HocPhi" - COALESCE(SUM(pt."SoTien"),0) > 0) AS qua_han,
           (${tuitionLockedSql('gd', 'k', 'l')}) AS bi_khoa_hoc_phi,
           (${studyEligibleSql('gd', 'k', 'l')}) AS du_dieu_kien_hoc
    FROM "GhiDanh" gd
    JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    LEFT JOIN "PhieuThu" pt ON pt."GhiDanhId" = gd."GhiDanhId"
    WHERE gd."HocVienId"=$1 AND gd."TrangThai" IN ('DangHoc', 'HoanThanh')
    GROUP BY gd."GhiDanhId", l."LopHocId", l."MaLop", l."TrangThai", gd."TrangThai",
             gd."NgayGhiDanh", l."KhaiGiang", k."Ten", k."HocPhi"
    ORDER BY (l."TrangThai" = 'DA_KET_THUC'), gd."NgayGhiDanh" DESC`, [hocVienId]);
  res.json(r.rows);
}));

// Thông báo lớp của học viên kèm trạng thái đã đọc / chưa đọc của tài khoản hiện tại.
// Sắp xếp: chưa đọc trước, sau đó thông báo mới nhất lên đầu.
// ?trang_thai=chua_doc | da_doc | tat_ca (mặc định)
router.get('/thong-bao', authenticate, authorize('HOC_VIEN', 'PHU_HUYNH', 'ADMIN'), asyncHandler(async (req, res) => {
  const hocVienId = await resolveHocVien(req);
  if (!hocVienId) return res.status(404).json({ message: 'Tài khoản chưa liên kết học viên' });
  const loc = String(req.query.trang_thai || 'tat_ca').toLowerCase();
  let filter = '';
  if (loc === 'da_doc') filter = ' AND tbd."ThongBaoId" IS NOT NULL';
  else if (loc === 'chua_doc' || loc === 'moi') filter = ' AND tbd."ThongBaoId" IS NULL';
  else if (!['tat_ca', 'all', ''].includes(loc)) {
    return res.status(400).json({ message: 'Bộ lọc trạng thái thông báo không hợp lệ' });
  }
  const r = await db.query(`
    SELECT t."ThongBaoId" AS id, t."TieuDe" AS tieu_de, t."NoiDung" AS noi_dung,
           t."DangLuc" AS dang_luc, l."LopHocId" AS lop_id, l."MaLop" AS ma_lop,
           l."TrangThai" AS trang_thai_lop, k."Ten" AS ten_khoa_hoc,
           (tbd."ThongBaoId" IS NOT NULL) AS da_doc,
           tbd."ThoiDiemDoc" AS thoi_diem_doc
    FROM "ThongBaoLop" t
    JOIN "LopHoc" l ON l."LopHocId" = t."LopHocId"
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    LEFT JOIN "ThongBaoDaDoc" tbd ON tbd."ThongBaoId" = t."ThongBaoId" AND tbd."NguoiDungId" = $2
    WHERE EXISTS (
      SELECT 1 FROM "GhiDanh" gd
      WHERE gd."LopHocId" = l."LopHocId" AND gd."HocVienId" = $1
        AND gd."TrangThai" IN ('DangHoc', 'HoanThanh')
    )
      AND t."DangLuc" <= ${VN_NOW}${filter}
    ORDER BY (tbd."ThongBaoId" IS NOT NULL) ASC, t."DangLuc" DESC, t."ThongBaoId" DESC`,
    [hocVienId, req.user.id]);
  res.json(r.rows);
}));

// Đánh dấu tất cả thông báo của học viên là đã đọc.
router.post('/thong-bao/doc-tat-ca', authenticate, authorize('HOC_VIEN', 'PHU_HUYNH', 'ADMIN'), asyncHandler(async (req, res) => {
  const hocVienId = await resolveHocVien(req);
  if (!hocVienId) return res.status(404).json({ message: 'Tài khoản chưa liên kết học viên' });
  const r = await db.query(`
    INSERT INTO "ThongBaoDaDoc" ("ThongBaoId", "NguoiDungId", "ThoiDiemDoc")
    SELECT DISTINCT t."ThongBaoId", $2::int, ${VN_NOW}
    FROM "ThongBaoLop" t
    JOIN "GhiDanh" gd ON gd."LopHocId" = t."LopHocId"
      AND gd."HocVienId" = $1 AND gd."TrangThai" IN ('DangHoc', 'HoanThanh')
    WHERE t."DangLuc" <= ${VN_NOW}
    ON CONFLICT ("ThongBaoId", "NguoiDungId") DO NOTHING
    RETURNING "ThongBaoId"`, [hocVienId, req.user.id]);
  res.json({ message: 'Đã đánh dấu tất cả thông báo là đã đọc', so_luong: r.rowCount });
}));

// Đánh dấu một thông báo là đã đọc.
router.post('/thong-bao/:id/doc', authenticate, authorize('HOC_VIEN', 'PHU_HUYNH', 'ADMIN'), asyncHandler(async (req, res) => {
  const hocVienId = await resolveHocVien(req);
  if (!hocVienId) return res.status(404).json({ message: 'Tài khoản chưa liên kết học viên' });
  const thongBaoId = parseId(req.params.id);
  if (!thongBaoId) return res.status(400).json({ message: 'Mã thông báo không hợp lệ' });
  const notice = await db.query(`
    SELECT t."ThongBaoId" FROM "ThongBaoLop" t
    WHERE t."ThongBaoId" = $1 AND t."DangLuc" <= ${VN_NOW}
      AND EXISTS (
        SELECT 1 FROM "GhiDanh" gd
        WHERE gd."LopHocId" = t."LopHocId" AND gd."HocVienId" = $2
          AND gd."TrangThai" IN ('DangHoc', 'HoanThanh')
      )`, [thongBaoId, hocVienId]);
  if (!notice.rowCount) return res.status(404).json({ message: 'Không tìm thấy thông báo' });
  await db.query(`
    INSERT INTO "ThongBaoDaDoc" ("ThongBaoId", "NguoiDungId", "ThoiDiemDoc")
    VALUES ($1, $2, ${VN_NOW})
    ON CONFLICT ("ThongBaoId", "NguoiDungId")
    DO UPDATE SET "ThoiDiemDoc" = EXCLUDED."ThoiDiemDoc"`, [thongBaoId, req.user.id]);
  res.json({ message: 'Đã đánh dấu thông báo là đã đọc', id: thongBaoId, da_doc: true });
}));

// Bỏ đánh dấu đã đọc (chuyển lại thành chưa đọc).
router.delete('/thong-bao/:id/doc', authenticate, authorize('HOC_VIEN', 'PHU_HUYNH', 'ADMIN'), asyncHandler(async (req, res) => {
  const hocVienId = await resolveHocVien(req);
  if (!hocVienId) return res.status(404).json({ message: 'Tài khoản chưa liên kết học viên' });
  const thongBaoId = parseId(req.params.id);
  if (!thongBaoId) return res.status(400).json({ message: 'Mã thông báo không hợp lệ' });
  const notice = await db.query(`
    SELECT t."ThongBaoId" FROM "ThongBaoLop" t
    WHERE t."ThongBaoId" = $1
      AND EXISTS (
        SELECT 1 FROM "GhiDanh" gd
        WHERE gd."LopHocId" = t."LopHocId" AND gd."HocVienId" = $2
          AND gd."TrangThai" IN ('DangHoc', 'HoanThanh')
      )`, [thongBaoId, hocVienId]);
  if (!notice.rowCount) return res.status(404).json({ message: 'Không tìm thấy thông báo' });
  await db.query(
    'DELETE FROM "ThongBaoDaDoc" WHERE "ThongBaoId" = $1 AND "NguoiDungId" = $2',
    [thongBaoId, req.user.id]
  );
  res.json({ message: 'Đã chuyển thông báo thành chưa đọc', id: thongBaoId, da_doc: false });
}));

// Lớp còn mở đăng ký: chưa hủy/kết thúc, buổi học đầu tiên thực tế chưa bắt đầu, học viên chưa ghi danh.
router.get('/lop-con-cho', authenticate, authorize('HOC_VIEN', 'PHU_HUYNH', 'ADMIN'), asyncHandler(async (req, res) => {
  const hocVienId = await resolveHocVien(req);
  const params = [];
  const where = [classOpenExpr('l')];
  let hvParam = 0;
  if (req.query.khoaHoc) {
    const khoaId = parseId(req.query.khoaHoc);
    if (!khoaId) return res.status(400).json({ message: 'Mã khóa học không hợp lệ' });
    params.push(khoaId);
    where.push(`l."KhoaHocId"=$${params.length}`);
  }
  if (hocVienId) {
    params.push(hocVienId);
    hvParam = params.length;
    where.push(`NOT EXISTS (SELECT 1 FROM "GhiDanh" g WHERE g."LopHocId"=l."LopHocId" AND g."HocVienId"=$${params.length})`);
  }
  // Lớp có trùng lịch với lớp học viên đang học / bảo lưu hay không (mã lớp bị trùng, null nếu không trùng).
  const conflictSelect = hvParam > 0 ? `COALESCE((
      SELECT lo."MaLop"
      FROM "GhiDanh" gd
      JOIN "LopHoc" lo ON lo."LopHocId" = gd."LopHocId"
      JOIN "LichLop" llo ON llo."LopHocId" = lo."LopHocId"
      JOIN "LichLop" lln ON lln."LopHocId" = l."LopHocId"
        AND lln."ThuTrongTuan" = llo."ThuTrongTuan"
        AND lln."GioBatDau" < llo."GioKetThuc"
        AND lln."GioKetThuc" > llo."GioBatDau"
      WHERE gd."HocVienId" = $${hvParam}
        AND gd."TrangThai" IN ('DangHoc', 'BaoLuu')
        AND lo."TrangThai" NOT IN ('HUY', 'DA_KET_THUC')
        AND lo."LopHocId" <> l."LopHocId"
        AND lo."KhaiGiang" <= COALESCE(${classEndExpr('l')}, l."BeGiang")
        AND lo."BeGiang" >= COALESCE(${classStartExpr('l')}, l."KhaiGiang")
      ORDER BY lo."MaLop"
      LIMIT 1
    ), NULL) AS trung_lich_voi` : 'NULL::text AS trung_lich_voi';
  const r = await db.query(`
    SELECT l."LopHocId" AS lop_id, l."MaLop" AS ma_lop, l."TrangThai" AS trang_thai,
           l."KhaiGiang" AS khai_giang, l."BeGiang" AS be_giang,
           l."SiSoToiDa" AS si_so_toi_da,
           (l."SiSoToiDa" - (SELECT COUNT(*)::int FROM "GhiDanh" g2
              WHERE g2."LopHocId" = l."LopHocId" AND g2."TrangThai" = 'DangHoc')) AS con_cho,
           k."Ten" AS ten_khoa_hoc, k."TrinhDo" AS trinh_do, k."HocPhi" AS hoc_phi,
           k."SoBuoi" AS so_buoi, k."MoTa" AS mo_ta, m."Ten" AS ten_mon,
           g."HoTen" AS ten_giao_vien, p."TenPhong" AS ten_phong,
           COALESCE((
             SELECT json_agg(json_build_object(
               'thu_trong_tuan', ll."ThuTrongTuan" - 1,
               'gio_bat_dau', ll."GioBatDau",
               'gio_ket_thuc', ll."GioKetThuc"
             ) ORDER BY ll."ThuTrongTuan", ll."GioBatDau")
             FROM "LichLop" ll WHERE ll."LopHocId" = l."LopHocId"
           ), '[]'::json) AS lich,
           ${conflictSelect},
           (${classStartExpr('l')}) AS bat_dau_lop
    FROM "LopHoc" l
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    JOIN "MonHoc" m ON m."MonHocId" = k."MonId"
    JOIN "GiaoVien" g ON g."GiaoVienId" = l."GiaoVienId"
    JOIN "PhongHoc" p ON p."PhongHocId" = l."PhongId"
    WHERE ${where.join(' AND ')}
    ORDER BY l."KhaiGiang", l."MaLop"`, params);
  res.json(r.rows.map((row) => ({
    ...row,
    trung_lich: row.trung_lich_voi != null
  })));
}));

// Đăng ký lớp: chỉ lớp chưa khai giảng theo thời gian thực.
// Đăng ký chỉ ghi nhận học phí phải đóng (chưa thanh toán); admin bấm thu phiếu thu
// (POST /phieu-thu) thì học viên mới thấy đã hoàn tất học phí.
router.post('/dang-ky', authenticate, authorize('HOC_VIEN', 'PHU_HUYNH'), asyncHandler(async (req, res) => {
  const hocVienId = await resolveHocVien(req);
  if (!hocVienId) return res.status(404).json({ message: 'Tài khoản chưa liên kết học viên' });
  const lopId = parseId(req.body.lop_id);
  if (!lopId) return res.status(400).json({ message: 'Thiếu hoặc sai lop_id' });
  const client = await db.connect();
  try {
    await client.query('BEGIN');
    const cls = await client.query(
      `SELECT l."MaLop", l."TrangThai", l."KhaiGiang", l."BeGiang",
              k."HocPhi" AS hoc_phi, k."Ten" AS ten_khoa_hoc,
              (COALESCE(${classStartExpr('l')}, l."KhaiGiang"::timestamp) <= ${VN_NOW}) AS da_khai_giang,
              (COALESCE(${classEndExpr('l')}, l."BeGiang"::timestamp) <= ${VN_NOW}) AS da_ket_thuc
       FROM "LopHoc" l
       JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
       WHERE l."LopHocId" = $1
       FOR UPDATE OF l`,
      [lopId]
    );
    if (!cls.rowCount) {
      await client.query('ROLLBACK');
      return res.status(404).json({ message: 'Không tìm thấy lớp học' });
    }
    const info = cls.rows[0];
    if (info.TrangThai === 'HUY') {
      await client.query('ROLLBACK');
      return res.status(409).json({ message: 'Lớp học đã bị hủy, không thể đăng ký' });
    }
    if (info.TrangThai === 'DA_KET_THUC' || info.da_ket_thuc === true) {
      await client.query('ROLLBACK');
      return res.status(409).json({ message: 'Lớp học đã kết thúc, không thể đăng ký' });
    }
    if (!['SAP_KHAI_GIANG', 'DANG_HOC'].includes(info.TrangThai)) {
      await client.query('ROLLBACK');
      return res.status(409).json({ message: 'Lớp học không còn mở đăng ký' });
    }
    if (info.da_khai_giang === true) {
      await client.query('ROLLBACK');
      return res.status(409).json({ message: 'Lớp đã khai giảng, không thể đăng ký' });
    }
    const existed = await client.query(
      'SELECT 1 FROM "GhiDanh" WHERE "HocVienId"=$1 AND "LopHocId"=$2',
      [hocVienId, lopId]
    );
    if (existed.rowCount) {
      await client.query('ROLLBACK');
      return res.status(409).json({ message: 'Bạn đã đăng ký lớp này' });
    }
    // Không cho đăng ký lớp mới khi còn nợ học phí lớp cũ.
    const debt = await client.query(`
      SELECT l."MaLop", GREATEST(k."HocPhi" - COALESCE(p.da_dong, 0), 0) AS con_no
      FROM "GhiDanh" gd
      JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
      JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
      LEFT JOIN (
        SELECT "GhiDanhId", SUM("SoTien") AS da_dong FROM "PhieuThu" GROUP BY "GhiDanhId"
      ) p ON p."GhiDanhId" = gd."GhiDanhId"
      WHERE gd."HocVienId"=$1 AND gd."TrangThai" IN ('DangHoc', 'HoanThanh')
        AND GREATEST(k."HocPhi" - COALESCE(p.da_dong, 0), 0) > 0
      ORDER BY l."MaLop"
      LIMIT 1`, [hocVienId]);
    if (debt.rowCount) {
      await client.query('ROLLBACK');
      return res.status(409).json({
        message: `Bạn còn nợ học phí lớp ${debt.rows[0].MaLop}, vui lòng hoàn tất học phí trước khi đăng ký lớp mới`
      });
    }
    // Không cho đăng ký lớp mới trùng thứ + giờ + khoảng ngày với lớp đang học / bảo lưu.
    const conflict = await findEnrollmentConflict(client, hocVienId, lopId);
    if (conflict) {
      await client.query('ROLLBACK');
      return res.status(409).json({ message: conflict.message, conflict });
    }
    const r = await client.query(`
      INSERT INTO "GhiDanh"("HocVienId","LopHocId","NgayGhiDanh","TrangThai")
      VALUES($1,$2,${VN_TODAY},'DangHoc')
      RETURNING "GhiDanhId" AS id, "HocVienId" AS hoc_vien_id, "LopHocId" AS lop_id,
                "NgayGhiDanh" AS ngay_ghi_danh, "TrangThai" AS trang_thai`,
    [hocVienId, lopId]);
    const ghiDanh = r.rows[0];
    // Không tự tạo phiếu thu: học phí ghi nhận là còn nợ cho tới khi admin thu.
    const hocPhi = Number(info.hoc_phi) || 0;
    await client.query('COMMIT');
    res.status(201).json({
      ...ghiDanh,
      ma_lop: info.MaLop,
      ten_khoa_hoc: info.ten_khoa_hoc,
      hoc_phi: info.hoc_phi,
      da_dong: 0,
      con_no: hocPhi,
      da_dong_du: hocPhi <= 0,
      han_thanh_toan: info.KhaiGiang,
      bi_khoa_hoc_phi: false,
      du_dieu_kien_hoc: true,
      phieu_thu: null,
      message: `Đăng ký lớp thành công. Vui lòng hoàn tất học phí trước ngày khai giảng ${vnDateText(info.KhaiGiang)} để đủ điều kiện vào học`
    });
  } catch (err) {
    await client.query('ROLLBACK');
    if (err.code === '23505') return res.status(409).json({ message: 'Bạn đã đăng ký lớp này' });
    if (err.code === 'P0001') return res.status(409).json({ message: err.message });
    throw err;
  } finally {
    client.release();
  }
}));

// Gửi yêu cầu hủy đăng ký lớp (kèm lý do). Chỉ admin duyệt mới thực sự hủy và hoàn phí.
router.post('/dang-ky/:id/yeu-cau-huy', authenticate, authorize('HOC_VIEN', 'PHU_HUYNH'), asyncHandler(async (req, res) => {
  const hocVienId = await resolveHocVien(req);
  if (!hocVienId) return res.status(404).json({ message: 'Tài khoản chưa liên kết học viên' });
  const ghiDanhId = parseId(req.params.id);
  if (!ghiDanhId) return res.status(400).json({ message: 'Mã đăng ký không hợp lệ' });
  const lyDo = String(req.body.ly_do ?? '').trim();
  if (!lyDo) return res.status(400).json({ message: 'Vui lòng nhập lý do hủy đăng ký' });
  if (lyDo.length > 500) return res.status(400).json({ message: 'Lý do hủy tối đa 500 ký tự' });

  const client = await db.connect();
  try {
    await client.query('BEGIN');
    const gd = await client.query(
      `SELECT "GhiDanhId", "LopHocId", "TrangThai"
       FROM "GhiDanh" WHERE "GhiDanhId"=$1 AND "HocVienId"=$2 FOR UPDATE`,
      [ghiDanhId, hocVienId]
    );
    if (!gd.rowCount) {
      await client.query('ROLLBACK');
      return res.status(404).json({ message: 'Không tìm thấy đăng ký của bạn' });
    }
    const row = gd.rows[0];
    if (row.TrangThai !== 'DangHoc') {
      await client.query('ROLLBACK');
      return res.status(409).json({ message: 'Không thể yêu cầu hủy đăng ký ở trạng thái hiện tại' });
    }
    const cls = await client.query(
      `SELECT l."MaLop" AS ma_lop, l."TrangThai" AS trang_thai_lop, k."Ten" AS ten_khoa_hoc, k."HocPhi" AS hoc_phi,
              COALESCE(${classStartExpr('l')}, l."KhaiGiang"::timestamp) <= ${VN_NOW} AS da_khai_giang,
              COALESCE(${classEndExpr('l')}, l."BeGiang"::timestamp) <= ${VN_NOW} AS da_ket_thuc
       FROM "LopHoc" l
       JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
       WHERE l."LopHocId"=$1`,
      [row.LopHocId]
    );
    const info = cls.rows[0];
    if (info && info.trang_thai_lop === 'HUY') {
      await client.query('ROLLBACK');
      return res.status(409).json({ message: 'Lớp học đã bị hủy' });
    }
    if (info && (info.da_khai_giang === true || info.da_ket_thuc === true || info.trang_thai_lop === 'DA_KET_THUC')) {
      await client.query('ROLLBACK');
      return res.status(409).json({ message: 'Lớp đã khai giảng, không thể hủy đăng ký' });
    }
    const attended = await client.query(
      `SELECT 1 FROM "DiemDanh" dd
       JOIN "BuoiHoc" b ON b."BuoiHocId" = dd."BuoiHocId"
       WHERE b."LopHocId"=$1 AND dd."HocVienId"=$2 LIMIT 1`,
      [row.LopHocId, hocVienId]
    );
    if (attended.rowCount) {
      await client.query('ROLLBACK');
      return res.status(409).json({ message: 'Học viên đã được điểm danh, không thể hủy đăng ký' });
    }
    const pending = await client.query(
      `SELECT 1 FROM "YeuCauHuyDangKy" WHERE "GhiDanhId"=$1 AND "TrangThai"='ChoDuyet' LIMIT 1`,
      [ghiDanhId]
    );
    if (pending.rowCount) {
      await client.query('ROLLBACK');
      return res.status(409).json({ message: 'Bạn đã gửi yêu cầu hủy đăng ký cho lớp này, vui lòng chờ trung tâm duyệt' });
    }
    const yc = await client.query(
      `INSERT INTO "YeuCauHuyDangKy" ("GhiDanhId", "HocVienId", "LopHocId", "LyDo", "TrangThai", "NgayTao")
       VALUES ($1, $2, $3, $4, 'ChoDuyet', ${VN_NOW})
       RETURNING "YeuCauHuyId" AS id, "GhiDanhId" AS ghi_danh_id, "HocVienId" AS hoc_vien_id,
                 "LopHocId" AS lop_id, "LyDo" AS ly_do, "TrangThai" AS trang_thai, "NgayTao" AS ngay_tao`,
      [ghiDanhId, hocVienId, row.LopHocId, lyDo]
    );
    const daDong = await client.query(
      `SELECT COALESCE(SUM("SoTien"), 0) AS da_dong FROM "PhieuThu" WHERE "GhiDanhId"=$1`,
      [ghiDanhId]
    );
    await client.query('COMMIT');
    res.status(201).json({
      ...yc.rows[0],
      ma_lop: info?.ma_lop ?? null,
      ten_khoa_hoc: info?.ten_khoa_hoc ?? null,
      hoc_phi: info?.hoc_phi ?? null,
      da_dong: daDong.rows[0].da_dong,
      message: 'Đã gửi yêu cầu hủy đăng ký, vui lòng chờ trung tâm duyệt'
    });
  } catch (err) {
    await client.query('ROLLBACK');
    if (err.code === '23505' || /duplicate key value violates unique constraint/i.test(err.message || '')) {
      return res.status(409).json({ message: 'Bạn đã gửi yêu cầu hủy đăng ký cho lớp này, vui lòng chờ trung tâm duyệt' });
    }
    throw err;
  } finally {
    client.release();
  }
}));

// Danh sách yêu cầu hủy đăng ký của học viên (kèm trạng thái duyệt / phản hồi).
router.get('/yeu-cau-huy', authenticate, authorize('HOC_VIEN', 'PHU_HUYNH', 'ADMIN'), asyncHandler(async (req, res) => {
  const hocVienId = await resolveHocVien(req);
  if (!hocVienId) return res.status(404).json({ message: 'Tài khoản chưa liên kết học viên' });
  const r = await db.query(`
    SELECT y."YeuCauHuyId" AS id, y."GhiDanhId" AS ghi_danh_id, y."HocVienId" AS hoc_vien_id,
           y."LopHocId" AS lop_id, l."MaLop" AS ma_lop, l."TrangThai" AS trang_thai_lop,
           l."KhaiGiang" AS khai_giang, k."Ten" AS ten_khoa_hoc, k."HocPhi" AS hoc_phi,
           y."LyDo" AS ly_do, y."TrangThai" AS trang_thai, y."PhanHoi" AS phan_hoi,
           y."NgayTao" AS ngay_tao, y."NgayXuLy" AS ngay_xu_ly, y."HoanHocPhi" AS hoan_hoc_phi,
           EXISTS (SELECT 1 FROM "GhiDanh" gd WHERE gd."GhiDanhId" = y."GhiDanhId") AS con_ghi_danh,
           COALESCE((SELECT SUM(pt."SoTien") FROM "PhieuThu" pt WHERE pt."GhiDanhId" = y."GhiDanhId"), 0) AS da_dong
    FROM "YeuCauHuyDangKy" y
    JOIN "LopHoc" l ON l."LopHocId" = y."LopHocId"
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    WHERE y."HocVienId" = $1
    ORDER BY CASE y."TrangThai" WHEN 'ChoDuyet' THEN 0 ELSE 1 END, y."NgayTao" DESC, y."YeuCauHuyId" DESC`,
  [hocVienId]);
  res.json(r.rows);
}));

// Hủy đăng ký trực tiếp đã bị thay bằng quy trình gửi yêu cầu hủy có lý do + admin duyệt.
// Giữ route cũ để trả hướng dẫn rõ ràng cho các bản app chưa cập nhật.
router.delete('/dang-ky/:id', authenticate, authorize('HOC_VIEN', 'PHU_HUYNH'), asyncHandler(async (req, res) => {
  res.status(409).json({
    message: 'Không thể hủy trực tiếp. Vui lòng gửi yêu cầu hủy kèm lý do trong mục Đăng ký học phần để trung tâm duyệt.',
    can_yeu_cau_huy: true
  });
}));

router.get('/lich-su-dong-tien', authenticate, authorize('HOC_VIEN', 'PHU_HUYNH', 'ADMIN'), asyncHandler(async (req, res) => {
  const hocVienId = await resolveHocVien(req);
  if (!hocVienId) return res.status(404).json({ message: 'Tài khoản chưa liên kết học viên' });
  const r = await db.query(`
    SELECT pt."PhieuThuId" AS id, pt."SoTien" AS so_tien, pt."HinhThuc" AS hinh_thuc,
           pt."ThoiDiem" AS thoi_diem, l."MaLop" AS ma_lop, l."KhaiGiang" AS khai_giang,
           k."Ten" AS ten_khoa_hoc, nd."HoTen" AS nguoi_thu
    FROM "PhieuThu" pt
    JOIN "GhiDanh" gd ON gd."GhiDanhId" = pt."GhiDanhId"
    JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    LEFT JOIN "NguoiDung" nd ON nd."NguoiDungId" = pt."NguoiThuId"
    WHERE gd."HocVienId"=$1
    ORDER BY pt."ThoiDiem" DESC`, [hocVienId]);
  res.json(r.rows);
}));

// =====================================================================
// CÁC API MỞ RỘNG CHO CỔNG HỌC VIÊN (LMS): TỔNG QUAN, KHÓA HỌC, LỊCH,
// TÀI LIỆU, BÀI TẬP, TIN TỨC, HỖ TRỢ, CẬP NHẬT HỒ SƠ
// =====================================================================

router.get('/tong-quan', authenticate, authorize('HOC_VIEN', 'PHU_HUYNH', 'ADMIN'), asyncHandler(async (req, res) => {
  const hocVienId = await resolveHocVien(req);
  if (!hocVienId) return res.status(404).json({ message: 'Tài khoản chưa liên kết học viên' });

  const [profileRes, thongKeRes, lopRes, buoiRes, baiTapRes, thongBaoRes, tinTucRes] = await Promise.all([
    db.query(`
      SELECT hv."HocVienId" AS id, hv."HoTen" AS ho_ten, hv."NgaySinh" AS ngay_sinh,
             hv."SoDienThoai" AS so_dien_thoai, nd."TenDangNhap" AS ten_dang_nhap, nd."Email" AS email
      FROM "HocVien" hv JOIN "NguoiDung" nd ON nd."NguoiDungId" = hv."NguoiDungId"
      WHERE hv."HocVienId" = $1`, [hocVienId]),
    db.query(`
      SELECT
        (SELECT COUNT(*)::int FROM "GhiDanh" gd WHERE gd."HocVienId"=$1 AND gd."TrangThai"='DangHoc') AS so_lop_dang_hoc,
        (SELECT COUNT(*)::int FROM "DiemDanh" WHERE "HocVienId"=$1) AS tong_luot_diem_danh,
        (SELECT COUNT(*)::int FROM "DiemDanh" WHERE "HocVienId"=$1 AND "TrangThai" IN ('CoMat','DiMuon')) AS luot_co_mat,
        (SELECT COUNT(*)::int FROM "DiemDanh" WHERE "HocVienId"=$1 AND "TrangThai"='VangCoPhep') AS vang_co_phep,
        (SELECT COUNT(*)::int FROM "DiemDanh" WHERE "HocVienId"=$1 AND "TrangThai"='VangKhongPhep') AS vang_khong_phep,
        (SELECT ROUND(AVG(t.diem_tk), 2) FROM (
          SELECT SUM(d."DiemSo" * dd."HeSo") / NULLIF(SUM(dd."HeSo"), 0) AS diem_tk
          FROM "Diem" d JOIN "DauDiem" dd ON dd."DauDiemId" = d."DauDiemId"
          WHERE d."HocVienId"=$1 AND d."CongBo"=TRUE
          GROUP BY d."LopHocId"
        ) t) AS diem_trung_binh,
        (SELECT COUNT(*)::int FROM "BaiLam" bl
          JOIN "BaiTap" bt ON bt."BaiTapId"=bl."BaiTapId"
          JOIN "GhiDanh" gd ON gd."LopHocId"=bt."LopHocId" AND gd."HocVienId"=bl."HocVienId" AND gd."TrangThai" IN ('DangHoc','HoanThanh')
          WHERE bl."HocVienId"=$1 AND bl."TrangThai"='DaCham') AS bai_da_cham,
        (SELECT ROUND(AVG(bl."Diem"), 2) FROM "BaiLam" bl
          JOIN "BaiTap" bt ON bt."BaiTapId"=bl."BaiTapId"
          JOIN "GhiDanh" gd ON gd."LopHocId"=bt."LopHocId" AND gd."HocVienId"=bl."HocVienId" AND gd."TrangThai" IN ('DangHoc','HoanThanh')
          WHERE bl."HocVienId"=$1 AND bl."TrangThai"='DaCham' AND bl."Diem" IS NOT NULL) AS diem_bai_tap_tb,
        (SELECT COALESCE(SUM(GREATEST(k."HocPhi" - COALESCE(p.da_dong, 0), 0)), 0)
          FROM "GhiDanh" gd
          JOIN "LopHoc" l ON l."LopHocId"=gd."LopHocId"
          JOIN "KhoaHoc" k ON k."KhoaHocId"=l."KhoaHocId"
          LEFT JOIN (SELECT "GhiDanhId", SUM("SoTien") AS da_dong FROM "PhieuThu" GROUP BY "GhiDanhId") p
            ON p."GhiDanhId"=gd."GhiDanhId"
          WHERE gd."HocVienId"=$1 AND gd."TrangThai"='DangHoc') AS hoc_phi_con_no,
        (SELECT COUNT(*)::int FROM "ThongBaoLop" t
          WHERE t."DangLuc" <= ${VN_NOW}
            AND EXISTS (
              SELECT 1 FROM "GhiDanh" gd
              WHERE gd."LopHocId"=t."LopHocId" AND gd."HocVienId"=$1
                AND gd."TrangThai" IN ('DangHoc','HoanThanh')
            )) AS so_thong_bao,
        (SELECT COUNT(*)::int FROM "ThongBaoLop" t
          WHERE t."DangLuc" <= ${VN_NOW}
            AND EXISTS (
              SELECT 1 FROM "GhiDanh" gd
              WHERE gd."LopHocId"=t."LopHocId" AND gd."HocVienId"=$1
                AND gd."TrangThai" IN ('DangHoc','HoanThanh')
            )
            AND NOT EXISTS (
              SELECT 1 FROM "ThongBaoDaDoc" tbd
              WHERE tbd."ThongBaoId"=t."ThongBaoId" AND tbd."NguoiDungId"=$2
            )) AS so_thong_bao_chua_doc,
        (SELECT COUNT(*)::int FROM "TinTuc" WHERE "NgayDang" <= ${VN_NOW}) AS so_tin_tuc
    `, [hocVienId, req.user.id]),
    db.query(
      `${MY_CLASS_SELECT} AND gd."TrangThai"='DangHoc'
       ORDER BY l."KhaiGiang" DESC, l."MaLop"`,
      [hocVienId]
    ),
    db.query(`
      SELECT b."BuoiHocId" AS id, b."Ngay" AS ngay, b."SoThuTu" AS so_thu_tu,
             b."TrangThai" AS trang_thai, l."LopHocId" AS lop_id, l."MaLop" AS ma_lop,
             k."Ten" AS ten_khoa_hoc, p."TenPhong" AS ten_phong, g."HoTen" AS ten_giao_vien,
             ll."GioBatDau" AS gio_bat_dau, ll."GioKetThuc" AS gio_ket_thuc
      FROM "GhiDanh" gd
      JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
      JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
      JOIN "BuoiHoc" b ON b."LopHocId" = l."LopHocId"
      JOIN LATERAL (
        SELECT x."GioBatDau", x."GioKetThuc" FROM "LichLop" x
        WHERE x."LopHocId" = l."LopHocId"
          AND x."ThuTrongTuan" = EXTRACT(ISODOW FROM b."Ngay")::int + 1
        ORDER BY x."GioBatDau" LIMIT 1
      ) ll ON TRUE
      JOIN "PhongHoc" p ON p."PhongHocId" = l."PhongId"
      JOIN "GiaoVien" g ON g."GiaoVienId" = l."GiaoVienId"
      WHERE gd."HocVienId"=$1 AND gd."TrangThai"='DangHoc'
        AND b."TrangThai" <> 'Huy'
        AND (b."Ngay" + ll."GioBatDau") >= ${VN_NOW}
      ORDER BY (b."Ngay" + ll."GioBatDau")
      LIMIT 6`, [hocVienId]),
    db.query(`${ASSIGNMENT_SELECT} ORDER BY (bt."HanNop" IS NULL), bt."HanNop"`, [hocVienId]),
    db.query(`
      SELECT t."ThongBaoId" AS id, t."TieuDe" AS tieu_de, t."NoiDung" AS noi_dung,
             t."DangLuc" AS dang_luc, l."LopHocId" AS lop_id, l."MaLop" AS ma_lop,
             l."TrangThai" AS trang_thai_lop, k."Ten" AS ten_khoa_hoc,
             (tbd."ThongBaoId" IS NOT NULL) AS da_doc
      FROM "ThongBaoLop" t
      JOIN "LopHoc" l ON l."LopHocId" = t."LopHocId"
      JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
      LEFT JOIN "ThongBaoDaDoc" tbd ON tbd."ThongBaoId" = t."ThongBaoId" AND tbd."NguoiDungId" = $2
      WHERE t."DangLuc" <= ${VN_NOW}
        AND EXISTS (
          SELECT 1 FROM "GhiDanh" gd
          WHERE gd."LopHocId"=l."LopHocId" AND gd."HocVienId"=$1
            AND gd."TrangThai" IN ('DangHoc','HoanThanh')
        )
      ORDER BY (tbd."ThongBaoId" IS NOT NULL) ASC, t."DangLuc" DESC, t."ThongBaoId" DESC
      LIMIT 4`, [hocVienId, req.user.id]),
    db.query(`
      SELECT "TinTucId" AS id, "TieuDe" AS tieu_de, "TomTat" AS tom_tat,
             "DanhMuc" AS danh_muc, "NgayDang" AS ngay_dang, "Ghim" AS ghim
      FROM "TinTuc"
      WHERE "NgayDang" <= ${VN_NOW}
      ORDER BY "Ghim" DESC, "NgayDang" DESC
      LIMIT 4`)
  ]);

  // Không tính bài tập của lớp đã khai giảng nhưng học viên chưa hoàn tất học phí.
  const baiTapAll = baiTapRes.rows.map(mapAssignmentRow).filter((a) => !a.bi_khoa_hoc_phi);
  const baiTapMo = baiTapAll.filter((a) => a.con_han === true);
  const baiTapChuaNop = baiTapMo.filter((a) => !a.bai_lam_id);
  const sapHetHan = baiTapMo
    .slice()
    .sort((a, b) => {
      const ta = a.han_nop ? new Date(a.han_nop).getTime() : Number.MAX_SAFE_INTEGER;
      const tb = b.han_nop ? new Date(b.han_nop).getTime() : Number.MAX_SAFE_INTEGER;
      return ta - tb;
    })
    .slice(0, 4);

  const tk = thongKeRes.rows[0];
  const tongDiemDanh = Number(tk.tong_luot_diem_danh) || 0;
  const coMat = Number(tk.luot_co_mat) || 0;
  const tyLeChuyenCan = tongDiemDanh > 0 ? Math.round((coMat / tongDiemDanh) * 1000) / 10 : 0;

  res.json({
    hoc_vien: profileRes.rows[0] || null,
    thong_ke: {
      so_lop_dang_hoc: Number(tk.so_lop_dang_hoc) || 0,
      tong_luot_diem_danh: tongDiemDanh,
      luot_co_mat: coMat,
      vang_co_phep: Number(tk.vang_co_phep) || 0,
      vang_khong_phep: Number(tk.vang_khong_phep) || 0,
      ty_le_chuyen_can: tyLeChuyenCan,
      diem_trung_binh: tk.diem_trung_binh === null ? null : Number(tk.diem_trung_binh),
      bai_tap_mo: baiTapMo.length,
      bai_tap_chua_nop: baiTapChuaNop.length,
      bai_tap_da_cham: Number(tk.bai_da_cham) || 0,
      diem_bai_tap_tb: tk.diem_bai_tap_tb === null ? null : Number(tk.diem_bai_tap_tb),
      hoc_phi_con_no: Number(tk.hoc_phi_con_no) || 0,
      so_lop_cho_hoc_phi: (lopRes.rows || []).filter((x) => x.bi_khoa_hoc_phi === true).length,
      so_thong_bao: Number(tk.so_thong_bao) || 0,
      so_thong_bao_chua_doc: Number(tk.so_thong_bao_chua_doc) || 0,
      so_tin_tuc: Number(tk.so_tin_tuc) || 0
    },
    lop_dang_hoc: lopRes.rows,
    buoi_sap_toi: buoiRes.rows,
    bai_tap_sap_het_han: sapHetHan,
    thong_bao_gan_nhat: thongBaoRes.rows,
    tin_tuc_gan_nhat: tinTucRes.rows
  });
}));

// Khóa học còn lớp mở đăng ký (chưa kết thúc theo thời điểm thực tế).
router.get('/khoa-hoc', authenticate, authorize('HOC_VIEN', 'PHU_HUYNH', 'ADMIN'), asyncHandler(async (req, res) => {
  const openCount = `(SELECT COUNT(*) FROM "LopHoc" l WHERE l."KhoaHocId" = k."KhoaHocId" AND ${classOpenExpr('l')})`;
  const r = await db.query(`
    SELECT k."KhoaHocId" AS id, k."Ten" AS ten, m."Ten" AS ten_mon,
           k."TrinhDo" AS trinh_do, k."MoTa" AS mo_ta, k."SoBuoi" AS so_buoi,
           k."HocPhi" AS hoc_phi,
           ${openCount}::int AS so_lop_mo,
           (SELECT COUNT(*)::int FROM "LopHoc" l WHERE l."KhoaHocId" = k."KhoaHocId") AS so_lop,
           (SELECT MIN(l."KhaiGiang") FROM "LopHoc" l
             WHERE l."KhoaHocId" = k."KhoaHocId" AND ${classOpenExpr('l')}) AS khai_giang_gan_nhat
    FROM "KhoaHoc" k
    JOIN "MonHoc" m ON m."MonHocId" = k."MonId"
    WHERE ${openCount} > 0
    ORDER BY m."Ten", k."Ten"`);
  res.json(r.rows);
}));

// Lịch học theo từng ngày (mặc định -30 .. +42 ngày theo giờ VN).
// Trả về { hom_nay, bay_gio, tu_ngay, den_ngay, buoi: [...] }.
router.get('/lich-hoc', authenticate, authorize('HOC_VIEN', 'PHU_HUYNH', 'ADMIN'), asyncHandler(async (req, res) => {
  const hocVienId = await resolveHocVien(req);
  if (!hocVienId) return res.status(404).json({ message: 'Tài khoản chưa liên kết học viên' });

  const tuNgay = req.query.tu_ngay ? String(req.query.tu_ngay) : localDateStr(-30);
  const denNgay = req.query.den_ngay ? String(req.query.den_ngay) : localDateStr(42);
  if (!isDateStr(tuNgay) || !isDateStr(denNgay)) {
    return res.status(400).json({ message: 'Ngày lọc không hợp lệ (YYYY-MM-DD)' });
  }
  if (tuNgay > denNgay) {
    return res.status(400).json({ message: 'Từ ngày phải trước hoặc bằng đến ngày' });
  }
  const params = [hocVienId, tuNgay, denNgay];
  let lopFilter = '';
  if (req.query.lop_id) {
    const lopId = parseId(req.query.lop_id);
    if (!lopId) return res.status(400).json({ message: 'Mã lớp học không hợp lệ' });
    params.push(lopId);
    lopFilter = ` AND l."LopHocId"=$${params.length}`;
  }

  const [metaRes, r] = await Promise.all([
    db.query(`SELECT to_char(${VN_NOW}, 'YYYY-MM-DD') AS hom_nay,
                     to_char(${VN_NOW}, 'YYYY-MM-DD"T"HH24:MI:SS') AS bay_gio`),
    db.query(`
      SELECT b."BuoiHocId" AS id, b."Ngay" AS ngay,
             EXTRACT(ISODOW FROM b."Ngay")::int AS thu_trong_tuan,
             b."SoThuTu" AS so_thu_tu, b."TrangThai" AS trang_thai, b."GhiChu" AS ghi_chu,
             l."LopHocId" AS lop_id, l."MaLop" AS ma_lop, l."TrangThai" AS trang_thai_lop,
             k."Ten" AS ten_khoa_hoc, p."TenPhong" AS ten_phong, g."HoTen" AS ten_giao_vien,
             ll."GioBatDau" AS gio_bat_dau, ll."GioKetThuc" AS gio_ket_thuc,
             (b."Ngay" + ll."GioBatDau") AS bat_dau,
             (b."Ngay" + ll."GioKetThuc") AS ket_thuc,
             (b."TrangThai" = 'Huy') AS la_huy,
             (b."TrangThai" <> 'Huy' AND (b."Ngay" + ll."GioKetThuc") <= ${VN_NOW}) AS da_hoc,
             (b."TrangThai" <> 'Huy' AND (b."Ngay" + ll."GioBatDau") <= ${VN_NOW}
               AND (b."Ngay" + ll."GioKetThuc") > ${VN_NOW}) AS dang_dien_ra,
             (b."TrangThai" <> 'Huy' AND (b."Ngay" + ll."GioBatDau") > ${VN_NOW}) AS sap_dien_ra,
             CASE WHEN b."TrangThai" <> 'Huy' AND (b."Ngay" + ll."GioKetThuc") <= ${VN_NOW}
               THEN dd."TrangThai" END AS diem_danh,
             CASE WHEN b."TrangThai" <> 'Huy' AND (b."Ngay" + ll."GioKetThuc") <= ${VN_NOW}
               THEN dd."GhiChu" END AS ghi_chu_diem_danh
      FROM "GhiDanh" gd
      JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
      JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
      JOIN "BuoiHoc" b ON b."LopHocId" = l."LopHocId"
      JOIN LATERAL (
        SELECT x."GioBatDau", x."GioKetThuc" FROM "LichLop" x
        WHERE x."LopHocId" = l."LopHocId"
          AND x."ThuTrongTuan" = EXTRACT(ISODOW FROM b."Ngay")::int + 1
        ORDER BY x."GioBatDau" LIMIT 1
      ) ll ON TRUE
      JOIN "PhongHoc" p ON p."PhongHocId" = l."PhongId"
      JOIN "GiaoVien" g ON g."GiaoVienId" = l."GiaoVienId"
      LEFT JOIN "DiemDanh" dd ON dd."BuoiHocId" = b."BuoiHocId"
        AND dd."HocVienId" = $1
        AND b."TrangThai" <> 'Huy'
        AND (b."Ngay" + ll."GioKetThuc") <= ${VN_NOW}
      WHERE gd."HocVienId"=$1 AND gd."TrangThai" IN ('DangHoc', 'HoanThanh')
        AND b."Ngay" BETWEEN $2::date AND $3::date${lopFilter}
      ORDER BY b."Ngay", ll."GioBatDau", l."MaLop"`, params)
  ]);

  res.json({
    hom_nay: metaRes.rows[0].hom_nay,
    bay_gio: metaRes.rows[0].bay_gio,
    tu_ngay: tuNgay,
    den_ngay: denNgay,
    buoi: r.rows
  });
}));

router.get('/lop/:id', authenticate, authorize('HOC_VIEN', 'PHU_HUYNH', 'ADMIN'), asyncHandler(async (req, res) => {
  const lopId = parseId(req.params.id);
  if (!lopId) return res.status(400).json({ message: 'Mã lớp học không hợp lệ' });
  const hocVienId = await resolveHocVien(req);
  if (!hocVienId) return res.status(404).json({ message: 'Tài khoản chưa liên kết học viên' });

  const lopRes = await db.query(`
    SELECT l."LopHocId" AS lop_id, l."MaLop" AS ma_lop, l."TrangThai" AS trang_thai,
           l."KhaiGiang" AS khai_giang, l."BeGiang" AS be_giang, l."SiSoToiDa" AS si_so_toi_da,
           k."KhoaHocId" AS khoa_hoc_id, k."Ten" AS ten_khoa_hoc, k."TrinhDo" AS trinh_do, k."MoTa" AS mo_ta,
           k."HocPhi" AS hoc_phi, k."SoBuoi" AS so_buoi, m."Ten" AS ten_mon,
           g."HoTen" AS ten_giao_vien, g."ChuyenMon" AS chuyen_mon_giao_vien,
           p."TenPhong" AS ten_phong,
           gd."GhiDanhId" AS ghi_danh_id,
           gd."TrangThai" AS trang_thai_ghi_danh, gd."NgayGhiDanh" AS ngay_ghi_danh,
           (SELECT COUNT(*)::int FROM "PhieuThu" pt WHERE pt."GhiDanhId" = gd."GhiDanhId") AS so_phieu_thu,
           (SELECT COALESCE(SUM(pt."SoTien"), 0) FROM "PhieuThu" pt WHERE pt."GhiDanhId" = gd."GhiDanhId") AS da_dong,
           GREATEST(k."HocPhi" - (SELECT COALESCE(SUM(pt."SoTien"), 0) FROM "PhieuThu" pt WHERE pt."GhiDanhId" = gd."GhiDanhId"), 0) AS con_no,
           (GREATEST(k."HocPhi" - (SELECT COALESCE(SUM(pt."SoTien"), 0) FROM "PhieuThu" pt WHERE pt."GhiDanhId" = gd."GhiDanhId"), 0) = 0) AS da_dong_du,
           (${tuitionLockedSql('gd', 'k', 'l')}) AS bi_khoa_hoc_phi,
           (${studyEligibleSql('gd', 'k', 'l')}) AS du_dieu_kien_hoc,
           (${classStartExpr('l')}) AS bat_dau_lop,
           (${classEndExpr('l')}) AS ket_thuc_lop,
           (COALESCE(${classStartExpr('l')}, l."KhaiGiang"::timestamp) <= ${VN_NOW}) AS da_khai_giang,
           (COALESCE(${classEndExpr('l')}, l."BeGiang"::timestamp) <= ${VN_NOW}) AS da_ket_thuc,
           (gd."TrangThai" = 'DangHoc'
             AND COALESCE(${classStartExpr('l')}, l."KhaiGiang"::timestamp) > ${VN_NOW}
             AND COALESCE(${classEndExpr('l')}, l."BeGiang"::timestamp) > ${VN_NOW}) AS co_the_huy,
           yc."YeuCauHuyId" AS yeu_cau_huy_id,
           yc."TrangThai" AS yeu_cau_huy_trang_thai,
           yc."LyDo" AS yeu_cau_huy_ly_do,
           yc."PhanHoi" AS yeu_cau_huy_phan_hoi,
           yc."NgayTao" AS yeu_cau_huy_ngay_tao,
           yc."NgayXuLy" AS yeu_cau_huy_ngay_xu_ly
    FROM "LopHoc" l
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    JOIN "MonHoc" m ON m."MonHocId" = k."MonId"
    JOIN "GiaoVien" g ON g."GiaoVienId" = l."GiaoVienId"
    JOIN "PhongHoc" p ON p."PhongHocId" = l."PhongId"
    JOIN "GhiDanh" gd ON gd."LopHocId" = l."LopHocId" AND gd."HocVienId" = $1
      AND gd."TrangThai" IN ('DangHoc', 'HoanThanh')
    LEFT JOIN LATERAL (
      SELECT y."YeuCauHuyId", y."TrangThai", y."LyDo", y."PhanHoi", y."NgayTao", y."NgayXuLy"
      FROM "YeuCauHuyDangKy" y
      WHERE y."GhiDanhId" = gd."GhiDanhId"
      ORDER BY y."NgayTao" DESC, y."YeuCauHuyId" DESC
      LIMIT 1
    ) yc ON TRUE
    WHERE l."LopHocId" = $2
    LIMIT 1`, [hocVienId, lopId]);
  if (!lopRes.rowCount) {
    return res.status(404).json({ message: 'Không tìm thấy lớp học hoặc bạn chưa đăng ký lớp này' });
  }

  const khoaHocId = lopRes.rows[0].khoa_hoc_id;
  const [lichRes, taiLieuRes, baiTapRes, diemRes, chuyenCanRes, buoiRes, chiTietBuoiRes, dauDiemRes] = await Promise.all([
    db.query(`SELECT "LichLopId" AS id, "ThuTrongTuan" - 1 AS thu_trong_tuan,
                     "GioBatDau" AS gio_bat_dau, "GioKetThuc" AS gio_ket_thuc
              FROM "LichLop" WHERE "LopHocId"=$1 ORDER BY "ThuTrongTuan", "GioBatDau"`, [lopId]),
    db.query(`SELECT tl."TaiLieuId" AS id, tl."LopHocId" AS lop_id, l."MaLop" AS ma_lop,
                     k."Ten" AS ten_khoa_hoc, tl."TieuDe" AS tieu_de, tl."MoTa" AS mo_ta,
                     tl."Loai" AS loai, tl."DungLuong" AS dung_luong, tl."DuongDan" AS duong_dan,
                     tl."NgayDang" AS ngay_dang
              FROM "TaiLieu" tl
              JOIN "LopHoc" l ON l."LopHocId" = tl."LopHocId"
              JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
              WHERE tl."LopHocId"=$1 AND tl."NgayDang" <= ${VN_NOW}
              ORDER BY tl."NgayDang" DESC, tl."TaiLieuId"`, [lopId]),
    db.query(`${ASSIGNMENT_SELECT} AND bt."LopHocId"=$2 ORDER BY (bt."HanNop" IS NULL), bt."HanNop"`, [hocVienId, lopId]),
    db.query(`SELECT dd."DauDiemId" AS dau_diem_id, dd."Ten" AS dau_diem, dd."HeSo" AS he_so,
                     d."DiemSo" AS diem_so
              FROM "Diem" d JOIN "DauDiem" dd ON dd."DauDiemId" = d."DauDiemId"
              WHERE d."HocVienId"=$1 AND d."LopHocId"=$2 AND d."CongBo"=TRUE
              ORDER BY dd."DauDiemId"`, [hocVienId, lopId]),
    db.query(`
      SELECT COUNT(dd."DiemDanhId")::int AS tong_luot,
             COUNT(dd."DiemDanhId") FILTER (WHERE dd."TrangThai"='CoMat')::int AS co_mat,
             COUNT(dd."DiemDanhId") FILTER (WHERE dd."TrangThai"='DiMuon')::int AS di_muon,
             COUNT(dd."DiemDanhId") FILTER (WHERE dd."TrangThai"='VangCoPhep')::int AS vang_co_phep,
             COUNT(dd."DiemDanhId") FILTER (WHERE dd."TrangThai"='VangKhongPhep')::int AS vang_khong_phep
      FROM "DiemDanh" dd JOIN "BuoiHoc" b ON b."BuoiHocId" = dd."BuoiHocId"
      WHERE b."LopHocId"=$2 AND b."TrangThai" <> 'Huy' AND dd."HocVienId"=$1`, [hocVienId, lopId]),
    db.query(`
      SELECT COUNT(*) FILTER (WHERE b."TrangThai" <> 'Huy')::int AS tong_buoi,
             COUNT(*) FILTER (WHERE b."TrangThai" <> 'Huy' AND dd."DiemDanhId" IS NOT NULL
               AND (b."Ngay" + ll."GioKetThuc") <= ${VN_NOW})::int AS da_hoc,
             COUNT(*) FILTER (WHERE b."TrangThai" = 'Huy')::int AS so_buoi_huy
      FROM "BuoiHoc" b
      JOIN LATERAL (
        SELECT x."GioKetThuc" FROM "LichLop" x
        WHERE x."LopHocId" = b."LopHocId"
          AND x."ThuTrongTuan" = EXTRACT(ISODOW FROM b."Ngay")::int + 1
        ORDER BY x."GioBatDau" LIMIT 1
      ) ll ON TRUE
      LEFT JOIN "DiemDanh" dd ON dd."BuoiHocId" = b."BuoiHocId" AND dd."HocVienId"=$2
      WHERE b."LopHocId"=$1`, [lopId, hocVienId]),
    db.query(`
      SELECT b."BuoiHocId" AS id, b."Ngay" AS ngay, b."SoThuTu" AS so_thu_tu,
             EXTRACT(ISODOW FROM b."Ngay")::int AS thu_trong_tuan,
             ll."GioBatDau" AS gio_bat_dau, ll."GioKetThuc" AS gio_ket_thuc,
             b."TrangThai" AS trang_thai_buoi,
             (b."TrangThai" <> 'Huy' AND (b."Ngay" + ll."GioKetThuc") <= ${VN_NOW}) AS da_hoc,
             dd."TrangThai" AS diem_danh, dd."GhiChu" AS ghi_chu
      FROM "BuoiHoc" b
      JOIN LATERAL (
        SELECT x."GioBatDau", x."GioKetThuc" FROM "LichLop" x
        WHERE x."LopHocId" = b."LopHocId"
          AND x."ThuTrongTuan" = EXTRACT(ISODOW FROM b."Ngay")::int + 1
        ORDER BY x."GioBatDau" LIMIT 1
      ) ll ON TRUE
      LEFT JOIN "DiemDanh" dd ON dd."BuoiHocId" = b."BuoiHocId" AND dd."HocVienId"=$2
      WHERE b."LopHocId"=$1
      ORDER BY b."Ngay", ll."GioBatDau"`, [lopId, hocVienId]),
    db.query('SELECT COUNT(*)::int AS tong_dau_diem FROM "DauDiem" WHERE "KhoaHocId"=$1', [khoaHocId])
  ]);

  const lop = lopRes.rows[0];
  const bangDiem = diemRes.rows;
  const tongHeSo = bangDiem.reduce((s, x) => s + Number(x.he_so), 0);
  const tongDiem = bangDiem.reduce((s, x) => s + Number(x.diem_so) * Number(x.he_so), 0);
  const tongDauDiem = Number(dauDiemRes.rows[0].tong_dau_diem) || 0;
  const duDauDiem = tongDauDiem > 0 && bangDiem.length >= tongDauDiem
    && bangDiem.every((x) => x.diem_so !== null && x.diem_so !== undefined);
  const tinhTongKet = lop.trang_thai === 'DA_KET_THUC' && duDauDiem && tongHeSo > 0;
  const cc = chuyenCanRes.rows[0];
  const coMat = (Number(cc.co_mat) || 0) + (Number(cc.di_muon) || 0);
  const tongLuot = Number(cc.tong_luot) || 0;

  const biKhoaHocPhi = lop.bi_khoa_hoc_phi === true;
  res.json({
    lop,
    // Lớp đã khai giảng nhưng chưa hoàn tất học phí: tạm ẩn tài liệu & bài tập của lớp.
    tai_lieu: biKhoaHocPhi ? [] : taiLieuRes.rows,
    bai_tap: biKhoaHocPhi ? [] : baiTapRes.rows.map(mapAssignmentRow),
    lich_hoc: lichRes.rows,
    diem: {
      bang_diem: bangDiem,
      diem_tong_ket: tinhTongKet ? Number((tongDiem / tongHeSo).toFixed(2)) : null
    },
    chuyen_can: {
      ...cc,
      co_mat: coMat,
      ty_le_chuyen_can: tongLuot > 0 ? Math.round((coMat / tongLuot) * 1000) / 10 : 0,
      tong_buoi: Number(buoiRes.rows[0].tong_buoi) || 0,
      da_hoc: Number(buoiRes.rows[0].da_hoc) || 0,
      so_buoi_huy: Number(buoiRes.rows[0].so_buoi_huy) || 0,
      chi_tiet_buoi: chiTietBuoiRes.rows
    }
  });
}));

router.get('/tai-lieu', authenticate, authorize('HOC_VIEN', 'PHU_HUYNH', 'ADMIN'), asyncHandler(async (req, res) => {
  const hocVienId = await resolveHocVien(req);
  if (!hocVienId) return res.status(404).json({ message: 'Tài khoản chưa liên kết học viên' });

  const params = [hocVienId];
  const where = [`tl."NgayDang" <= ${VN_NOW}`];
  if (req.query.lop_id) {
    const lopId = parseId(req.query.lop_id);
    if (!lopId) return res.status(400).json({ message: 'Mã lớp học không hợp lệ' });
    params.push(lopId);
    where.push(`tl."LopHocId"=$${params.length}`);
  }
  const LOAI = ['PDF', 'BAI_DOC', 'VIDEO', 'BAI_TAP', 'KHAC'];
  if (req.query.loai) {
    const loai = String(req.query.loai).toUpperCase();
    if (!LOAI.includes(loai)) return res.status(400).json({ message: 'Loại tài liệu không hợp lệ' });
    params.push(loai);
    where.push(`tl."Loai"=$${params.length}`);
  }
  if (req.query.q) {
    const q = String(req.query.q).trim().slice(0, 100);
    if (q) {
      params.push(`%${q}%`);
      where.push(`(tl."TieuDe" ILIKE $${params.length} OR COALESCE(tl."MoTa", '') ILIKE $${params.length})`);
    }
  }
  const r = await db.query(`
    SELECT tl."TaiLieuId" AS id, tl."LopHocId" AS lop_id, l."MaLop" AS ma_lop,
           l."TrangThai" AS trang_thai_lop, k."Ten" AS ten_khoa_hoc,
           tl."TieuDe" AS tieu_de, tl."MoTa" AS mo_ta, tl."Loai" AS loai,
           tl."DungLuong" AS dung_luong, tl."DuongDan" AS duong_dan,
           tl."NgayDang" AS ngay_dang, g."HoTen" AS ten_giao_vien
    FROM "TaiLieu" tl
    JOIN "LopHoc" l ON l."LopHocId" = tl."LopHocId"
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    JOIN "GiaoVien" g ON g."GiaoVienId" = l."GiaoVienId"
    JOIN "GhiDanh" gd ON gd."LopHocId" = l."LopHocId" AND gd."HocVienId"=$1
      AND gd."TrangThai" IN ('DangHoc', 'HoanThanh')
      AND NOT ${tuitionLockedSql('gd', 'k', 'l')}
    WHERE ${where.join(' AND ')}
    ORDER BY tl."NgayDang" DESC, tl."TaiLieuId" DESC`, params);
  res.json(r.rows);
}));

router.get('/bai-tap', authenticate, authorize('HOC_VIEN', 'PHU_HUYNH', 'ADMIN'), asyncHandler(async (req, res) => {
  const hocVienId = await resolveHocVien(req);
  if (!hocVienId) return res.status(404).json({ message: 'Tài khoản chưa liên kết học viên' });

  const params = [hocVienId];
  let extra = '';
  if (req.query.lop_id) {
    const lopId = parseId(req.query.lop_id);
    if (!lopId) return res.status(400).json({ message: 'Mã lớp học không hợp lệ' });
    params.push(lopId);
    extra += ` AND bt."LopHocId"=$${params.length}`;
  }
  const LOAI = ['BAI_TAP', 'BAI_KIEM_TRA', 'TEST_ONLINE'];
  if (req.query.loai) {
    const loai = String(req.query.loai).toUpperCase();
    if (!LOAI.includes(loai)) return res.status(400).json({ message: 'Loại bài tập không hợp lệ' });
    params.push(loai);
    extra += ` AND bt."Loai"=$${params.length}`;
  }
  const r = await db.query(
    `${ASSIGNMENT_SELECT}${extra} ORDER BY (bt."HanNop" IS NULL), bt."HanNop", bt."BaiTapId"`,
    params
  );
  // Bài tập của lớp đã khai giảng nhưng học viên chưa hoàn tất học phí bị tạm ẩn.
  let items = r.rows.map(mapAssignmentRow).filter((a) => !a.bi_khoa_hoc_phi);

  const loc = req.query.trang_thai ? String(req.query.trang_thai).toLowerCase() : '';
  if (loc) {
    const map = {
      chua_nop: (a) => a.tinh_trang === 'ChuaNop',
      da_nop: (a) => a.tinh_trang === 'DaNop',
      da_cham: (a) => a.tinh_trang === 'DaCham',
      qua_han: (a) => a.tinh_trang === 'QuaHan',
      dang_mo: (a) => a.con_han === true
    };
    if (!map[loc]) return res.status(400).json({ message: 'Bộ lọc trạng thái không hợp lệ' });
    items = items.filter(map[loc]);
  }
  res.json(items);
}));

router.get('/bai-tap/:id', authenticate, authorize('HOC_VIEN', 'PHU_HUYNH', 'ADMIN'), asyncHandler(async (req, res) => {
  const baiTapId = parseId(req.params.id);
  if (!baiTapId) return res.status(400).json({ message: 'Mã bài tập không hợp lệ' });
  const hocVienId = await resolveHocVien(req);
  if (!hocVienId) return res.status(404).json({ message: 'Tài khoản chưa liên kết học viên' });

  const r = await db.query(
    `${ASSIGNMENT_SELECT} AND bt."BaiTapId"=$2 LIMIT 1`,
    [hocVienId, baiTapId]
  );
  if (!r.rowCount) {
    return res.status(404).json({ message: 'Không tìm thấy bài tập hoặc bạn chưa đăng ký lớp này' });
  }
  const item = mapAssignmentRow(r.rows[0]);
  if (item.bi_khoa_hoc_phi === true) {
    return res.status(409).json({
      message: `Bạn chưa hoàn tất học phí lớp ${item.ma_lop} nên chưa đủ điều kiện học. Vui lòng liên hệ trung tâm để hoàn tất học phí.`,
      bi_khoa_hoc_phi: true
    });
  }
  res.json(item);
}));

router.post('/bai-tap/:id/nop', authenticate, authorize('HOC_VIEN', 'PHU_HUYNH'), asyncHandler(async (req, res) => {
  const baiTapId = parseId(req.params.id);
  if (!baiTapId) return res.status(400).json({ message: 'Mã bài tập không hợp lệ' });
  const hocVienId = await resolveHocVien(req);
  if (!hocVienId) return res.status(404).json({ message: 'Tài khoản chưa liên kết học viên' });
  const noiDung = String(req.body.noi_dung || '').trim();
  if (noiDung.length < 5) {
    return res.status(400).json({ message: 'Nội dung bài làm phải có ít nhất 5 ký tự' });
  }
  if (noiDung.length > 3000) {
    return res.status(400).json({ message: 'Nội dung bài làm tối đa 3000 ký tự' });
  }

  const client = await db.connect();
  try {
    await client.query('BEGIN');
    const bt = await client.query(`
      SELECT bt."BaiTapId" AS id, bt."TieuDe" AS tieu_de,
             (bt."TrangThai" = 'DangMo' AND (bt."HanNop" IS NULL OR bt."HanNop" >= ${VN_NOW})) AS con_han,
             bt."TrangThai" AS trang_thai_bai_tap,
             bt."HanNop" AS han_nop, l."MaLop" AS ma_lop,
             (${tuitionLockedSql('gd', 'k', 'l')}) AS bi_khoa_hoc_phi
      FROM "BaiTap" bt
      JOIN "LopHoc" l ON l."LopHocId" = bt."LopHocId"
      JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
      JOIN "GhiDanh" gd ON gd."LopHocId" = bt."LopHocId" AND gd."HocVienId" = $1
        AND gd."TrangThai" IN ('DangHoc', 'HoanThanh')
      WHERE bt."BaiTapId" = $2
      LIMIT 1
      FOR UPDATE OF bt`, [hocVienId, baiTapId]);
    if (!bt.rowCount) {
      await client.query('ROLLBACK');
      return res.status(404).json({ message: 'Không tìm thấy bài tập hoặc bạn chưa đăng ký lớp này' });
    }
    if (bt.rows[0].bi_khoa_hoc_phi === true) {
      await client.query('ROLLBACK');
      return res.status(409).json({
        message: `Bạn chưa hoàn tất học phí lớp ${bt.rows[0].ma_lop} nên chưa đủ điều kiện nộp bài tập. Vui lòng liên hệ trung tâm để hoàn tất học phí.`,
        bi_khoa_hoc_phi: true
      });
    }
    if (bt.rows[0].trang_thai_bai_tap !== 'DangMo') {
      await client.query('ROLLBACK');
      return res.status(409).json({ message: 'Bài tập đã đóng, không thể nộp bài' });
    }
    if (bt.rows[0].con_han !== true) {
      await client.query('ROLLBACK');
      return res.status(409).json({ message: 'Bài tập đã hết hạn nộp, không thể nộp bài' });
    }

    const existing = await client.query(
      'SELECT "BaiLamId", "TrangThai" FROM "BaiLam" WHERE "BaiTapId"=$1 AND "HocVienId"=$2',
      [baiTapId, hocVienId]
    );
    if (existing.rowCount && existing.rows[0].TrangThai === 'DaCham') {
      await client.query('ROLLBACK');
      return res.status(409).json({ message: 'Bài làm đã được chấm điểm, không thể nộp lại' });
    }

    let saved;
    if (existing.rowCount) {
      saved = await client.query(`
        UPDATE "BaiLam"
        SET "NoiDung"=$3, "Diem"=NULL, "NhanXet"=NULL, "TrangThai"='DaNop', "NgayNop"=${VN_NOW}
        WHERE "BaiLamId"=$1 AND "HocVienId"=$2
        RETURNING "BaiLamId" AS id, "BaiTapId" AS bai_tap_id, "HocVienId" AS hoc_vien_id,
                  "NoiDung" AS noi_dung, "Diem" AS diem, "NhanXet" AS nhan_xet,
                  "TrangThai" AS trang_thai, "NgayNop" AS ngay_nop`,
        [existing.rows[0].BaiLamId, hocVienId, noiDung]);
    } else {
      saved = await client.query(`
        INSERT INTO "BaiLam" ("BaiTapId", "HocVienId", "NoiDung", "TrangThai", "NgayNop")
        VALUES ($1, $2, $3, 'DaNop', ${VN_NOW})
        RETURNING "BaiLamId" AS id, "BaiTapId" AS bai_tap_id, "HocVienId" AS hoc_vien_id,
                  "NoiDung" AS noi_dung, "Diem" AS diem, "NhanXet" AS nhan_xet,
                  "TrangThai" AS trang_thai, "NgayNop" AS ngay_nop`,
        [baiTapId, hocVienId, noiDung]);
    }
    await client.query('COMMIT');
    res.status(existing.rowCount ? 200 : 201).json({
      message: existing.rowCount ? 'Cập nhật bài làm thành công' : 'Nộp bài thành công',
      bai_lam: saved.rows[0]
    });
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
}));

router.get('/tin-tuc', authenticate, authorize('HOC_VIEN', 'PHU_HUYNH', 'ADMIN'), asyncHandler(async (req, res) => {
  const params = [];
  const where = [`"NgayDang" <= ${VN_NOW}`];
  if (req.query.danh_muc) {
    params.push(String(req.query.danh_muc).trim());
    where.push(`"DanhMuc"=$${params.length}`);
  }
  if (req.query.q) {
    const q = String(req.query.q).trim().slice(0, 100);
    if (q) {
      params.push(`%${q}%`);
      where.push(`("TieuDe" ILIKE $${params.length} OR COALESCE("TomTat", '') ILIKE $${params.length})`);
    }
  }
  let limit = Number.parseInt(req.query.limit, 10);
  if (!Number.isInteger(limit) || limit < 1) limit = 30;
  if (limit > 50) limit = 50;
  params.push(limit);
  const r = await db.query(`
    SELECT "TinTucId" AS id, "TieuDe" AS tieu_de, "TomTat" AS tom_tat, "DanhMuc" AS danh_muc,
           "NgayDang" AS ngay_dang, "Ghim" AS ghim
    FROM "TinTuc"
    WHERE ${where.join(' AND ')}
    ORDER BY "Ghim" DESC, "NgayDang" DESC, "TinTucId" DESC
    LIMIT $${params.length}`, params);
  res.json(r.rows);
}));

router.get('/tin-tuc/:id', authenticate, authorize('HOC_VIEN', 'PHU_HUYNH', 'ADMIN'), asyncHandler(async (req, res) => {
  const tinTucId = parseId(req.params.id);
  if (!tinTucId) return res.status(400).json({ message: 'Mã tin tức không hợp lệ' });
  const r = await db.query(`
    SELECT "TinTucId" AS id, "TieuDe" AS tieu_de, "TomTat" AS tom_tat, "NoiDung" AS noi_dung,
           "DanhMuc" AS danh_muc, "NgayDang" AS ngay_dang, "Ghim" AS ghim
    FROM "TinTuc" WHERE "TinTucId"=$1 AND "NgayDang" <= ${VN_NOW}`, [tinTucId]);
  if (!r.rowCount) return res.status(404).json({ message: 'Không tìm thấy tin tức' });
  res.json(r.rows[0]);
}));

router.get('/ho-tro', authenticate, authorize('HOC_VIEN', 'PHU_HUYNH', 'ADMIN'), asyncHandler(async (req, res) => {
  const r = await db.query(`
    SELECT "YeuCauId" AS id, "TieuDe" AS tieu_de, "Loai" AS loai, "NoiDung" AS noi_dung,
           "TrangThai" AS trang_thai, "PhanHoi" AS phan_hoi,
           "NgayTao" AS ngay_tao, "NgayCapNhat" AS ngay_cap_nhat
    FROM "YeuCauHoTro"
    WHERE "NguoiDungId"=$1
    ORDER BY "NgayTao" DESC, "YeuCauId" DESC`, [req.user.id]);
  res.json(r.rows);
}));

router.post('/ho-tro', authenticate, authorize('HOC_VIEN', 'PHU_HUYNH'), asyncHandler(async (req, res) => {
  const tieuDe = String(req.body.tieu_de || '').trim();
  const noiDung = String(req.body.noi_dung || '').trim();
  const loai = String(req.body.loai || 'HO_TRO').toUpperCase();
  if (tieuDe.length < 5 || tieuDe.length > 200) {
    return res.status(400).json({ message: 'Tiêu đề phải từ 5 đến 200 ký tự' });
  }
  if (noiDung.length < 10 || noiDung.length > 2000) {
    return res.status(400).json({ message: 'Nội dung phải từ 10 đến 2000 ký tự' });
  }
  if (!['GOP_Y', 'HO_TRO', 'BAO_LOI'].includes(loai)) {
    return res.status(400).json({ message: 'Loại yêu cầu không hợp lệ' });
  }
  const r = await db.query(`
    INSERT INTO "YeuCauHoTro" ("NguoiDungId", "TieuDe", "Loai", "NoiDung", "NgayTao", "NgayCapNhat")
    VALUES ($1, $2, $3, $4, ${VN_NOW}, ${VN_NOW})
    RETURNING "YeuCauId" AS id, "TieuDe" AS tieu_de, "Loai" AS loai, "NoiDung" AS noi_dung,
              "TrangThai" AS trang_thai, "PhanHoi" AS phan_hoi,
              "NgayTao" AS ngay_tao, "NgayCapNhat" AS ngay_cap_nhat`,
    [req.user.id, tieuDe, loai, noiDung]);
  res.status(201).json({ message: 'Đã gửi yêu cầu hỗ trợ', yeu_cau: r.rows[0] });
}));

router.put('/ho-so', authenticate, authorize('HOC_VIEN', 'PHU_HUYNH'), asyncHandler(async (req, res) => {
  const hocVienId = await resolveHocVien(req);
  if (!hocVienId) return res.status(404).json({ message: 'Tài khoản chưa liên kết học viên' });

  const hvUpdates = [];
  const hvParams = [];
  const userUpdates = [];
  const userParams = [];

  if (req.body.so_dien_thoai !== undefined) {
    const sdt = String(req.body.so_dien_thoai || '').trim();
    if (sdt && !/^0\d{9}$/.test(sdt)) {
      return res.status(400).json({ message: 'Số điện thoại phải gồm 10 chữ số và bắt đầu bằng 0' });
    }
    hvParams.push(sdt || null);
    hvUpdates.push(`"SoDienThoai"=$${hvParams.length}`);
  }
  if (req.body.ngay_sinh !== undefined) {
    const ns = String(req.body.ngay_sinh || '').trim() || null;
    if (ns && !isDateStr(ns)) {
      return res.status(400).json({ message: 'Ngày sinh không hợp lệ (YYYY-MM-DD)' });
    }
    hvParams.push(ns);
    hvUpdates.push(`"NgaySinh"=$${hvParams.length}`);
  }
  if (req.body.email !== undefined) {
    const email = String(req.body.email || '').trim() || null;
    if (email && !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
      return res.status(400).json({ message: 'Email không hợp lệ' });
    }
    if (email && email.length > 100) {
      return res.status(400).json({ message: 'Email tối đa 100 ký tự' });
    }
    userParams.push(email);
    userUpdates.push(`"Email"=$${userParams.length}`);
  }
  if (!hvUpdates.length && !userUpdates.length) {
    return res.status(400).json({ message: 'Không có thông tin nào để cập nhật' });
  }

  if (hvUpdates.length) {
    hvParams.push(hocVienId);
    await db.query(
      `UPDATE "HocVien" SET ${hvUpdates.join(', ')} WHERE "HocVienId"=$${hvParams.length}`,
      hvParams
    );
  }
  if (userUpdates.length) {
    userParams.push(req.user.id);
    await db.query(
      `UPDATE "NguoiDung" SET ${userUpdates.join(', ')} WHERE "NguoiDungId"=$${userParams.length}`,
      userParams
    );
  }

  const r = await db.query(`
    SELECT hv."HocVienId" AS id, hv."HoTen" AS ho_ten, hv."NgaySinh" AS ngay_sinh,
           hv."SoDienThoai" AS so_dien_thoai, nd."TenDangNhap" AS ten_dang_nhap,
           nd."Email" AS email
    FROM "HocVien" hv JOIN "NguoiDung" nd ON nd."NguoiDungId" = hv."NguoiDungId"
    WHERE hv."HocVienId"=$1`, [hocVienId]);
  res.json({ message: 'Cập nhật hồ sơ thành công', ho_so: r.rows[0] });
}));

module.exports = router;
