const router = require('express').Router();
const db = require('../config/db');
const { authenticate, authorize } = require('../middleware/auth');
const asyncHandler = require('../utils/asyncHandler');
const { parsePositiveInt } = require('../utils/access');

const VN_NOW = `(CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh')`;

// Danh sách yêu cầu hỗ trợ của học viên / phụ huynh (ADMIN xem & phản hồi).
// ?trang_thai=moi|dang_xu_ly|da_xu_ly|tat_ca ; ?q=<từ khóa>
router.get('/', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const params = [];
  const where = [];
  const loc = String(req.query.trang_thai || 'tat_ca').trim().toLowerCase();
  const map = {
    moi: 'Moi', dang_xu_ly: 'DangXuLy', da_xu_ly: 'DaXuLy',
    tat_ca: null, all: null, '': null
  };
  if (!Object.prototype.hasOwnProperty.call(map, loc)) {
    return res.status(400).json({ message: 'Bộ lọc trạng thái yêu cầu hỗ trợ không hợp lệ' });
  }
  if (map[loc]) {
    params.push(map[loc]);
    where.push(`y."TrangThai"=$${params.length}`);
  }
  if (req.query.q) {
    const q = String(req.query.q).trim().slice(0, 100);
    if (q) {
      params.push(`%${q}%`);
      where.push(`(y."TieuDe" ILIKE $${params.length} OR y."NoiDung" ILIKE $${params.length}
        OR COALESCE(hv."HoTen", gv."HoTen", nd."HoTen", nd."TenDangNhap", '') ILIKE $${params.length})`);
    }
  }
  const whereSql = where.length ? `WHERE ${where.join(' AND ')}` : '';
  const r = await db.query(`
    SELECT y."YeuCauId" AS id, y."NguoiDungId" AS nguoi_dung_id,
           nd."TenDangNhap" AS ten_dang_nhap, nd."VaiTro" AS vai_tro,
           COALESCE(hv."HoTen", gv."HoTen", nd."HoTen", nd."TenDangNhap") AS ho_ten,
           y."TieuDe" AS tieu_de, y."Loai" AS loai, y."NoiDung" AS noi_dung,
           y."TrangThai" AS trang_thai, y."PhanHoi" AS phan_hoi,
           y."NgayTao" AS ngay_tao, y."NgayCapNhat" AS ngay_cap_nhat
    FROM "YeuCauHoTro" y
    JOIN "NguoiDung" nd ON nd."NguoiDungId" = y."NguoiDungId"
    LEFT JOIN "HocVien" hv ON hv."NguoiDungId" = nd."NguoiDungId"
    LEFT JOIN "GiaoVien" gv ON gv."NguoiDungId" = nd."NguoiDungId"
    ${whereSql}
    ORDER BY CASE y."TrangThai" WHEN 'Moi' THEN 0 WHEN 'DangXuLy' THEN 1 ELSE 2 END,
             y."NgayTao" DESC, y."YeuCauId" DESC`, params);
  res.json(r.rows);
}));

// Xử lý yêu cầu hỗ trợ: chuyển DangXuLy hoặc DaXuLy kèm phản hồi cho người gửi.
// - DaXuLy bắt buộc có phản hồi (1..2000 ký tự).
// - DangXuLy có thể kèm phản hồi tạm (nếu trống thì giữ phản hồi cũ).
router.patch('/:id/xu-ly', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const id = parsePositiveInt(req.params.id);
  if (!id) return res.status(400).json({ message: 'Mã yêu cầu hỗ trợ không hợp lệ' });
  const rawStatus = String(req.body.trang_thai == null ? '' : req.body.trang_thai).trim();
  const statusMap = { dang_xu_ly: 'DangXuLy', da_xu_ly: 'DaXuLy', DangXuLy: 'DangXuLy', DaXuLy: 'DaXuLy' };
  const trangThai = statusMap[rawStatus];
  if (!trangThai) {
    return res.status(400).json({ message: 'Trạng thái xử lý phải là DangXuLy hoặc DaXuLy' });
  }
  const phanHoi = String(req.body.phan_hoi == null ? '' : req.body.phan_hoi).trim();
  if (phanHoi.length > 2000) {
    return res.status(400).json({ message: 'Phản hồi tối đa 2000 ký tự' });
  }
  if (trangThai === 'DaXuLy' && phanHoi.length === 0) {
    return res.status(400).json({ message: 'Vui lòng nhập phản hồi khi đánh dấu đã xử lý' });
  }

  const client = await db.connect();
  try {
    await client.query('BEGIN');
    const cur = await client.query(
      'SELECT "YeuCauId", "TrangThai", "PhanHoi" FROM "YeuCauHoTro" WHERE "YeuCauId"=$1 FOR UPDATE',
      [id]
    );
    if (!cur.rowCount) {
      await client.query('ROLLBACK');
      return res.status(404).json({ message: 'Không tìm thấy yêu cầu hỗ trợ' });
    }
    const nextPhanHoi = phanHoi.length ? phanHoi : (cur.rows[0].PhanHoi || null);
    const upd = await client.query(
      `UPDATE "YeuCauHoTro"
       SET "TrangThai"=$2, "PhanHoi"=$3, "NgayCapNhat"= ${VN_NOW}
       WHERE "YeuCauId"=$1
       RETURNING "YeuCauId" AS id, "NguoiDungId" AS nguoi_dung_id, "TieuDe" AS tieu_de,
                 "Loai" AS loai, "NoiDung" AS noi_dung, "TrangThai" AS trang_thai,
                 "PhanHoi" AS phan_hoi, "NgayTao" AS ngay_tao, "NgayCapNhat" AS ngay_cap_nhat`,
      [id, trangThai, nextPhanHoi]
    );
    await client.query('COMMIT');
    res.json({
      ...upd.rows[0],
      message: trangThai === 'DaXuLy' ? 'Đã phản hồi và đóng yêu cầu hỗ trợ' : 'Đã cập nhật trạng thái đang xử lý'
    });
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
}));

module.exports = router;
