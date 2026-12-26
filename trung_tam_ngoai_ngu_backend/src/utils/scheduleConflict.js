/**
 * Kiểm tra trùng lịch học của học viên:
 * - findEnrollmentConflict: học viên đăng ký / được ghi danh vào lớp `lopId` có trùng
 *   thứ + giờ + khoảng ngày với lớp đang học (DangHoc/BaoLuu) nào không.
 * - findClassUpdateConflict: ADMIN đổi lịch/ngày của lớp đã có học viên có làm trùng
 *   lịch với lớp khác của học viên đó không.
 * Quy ước: LichLop.ThuTrongTuan lưu 2..8 (2 = Thứ Hai ... 8 = Chủ Nhật).
 */
const DB_DAY_NAMES = ['Thứ Hai', 'Thứ Ba', 'Thứ Tư', 'Thứ Năm', 'Thứ Sáu', 'Thứ Bảy', 'Chủ Nhật'];

function dbDayLabel(dbThu) {
  return DB_DAY_NAMES[Number(dbThu) - 2] || `Thứ ${Number(dbThu) - 1}`;
}

function hm(value) {
  return String(value || '').slice(0, 5);
}

function formatEnrollmentConflict(c) {
  return `Trùng lịch học với lớp ${c.ma_lop} (${c.ten_khoa_hoc}): ${dbDayLabel(c.db_thu)} ${hm(c.gio_bat_dau)}–${hm(c.gio_ket_thuc)}. Vui lòng chọn lớp khác hoặc hủy lớp bị trùng lịch.`;
}

async function findEnrollmentConflict(client, hocVienId, lopId) {
  // Lớp mới: dùng thời gian thực của buổi đầu/cuối (nếu đã có lịch sinh buổi), nếu chưa có thì KhaiGiang/BeGiang.
  const r = await client.query(`
    SELECT lo."MaLop" AS ma_lop, k2."Ten" AS ten_khoa_hoc,
           llo."ThuTrongTuan" AS db_thu,
           llo."GioBatDau" AS gio_bat_dau, llo."GioKetThuc" AS gio_ket_thuc
    FROM "GhiDanh" gd
    JOIN "LopHoc" lo ON lo."LopHocId" = gd."LopHocId"
    JOIN "KhoaHoc" k2 ON k2."KhoaHocId" = lo."KhoaHocId"
    JOIN "LichLop" llo ON llo."LopHocId" = lo."LopHocId"
    JOIN "LichLop" lln ON lln."LopHocId" = $2
      AND lln."ThuTrongTuan" = llo."ThuTrongTuan"
      AND lln."GioBatDau" < llo."GioKetThuc"
      AND lln."GioKetThuc" > llo."GioBatDau"
    JOIN "LopHoc" ln ON ln."LopHocId" = $2
    WHERE gd."HocVienId" = $1
      AND gd."TrangThai" IN ('DangHoc', 'BaoLuu')
      AND lo."TrangThai" NOT IN ('HUY', 'DA_KET_THUC')
      AND lo."LopHocId" <> $2
      AND lo."KhaiGiang" <= COALESCE((
        SELECT MAX(b."Ngay" + llx."GioKetThuc")
        FROM "BuoiHoc" b
        JOIN "LichLop" llx ON llx."LopHocId" = b."LopHocId"
          AND llx."ThuTrongTuan" = EXTRACT(ISODOW FROM b."Ngay")::int + 1
        WHERE b."LopHocId" = ln."LopHocId" AND b."TrangThai" <> 'Huy'
      ), ln."BeGiang"::timestamp)::date
      AND lo."BeGiang" >= COALESCE((
        SELECT MIN(b."Ngay")
        FROM "BuoiHoc" b
        WHERE b."LopHocId" = ln."LopHocId" AND b."TrangThai" <> 'Huy'
      ), ln."KhaiGiang")
    ORDER BY lo."KhaiGiang", lo."MaLop", llo."ThuTrongTuan", llo."GioBatDau"
    LIMIT 1
  `, [hocVienId, lopId]);
  if (!r.rowCount) return null;
  const c = r.rows[0];
  const conflict = {
    ma_lop: c.ma_lop,
    ten_khoa_hoc: c.ten_khoa_hoc,
    db_thu: Number(c.db_thu),
    thu_trong_tuan: Number(c.db_thu) - 1,
    gio_bat_dau: hm(c.gio_bat_dau),
    gio_ket_thuc: hm(c.gio_ket_thuc)
  };
  return { ...conflict, message: formatEnrollmentConflict(conflict) };
}

