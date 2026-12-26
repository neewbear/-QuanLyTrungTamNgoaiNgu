const router = require('express').Router();
const bcrypt = require('bcrypt');
const db = require('../config/db');
const { authenticate, authorize } = require('../middleware/auth');
const asyncHandler = require('../utils/asyncHandler');

const PROFILE_FIELDS = {
  trinh_do: { col: 'TrinhDo', max: 50, label: 'Trình độ' },
  bang_cap: { col: 'BangCap', max: 200, label: 'Bằng cấp' },
  cv_url: { col: 'CvUrl', max: 500, label: 'Đường dẫn CV' },
  lich_lam_viec: { col: 'LichLamViec', max: 300, label: 'Lịch làm việc' },
  hop_dong: { col: 'HopDong', max: 300, label: 'Hợp đồng' }
};

function normalizeText(value, max, label, required = false) {
  if (value === undefined) return { present: false };
  if (value === null) return { present: true, value: null };
  const s = String(value).trim();
  if (!s) {
    if (required) return { error: `${label} là bắt buộc` };
    return { present: true, value: null };
  }
  if (s.length > max) return { error: `${label} tối đa ${max} ký tự` };
  return { present: true, value: s };
}

function normalizeMoney(value) {
  if (value === undefined) return { present: false };
  const n = Number(value);
  if (!Number.isFinite(n) || n < 0) return { error: 'Thù lao mỗi tiết phải là số không âm' };
  return { present: true, value: Math.round(n * 100) / 100 };
}

router.get('/', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  const r = await db.query(`
    SELECT g."GiaoVienId" AS id, g."NguoiDungId" AS nguoi_dung_id,
           g."HoTen" AS ho_ten, g."ChuyenMon" AS chuyen_mon,
           g."ThuLaoMoiTiet" AS thu_lao_moi_tiet,
           g."TrinhDo" AS trinh_do, g."BangCap" AS bang_cap, g."CvUrl" AS cv_url,
           g."LichLamViec" AS lich_lam_viec, g."HopDong" AS hop_dong,
           nd."TenDangNhap" AS ten_dang_nhap, nd."Email" AS email,
           nd."TrangThai" AS trang_thai,
           COUNT(l."LopHocId")::int AS so_lop
    FROM "GiaoVien" g
    JOIN "NguoiDung" nd ON nd."NguoiDungId" = g."NguoiDungId"
    LEFT JOIN "LopHoc" l ON l."GiaoVienId" = g."GiaoVienId"
    GROUP BY g."GiaoVienId", nd."NguoiDungId"
    ORDER BY g."HoTen"`);
  res.json(r.rows);
}));

// ===== Đơn giá thù lao theo môn học + trình độ giáo viên =====
router.get('/don-gia-thu-lao', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  const r = await db.query(`
    SELECT dg."DonGiaId" AS id, dg."MonHocId" AS mon_id, m."Ten" AS ten_mon,
           dg."TrinhDo" AS trinh_do, dg."DonGiaMoiTiet" AS don_gia_moi_tiet,
           dg."GhiChu" AS ghi_chu
    FROM "DonGiaThuLao" dg
    JOIN "MonHoc" m ON m."MonHocId" = dg."MonHocId"
    ORDER BY m."Ten", dg."TrinhDo"`);
  res.json(r.rows);
}));

router.put('/don-gia-thu-lao', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const rawItems = Array.isArray(req.body) ? req.body : req.body.items;
  if (!Array.isArray(rawItems) || rawItems.length === 0) {
    return res.status(400).json({ message: 'Cần danh sách đơn giá thù lao (items)' });
  }
  const items = [];
  for (const raw of rawItems) {
    const monId = Number(raw && raw.mon_id);
    const trinhDo = String((raw && raw.trinh_do) || '').trim();
    const donGia = Number(raw && raw.don_gia_moi_tiet);
    const ghiChu = raw && raw.ghi_chu !== undefined && raw.ghi_chu !== null
      ? String(raw.ghi_chu).trim().slice(0, 200) : null;
    if (!Number.isInteger(monId) || monId <= 0) {
      return res.status(400).json({ message: 'Môn học của đơn giá không hợp lệ' });
    }
    if (!trinhDo || trinhDo.length > 50) {
      return res.status(400).json({ message: 'Trình độ của đơn giá phải từ 1 đến 50 ký tự' });
    }
    if (!Number.isFinite(donGia) || donGia < 0) {
      return res.status(400).json({ message: 'Đơn giá mỗi tiết phải là số không âm' });
    }
    items.push({ monId, trinhDo, donGia: Math.round(donGia * 100) / 100, ghiChu: ghiChu || null });
  }

  const client = await db.connect();
  try {
    await client.query('BEGIN');
    for (const it of items) {
      const mon = await client.query('SELECT 1 FROM "MonHoc" WHERE "MonHocId"=$1', [it.monId]);
      if (!mon.rowCount) {
        await client.query('ROLLBACK');
        return res.status(400).json({ message: `Môn học ${it.monId} không tồn tại` });
      }
      await client.query(`
        INSERT INTO "DonGiaThuLao"("MonHocId","TrinhDo","DonGiaMoiTiet","GhiChu")
        VALUES($1,$2,$3,$4)
        ON CONFLICT ("MonHocId","TrinhDo")
        DO UPDATE SET "DonGiaMoiTiet"=EXCLUDED."DonGiaMoiTiet", "GhiChu"=EXCLUDED."GhiChu"`,
      [it.monId, it.trinhDo, it.donGia, it.ghiChu]);
    }
    await client.query('COMMIT');
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
  const r = await db.query(`
    SELECT dg."DonGiaId" AS id, dg."MonHocId" AS mon_id, m."Ten" AS ten_mon,
           dg."TrinhDo" AS trinh_do, dg."DonGiaMoiTiet" AS don_gia_moi_tiet,
           dg."GhiChu" AS ghi_chu
    FROM "DonGiaThuLao" dg
    JOIN "MonHoc" m ON m."MonHocId" = dg."MonHocId"
    ORDER BY m."Ten", dg."TrinhDo"`);
  res.json({ message: 'Đã lưu đơn giá thù lao', items: r.rows });
}));

