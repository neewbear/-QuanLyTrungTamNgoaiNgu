const router = require('express').Router();
const db = require('../config/db');
const { authenticate, authorize } = require('../middleware/auth');
const asyncHandler = require('../utils/asyncHandler');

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

router.post('/', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  const { hoc_vien_id, lop_id, dau_diem_id, diem_so, cong_bo } = req.body;
  if (!hoc_vien_id || !lop_id || !dau_diem_id || diem_so === undefined) {
    return res.status(400).json({ message: 'Thiếu thông tin điểm' });
  }
  const n = Number(diem_so);
  if (!Number.isFinite(n) || n < 0 || n > 10) {
    return res.status(400).json({ message: 'Điểm phải từ 0 đến 10' });
  }
  const r = await db.query(`
    INSERT INTO "Diem"("HocVienId","LopHocId","DauDiemId","DiemSo","CongBo")
    VALUES($1,$2,$3,$4,$5)
    ON CONFLICT ("HocVienId","LopHocId","DauDiemId")
    DO UPDATE SET "DiemSo"=EXCLUDED."DiemSo", "CongBo"=EXCLUDED."CongBo",
                  "NgayCapNhat"=CURRENT_TIMESTAMP
    RETURNING "DiemId" AS id, "HocVienId" AS hoc_vien_id, "LopHocId" AS lop_id,
              "DauDiemId" AS dau_diem_id, "DiemSo" AS diem_so, "CongBo" AS cong_bo`,
  [hoc_vien_id, lop_id, dau_diem_id, n, cong_bo === true]);
  res.status(201).json(r.rows[0]);
}));

router.patch('/cong-bo', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  const { lop_id, dau_diem_id } = req.body;
  if (!lop_id) return res.status(400).json({ message: 'Thiếu lop_id' });
  const params = [lop_id];
  let filter = '';
  if (dau_diem_id) { params.push(dau_diem_id); filter = ' AND "DauDiemId"=$2'; }
  const r = await db.query(
    `UPDATE "Diem" SET "CongBo"=TRUE WHERE "LopHocId"=$1${filter} RETURNING "DiemId"`,
    params
  );
  res.json({ message: `Đã công bố ${r.rowCount} điểm`, so_dong: r.rowCount });
}));

router.get('/hoc-vien/:id/bang-diem', authenticate, asyncHandler(async (req, res) => {
  const lop = req.query.lop;
  let hocVienId = Number(req.params.id);
  const isStaff = ['ADMIN', 'GIAO_VIEN'].includes(req.user.vai_tro);
  if (!isStaff) {
    const own = await hocVienCuaNguoiDung(req.user);
    if (!own || Number(own) !== hocVienId) {
      return res.status(403).json({ message: 'Bạn không có quyền xem điểm của học viên này' });
    }
  }
  const params = [hocVienId];
  let filter = '';
  if (lop) { params.push(lop); filter = ' AND d."LopHocId"=$2'; }
  const pubFilter = isStaff ? '' : ' AND d."CongBo"=TRUE';
  const r = await db.query(`
    SELECT d."HocVienId" AS hoc_vien_id, d."LopHocId" AS lop_id,
           dd."DauDiemId" AS dau_diem_id, dd."Ten" AS dau_diem,
           dd."HeSo" AS he_so, d."DiemSo" AS diem_so, d."CongBo" AS cong_bo
    FROM "Diem" d
    JOIN "DauDiem" dd ON dd."DauDiemId" = d."DauDiemId"
    WHERE d."HocVienId"=$1${filter}${pubFilter}
    ORDER BY d."LopHocId", dd."DauDiemId"`, params);
  const tongHeSo = r.rows.reduce((s, x) => s + Number(x.he_so), 0);
  const tongDiem = r.rows.reduce((s, x) => s + Number(x.diem_so) * Number(x.he_so), 0);
  res.json({
    bang_diem: r.rows,
    diem_tong_ket: tongHeSo > 0 ? Number((tongDiem / tongHeSo).toFixed(2)) : null
  });
}));

router.get('/lop/:id/bang-diem', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  const r = await db.query(`
    SELECT hv."HocVienId" AS hoc_vien_id, hv."HoTen" AS ho_ten,
           dd."DauDiemId" AS dau_diem_id, dd."Ten" AS dau_diem,
           dd."HeSo" AS he_so, d."DiemSo" AS diem_so, d."CongBo" AS cong_bo
    FROM "GhiDanh" gd
    JOIN "HocVien" hv ON hv."HocVienId" = gd."HocVienId"
    LEFT JOIN "Diem" d ON d."HocVienId" = hv."HocVienId" AND d."LopHocId" = gd."LopHocId"
    LEFT JOIN "DauDiem" dd ON dd."DauDiemId" = d."DauDiemId"
    WHERE gd."LopHocId"=$1 AND gd."TrangThai"='DangHoc'
    ORDER BY hv."HoTen", dd."DauDiemId"`, [req.params.id]);
  res.json(r.rows);
}));

module.exports = router;
