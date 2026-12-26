const router = require('express').Router();
const db = require('../config/db');
const { authenticate, authorize } = require('../middleware/auth');
const asyncHandler = require('../utils/asyncHandler');

// =====================================================================
// DUYET YEU CAU HUY DANG KY (ADMIN)
// - Hoc vien gui yeu cau kem ly do (POST /client/dang-ky/:id/yeu-cau-huy).
// - Admin duyet: truoc khai giang, chua diem danh -> hoan 100% phieu thu da dong,
//   xoa ghi danh; ghi lai HoanHocPhi + NguoiXuLy + NgayXuLy tren yeu cau.
// - Admin tu choi: giu nguyen ghi danh, luu PhanHoi (khong bat buoc).
// =====================================================================
const VN_NOW = `(CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh')`;

function parseId(value) {
  const n = Number.parseInt(value, 10);
  return Number.isInteger(n) && n > 0 ? n : null;
}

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

const REQUEST_SELECT = `
  SELECT y."YeuCauHuyId" AS id, y."GhiDanhId" AS ghi_danh_id, y."HocVienId" AS hoc_vien_id,
         hv."HoTen" AS ho_ten, y."LopHocId" AS lop_id, l."MaLop" AS ma_lop,
         k."Ten" AS ten_khoa_hoc, k."HocPhi" AS hoc_phi,
         l."KhaiGiang" AS khai_giang, l."BeGiang" AS be_giang, l."TrangThai" AS trang_thai_lop,
         y."LyDo" AS ly_do, y."TrangThai" AS trang_thai, y."PhanHoi" AS phan_hoi,
         y."NgayTao" AS ngay_tao, y."NgayXuLy" AS ngay_xu_ly, y."HoanHocPhi" AS hoan_hoc_phi,
         y."NguoiXuLyId" AS nguoi_xu_ly_id, nd."HoTen" AS nguoi_xu_ly,
         COALESCE((SELECT SUM(pt."SoTien") FROM "PhieuThu" pt WHERE pt."GhiDanhId" = y."GhiDanhId"), 0) AS da_dong,
         EXISTS (SELECT 1 FROM "GhiDanh" gd WHERE gd."GhiDanhId" = y."GhiDanhId") AS con_ghi_danh
  FROM "YeuCauHuyDangKy" y
  JOIN "HocVien" hv ON hv."HocVienId" = y."HocVienId"
  JOIN "LopHoc" l ON l."LopHocId" = y."LopHocId"
  JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
  LEFT JOIN "NguoiDung" nd ON nd."NguoiDungId" = y."NguoiXuLyId"
`;

const TRANG_THAI_MAP = {
  cho_duyet: 'ChoDuyet',
  choduyet: 'ChoDuyet',
  da_duyet: 'DaDuyet',
  daduyet: 'DaDuyet',
  tu_choi: 'TuChoi',
  tuchoi: 'TuChoi'
};

// Danh sach yeu cau huy dang ky (mac dinh tat ca, loc ?trang_thai=cho_duyet|da_duyet|tu_choi).
router.get('/', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const params = [];
  const where = [];
  if (req.query.trang_thai) {
    const key = String(req.query.trang_thai).trim().toLowerCase();
    const value = TRANG_THAI_MAP[key];
    if (!value) return res.status(400).json({ message: 'Trạng thái yêu cầu hủy không hợp lệ' });
    params.push(value);
    where.push(`y."TrangThai" = $${params.length}`);
  }
  if (req.query.lop) {
    const lopId = parseId(req.query.lop);
    if (!lopId) return res.status(400).json({ message: 'Mã lớp học không hợp lệ' });
    params.push(lopId);
    where.push(`y."LopHocId" = $${params.length}`);
  }
  if (req.query.hoc_vien) {
    const hocVienId = parseId(req.query.hoc_vien);
    if (!hocVienId) return res.status(400).json({ message: 'Mã học viên không hợp lệ' });
    params.push(hocVienId);
    where.push(`y."HocVienId" = $${params.length}`);
  }
  const whereSql = where.length ? `WHERE ${where.join(' AND ')}` : '';
  const r = await db.query(`
    ${REQUEST_SELECT}
    ${whereSql}
    ORDER BY CASE y."TrangThai" WHEN 'ChoDuyet' THEN 0 ELSE 1 END,
             y."NgayTao" DESC, y."YeuCauHuyId" DESC`, params);
  res.json(r.rows);
}));

