const router = require('express').Router();
const db = require('../config/db');
const { authenticate, authorize } = require('../middleware/auth');
const asyncHandler = require('../utils/asyncHandler');
const {
  CLASS_CODE_HINT,
  CLASS_CODE_RULE,
  normalizeClassCode,
  parseClassCode,
  prefixForSubject
} = require('../utils/classCode');
const { findClassUpdateConflict } = require('../utils/scheduleConflict');
const { tuitionLockedSql, studyEligibleSql } = require('../utils/tuition');

const DATE_RE = /^\d{4}-\d{2}-\d{2}$/;

function isValidDateText(value) {
  if (!DATE_RE.test(String(value || ''))) return false;
  const d = new Date(`${value}T00:00:00Z`);
  return !Number.isNaN(d.getTime()) && d.toISOString().slice(0, 10) === value;
}

const CLASS_SELECT = `
  SELECT l."LopHocId" AS id, l."KhoaHocId" AS khoa_hoc_id,
         l."MaLop" AS ma_lop, l."GiaoVienId" AS giao_vien_id,
         l."PhongId" AS phong_id, l."SiSoToiDa" AS si_so_toi_da,
         l."KhaiGiang" AS khai_giang, l."BeGiang" AS be_giang,
         l."TrangThai" AS trang_thai, l."HeSoKho" AS he_so_kho,
         k."Ten" AS ten_khoa_hoc, k."HocPhi" AS hoc_phi, k."SoBuoi" AS so_buoi,
         m."Ten" AS ten_mon, g."HoTen" AS ten_giao_vien, p."TenPhong" AS ten_phong,
         COALESCE((
           SELECT json_agg(json_build_object(
             'id', ll."LichLopId",
             'thu_trong_tuan', ll."ThuTrongTuan" - 1,
             'gio_bat_dau', ll."GioBatDau",
             'gio_ket_thuc', ll."GioKetThuc"
           ) ORDER BY ll."ThuTrongTuan", ll."GioBatDau")
           FROM "LichLop" ll WHERE ll."LopHocId" = l."LopHocId"
         ), '[]'::json) AS lich,
         COUNT(gd."GhiDanhId") FILTER (WHERE gd."TrangThai" = 'DangHoc')::int AS so_hoc_vien,
         (l."SiSoToiDa" - COUNT(gd."GhiDanhId") FILTER (WHERE gd."TrangThai" = 'DangHoc'))::int AS con_cho
  FROM "LopHoc" l
  JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
  JOIN "MonHoc" m ON m."MonHocId" = k."MonId"
  JOIN "GiaoVien" g ON g."GiaoVienId" = l."GiaoVienId"
  JOIN "PhongHoc" p ON p."PhongHocId" = l."PhongId"
  LEFT JOIN "GhiDanh" gd ON gd."LopHocId" = l."LopHocId"`;

router.get('/', authenticate, asyncHandler(async (req, res) => {
  const { khoaHoc, conCho, giaoVien } = req.query;
  const params = [];
  const where = [];
  if (khoaHoc) { params.push(khoaHoc); where.push(`l."KhoaHocId"=$${params.length}`); }
  if (giaoVien) { params.push(giaoVien); where.push(`l."GiaoVienId"=$${params.length}`); }
  const whereSql = where.length ? `WHERE ${where.join(' AND ')}` : '';
  const r = await db.query(`
    ${CLASS_SELECT}
    ${whereSql}
    GROUP BY l."LopHocId", k."KhoaHocId", m."Ten", g."HoTen", p."TenPhong"
    ORDER BY l."KhaiGiang" DESC, l."MaLop"`, params);
  let rows = r.rows;
  if (conCho === 'true') rows = rows.filter(x => x.con_cho > 0);
  res.json(rows);
}));

router.get('/:id', authenticate, asyncHandler(async (req, res) => {
  const r = await db.query(`
    ${CLASS_SELECT}
    WHERE l."LopHocId"=$1
    GROUP BY l."LopHocId", k."KhoaHocId", m."Ten", g."HoTen", p."TenPhong"`, [req.params.id]);
  if (!r.rowCount) return res.status(404).json({ message: 'Không tìm thấy lớp học' });
  const lich = await db.query(`
    SELECT "LichLopId" AS id, "ThuTrongTuan" - 1 AS thu_trong_tuan,
           "GioBatDau" AS gio_bat_dau, "GioKetThuc" AS gio_ket_thuc
    FROM "LichLop" WHERE "LopHocId"=$1 ORDER BY "ThuTrongTuan", "GioBatDau"`, [req.params.id]);
  res.json({ ...r.rows[0], lich: lich.rows });
}));