router.delete('/don-gia-thu-lao/:id', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const r = await db.query('DELETE FROM "DonGiaThuLao" WHERE "DonGiaId"=$1', [req.params.id]);
  if (!r.rowCount) return res.status(404).json({ message: 'Không tìm thấy đơn giá thù lao' });
  res.json({ message: 'Đã xóa đơn giá thù lao' });
}));

router.post('/', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const hoTen = normalizeText(req.body.ho_ten, 100, 'Họ tên', true);
  if (hoTen.error) return res.status(400).json({ message: hoTen.error });
  const tenDangNhap = normalizeText(req.body.ten_dang_nhap, 50, 'Tên đăng nhập', true);
  if (tenDangNhap.error) return res.status(400).json({ message: tenDangNhap.error });
  const chuyenMon = normalizeText(req.body.chuyen_mon, 100, 'Chuyên môn');
  if (chuyenMon.error) return res.status(400).json({ message: chuyenMon.error });
  const thuLao = normalizeMoney(req.body.thu_lao_moi_tiet);
  if (thuLao.error) return res.status(400).json({ message: thuLao.error });
  const email = normalizeText(req.body.email, 100, 'Email');
  if (email.error) return res.status(400).json({ message: email.error });
  const profile = {};
  for (const [key, meta] of Object.entries(PROFILE_FIELDS)) {
    const v = normalizeText(req.body[key], meta.max, meta.label);
    if (v.error) return res.status(400).json({ message: v.error });
    profile[meta.col] = v.present ? v.value : null;
  }

  const password = req.body.mat_khau || 'GiaoVien@123';
  const hash = await bcrypt.hash(password, 10);
  const client = await db.connect();
  try {
    await client.query('BEGIN');
    const user = await client.query(`
      INSERT INTO "NguoiDung"("TenDangNhap","MatKhau","Email","VaiTro","HoTen")
      VALUES($1,$2,$3,'GIAO_VIEN',$4)
      RETURNING "NguoiDungId" AS id`,
    [tenDangNhap.value, hash, email.present ? email.value : null, hoTen.value]);
    const gv = await client.query(`
      INSERT INTO "GiaoVien"("NguoiDungId","HoTen","ChuyenMon","ThuLaoMoiTiet",
        "TrinhDo","BangCap","CvUrl","LichLamViec","HopDong")
      VALUES($1,$2,$3,$4,$5,$6,$7,$8,$9)
      RETURNING "GiaoVienId" AS id, "HoTen" AS ho_ten, "ChuyenMon" AS chuyen_mon,
                "ThuLaoMoiTiet" AS thu_lao_moi_tiet, "TrinhDo" AS trinh_do,
                "BangCap" AS bang_cap, "CvUrl" AS cv_url,
                "LichLamViec" AS lich_lam_viec, "HopDong" AS hop_dong`,
    [user.rows[0].id, hoTen.value, chuyenMon.present ? chuyenMon.value : null,
      thuLao.present ? thuLao.value : 0,
      profile.TrinhDo, profile.BangCap, profile.CvUrl, profile.LichLamViec, profile.HopDong]);
    await client.query('COMMIT');
    res.status(201).json({ ...gv.rows[0], nguoi_dung_id: user.rows[0].id, ten_dang_nhap: tenDangNhap.value });
  } catch (err) {
    await client.query('ROLLBACK');
    if (err.code === '23505') return res.status(409).json({ message: 'Tên đăng nhập đã tồn tại' });
    throw err;
  } finally {
    client.release();
  }
}));