// Duyet yeu cau huy: hoan 100% hoc phi da dong (neu co) va xoa ghi danh.
router.post('/:id/duyet', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const yeuCauId = parseId(req.params.id);
  if (!yeuCauId) return res.status(400).json({ message: 'Mã yêu cầu hủy không hợp lệ' });
  const phanHoi = req.body && req.body.phan_hoi != null ? String(req.body.phan_hoi).trim() : '';
  if (phanHoi.length > 500) return res.status(400).json({ message: 'Phản hồi tối đa 500 ký tự' });

  const client = await db.connect();
  try {
    await client.query('BEGIN');
    const ycRes = await client.query(
      `SELECT "YeuCauHuyId", "GhiDanhId", "HocVienId", "LopHocId", "TrangThai"
       FROM "YeuCauHuyDangKy" WHERE "YeuCauHuyId" = $1 FOR UPDATE`,
      [yeuCauId]
    );
    if (!ycRes.rowCount) {
      await client.query('ROLLBACK');
      return res.status(404).json({ message: 'Không tìm thấy yêu cầu hủy đăng ký' });
    }
    const yc = ycRes.rows[0];
    if (yc.TrangThai !== 'ChoDuyet') {
      await client.query('ROLLBACK');
      return res.status(409).json({ message: 'Yêu cầu này đã được xử lý' });
    }

    const gdRes = await client.query(
      `SELECT gd."GhiDanhId", gd."HocVienId", gd."LopHocId", gd."TrangThai"
       FROM "GhiDanh" gd WHERE gd."GhiDanhId" = $1 FOR UPDATE`,
      [yc.GhiDanhId]
    );
    if (!gdRes.rowCount) {
      await client.query('ROLLBACK');
      return res.status(409).json({ message: 'Đăng ký này không còn tồn tại, không thể duyệt hủy' });
    }
    const gd = gdRes.rows[0];
    if (Number(gd.HocVienId) !== Number(yc.HocVienId) || Number(gd.LopHocId) !== Number(yc.LopHocId)) {
      await client.query('ROLLBACK');
      return res.status(409).json({ message: 'Dữ liệu đăng ký không khớp với yêu cầu hủy' });
    }
    if (gd.TrangThai !== 'DangHoc') {
      await client.query('ROLLBACK');
      return res.status(409).json({ message: 'Không thể hủy đăng ký ở trạng thái hiện tại' });
    }

    const clsRes = await client.query(
      `SELECT l."MaLop" AS ma_lop, l."TrangThai" AS trang_thai_lop, k."Ten" AS ten_khoa_hoc, k."HocPhi" AS hoc_phi,
              COALESCE(${classStartExpr('l')}, l."KhaiGiang"::timestamp) <= ${VN_NOW} AS da_khai_giang,
              COALESCE(${classEndExpr('l')}, l."BeGiang"::timestamp) <= ${VN_NOW} AS da_ket_thuc
       FROM "LopHoc" l
       JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
       WHERE l."LopHocId" = $1`,
      [yc.LopHocId]
    );
    const cls = clsRes.rows[0];
    if (!cls) {
      await client.query('ROLLBACK');
      return res.status(404).json({ message: 'Không tìm thấy lớp học của yêu cầu hủy' });
    }
    if (cls.trang_thai_lop === 'HUY') {
      await client.query('ROLLBACK');
      return res.status(409).json({ message: 'Lớp học đã bị hủy' });
    }
    if (cls.da_khai_giang === true || cls.da_ket_thuc === true || cls.trang_thai_lop === 'DA_KET_THUC') {
      await client.query('ROLLBACK');
      return res.status(409).json({ message: 'Lớp đã khai giảng, không thể duyệt hủy đăng ký' });
    }
    const attended = await client.query(
      `SELECT 1 FROM "DiemDanh" dd
       JOIN "BuoiHoc" b ON b."BuoiHocId" = dd."BuoiHocId"
       WHERE b."LopHocId" = $1 AND dd."HocVienId" = $2 LIMIT 1`,
      [yc.LopHocId, yc.HocVienId]
    );
    if (attended.rowCount) {
      await client.query('ROLLBACK');
      return res.status(409).json({ message: 'Học viên đã được điểm danh, không thể duyệt hủy đăng ký' });
    }

    const refund = await client.query(
      'DELETE FROM "PhieuThu" WHERE "GhiDanhId" = $1 RETURNING "SoTien"',
      [yc.GhiDanhId]
    );
    const hoanHocPhi = Math.round(refund.rows.reduce((s, x) => s + Number(x.SoTien), 0) * 100) / 100;
    await client.query('DELETE FROM "GhiDanh" WHERE "GhiDanhId" = $1', [yc.GhiDanhId]);
    const upd = await client.query(
      `UPDATE "YeuCauHuyDangKy"
       SET "TrangThai" = 'DaDuyet',
           "PhanHoi" = $2,
           "NguoiXuLyId" = $3,
           "NgayXuLy" = ${VN_NOW},
           "HoanHocPhi" = $4
       WHERE "YeuCauHuyId" = $1
       RETURNING "YeuCauHuyId" AS id, "GhiDanhId" AS ghi_danh_id, "HocVienId" AS hoc_vien_id,
                 "LopHocId" AS lop_id, "TrangThai" AS trang_thai, "PhanHoi" AS phan_hoi,
                 "NguoiXuLyId" AS nguoi_xu_ly_id, "NgayXuLy" AS ngay_xu_ly, "HoanHocPhi" AS hoan_hoc_phi`,
      [yeuCauId, phanHoi || null, req.user.id, hoanHocPhi]
    );
    await client.query('COMMIT');
    res.json({
      ...upd.rows[0],
      hoan_hoc_phi: Number(upd.rows[0].hoan_hoc_phi),
      ma_lop: cls.ma_lop,
      ten_khoa_hoc: cls.ten_khoa_hoc,
      da_xoa_ghi_danh: true,
      message: hoanHocPhi > 0
        ? 'Đã duyệt yêu cầu hủy đăng ký và hoàn lại học phí đã đóng'
        : 'Đã duyệt yêu cầu hủy đăng ký'
    });
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
}));

