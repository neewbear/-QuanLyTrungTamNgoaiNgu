const router = require('express').Router();
const db = require('../config/db');
const { authenticate, authorize } = require('../middleware/auth');
const asyncHandler = require('../utils/asyncHandler');
const { tuitionLockedSql, studyEligibleSql } = require('../utils/tuition');

const VN_NOW = `(CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh')`;
const END_CLASS_SQL = (alias = 'l') => `COALESCE((
  SELECT MAX(b."Ngay" + ll."GioKetThuc")
  FROM "BuoiHoc" b
  JOIN LATERAL (
    SELECT x."GioKetThuc" FROM "LichLop" x
    WHERE x."LopHocId" = b."LopHocId"
      AND x."ThuTrongTuan" = EXTRACT(ISODOW FROM b."Ngay")::int + 1
    ORDER BY x."GioBatDau" LIMIT 1
  ) ll ON TRUE
  WHERE b."LopHocId" = ${alias}."LopHocId" AND b."TrangThai" <> 'Huy'
), ${alias}."BeGiang"::timestamp)`;

async function hocVienCuaNguoiDung(user) {
  if (user.vai_tro === 'HOC_VIEN') {
    const r = await db.query('SELECT "HocVienId" FROM "HocVien" WHERE "NguoiDungId"=$1', [user.id]);
    return r.rows[0]?.HocVienId || null;
  }
  if (user.vai_tro === 'PHU_HUYNH') {
    const r = await db.query('SELECT "HocVienId" FROM "HocVien" WHERE "PhuHuynhNguoiDungId"=$1 LIMIT 1', [user.id]);
    return r.rows[0]?.HocVienId || null;
  }
  return null;
}

function parsePositiveInt(value) {
  const n = Number(value);
  return Number.isInteger(n) && n > 0 ? n : null;
}

function formatVnDate(value) {
  const text = value == null ? '' : String(value).slice(0, 10);
  const parts = text.split('-');
  return parts.length === 3 ? `${parts[2]}/${parts[1]}/${parts[0]}` : text;
}

const MIDTERM_ASSESSMENTS = ['Chuyên cần', 'Giữa kỳ'];

