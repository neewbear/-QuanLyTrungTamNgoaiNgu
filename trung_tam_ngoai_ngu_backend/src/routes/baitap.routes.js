const router = require('express').Router();
const db = require('../config/db');
const { authenticate, authorize } = require('../middleware/auth');
const asyncHandler = require('../utils/asyncHandler');
const { parsePositiveInt, getTeacherIdByUser, assertClassManageable } = require('../utils/access');

const VN_NOW = `(CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh')`;
const LOAI = ['BAI_TAP', 'BAI_KIEM_TRA', 'TEST_ONLINE'];
const TRANG_THAI = ['DangMo', 'DaDong'];

/** Chuẩn hóa hạn nộp: '' / null -> null; 'YYYY-MM-DD HH:mm[:ss]' hoặc ISO -> 'YYYY-MM-DD HH:mm:ss'. */
function parseDeadline(value) {
  if (value === undefined || value === null) return { ok: true, value: null };
  const raw = String(value).trim();
  if (!raw) return { ok: true, value: null };
  const m = /^(\d{4})-(\d{2})-(\d{2})[ T](\d{2}):(\d{2})(?::(\d{2}))?$/.exec(raw);
  if (!m) return { ok: false };
  const y = Number(m[1]), mo = Number(m[2]), d = Number(m[3]);
  const h = Number(m[4]), mi = Number(m[5]), s = Number(m[6] || '0');
  if (y < 2000 || y > 2100 || mo < 1 || mo > 12 || d < 1 || d > 31 || h > 23 || mi > 59 || s > 59) {
    return { ok: false };
  }
  const iso = `${m[1]}-${m[2]}-${m[3]}T${String(h).padStart(2, '0')}:${String(mi).padStart(2, '0')}:${String(s).padStart(2, '0')}Z`;
  const dt = new Date(iso);
  if (Number.isNaN(dt.getTime()) || dt.toISOString().slice(0, 19) !== `${m[1]}-${m[2]}-${m[3]}T${String(h).padStart(2, '0')}:${String(mi).padStart(2, '0')}:${String(s).padStart(2, '0')}`) {
    return { ok: false };
  }
  return { ok: true, value: `${m[1]}-${m[2]}-${m[3]} ${String(h).padStart(2, '0')}:${String(mi).padStart(2, '0')}:${String(s).padStart(2, '0')}` };
}

function validatePayload(body) {
  const tieuDe = String(body.tieu_de == null ? '' : body.tieu_de).trim();
  const moTa = String(body.mo_ta == null ? '' : body.mo_ta).trim();
  const loai = String(body.loai == null ? 'BAI_TAP' : body.loai).trim().toUpperCase();
  const trangThaiRaw = String(body.trang_thai == null ? 'DangMo' : body.trang_thai).trim();
  const trangThai = TRANG_THAI.find((x) => x.toLowerCase() === trangThaiRaw.toLowerCase());
  const diemRaw = body.diem_toi_da === undefined || body.diem_toi_da === null || body.diem_toi_da === '' ? 10 : Number(body.diem_toi_da);
  const deadline = parseDeadline(body.han_nop);

  if (tieuDe.length < 1 || tieuDe.length > 200) {
    return { error: 'Tiêu đề bài tập phải từ 1 đến 200 ký tự' };
  }
  if (moTa.length > 1000) return { error: 'Mô tả bài tập tối đa 1000 ký tự' };
  if (!LOAI.includes(loai)) {
    return { error: 'Loại bài tập phải là BAI_TAP, BAI_KIEM_TRA hoặc TEST_ONLINE' };
  }
  if (!trangThai) return { error: 'Trạng thái bài tập phải là DangMo hoặc DaDong' };
  if (!Number.isFinite(diemRaw) || diemRaw <= 0 || diemRaw > 10) {
    return { error: 'Điểm tối đa phải là số trong khoảng (0; 10]' };
  }
  if (!deadline.ok) {
    return { error: 'Hạn nộp phải có dạng YYYY-MM-DD HH:mm (giờ hợp lệ) hoặc để trống' };
  }
  const diemToiDa = Math.round(diemRaw * 100) / 100;
  return {
    value: {
      tieuDe, moTa: moTa || null, loai, trangThai, diemToiDa, hanNop: deadline.value
    }
  };
}

async function nowVnText() {
  const r = await db.query(`SELECT to_char(${VN_NOW}, 'YYYY-MM-DD HH24:MI:SS') AS now_text`);
  return r.rows[0].now_text;
}