// Tu choi yeu cau huy: giu nguyen ghi danh, luu phan hoi (neu co).
router.post('/:id/tu-choi', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const yeuCauId = parseId(req.params.id);
  if (!yeuCauId) return res.status(400).json({ message: 'Mã yêu cầu hủy không hợp lệ' });
  const phanHoi = req.body && req.body.phan_hoi != null ? String(req.body.phan_hoi).trim() : '';
  if (phanHoi.length > 500) return res.status(400).json({ message: 'Phản hồi tối đa 500 ký tự' });

  const client = await db.connect();
  try {
    await client.query('BEGIN');
    const ycRes = await client.query(
      `SELECT "YeuCauHuyId", "TrangThai" FROM "YeuCauHuyDangKy"
       WHERE "YeuCauHuyId" = $1 FOR UPDATE`,
      [yeuCauId]
    );
    if (!ycRes.rowCount) {
      await client.query('ROLLBACK');
      return res.status(404).json({ message: 'Không tìm thấy yêu cầu hủy đăng ký' });
    }
    if (ycRes.rows[0].TrangThai !== 'ChoDuyet') {
      await client.query('ROLLBACK');
      return res.status(409).json({ message: 'Yêu cầu này đã được xử lý' });
    }
    const upd = await client.query(
      `UPDATE "YeuCauHuyDangKy"
       SET "TrangThai" = 'TuChoi',
           "PhanHoi" = $2,
           "NguoiXuLyId" = $3,
           "NgayXuLy" = ${VN_NOW},
           "HoanHocPhi" = 0
       WHERE "YeuCauHuyId" = $1
       RETURNING "YeuCauHuyId" AS id, "GhiDanhId" AS ghi_danh_id, "HocVienId" AS hoc_vien_id,
                 "LopHocId" AS lop_id, "TrangThai" AS trang_thai, "PhanHoi" AS phan_hoi,
                 "NguoiXuLyId" AS nguoi_xu_ly_id, "NgayXuLy" AS ngay_xu_ly, "HoanHocPhi" AS hoan_hoc_phi`,
      [yeuCauId, phanHoi || null, req.user.id]
    );
    await client.query('COMMIT');
    res.json({
      ...upd.rows[0],
      hoan_hoc_phi: Number(upd.rows[0].hoan_hoc_phi),
      message: 'Đã từ chối yêu cầu hủy đăng ký'
    });
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
}));

module.exports = router;
