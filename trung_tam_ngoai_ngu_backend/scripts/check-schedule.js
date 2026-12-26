/**
 * Kiem tra cac quy tac nghiep vu tren du lieu mau:
 *  - Khong trung phong hoc (cung phong, cung thu, giao gio + khoang ngay).
 *  - Khong trung giao vien (cung GV, cung thu, giao gio + khoang ngay).
 *  - Si so ghi danh khong vuot SiSoToiDa.
 *  - Moi lop co buoi hoc va buoi hoc nam trong khoang khai giang - be giang.
 *  - Ma lop dung quy uoc <MA NGON NGU><BAC>-<STT>-<NAM KHAI GIANG> va dung nam khai giang.
 *
 * Chay: npm run check-schedule
 */
require('dotenv').config();
const db = require('../src/config/db');

const CLASS_CODE_SQL = `
  SELECT COUNT(*)::int AS n
  FROM "LopHoc" l
  WHERE l."MaLop" !~ '^(ENG|CN|JP|KR|FR|IT)([1-9][0-9]?)-(0[1-9]|[1-9][0-9])-([0-9]{4})$'
     OR split_part(l."MaLop", '-', 3) <> to_char(l."KhaiGiang", 'YYYY')
`;

const OVERLAP_FILTER = `
  la."TrangThai" <> 'HUY' AND lb."TrangThai" <> 'HUY'
  AND la."KhaiGiang" <= lb."BeGiang" AND lb."KhaiGiang" <= la."BeGiang"
`;

const ROOM_OVERLAP_SQL = `
  SELECT COUNT(*)::int AS n
  FROM "LichLop" a
  JOIN "LichLop" b
    ON a."LichLopId" < b."LichLopId"
   AND a."ThuTrongTuan" = b."ThuTrongTuan"
   AND a."GioBatDau" < b."GioKetThuc"
   AND b."GioBatDau" < a."GioKetThuc"
  JOIN "LopHoc" la ON la."LopHocId" = a."LopHocId"
  JOIN "LopHoc" lb ON lb."LopHocId" = b."LopHocId"
  WHERE la."PhongId" = lb."PhongId" AND ${OVERLAP_FILTER}
`;

const TEACHER_OVERLAP_SQL = `
  SELECT COUNT(*)::int AS n
  FROM "LichLop" a
  JOIN "LichLop" b
    ON a."LichLopId" < b."LichLopId"
   AND a."ThuTrongTuan" = b."ThuTrongTuan"
   AND a."GioBatDau" < b."GioKetThuc"
   AND b."GioBatDau" < a."GioKetThuc"
  JOIN "LopHoc" la ON la."LopHocId" = a."LopHocId"
  JOIN "LopHoc" lb ON lb."LopHocId" = b."LopHocId"
  WHERE la."GiaoVienId" = lb."GiaoVienId" AND ${OVERLAP_FILTER}
`;

const OVER_CAPACITY_SQL = `
  SELECT l."MaLop", l."SiSoToiDa", COUNT(g."GhiDanhId")::int AS si_so
  FROM "LopHoc" l
  LEFT JOIN "GhiDanh" g
    ON g."LopHocId" = l."LopHocId"
   AND g."TrangThai" IN ('DangHoc', 'BaoLuu')
  GROUP BY l."LopHocId", l."MaLop", l."SiSoToiDa"
  HAVING COUNT(g."GhiDanhId") > l."SiSoToiDa"
`;

const SESSION_RANGE_SQL = `
  SELECT COUNT(*)::int AS n
  FROM "BuoiHoc" b
  JOIN "LopHoc" l ON l."LopHocId" = b."LopHocId"
  WHERE b."Ngay" < l."KhaiGiang" OR b."Ngay" > l."BeGiang"
`;

const EMPTY_CLASS_SQL = `
  SELECT l."MaLop"
  FROM "LopHoc" l
  LEFT JOIN "BuoiHoc" b ON b."LopHocId" = l."LopHocId"
  GROUP BY l."LopHocId", l."MaLop"
  HAVING COUNT(b."BuoiHocId") = 0
`;

const SESSION_WEEKDAY_SQL = `
  SELECT COUNT(*)::int AS n
  FROM "BuoiHoc" b
  WHERE NOT EXISTS (
    SELECT 1 FROM "LichLop" ll
    WHERE ll."LopHocId" = b."LopHocId"
      AND ll."ThuTrongTuan" = EXTRACT(ISODOW FROM b."Ngay")::int + 1
  )
`;