router.get('/:id/hoc-vien', authenticate, authorize('ADMIN', 'GIAO_VIEN'), asyncHandler(async (req, res) => {
  const r = await db.query(`
    SELECT gd."GhiDanhId" AS ghi_danh_id, gd."NgayGhiDanh" AS ngay_ghi_danh,
           gd."TrangThai" AS trang_thai,
           hv."HocVienId" AS hoc_vien_id, hv."HoTen" AS ho_ten,
           hv."NgaySinh" AS ngay_sinh, hv."SoDienThoai" AS so_dien_thoai,
           nd."TenDangNhap" AS ten_dang_nhap,
           k."HocPhi" AS hoc_phi,
           COALESCE((SELECT SUM(pt."SoTien") FROM "PhieuThu" pt WHERE pt."GhiDanhId" = gd."GhiDanhId"), 0) AS da_dong,
           GREATEST(k."HocPhi" - COALESCE((SELECT SUM(pt."SoTien") FROM "PhieuThu" pt WHERE pt."GhiDanhId" = gd."GhiDanhId"), 0), 0) AS con_no,
           (COALESCE((SELECT SUM(pt."SoTien") FROM "PhieuThu" pt WHERE pt."GhiDanhId" = gd."GhiDanhId"), 0) >= k."HocPhi") AS da_dong_du,
           (${tuitionLockedSql('gd', 'k', 'l')}) AS bi_khoa_hoc_phi,
           (${studyEligibleSql('gd', 'k', 'l')}) AS du_dieu_kien_hoc
    FROM "GhiDanh" gd
    JOIN "HocVien" hv ON hv."HocVienId" = gd."HocVienId"
    JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
    JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
    LEFT JOIN "NguoiDung" nd ON nd."NguoiDungId" = hv."NguoiDungId"
    WHERE gd."LopHocId"=$1
    ORDER BY hv."HoTen"`, [req.params.id]);
  res.json(r.rows);
}));

function normalizeSlots(lich) {
  if (!Array.isArray(lich) || lich.length === 0) return null;
  const slots = [];
  for (const s of lich) {
    const thu = Number(s.thu_trong_tuan);
    if (!Number.isInteger(thu) || thu < 1 || thu > 7) return null;
    if (!s.gio_bat_dau || !s.gio_ket_thuc || s.gio_bat_dau >= s.gio_ket_thuc) return null;
    slots.push({ ...s, thu_trong_tuan: thu, db_thu: thu + 1 });
  }
  for (let i = 0; i < slots.length; i++) {
    for (let j = i + 1; j < slots.length; j++) {
      if (slots[i].db_thu === slots[j].db_thu &&
          slots[i].gio_bat_dau < slots[j].gio_ket_thuc &&
          slots[i].gio_ket_thuc > slots[j].gio_bat_dau) {
        return null;
      }
    }
  }
  return slots;
}

const TRANG_THAI_LOP = ['SAP_KHAI_GIANG', 'DANG_HOC', 'DA_KET_THUC', 'HUY'];