// Danh sách bài tập (ADMIN: tất cả; GIÁO VIÊN: lớp mình dạy). Lọc ?lop=<id>.
router.get('/', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  const params = [];
  const where = [];
  if (req.user.vai_tro === 'GIAO_VIEN') {
    const teacherId = await getTeacherIdByUser(req.user);
    if (!teacherId) return res.status(403).json({ message: 'Tài khoản giáo viên chưa liên kết hồ sơ giáo viên' });
    params.push(teacherId);
    where.push(`l."GiaoVienId"=$${params.length}`);
  }
  if (req.query.lop) {
    const lopId = parsePositiveInt(req.query.lop);
    if (!lopId) return res.status(400).json({ message: 'Mã lớp học không hợp lệ' });
    params.push(lopId);
    where.push(`bt."LopHocId"=$${params.length}`);
  }
  const whereSql = where.length ? `WHERE ${where.join(' AND ')}` : '';
  const r = await db.query(`
    SELECT bt."BaiTapId" AS id, bt."LopHocId" AS lop_id, l."MaLop" AS ma_lop,
           l."TrangThai" AS trang_thai_lop, k."Ten" AS ten_khoa_hoc,
           bt."TieuDe" AS tieu_de, bt."MoTa" AS mo_ta, bt."Loai" AS loai,
           bt."HanNop" AS han_nop, bt."DiemToiDa" AS diem_toi_da, bt."TrangThai" AS trang_thai,
           bt."NgayTao" AS ngay_tao,
           (SELECT COUNT(*)::int FROM "GhiDanh" gd
             WHERE gd."LopHocId" = bt."LopHocId" AND gd."TrangThai" IN ('DangHoc', 'HoanThanh')) AS so_hoc_vien,
           (SELECT COUNT(*)::int FROM "BaiLam" bl WHERE bl."BaiTapId" = bt."BaiTapId") AS so_bai_nop,
           (SELECT COUNT(*)::int FROM "BaiLam" bl WHERE bl."BaiTapId" = bt."BaiTapId" AND bl."TrangThai" = 'DaCham') AS so_da_cham,
           (bt."TrangThai" = 'DangMo' AND bt."HanNop" IS NOT NULL AND bt."HanNop" < ${VN_NOW}) AS qua_han
    FROM "BaiTap" bt
    JOIN "LopHoc" l ON l."LopHocId" = bt."LopHocId"
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    ${whereSql}
    ORDER BY bt."NgayTao" DESC, bt."BaiTapId" DESC`, params);
  res.json(r.rows);
}));

router.post('/', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  const lopId = parsePositiveInt(req.body.lop_id);
  if (!lopId) return res.status(400).json({ message: 'Chọn lớp học hợp lệ' });
  const checked = validatePayload(req.body);
  if (checked.error) return res.status(400).json({ message: checked.error });
  const access = await assertClassManageable(db, req.user, lopId);
  if (!access.ok) return res.status(access.status).json({ message: access.message });
  if (access.cls.TrangThai === 'HUY') {
    return res.status(409).json({ message: 'Lớp học đã bị hủy, không thể tạo bài tập' });
  }
  const v = checked.value;
  if (v.trangThai === 'DangMo' && v.hanNop && v.hanNop <= (await nowVnText())) {
    return res.status(400).json({ message: 'Bài tập đang mở phải có hạn nộp ở tương lai (hoặc chọn trạng thái Đã đóng)' });
  }
  const r = await db.query(`
    INSERT INTO "BaiTap"("LopHocId","TieuDe","MoTa","Loai","HanNop","DiemToiDa","TrangThai","NgayTao")
    VALUES($1,$2,$3,$4,$5,$6,$7, ${VN_NOW})
    RETURNING "BaiTapId" AS id, "LopHocId" AS lop_id, "TieuDe" AS tieu_de, "MoTa" AS mo_ta,
              "Loai" AS loai, "HanNop" AS han_nop, "DiemToiDa" AS diem_toi_da, "TrangThai" AS trang_thai,
              "NgayTao" AS ngay_tao`,
  [lopId, v.tieuDe, v.moTa, v.loai, v.hanNop, v.diemToiDa, v.trangThai]);
  res.status(201).json({
    ...r.rows[0],
    ma_lop: access.cls.MaLop,
    ten_khoa_hoc: access.cls.ten_khoa_hoc,
    message: 'Đã tạo bài tập'
  });
}));