router.put('/:id', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const hoTen = normalizeText(req.body.ho_ten, 100, 'Họ tên', true);
  if (hoTen.error) return res.status(400).json({ message: hoTen.error });
  const chuyenMon = normalizeText(req.body.chuyen_mon, 100, 'Chuyên môn');
  if (chuyenMon.error) return res.status(400).json({ message: chuyenMon.error });
  const thuLao = normalizeMoney(req.body.thu_lao_moi_tiet);
  if (thuLao.error) return res.status(400).json({ message: thuLao.error });
  const email = normalizeText(req.body.email, 100, 'Email');
  if (email.error) return res.status(400).json({ message: email.error });

  const gvSets = ['"HoTen"=$1'];
  const gvParams = [hoTen.value];
  const addGv = (col, value) => { gvParams.push(value); gvSets.push(`"${col}"=$${gvParams.length}`); };
  if (chuyenMon.present) addGv('ChuyenMon', chuyenMon.value);
  if (thuLao.present) addGv('ThuLaoMoiTiet', thuLao.value);
  for (const [key, meta] of Object.entries(PROFILE_FIELDS)) {
    const v = normalizeText(req.body[key], meta.max, meta.label);
    if (v.error) return res.status(400).json({ message: v.error });
    if (v.present) addGv(meta.col, v.value);
  }
  gvParams.push(req.params.id);

  let trangThai;
  if (req.body.trang_thai !== undefined) {
    if (typeof req.body.trang_thai !== 'boolean') {
      return res.status(400).json({ message: 'Trạng thái tài khoản không hợp lệ' });
    }
    trangThai = req.body.trang_thai;
  }

  const client = await db.connect();
  try {
    await client.query('BEGIN');
    const gv = await client.query(`
      UPDATE "GiaoVien" SET ${gvSets.join(', ')}
      WHERE "GiaoVienId"=$${gvParams.length}
      RETURNING "GiaoVienId" AS id, "NguoiDungId" AS nguoi_dung_id,
                "HoTen" AS ho_ten, "ChuyenMon" AS chuyen_mon,
                "ThuLaoMoiTiet" AS thu_lao_moi_tiet, "TrinhDo" AS trinh_do,
                "BangCap" AS bang_cap, "CvUrl" AS cv_url,
                "LichLamViec" AS lich_lam_viec, "HopDong" AS hop_dong`, gvParams);
    if (!gv.rowCount) {
      await client.query('ROLLBACK');
      return res.status(404).json({ message: 'Không tìm thấy giáo viên' });
    }
    const ndSets = ['"HoTen"=$1'];
    const ndParams = [hoTen.value];
    if (email.present) { ndParams.push(email.value); ndSets.push(`"Email"=$${ndParams.length}`); }
    if (trangThai !== undefined) { ndParams.push(trangThai); ndSets.push(`"TrangThai"=$${ndParams.length}`); }
    ndParams.push(gv.rows[0].nguoi_dung_id);
    await client.query(
      `UPDATE "NguoiDung" SET ${ndSets.join(', ')} WHERE "NguoiDungId"=$${ndParams.length}`,
      ndParams
    );
    await client.query('COMMIT');
    res.json(gv.rows[0]);
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
}));

router.patch('/:id/mat-khau', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const mat_khau = req.body.mat_khau;
  if (!mat_khau || mat_khau.length < 6) {
    return res.status(400).json({ message: 'Mật khẩu phải có ít nhất 6 ký tự' });
  }
  const gv = await db.query('SELECT "NguoiDungId" FROM "GiaoVien" WHERE "GiaoVienId"=$1', [req.params.id]);
  if (!gv.rowCount) return res.status(404).json({ message: 'Không tìm thấy giáo viên' });
  const hash = await bcrypt.hash(mat_khau, 10);
  await db.query('UPDATE "NguoiDung" SET "MatKhau"=$1 WHERE "NguoiDungId"=$2', [hash, gv.rows[0].NguoiDungId]);
  res.json({ message: 'Đã đổi mật khẩu giáo viên' });
}));

router.get('/:id/lich-day', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  const r = await db.query(`
    SELECT l."LopHocId" AS lop_id, l."MaLop" AS ma_lop,
           k."Ten" AS ten_khoa_hoc, p."TenPhong" AS ten_phong,
           ll."ThuTrongTuan" - 1 AS thu_trong_tuan,
           ll."GioBatDau" AS gio_bat_dau, ll."GioKetThuc" AS gio_ket_thuc,
           l."KhaiGiang" AS khai_giang, l."BeGiang" AS be_giang
    FROM "LichLop" ll
    JOIN "LopHoc" l ON l."LopHocId" = ll."LopHocId"
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    JOIN "PhongHoc" p ON p."PhongHocId" = l."PhongId"
    WHERE l."GiaoVienId"=$1 AND l."TrangThai" <> 'HUY'
    ORDER BY ll."ThuTrongTuan", ll."GioBatDau"`, [req.params.id]);
  res.json(r.rows);
}));