// Nhập / cập nhật điểm: chỉ cho học viên thuộc lớp, đầu điểm thuộc khóa của lớp.
// Quy tắc thời điểm (khớp seed/check-seed):
// - Lớp SAP_KHAI_GIANG / HUY: chưa thể nhập điểm.
// - Chuyên cần / Giữa kỳ: chỉ sau buổi 10 + 3 ngày (hoặc lớp đã kết thúc).
// - Cuối kỳ: chỉ khi lớp đã kết thúc.
// Điểm 0 là điểm hợp lệ (không được tự quy về "chưa nhập").
router.post('/', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  const hocVienId = parsePositiveInt(req.body.hoc_vien_id);
  const lopId = parsePositiveInt(req.body.lop_id);
  const dauDiemId = parsePositiveInt(req.body.dau_diem_id);
  const rawScore = req.body.diem_so;
  if (!hocVienId || !lopId || !dauDiemId) {
    return res.status(400).json({ message: 'Thiếu thông tin điểm' });
  }
  if (rawScore === undefined || rawScore === null || rawScore === '') {
    return res.status(400).json({ message: 'Thiếu điểm số' });
  }
  const n = Number(rawScore);
  if (!Number.isFinite(n) || n < 0 || n > 10) {
    return res.status(400).json({ message: 'Điểm phải từ 0 đến 10' });
  }

  const info = await db.query(`
    SELECT l."KhoaHocId" AS khoa_hoc_id, l."TrangThai" AS trang_thai_lop,
           l."MaLop" AS ma_lop,
           dd."KhoaHocId" AS khoa_hoc_dau_diem, dd."Ten" AS ten_dau_diem,
           (l."TrangThai" = 'DA_KET_THUC' OR ${END_CLASS_SQL('l')} <= ${VN_NOW}) AS da_ket_thuc,
           (
             SELECT MAX(b."Ngay") + 3
             FROM "BuoiHoc" b
             WHERE b."LopHocId" = l."LopHocId"
               AND b."SoThuTu" = 10
               AND b."TrangThai" <> 'Huy'
           ) AS ngay_mo_giua_ky,
           (
             SELECT (MAX(b."Ngay") + 3) <= (${VN_NOW})::date
             FROM "BuoiHoc" b
             WHERE b."LopHocId" = l."LopHocId"
               AND b."SoThuTu" = 10
               AND b."TrangThai" <> 'Huy'
           ) AS du_dieu_kien_giua_ky,
           EXISTS (
             SELECT 1 FROM "Diem" x
             WHERE x."HocVienId"=$1 AND x."LopHocId"=$2 AND x."DauDiemId"=$3
               AND x."CongBo" = TRUE
           ) AS da_cong_bo
    FROM "LopHoc" l
    CROSS JOIN "DauDiem" dd
    WHERE l."LopHocId"=$2 AND dd."DauDiemId"=$3`,
  [hocVienId, lopId, dauDiemId]);
  if (!info.rowCount) {
    return res.status(404).json({ message: 'Không tìm thấy lớp học hoặc đầu điểm' });
  }
  const row = info.rows[0];
  if (Number(row.khoa_hoc_id) !== Number(row.khoa_hoc_dau_diem)) {
    return res.status(400).json({ message: 'Đầu điểm không thuộc khóa học của lớp' });
  }
  if (row.trang_thai_lop === 'HUY') {
    return res.status(409).json({ message: `Lớp ${row.ma_lop} đã bị hủy, không thể nhập điểm` });
  }
  if (row.trang_thai_lop === 'SAP_KHAI_GIANG') {
    return res.status(409).json({ message: `Lớp ${row.ma_lop} chưa khai giảng, chưa thể nhập điểm` });
  }
  const enrolled = await db.query(`
    SELECT hv."HoTen" AS ho_ten, l."MaLop" AS ma_lop,
           (${tuitionLockedSql('gd', 'k', 'l')}) AS bi_khoa_hoc_phi
    FROM "GhiDanh" gd
    JOIN "HocVien" hv ON hv."HocVienId" = gd."HocVienId"
    JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    WHERE gd."HocVienId"=$1 AND gd."LopHocId"=$2 AND gd."TrangThai" IN ('DangHoc', 'HoanThanh')
    LIMIT 1`, [hocVienId, lopId]);
  if (!enrolled.rowCount) {
    return res.status(400).json({ message: 'Học viên không thuộc lớp học này' });
  }
  if (enrolled.rows[0].bi_khoa_hoc_phi === true) {
    return res.status(409).json({
      message: `Học viên ${enrolled.rows[0].ho_ten} (${enrolled.rows[0].ma_lop}) chưa hoàn tất học phí nên chưa đủ điều kiện nhập điểm. Vui lòng thu học phí trước.`,
      bi_khoa_hoc_phi: true
    });
  }
  if (MIDTERM_ASSESSMENTS.includes(row.ten_dau_diem) && row.da_ket_thuc !== true && row.du_dieu_kien_giua_ky !== true) {
    const moTu = row.ngay_mo_giua_ky ? ` (từ ngày ${formatVnDate(row.ngay_mo_giua_ky)})` : '';
    return res.status(409).json({
      message: `Lớp ${row.ma_lop} chưa đến thời điểm nhập điểm "${row.ten_dau_diem}". Chuyên cần/Giữa kỳ chỉ được nhập sau buổi 10 + 3 ngày${moTu}.`
    });
  }
  if (row.ten_dau_diem === 'Cuối kỳ' && row.da_ket_thuc !== true) {
    return res.status(409).json({ message: 'Lớp học chưa kết thúc, chưa thể nhập điểm Cuối kỳ' });
  }
  if (row.da_cong_bo === true && req.user.vai_tro !== 'ADMIN') {
    return res.status(409).json({ message: 'Điểm đã được công bố, giáo viên không thể sửa' });
  }

  const r = await db.query(`
    INSERT INTO "Diem"("HocVienId","LopHocId","DauDiemId","DiemSo","CongBo")
    VALUES($1,$2,$3,$4,$5)
    ON CONFLICT ("HocVienId","LopHocId","DauDiemId")
    DO UPDATE SET "DiemSo"=EXCLUDED."DiemSo", "CongBo"=EXCLUDED."CongBo",
                  "NgayCapNhat"=CURRENT_TIMESTAMP
    RETURNING "DiemId" AS id, "HocVienId" AS hoc_vien_id, "LopHocId" AS lop_id,
              "DauDiemId" AS dau_diem_id, "DiemSo" AS diem_so, "CongBo" AS cong_bo`,
  [hocVienId, lopId, dauDiemId, n, req.body.cong_bo === true]);
  res.status(201).json(r.rows[0]);
}));