router.put('/:id', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  const id = parsePositiveInt(req.params.id);
  if (!id) return res.status(400).json({ message: 'Mã bài tập không hợp lệ' });
  const cur = await db.query('SELECT "BaiTapId", "LopHocId" FROM "BaiTap" WHERE "BaiTapId"=$1', [id]);
  if (!cur.rowCount) return res.status(404).json({ message: 'Không tìm thấy bài tập' });
  const oldLopId = Number(cur.rows[0].LopHocId);
  const newLopId = req.body.lop_id === undefined || req.body.lop_id === null
    ? oldLopId : parsePositiveInt(req.body.lop_id);
  if (!newLopId) return res.status(400).json({ message: 'Chọn lớp học hợp lệ' });
  const accessOld = await assertClassManageable(db, req.user, oldLopId);
  if (!accessOld.ok) return res.status(accessOld.status).json({ message: accessOld.message });
  let accessNew = accessOld;
  if (newLopId !== oldLopId) {
    accessNew = await assertClassManageable(db, req.user, newLopId);
    if (!accessNew.ok) return res.status(accessNew.status).json({ message: accessNew.message });
    const baiLam = await db.query('SELECT COUNT(*)::int AS n FROM "BaiLam" WHERE "BaiTapId"=$1', [id]);
    if (baiLam.rows[0].n > 0) {
      return res.status(409).json({ message: 'Bài tập đã có bài nộp, không thể chuyển sang lớp khác' });
    }
  }
  if (accessNew.cls.TrangThai === 'HUY') {
    return res.status(409).json({ message: 'Lớp học đã bị hủy, không thể cập nhật bài tập' });
  }
  const checked = validatePayload(req.body);
  if (checked.error) return res.status(400).json({ message: checked.error });
  const v = checked.value;
  if (v.trangThai === 'DangMo' && v.hanNop && v.hanNop <= (await nowVnText())) {
    return res.status(400).json({ message: 'Bài tập đang mở phải có hạn nộp ở tương lai (hoặc chọn trạng thái Đã đóng)' });
  }
  const maxDiem = await db.query(
    'SELECT COALESCE(MAX("Diem"), 0)::numeric AS max_diem FROM "BaiLam" WHERE "BaiTapId"=$1 AND "Diem" IS NOT NULL',
    [id]
  );
  if (Number(maxDiem.rows[0].max_diem) > v.diemToiDa) {
    return res.status(400).json({
      message: `Điểm tối đa (${v.diemToiDa}) không được nhỏ hơn điểm đã chấm cao nhất (${Number(maxDiem.rows[0].max_diem)})`
    });
  }
  const r = await db.query(`
    UPDATE "BaiTap"
    SET "LopHocId"=$2, "TieuDe"=$3, "MoTa"=$4, "Loai"=$5, "HanNop"=$6,
        "DiemToiDa"=$7, "TrangThai"=$8
    WHERE "BaiTapId"=$1
    RETURNING "BaiTapId" AS id, "LopHocId" AS lop_id, "TieuDe" AS tieu_de, "MoTa" AS mo_ta,
              "Loai" AS loai, "HanNop" AS han_nop, "DiemToiDa" AS diem_toi_da, "TrangThai" AS trang_thai,
              "NgayTao" AS ngay_tao`,
  [id, newLopId, v.tieuDe, v.moTa, v.loai, v.hanNop, v.diemToiDa, v.trangThai]);
  res.json({
    ...r.rows[0],
    ma_lop: accessNew.cls.MaLop,
    ten_khoa_hoc: accessNew.cls.ten_khoa_hoc,
    message: 'Đã cập nhật bài tập'
  });
}));

router.delete('/:id', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  const id = parsePositiveInt(req.params.id);
  if (!id) return res.status(400).json({ message: 'Mã bài tập không hợp lệ' });
  const cur = await db.query('SELECT "BaiTapId", "LopHocId" FROM "BaiTap" WHERE "BaiTapId"=$1', [id]);
  if (!cur.rowCount) return res.status(404).json({ message: 'Không tìm thấy bài tập' });
  const access = await assertClassManageable(db, req.user, cur.rows[0].LopHocId);
  if (!access.ok) return res.status(access.status).json({ message: access.message });
  const baiLam = await db.query('SELECT COUNT(*)::int AS n FROM "BaiLam" WHERE "BaiTapId"=$1', [id]);
  if (baiLam.rows[0].n > 0) {
    return res.status(409).json({ message: 'Bài tập đã có bài nộp, không thể xóa' });
  }
  await db.query('DELETE FROM "BaiTap" WHERE "BaiTapId"=$1', [id]);
  res.json({ message: 'Đã xóa bài tập' });
}));