const LAST_SESSION_MISMATCH_SQL = `
  SELECT COUNT(*)::int AS n
  FROM "LopHoc" l
  JOIN (SELECT "LopHocId", MAX("Ngay") AS ngay_cuoi FROM "BuoiHoc" GROUP BY "LopHocId") x
    ON x."LopHocId" = l."LopHocId"
  WHERE l."BeGiang" <> x.ngay_cuoi
`;

(async () => {
  console.log('=== Kiem tra lich hoc va si so ===');
  let failed = 0;

  const roomOverlap = await db.query(ROOM_OVERLAP_SQL);
  const roomCount = roomOverlap.rows[0].n;
  if (roomCount) failed++;
  console.log(`Trung phong hoc:        ${roomCount === 0 ? 'OK' : roomCount + ' cap loi'}`);

  const teacherOverlap = await db.query(TEACHER_OVERLAP_SQL);
  const teacherCount = teacherOverlap.rows[0].n;
  if (teacherCount) failed++;
  console.log(`Trung giao vien:        ${teacherCount === 0 ? 'OK' : teacherCount + ' cap loi'}`);

  const overCapacity = await db.query(OVER_CAPACITY_SQL);
  if (overCapacity.rowCount) failed++;
  console.log(`Lop vuot si so:         ${overCapacity.rowCount === 0 ? 'OK' : overCapacity.rowCount + ' lop'}`);
  for (const row of overCapacity.rows) {
    console.log(`  - ${row.MaLop}: ${row.si_so}/${row.SiSoToiDa} hoc vien`);
  }

  const sessionRange = await db.query(SESSION_RANGE_SQL);
  const rangeCount = sessionRange.rows[0].n;
  if (rangeCount) failed++;
  console.log(`Buoi hoc ngoai khoang:  ${rangeCount === 0 ? 'OK' : rangeCount + ' buoi'}`);

  const emptyClasses = await db.query(EMPTY_CLASS_SQL);
  if (emptyClasses.rowCount) failed++;
  console.log(`Lop khong co buoi hoc:  ${emptyClasses.rowCount === 0 ? 'OK' : emptyClasses.rowCount + ' lop'}`);
  for (const row of emptyClasses.rows) {
    console.log(`  - ${row.MaLop}`);
  }

  const sessionWeekday = await db.query(SESSION_WEEKDAY_SQL);
  const weekdayCount = sessionWeekday.rows[0].n;
  if (weekdayCount) failed++;
  console.log(`Buoi hoc sai thu:       ${weekdayCount === 0 ? 'OK' : weekdayCount + ' buoi'}`);

  const classCode = await db.query(CLASS_CODE_SQL);
  const classCodeCount = classCode.rows[0].n;
  if (classCodeCount) failed++;
  console.log(`Ma lop dung quy uoc:    ${classCodeCount === 0 ? 'OK' : classCodeCount + ' lop sai quy uoc'}`);

  const lastSession = await db.query(LAST_SESSION_MISMATCH_SQL);
  const lastCount = lastSession.rows[0].n;
  if (lastCount) failed++;
  console.log(`BeGiang != buoi cuoi:   ${lastCount === 0 ? 'OK' : lastCount + ' lop'}`);

  const summary = await db.query(`
    SELECT
      (SELECT COUNT(*)::int FROM "LopHoc") AS so_lop,
      (SELECT COUNT(*)::int FROM "LichLop") AS so_lich,
      (SELECT COUNT(*)::int FROM "BuoiHoc") AS so_buoi,
      (SELECT COUNT(*)::int FROM "GhiDanh") AS so_ghi_danh
  `);
  const s = summary.rows[0];
  console.log(`\nTong quan: ${s.so_lop} lop, ${s.so_lich} lich, ${s.so_buoi} buoi, ${s.so_ghi_danh} ghi danh`);

  await db.pool.end();

  if (failed) {
    console.error(`\nThat bai: ${failed} quy tac nghiep vu bi vi pham.`);
    process.exit(1);
  }
  console.log('Du lieu mau khong vi pham quy tac lich hoc / si so.');
})().catch(async (err) => {
  console.error('Kiem tra lich hoc that bai:', err.message);
  try {
    await db.pool.end();
  } catch (_) {
    // ignore
  }
  process.exit(1);
});