router.patch('/cong-bo', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  const lopId = parsePositiveInt(req.body.lop_id);
  if (!lopId) return res.status(400).json({ message: 'Thiếu lop_id' });
  const cls = await db.query(
    `SELECT l."KhoaHocId", l."MaLop" AS ma_lop, l."TrangThai" AS trang_thai_lop, k."Ten" AS ten_khoa_hoc
     FROM "LopHoc" l JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
     WHERE l."LopHocId"=$1`, [lopId]);
  if (!cls.rowCount) return res.status(404).json({ message: 'Không tìm thấy lớp học' });
  if (cls.rows[0].trang_thai_lop === 'HUY') {
    return res.status(409).json({ message: `Lớp ${cls.rows[0].ma_lop} đã bị hủy, không thể công bố điểm` });
  }
  if (cls.rows[0].trang_thai_lop === 'SAP_KHAI_GIANG') {
    return res.status(409).json({ message: `Lớp ${cls.rows[0].ma_lop} chưa khai giảng, chưa thể công bố điểm` });
  }

  const params = [lopId];
  let filter = '';
  let tenDauDiem = null;
  if (req.body.dau_diem_id !== undefined && req.body.dau_diem_id !== null) {
    const dauDiemId = parsePositiveInt(req.body.dau_diem_id);
    if (!dauDiemId) return res.status(400).json({ message: 'Mã đầu điểm không hợp lệ' });
    const dd = await db.query(
      'SELECT "Ten" FROM "DauDiem" WHERE "DauDiemId"=$1 AND "KhoaHocId"=$2',
      [dauDiemId, cls.rows[0].KhoaHocId]
    );
    if (!dd.rowCount) {
      return res.status(400).json({ message: 'Đầu điểm không thuộc khóa học của lớp' });
    }
    tenDauDiem = dd.rows[0].Ten;
    params.push(dauDiemId);
    filter = ' AND "DauDiemId"=$2';
  }
  // Đếm số điểm chưa công bố trước khi cập nhật để chỉ tạo thông báo khi có điểm mới.
  const chuaCongBo = await db.query(
    `SELECT COUNT(*)::int AS n FROM "Diem" WHERE "LopHocId"=$1${filter} AND "CongBo"=FALSE`,
    params
  );
  const r = await db.query(
    `UPDATE "Diem" SET "CongBo"=TRUE WHERE "LopHocId"=$1${filter} RETURNING "DiemId"`,
    params
  );
  const moiCongBo = chuaCongBo.rows[0].n;
  if (moiCongBo > 0) {
    // Tạo thông báo lớp để học viên biết điểm vừa được công bố.
    const maLop = cls.rows[0].ma_lop;
    const tenKhoaHoc = cls.rows[0].ten_khoa_hoc;
    const tieuDe = (tenDauDiem ? `Đã công bố điểm ${tenDauDiem} lớp ${maLop}` : `Đã công bố điểm lớp ${maLop}`).slice(0, 200);
    const noiDung = (tenDauDiem
      ? `Trung tâm đã công bố điểm "${tenDauDiem}" lớp ${maLop} – ${tenKhoaHoc}. Học viên xem chi tiết tại mục Điểm số trên ứng dụng.`
      : `Trung tâm đã công bố toàn bộ điểm lớp ${maLop} – ${tenKhoaHoc}. Học viên xem chi tiết tại mục Điểm số trên ứng dụng.`).slice(0, 1000);
    await db.query(
      `INSERT INTO "ThongBaoLop"("LopHocId","TieuDe","NoiDung","DangLuc")
       VALUES($1,$2,$3, ${VN_NOW})`,
      [lopId, tieuDe, noiDung]
    );
  }
  res.json({ message: `Đã công bố ${r.rowCount} điểm`, so_dong: r.rowCount, da_thong_bao: moiCongBo > 0 });
}));