async function saveClass(req, res, isUpdate) {
  const { khoa_hoc_id, ma_lop, giao_vien_id, phong_id, si_so_toi_da,
          khai_giang, be_giang, lich, he_so_kho, trang_thai } = req.body;
  if (!khoa_hoc_id || !ma_lop || !giao_vien_id || !phong_id ||
      !si_so_toi_da || !khai_giang || !be_giang) {
    return res.status(400).json({ message: 'Thiếu thông tin lớp học' });
  }
  const maLop = normalizeClassCode(ma_lop);
  const parsedCode = parseClassCode(maLop);
  if (!parsedCode) {
    return res.status(400).json({
      message: `Mã lớp không đúng định dạng. Quy ước: ${CLASS_CODE_RULE}, ví dụ ${CLASS_CODE_HINT} (ENG: Tiếng Anh, CN: Tiếng Trung, JP: Tiếng Nhật, KR: Tiếng Hàn, FR: Tiếng Pháp, IT: Tin học).`
    });
  }
  const khoaHocId = Number(khoa_hoc_id);
  const giaoVienId = Number(giao_vien_id);
  const phongId = Number(phong_id);
  if (![khoaHocId, giaoVienId, phongId].every((x) => Number.isInteger(x) && x > 0)) {
    return res.status(400).json({ message: 'Khóa học, giáo viên hoặc phòng học không hợp lệ' });
  }
  const siSo = Number(si_so_toi_da);
  if (!Number.isInteger(siSo) || siSo <= 0) {
    return res.status(400).json({ message: 'Sĩ số tối đa phải là số nguyên dương' });
  }
  const khaiGiangText = String(khai_giang || '').trim();
  const beGiangText = String(be_giang || '').trim();
  if (!isValidDateText(khaiGiangText) || !isValidDateText(beGiangText)) {
    return res.status(400).json({ message: 'Ngày khai giảng / bế giảng phải theo định dạng YYYY-MM-DD và là ngày hợp lệ' });
  }
  if (beGiangText < khaiGiangText) return res.status(400).json({ message: 'Ngày bế giảng phải sau ngày khai giảng' });
  const rawHeSo = he_so_kho === undefined || he_so_kho === null || he_so_kho === '' ? 1 : Number(he_so_kho);
  if (!Number.isFinite(rawHeSo) || rawHeSo <= 0 || rawHeSo > 3) {
    return res.status(400).json({ message: 'Hệ số độ khó phải là số trong khoảng (0, 3]' });
  }
  const heSoKho = Math.round(rawHeSo * 100) / 100;
  const rawStatus = trang_thai === undefined || trang_thai === null || trang_thai === ''
    ? null : String(trang_thai).trim().toUpperCase();
  if (rawStatus && !TRANG_THAI_LOP.includes(rawStatus)) {
    return res.status(400).json({ message: 'Trạng thái lớp học không hợp lệ' });
  }
  const slots = normalizeSlots(lich);
  if (!slots) return res.status(400).json({ message: 'Lịch học không hợp lệ hoặc bị trùng khung giờ trong cùng buổi' });

  const client = await db.connect();
  try {
    await client.query('BEGIN');
    await client.query('SELECT pg_advisory_xact_lock($1)', [20261120]);
    const classId = isUpdate ? Number(req.params.id) : null;
    if (isUpdate) {
      const exists = await client.query('SELECT "LopHocId" FROM "LopHoc" WHERE "LopHocId"=$1 FOR UPDATE', [classId]);
      if (!exists.rowCount) {
        await client.query('ROLLBACK');
        return res.status(404).json({ message: 'Không tìm thấy lớp học' });
      }
    }

    // Ràng buộc mã lớp: đúng môn học (tiền tố), đúng bậc khóa học và đúng năm khai giảng.
    const courseRes = await client.query(
      `SELECT k."KhoaHocId", k."Ten" AS ten_khoa_hoc, k."TrinhDo", m."Ten" AS ten_mon,
              (SELECT COUNT(*)::int FROM "KhoaHoc" k2
               WHERE k2."MonId" = k."MonId" AND k2."KhoaHocId" <= k."KhoaHocId") AS bac
       FROM "KhoaHoc" k
       JOIN "MonHoc" m ON m."MonHocId" = k."MonId"
       WHERE k."KhoaHocId" = $1`,
      [khoaHocId]
    );
    if (!courseRes.rowCount) {
      await client.query('ROLLBACK');
      return res.status(400).json({ message: 'Khóa học không tồn tại' });
    }
    const course = courseRes.rows[0];
    const expectedPrefix = prefixForSubject(course.ten_mon);
    const yearKhaiGiang = Number(khaiGiangText.slice(0, 4));
    if (!expectedPrefix) {
      await client.query('ROLLBACK');
      return res.status(400).json({ message: `Môn học "${course.ten_mon}" chưa được cấu hình mã viết tắt cho mã lớp` });
    }
    const expectedExample = `${expectedPrefix}${course.bac}-01-${yearKhaiGiang}`;
    if (parsedCode.prefix !== expectedPrefix || parsedCode.level !== Number(course.bac)) {
      await client.query('ROLLBACK');
      return res.status(400).json({
        message: `Mã lớp không khớp khóa học "${course.ten_khoa_hoc}": phải bắt đầu bằng ${expectedPrefix}${course.bac}- (ví dụ ${expectedExample})`
      });
    }
    if (parsedCode.year !== yearKhaiGiang) {
      await client.query('ROLLBACK');
      return res.status(400).json({
        message: `Năm trong mã lớp (${parsedCode.year}) phải trùng năm khai giảng (${yearKhaiGiang}); ví dụ ${expectedExample}`
      });
    }

    // Khi sửa lịch/ngày của lớp đã có học viên: không cho tạo trùng lịch với lớp khác của học viên đó.
    if (isUpdate) {
      const studentConflict = await findClassUpdateConflict(client, classId, slots, khaiGiangText, beGiangText);
      if (studentConflict) {
        await client.query('ROLLBACK');
        return res.status(409).json({ message: studentConflict.message, conflict: studentConflict });
      }
    }

    for (const slot of slots) {
      const conflict = await client.query(`
        SELECT l."LopHocId", l."MaLop", g."HoTen" AS giao_vien, p."TenPhong" AS phong,
               ll."ThuTrongTuan", ll."GioBatDau", ll."GioKetThuc"
        FROM "LichLop" ll
        JOIN "LopHoc" l ON l."LopHocId" = ll."LopHocId"
        JOIN "GiaoVien" g ON g."GiaoVienId" = l."GiaoVienId"
        JOIN "PhongHoc" p ON p."PhongHocId" = l."PhongId"
        WHERE ll."ThuTrongTuan"=$1
          AND l."TrangThai" <> 'HUY'
          AND ($2::int = l."GiaoVienId" OR $3::int = l."PhongId")
          AND ll."GioBatDau" < $5::time
          AND ll."GioKetThuc" > $4::time
          AND l."KhaiGiang" <= $7::date
          AND l."BeGiang" >= $6::date
          AND ($8::int IS NULL OR l."LopHocId" <> $8)
        LIMIT 1`,
      [slot.db_thu, giaoVienId, phongId, slot.gio_bat_dau, slot.gio_ket_thuc,
        khaiGiangText, beGiangText, classId]);
      if (conflict.rowCount) {
        await client.query('ROLLBACK');
        return res.status(409).json({
          message: 'Lịch bị trùng giáo viên hoặc phòng học',
          conflict: conflict.rows[0]
        });
      }
    }

    let saved;
    if (isUpdate) {
      saved = await client.query(`
        UPDATE "LopHoc" SET "KhoaHocId"=$1, "MaLop"=$2, "GiaoVienId"=$3, "PhongId"=$4,
          "SiSoToiDa"=$5, "KhaiGiang"=$6, "BeGiang"=$7, "HeSoKho"=$8,
          "TrangThai"=COALESCE($9, "TrangThai")
        WHERE "LopHocId"=$10 RETURNING *`,
      [khoaHocId, maLop, giaoVienId, phongId, siSo, khaiGiangText, beGiangText,
        heSoKho, rawStatus, classId]);
      await client.query('DELETE FROM "LichLop" WHERE "LopHocId"=$1', [classId]);
    } else {
      saved = await client.query(`
        INSERT INTO "LopHoc"("KhoaHocId","MaLop","GiaoVienId","PhongId","SiSoToiDa","KhaiGiang","BeGiang","HeSoKho","TrangThai")
        VALUES($1,$2,$3,$4,$5,$6,$7,$8,COALESCE($9, 'SAP_KHAI_GIANG')) RETURNING *`,
      [khoaHocId, maLop, giaoVienId, phongId, siSo, khaiGiangText, beGiangText,
        heSoKho, rawStatus]);
    }

    const id = saved.rows[0].LopHocId;
    for (const slot of slots) {
      await client.query(`
        INSERT INTO "LichLop"("LopHocId","ThuTrongTuan","GioBatDau","GioKetThuc")
        VALUES($1,$2,$3,$4)`, [id, slot.db_thu, slot.gio_bat_dau, slot.gio_ket_thuc]);
    }
    await client.query('COMMIT');
    return res.status(isUpdate ? 200 : 201).json({ message: 'Lưu lớp học thành công', data: { id } });
  } catch (err) {
    await client.query('ROLLBACK');
    if (err.code === '23505') return res.status(409).json({ message: 'Mã lớp đã tồn tại' });
    if (err.code === '23503' || /violates foreign key constraint/i.test(err.message || '')) {
      return res.status(400).json({ message: 'Khóa học, giáo viên hoặc phòng học không tồn tại' });
    }
    if (err.code === '23514' || /violates check constraint/i.test(err.message || '')) {
      return res.status(400).json({ message: 'Dữ liệu lớp học không hợp lệ' });
    }
    throw err;
  } finally {
    client.release();
  }
}

