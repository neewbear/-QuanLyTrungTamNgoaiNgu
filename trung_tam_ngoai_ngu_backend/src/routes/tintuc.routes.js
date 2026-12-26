const router = require('express').Router();
const db = require('../config/db');
const { authenticate, authorize } = require('../middleware/auth');
const asyncHandler = require('../utils/asyncHandler');
const { parsePositiveInt } = require('../utils/access');

const VN_NOW = `(CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh')`;

function validatePayload(body) {
  const tieuDe = String(body.tieu_de == null ? '' : body.tieu_de).trim();
  const tomTat = String(body.tom_tat == null ? '' : body.tom_tat).trim();
  const noiDung = String(body.noi_dung == null ? '' : body.noi_dung).trim();
  const danhMucRaw = String(body.danh_muc == null ? '' : body.danh_muc).trim();
  const danhMuc = danhMucRaw || 'Tin tức';
  const ghim = body.ghim === true || body.ghim === 'true' || body.ghim === 1 || body.ghim === '1';
  if (tieuDe.length < 3 || tieuDe.length > 250) {
    return { error: 'Tiêu đề tin tức phải từ 3 đến 250 ký tự' };
  }
  if (tomTat.length > 500) return { error: 'Tóm tắt tin tức tối đa 500 ký tự' };
  if (noiDung.length < 10 || noiDung.length > 20000) {
    return { error: 'Nội dung tin tức phải từ 10 đến 20000 ký tự' };
  }
  if (danhMuc.length > 50) return { error: 'Danh mục tin tức tối đa 50 ký tự' };
  return { value: { tieuDe, tomTat: tomTat || null, noiDung, danhMuc, ghim } };
}

const SELECT_FIELDS = `
  "TinTucId" AS id, "TieuDe" AS tieu_de, "TomTat" AS tom_tat, "NoiDung" AS noi_dung,
  "DanhMuc" AS danh_muc, "NgayDang" AS ngay_dang, "Ghim" AS ghim`;

// Quản lý tin tức (ADMIN). ?q=<từ khóa>&danh_muc=<danh mục>
router.get('/', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const params = [];
  const where = [];
  if (req.query.danh_muc) {
    const dm = String(req.query.danh_muc).trim();
    if (dm) {
      params.push(dm);
      where.push(`"DanhMuc"=$${params.length}`);
    }
  }
  if (req.query.q) {
    const q = String(req.query.q).trim().slice(0, 100);
    if (q) {
      params.push(`%${q}%`);
      where.push(`("TieuDe" ILIKE $${params.length} OR COALESCE("TomTat", '') ILIKE $${params.length})`);
    }
  }
  const whereSql = where.length ? `WHERE ${where.join(' AND ')}` : '';
  const r = await db.query(`
    SELECT ${SELECT_FIELDS}
    FROM "TinTuc"
    ${whereSql}
    ORDER BY "Ghim" DESC, "NgayDang" DESC, "TinTucId" DESC`, params);
  res.json(r.rows);
}));

router.post('/', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const checked = validatePayload(req.body);
  if (checked.error) return res.status(400).json({ message: checked.error });
  const v = checked.value;
  const r = await db.query(`
    INSERT INTO "TinTuc"("TieuDe","TomTat","NoiDung","DanhMuc","NgayDang","Ghim")
    VALUES($1,$2,$3,$4, ${VN_NOW}, $5)
    RETURNING ${SELECT_FIELDS}`,
  [v.tieuDe, v.tomTat, v.noiDung, v.danhMuc, v.ghim]);
  res.status(201).json({ ...r.rows[0], message: 'Đã đăng tin tức' });
}));

router.put('/:id', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const id = parsePositiveInt(req.params.id);
  if (!id) return res.status(400).json({ message: 'Mã tin tức không hợp lệ' });
  const cur = await db.query('SELECT 1 FROM "TinTuc" WHERE "TinTucId"=$1', [id]);
  if (!cur.rowCount) return res.status(404).json({ message: 'Không tìm thấy tin tức' });
  const checked = validatePayload(req.body);
  if (checked.error) return res.status(400).json({ message: checked.error });
  const v = checked.value;
  const r = await db.query(`
    UPDATE "TinTuc"
    SET "TieuDe"=$2, "TomTat"=$3, "NoiDung"=$4, "DanhMuc"=$5, "Ghim"=$6
    WHERE "TinTucId"=$1
    RETURNING ${SELECT_FIELDS}`,
  [id, v.tieuDe, v.tomTat, v.noiDung, v.danhMuc, v.ghim]);
  res.json({ ...r.rows[0], message: 'Đã cập nhật tin tức' });
}));

router.delete('/:id', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const id = parsePositiveInt(req.params.id);
  if (!id) return res.status(400).json({ message: 'Mã tin tức không hợp lệ' });
  const r = await db.query('DELETE FROM "TinTuc" WHERE "TinTucId"=$1', [id]);
  if (!r.rowCount) return res.status(404).json({ message: 'Không tìm thấy tin tức' });
  res.json({ message: 'Đã xóa tin tức' });
}));

module.exports = router;