router.get('/hoc-vien/:id/bang-diem', authenticate, asyncHandler(async (req, res) => {
  const lop = req.query.lop;
  const hocVienId = parsePositiveInt(req.params.id);
  if (!hocVienId) return res.status(400).json({ message: 'Mã học viên không hợp lệ' });
  const isStaff = ['ADMIN', 'GIAO_VIEN'].includes(req.user.vai_tro);
  if (!isStaff) {
    const own = await hocVienCuaNguoiDung(req.user);
    if (!own || Number(own) !== hocVienId) {
      return res.status(403).json({ message: 'Bạn không có quyền xem điểm của học viên này' });
    }
  }
  const params = [hocVienId];
  let filter = '';
  if (lop) {
    const lopId = parsePositiveInt(lop);
    if (!lopId) return res.status(400).json({ message: 'Mã lớp học không hợp lệ' });
    params.push(lopId);
    filter = ' AND d."LopHocId"=$2';
  }
  const pubFilter = isStaff ? '' : ' AND d."CongBo"=TRUE';
  const r = await db.query(`
    SELECT d."HocVienId" AS hoc_vien_id, d."LopHocId" AS lop_id,
           dd."DauDiemId" AS dau_diem_id, dd."Ten" AS dau_diem,
           dd."HeSo" AS he_so, d."DiemSo" AS diem_so, d."CongBo" AS cong_bo,
           l."TrangThai" AS trang_thai_lop,
           (SELECT COUNT(*)::int FROM "DauDiem" dd2 WHERE dd2."KhoaHocId" = l."KhoaHocId") AS tong_dau_diem
    FROM "Diem" d
    JOIN "DauDiem" dd ON dd."DauDiemId" = d."DauDiemId"
    JOIN "LopHoc" l ON l."LopHocId" = d."LopHocId"
    WHERE d."HocVienId"=$1${filter}${pubFilter}
    ORDER BY d."LopHocId", dd."DauDiemId"`, params);

  // Chỉ tính điểm tổng kết cho lớp đã kết thúc và đã có đủ đầu điểm của khóa.
  const byClass = new Map();
  for (const row of r.rows) {
    if (!byClass.has(row.lop_id)) {
      byClass.set(row.lop_id, {
        trang_thai_lop: row.trang_thai_lop,
        tong_dau_diem: Number(row.tong_dau_diem) || 0,
        rows: []
      });
    }
    byClass.get(row.lop_id).rows.push(row);
  }
  let tongCacLop = 0;
  let soLopTinh = 0;
  for (const cls of byClass.values()) {
    if (cls.trang_thai_lop !== 'DA_KET_THUC' || cls.tong_dau_diem <= 0) continue;
    if (cls.rows.length < cls.tong_dau_diem) continue;
    const tongHeSo = cls.rows.reduce((s, x) => s + Number(x.he_so), 0);
    const tongDiem = cls.rows.reduce((s, x) => s + Number(x.diem_so) * Number(x.he_so), 0);
    if (tongHeSo > 0) {
      tongCacLop += tongDiem / tongHeSo;
      soLopTinh += 1;
    }
  }

  res.json({
    bang_diem: r.rows.map(({ trang_thai_lop, tong_dau_diem, ...rest }) => rest),
    diem_tong_ket: soLopTinh > 0 ? Number((tongCacLop / soLopTinh).toFixed(2)) : null
  });
}));

router.get('/lop/:id/bang-diem', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  const lopId = parsePositiveInt(req.params.id);
  if (!lopId) return res.status(400).json({ message: 'Mã lớp học không hợp lệ' });
  const cls = await db.query('SELECT 1 FROM "LopHoc" WHERE "LopHocId"=$1', [lopId]);
  if (!cls.rowCount) return res.status(404).json({ message: 'Không tìm thấy lớp học' });
  const r = await db.query(`
    SELECT hv."HocVienId" AS hoc_vien_id, hv."HoTen" AS ho_ten,
           dd."DauDiemId" AS dau_diem_id, dd."Ten" AS dau_diem,
           dd."HeSo" AS he_so, d."DiemSo" AS diem_so, d."CongBo" AS cong_bo,
           k."HocPhi" AS hoc_phi,
           GREATEST(k."HocPhi" - COALESCE((SELECT SUM(pt."SoTien") FROM "PhieuThu" pt WHERE pt."GhiDanhId" = gd."GhiDanhId"), 0), 0) AS con_no,
           (${tuitionLockedSql('gd', 'k', 'l')}) AS bi_khoa_hoc_phi,
           (${studyEligibleSql('gd', 'k', 'l')}) AS du_dieu_kien_hoc
    FROM "GhiDanh" gd
    JOIN "HocVien" hv ON hv."HocVienId" = gd."HocVienId"
    JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    LEFT JOIN "Diem" d ON d."HocVienId" = hv."HocVienId" AND d."LopHocId" = gd."LopHocId"
    LEFT JOIN "DauDiem" dd ON dd."DauDiemId" = d."DauDiemId"
    WHERE gd."LopHocId"=$1 AND gd."TrangThai" IN ('DangHoc', 'HoanThanh')
    ORDER BY hv."HoTen", dd."DauDiemId"`, [lopId]);
  res.json(r.rows);
}));

module.exports = router;