// Danh sách học viên của lớp + trạng thái bài nộp để ADMIN / GIÁO VIÊN chấm điểm.
router.get('/:id/bai-lam', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  const id = parsePositiveInt(req.params.id);
  if (!id) return res.status(400).json({ message: 'Mã bài tập không hợp lệ' });
  const btRes = await db.query(`
    SELECT bt."BaiTapId" AS id, bt."LopHocId" AS lop_id, l."MaLop" AS ma_lop,
           k."Ten" AS ten_khoa_hoc, bt."TieuDe" AS tieu_de, bt."MoTa" AS mo_ta,
           bt."Loai" AS loai, bt."HanNop" AS han_nop, bt."DiemToiDa" AS diem_toi_da,
           bt."TrangThai" AS trang_thai, bt."NgayTao" AS ngay_tao
    FROM "BaiTap" bt
    JOIN "LopHoc" l ON l."LopHocId" = bt."LopHocId"
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    WHERE bt."BaiTapId" = $1`, [id]);
  if (!btRes.rowCount) return res.status(404).json({ message: 'Không tìm thấy bài tập' });
  const bt = btRes.rows[0];
  const access = await assertClassManageable(db, req.user, bt.lop_id);
  if (!access.ok) return res.status(access.status).json({ message: access.message });
  const r = await db.query(`
    SELECT bl."BaiLamId" AS bai_lam_id, hv."HocVienId" AS hoc_vien_id, hv."HoTen" AS ho_ten,
           nd."TenDangNhap" AS ten_dang_nhap, gd."TrangThai" AS trang_thai_ghi_danh,
           bl."NoiDung" AS noi_dung, bl."Diem" AS diem, bl."NhanXet" AS nhan_xet,
           COALESCE(bl."TrangThai", 'ChuaNop') AS trang_thai, bl."NgayNop" AS ngay_nop
    FROM "GhiDanh" gd
    JOIN "HocVien" hv ON hv."HocVienId" = gd."HocVienId"
    LEFT JOIN "NguoiDung" nd ON nd."NguoiDungId" = hv."NguoiDungId"
    LEFT JOIN "BaiLam" bl ON bl."BaiTapId" = $1 AND bl."HocVienId" = gd."HocVienId"
    WHERE gd."LopHocId" = $2 AND gd."TrangThai" IN ('DangHoc', 'HoanThanh')
    ORDER BY hv."HoTen"`, [id, bt.lop_id]);
  res.json({ bai_tap: bt, bai_lam: r.rows });
}));

// Chấm điểm bài làm: điểm 0..DiemToiDa (và <= 10), nhận xét tối đa 500 ký tự.
router.patch('/bai-lam/:id/cham', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  const id = parsePositiveInt(req.params.id);
  if (!id) return res.status(400).json({ message: 'Mã bài làm không hợp lệ' });
  const rawDiem = req.body.diem;
  if (rawDiem === undefined || rawDiem === null || rawDiem === '') {
    return res.status(400).json({ message: 'Nhập điểm bài làm' });
  }
  const diem = Number(rawDiem);
  if (!Number.isFinite(diem) || diem < 0 || diem > 10) {
    return res.status(400).json({ message: 'Điểm bài làm phải từ 0 đến 10' });
  }
  const nhanXet = String(req.body.nhan_xet == null ? '' : req.body.nhan_xet).trim();
  if (nhanXet.length > 500) {
    return res.status(400).json({ message: 'Nhận xét tối đa 500 ký tự' });
  }
  const cur = await db.query(`
    SELECT bl."BaiLamId", bl."BaiTapId", bl."HocVienId", bl."TrangThai",
           bt."DiemToiDa", bt."LopHocId", bt."TieuDe" AS ten_bai_tap
    FROM "BaiLam" bl
    JOIN "BaiTap" bt ON bt."BaiTapId" = bl."BaiTapId"
    WHERE bl."BaiLamId" = $1`, [id]);
  if (!cur.rowCount) return res.status(404).json({ message: 'Không tìm thấy bài làm' });
  const row = cur.rows[0];
  const access = await assertClassManageable(db, req.user, row.LopHocId);
  if (!access.ok) return res.status(403).json({ message: 'Bạn chỉ được chấm bài của lớp mình dạy' });
  const diemToiDa = Number(row.DiemToiDa);
  if (diem > diemToiDa + 1e-9) {
    return res.status(400).json({ message: `Điểm không được vượt quá điểm tối đa của bài tập (${diemToiDa})` });
  }
  const diemRounded = Math.round(diem * 100) / 100;
  const upd = await db.query(`
    UPDATE "BaiLam"
    SET "Diem"=$2, "NhanXet"=$3, "TrangThai"='DaCham'
    WHERE "BaiLamId"=$1
    RETURNING "BaiLamId" AS bai_lam_id, "BaiTapId" AS bai_tap_id, "HocVienId" AS hoc_vien_id,
              "Diem" AS diem, "NhanXet" AS nhan_xet, "TrangThai" AS trang_thai, "NgayNop" AS ngay_nop`,
  [id, diemRounded, nhanXet || null]);
  res.json({ ...upd.rows[0], message: 'Đã lưu điểm bài làm' });
}));

module.exports = router;