async function findClassUpdateConflict(client, lopId, slots, khaiGiang, beGiang) {
  const enrolled = await client.query(
    `SELECT gd."HocVienId"
     FROM "GhiDanh" gd
     WHERE gd."LopHocId" = $1 AND gd."TrangThai" IN ('DangHoc', 'BaoLuu')`,
    [lopId]
  );
  if (!enrolled.rowCount) return null;
  const ids = enrolled.rows.map((r) => Number(r.HocVienId)).filter((x) => Number.isInteger(x));
  if (!ids.length) return null;

  const idPlaceholders = ids.map((_, i) => `$${i + 4}`).join(', ');
  const others = await client.query(
    `SELECT gd."HocVienId" AS hoc_vien_id, hv."HoTen" AS ho_ten,
            l."MaLop" AS ma_lop, k."Ten" AS ten_khoa_hoc,
            ll."ThuTrongTuan" AS db_thu,
            ll."GioBatDau" AS gio_bat_dau, ll."GioKetThuc" AS gio_ket_thuc
     FROM "GhiDanh" gd
     JOIN "HocVien" hv ON hv."HocVienId" = gd."HocVienId"
     JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
     JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
     JOIN "LichLop" ll ON ll."LopHocId" = l."LopHocId"
     WHERE gd."HocVienId" IN (${idPlaceholders})
       AND gd."TrangThai" IN ('DangHoc', 'BaoLuu')
       AND l."TrangThai" NOT IN ('HUY', 'DA_KET_THUC')
       AND l."LopHocId" <> $1
       AND l."KhaiGiang" <= $3::date
       AND l."BeGiang" >= $2::date
     ORDER BY hv."HoTen", l."MaLop", ll."ThuTrongTuan", ll."GioBatDau"`,
    [lopId, khaiGiang, beGiang, ...ids]
  );
  if (!others.rowCount) return null;

  for (const row of others.rows) {
    for (const slot of slots) {
      if (Number(slot.db_thu) !== Number(row.db_thu)) continue;
      const newStart = hm(slot.gio_bat_dau);
      const newEnd = hm(slot.gio_ket_thuc);
      const oldStart = hm(row.gio_bat_dau);
      const oldEnd = hm(row.gio_ket_thuc);
      if (newStart < oldEnd && newEnd > oldStart) {
        const dbThu = Number(row.db_thu);
        const conflict = {
          hoc_vien_id: Number(row.hoc_vien_id),
          ho_ten: row.ho_ten,
          ma_lop: row.ma_lop,
          ten_khoa_hoc: row.ten_khoa_hoc,
          db_thu: dbThu,
          thu_trong_tuan: dbThu - 1,
          gio_bat_dau: oldStart,
          gio_ket_thuc: oldEnd
        };
        return {
          ...conflict,
          message: `Không thể lưu lịch: học viên ${row.ho_ten} sẽ trùng lịch với lớp ${row.ma_lop} (${row.ten_khoa_hoc}) vào ${dbDayLabel(dbThu)} ${oldStart}–${oldEnd}. Vui lòng chọn khung giờ khác.`
        };
      }
    }
  }
  return null;
}

module.exports = {
  dbDayLabel,
  findEnrollmentConflict,
  findClassUpdateConflict
};