router.get('/:id/thu-lao', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  const summary = await db.query(`
    SELECT "GiaoVienId" AS giao_vien_id, "HoTen" AS ho_ten,
           "SoBuoiDaLenLich"::int AS so_buoi, "SoTietDuKien"::int AS so_tiet,
           "ThuLaoMoiTiet" AS thu_lao_moi_tiet, "TongThuLaoDuKien" AS tong_thu_lao
    FROM public."BaoCaoThuLaoGiaoVien"()
    WHERE "GiaoVienId"=$1`, [req.params.id]);
  if (!summary.rowCount) return res.json({ message: 'Chưa có dữ liệu thù lao' });

  const chiTiet = await db.query(`
    SELECT l."LopHocId" AS lop_id, l."MaLop" AS ma_lop, l."TrangThai" AS trang_thai_lop,
           l."KhaiGiang" AS khai_giang, k."Ten" AS ten_khoa_hoc, m."Ten" AS ten_mon,
           gv."TrinhDo" AS trinh_do, l."HeSoKho" AS he_so_kho,
           COALESCE(dg."DonGiaMoiTiet", gv."ThuLaoMoiTiet") AS don_gia_moi_tiet,
           COUNT(bh."BuoiHocId")::int AS so_buoi,
           COALESCE(SUM(CEIL(EXTRACT(EPOCH FROM (ll."GioKetThuc" - ll."GioBatDau")) / 60.0 / 45)), 0)::int AS so_tiet,
           ROUND(COALESCE(SUM(
             CEIL(EXTRACT(EPOCH FROM (ll."GioKetThuc" - ll."GioBatDau")) / 60.0 / 45)
             * COALESCE(dg."DonGiaMoiTiet", gv."ThuLaoMoiTiet") * l."HeSoKho"
           ), 0), 2) AS tong_thu_lao
    FROM "LopHoc" l
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    JOIN "MonHoc" m ON m."MonHocId" = k."MonId"
    JOIN "GiaoVien" gv ON gv."GiaoVienId" = l."GiaoVienId"
    LEFT JOIN "DonGiaThuLao" dg ON dg."MonHocId" = k."MonId"
      AND dg."TrinhDo" = COALESCE(gv."TrinhDo", '')
    LEFT JOIN "BuoiHoc" bh ON bh."LopHocId" = l."LopHocId" AND bh."TrangThai" <> 'Huy'
    LEFT JOIN LATERAL (
      SELECT x."GioBatDau", x."GioKetThuc" FROM "LichLop" x
      WHERE x."LopHocId" = l."LopHocId"
        AND x."ThuTrongTuan" = EXTRACT(ISODOW FROM bh."Ngay")::int + 1
      ORDER BY x."GioBatDau" LIMIT 1
    ) ll ON bh."BuoiHocId" IS NOT NULL
    WHERE l."GiaoVienId"=$1 AND l."TrangThai" <> 'HUY'
    GROUP BY l."LopHocId", l."MaLop", l."TrangThai", l."KhaiGiang",
             k."Ten", m."Ten", gv."TrinhDo", l."HeSoKho", dg."DonGiaMoiTiet", gv."ThuLaoMoiTiet"
    ORDER BY l."KhaiGiang" DESC, l."MaLop"`, [req.params.id]);

  const donGia = await db.query(`
    SELECT dg."MonHocId" AS mon_id, m."Ten" AS ten_mon,
           dg."TrinhDo" AS trinh_do, dg."DonGiaMoiTiet" AS don_gia_moi_tiet
    FROM "DonGiaThuLao" dg
    JOIN "MonHoc" m ON m."MonHocId" = dg."MonHocId"
    WHERE dg."TrinhDo" = (SELECT "TrinhDo" FROM "GiaoVien" WHERE "GiaoVienId"=$1)
    ORDER BY m."Ten"`, [req.params.id]);

  res.json({
    ...summary.rows[0],
    chi_tiet_lop: chiTiet.rows,
    don_gia_theo_trinh_do: donGia.rows
  });
}));

router.delete('/:id', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  try {
    const r = await db.query('DELETE FROM "GiaoVien" WHERE "GiaoVienId"=$1', [req.params.id]);
    if (!r.rowCount) return res.status(404).json({ message: 'Không tìm thấy giáo viên' });
    res.json({ message: 'Đã xóa giáo viên' });
  } catch (err) {
    if (err.code === '23503') return res.status(409).json({ message: 'Không thể xóa vì giáo viên đang dạy lớp' });
    throw err;
  }
}));

module.exports = router;