router.post('/', authenticate, authorize('ADMIN'), asyncHandler((req, res) => saveClass(req, res, false)));
router.put('/:id', authenticate, authorize('ADMIN'), asyncHandler((req, res) => saveClass(req, res, true)));

router.delete('/:id', authenticate, authorize('ADMIN'), asyncHandler(async (req, res) => {
  const client = await db.connect();
  try {
    await client.query('BEGIN');
    const exists = await client.query('SELECT "LopHocId" FROM "LopHoc" WHERE "LopHocId"=$1 FOR UPDATE', [req.params.id]);
    if (!exists.rowCount) {
      await client.query('ROLLBACK');
      return res.status(404).json({ message: 'Không tìm thấy lớp học' });
    }
    // Lịch học là dữ liệu con trực tiếp; xóa trước rồi mới xóa lớp.
    // Nếu còn ghi danh/buổi học/điểm, khóa ngoại sẽ chặn và transaction rollback.
    await client.query('DELETE FROM "LichLop" WHERE "LopHocId"=$1', [req.params.id]);
    await client.query('DELETE FROM "LopHoc" WHERE "LopHocId"=$1', [req.params.id]);
    await client.query('COMMIT');
    res.json({ message: 'Đã xóa lớp học' });
  } catch (err) {
    await client.query('ROLLBACK');
    if (err.code === '23503' || /violates foreign key constraint/i.test(err.message || '')) {
      return res.status(409).json({ message: 'Không thể xóa vì lớp đang có học viên hoặc buổi học' });
    }
    throw err;
  } finally {
    client.release();
  }
}));

module.exports = router;
