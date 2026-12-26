/**
 * Kiem tra bo du lieu mau trong database/seed.sql (so luong toi thieu +
 * nhat quan nghiep vu / thoi gian theo gio Viet Nam).
 * Chay voi PGlite demo:
 *   $env:USE_PGLITE="true"; npm run check-seed
 * Hoac voi PostgreSQL that:
 *   npm run check-seed
 */
require('dotenv').config();
const db = require('../src/config/db');

// So luong toi thieu theo yeu cau de bai (du lieu phu thuoc thoi diem seed
// nen cac bang diem danh / diem / bai lam chi dat nguong toi thieu an toan).
const EXPECTED = {
  NguoiDung: 262,
  MonHoc: 6,
  KhoaHoc: 6,
  PhongHoc: 8,
  GiaoVien: 10,
  HocVien: 250,
  LopHoc: 20,
  LichLop: 40,
  GhiDanh: 250,
  BuoiHoc: 400,
  DiemDanh: 1500,
  DauDiem: 18,
  Diem: 200,
  PhieuThu: 230,
  ThongBaoLop: 50,
  TaiLieu: 80,
  BaiTap: 80,
  BaiLam: 200,
  TinTuc: 8,
  YeuCauHoTro: 6,
  ThongBaoDaDoc: 100,
  DonGiaThuLao: 12,
  YeuCauHuyDangKy: 2
};

const VN_NOW = `(CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh')`;
const VN_TODAY = `((${VN_NOW})::date)`;

// Moi muc: [ten kiem tra, SQL tra ve 1 dong gom cot n (so vi pham / so luong)]
const CONSISTENCY_CHECKS = [
  [
    'Diem danh chi cho buoi da hoc xong',
    `SELECT COUNT(*)::int AS n
     FROM "DiemDanh" dd
     JOIN "BuoiHoc" b ON b."BuoiHocId" = dd."BuoiHocId"
     WHERE b."TrangThai" <> 'DaHoanThanh'`
  ],
  [
    'Diem danh chi cho ghi danh hop le, sau ngay ghi danh',
    `SELECT COUNT(*)::int AS n
     FROM "DiemDanh" dd
     JOIN "BuoiHoc" b ON b."BuoiHocId" = dd."BuoiHocId"
     JOIN "GhiDanh" gd ON gd."LopHocId" = b."LopHocId" AND gd."HocVienId" = dd."HocVienId"
     WHERE gd."TrangThai" NOT IN ('DangHoc', 'HoanThanh')
        OR b."Ngay" < gd."NgayGhiDanh"`
  ],
  [
    'Buoi hoc DaHoanThanh da qua gio ket thuc (gio VN)',
    `SELECT COUNT(*)::int AS n
     FROM "BuoiHoc" b
     JOIN "LichLop" ll ON ll."LopHocId" = b."LopHocId"
       AND ll."ThuTrongTuan" = EXTRACT(ISODOW FROM b."Ngay")::int + 1
     WHERE b."TrangThai" = 'DaHoanThanh'
       AND (b."Ngay" + ll."GioKetThuc") > ${VN_NOW}`
  ],
  [
    'Buoi hoc DaLenLich chua qua gio ket thuc (gio VN)',
    `SELECT COUNT(*)::int AS n
     FROM "BuoiHoc" b
     JOIN "LichLop" ll ON ll."LopHocId" = b."LopHocId"
       AND ll."ThuTrongTuan" = EXTRACT(ISODOW FROM b."Ngay")::int + 1
     WHERE b."TrangThai" = 'DaLenLich'
       AND (b."Ngay" + ll."GioKetThuc") <= ${VN_NOW}`
  ],
  [
    'LopHoc.BeGiang = ngay buoi hoc cuoi cung',
    `SELECT COUNT(*)::int AS n
     FROM "LopHoc" l
     JOIN (SELECT "LopHocId", MAX("Ngay") AS ngay_cuoi FROM "BuoiHoc" GROUP BY "LopHocId") x
       ON x."LopHocId" = l."LopHocId"
     WHERE l."BeGiang" <> x.ngay_cuoi`
  ],
  [
    'LopHoc.TrangThai khop thoi diem khai giang / ket thuc (gio VN)',
    `SELECT COUNT(*)::int AS n
     FROM (
       SELECT l."TrangThai",
              CASE
                WHEN MIN(CASE WHEN b."TrangThai" <> 'Huy' THEN (b."Ngay" + ll."GioBatDau") END) > ${VN_NOW}
                  THEN 'SAP_KHAI_GIANG'
                WHEN MAX(CASE WHEN b."TrangThai" <> 'Huy' THEN (b."Ngay" + ll."GioKetThuc") END) <= ${VN_NOW}
                  THEN 'DA_KET_THUC'
                ELSE 'DANG_HOC'
              END AS mong_doi
       FROM "LopHoc" l
       JOIN "BuoiHoc" b ON b."LopHocId" = l."LopHocId"
       JOIN "LichLop" ll ON ll."LopHocId" = b."LopHocId"
         AND ll."ThuTrongTuan" = EXTRACT(ISODOW FROM b."Ngay")::int + 1
       GROUP BY l."LopHocId", l."TrangThai"
     ) t
     WHERE t."TrangThai" <> t.mong_doi`
  ],
  [
    'GhiDanh co ngay ghi danh khong o tuong lai',
    `SELECT COUNT(*)::int AS n FROM "GhiDanh" WHERE "NgayGhiDanh" > ${VN_TODAY}`
  ],
  [
    'GhiDanh.TrangThai khop LopHoc.TrangThai',
    `SELECT COUNT(*)::int AS n
     FROM "GhiDanh" gd
     JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
     WHERE (gd."TrangThai" = 'HoanThanh' AND l."TrangThai" <> 'DA_KET_THUC')
        OR (gd."TrangThai" = 'DangHoc' AND l."TrangThai" = 'DA_KET_THUC')`
  ],
  [
    'Diem Cuoi ky chi co o lop da ket thuc',
    `SELECT COUNT(*)::int AS n
     FROM "Diem" d
     JOIN "DauDiem" dd ON dd."DauDiemId" = d."DauDiemId"
     JOIN "LopHoc" l ON l."LopHocId" = d."LopHocId"
     WHERE dd."Ten" = 'Cuối kỳ' AND l."TrangThai" <> 'DA_KET_THUC'`
  ],
  [
    'Diem Chuyen can / Giua ky chi nhap sau buoi 10 + 3 ngay',
    `SELECT COUNT(*)::int AS n
     FROM "Diem" d
     JOIN "DauDiem" dd ON dd."DauDiemId" = d."DauDiemId"
     LEFT JOIN (
       SELECT "LopHocId", MAX("Ngay") FILTER (WHERE "SoThuTu" = 10) AS ngay_buoi_10
       FROM "BuoiHoc" GROUP BY "LopHocId"
     ) bh ON bh."LopHocId" = d."LopHocId"
     WHERE dd."Ten" IN ('Chuyên cần', 'Giữa kỳ')
       AND (bh.ngay_buoi_10 IS NULL OR (bh.ngay_buoi_10 + 3) > ${VN_TODAY})`
  ],
  [
    'Phieu thu khong o tuong lai va khong truoc ngay ghi danh',
    `SELECT COUNT(*)::int AS n
     FROM "PhieuThu" pt
     JOIN "GhiDanh" gd ON gd."GhiDanhId" = pt."GhiDanhId"
     WHERE pt."ThoiDiem" > ${VN_NOW}
        OR pt."ThoiDiem" < gd."NgayGhiDanh"::timestamp`
  ],
  [
    'Hoc vien lop da/ dang hoc (DANG_HOC, DA_KET_THUC) da hoan tat hoc phi (du dieu kien hoc)',
    `SELECT COUNT(*)::int AS n
     FROM "GhiDanh" gd
     JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
     JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
     WHERE gd."TrangThai" IN ('DangHoc', 'HoanThanh')
       AND l."TrangThai" IN ('DANG_HOC', 'DA_KET_THUC')
       AND COALESCE((SELECT SUM(pt."SoTien") FROM "PhieuThu" pt WHERE pt."GhiDanhId" = gd."GhiDanhId"), 0) < k."HocPhi"`
  ],
  [
    'Phieu thu chi cho ghi danh hop le va khong vuot hoc phi',
    `SELECT COUNT(*)::int AS n
     FROM (
       SELECT pt."GhiDanhId", SUM(pt."SoTien") AS da_dong
       FROM "PhieuThu" pt
       GROUP BY pt."GhiDanhId"
     ) p
     JOIN "GhiDanh" gd ON gd."GhiDanhId" = p."GhiDanhId"
     JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
     JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
     WHERE gd."TrangThai" NOT IN ('DangHoc', 'HoanThanh')
        OR p.da_dong > k."HocPhi"`
  ],
  [
    'Yeu cau huy dang ky hop le, khong o tuong lai',
    `SELECT COUNT(*)::int AS n
     FROM "YeuCauHuyDangKy" y
     JOIN "HocVien" hv ON hv."HocVienId" = y."HocVienId"
     JOIN "LopHoc" l ON l."LopHocId" = y."LopHocId"
     WHERE length(trim(y."LyDo")) = 0
        OR y."TrangThai" NOT IN ('ChoDuyet', 'DaDuyet', 'TuChoi')
        OR y."HoanHocPhi" < 0
        OR y."NgayTao" > ${VN_NOW}
        OR (y."NgayXuLy" IS NOT NULL AND (y."NgayXuLy" > ${VN_NOW} OR y."NgayXuLy" < y."NgayTao"))
        OR (y."TrangThai" = 'ChoDuyet' AND (y."NgayXuLy" IS NOT NULL OR y."PhanHoi" IS NOT NULL))
        OR (y."TrangThai" <> 'ChoDuyet' AND y."NgayXuLy" IS NULL)`
  ],
  [
    'Moi ghi danh co toi da 1 yeu cau huy dang cho duyet',
    `SELECT COUNT(*)::int AS n
     FROM (
       SELECT "GhiDanhId" FROM "YeuCauHuyDangKy"
       WHERE "TrangThai" = 'ChoDuyet'
       GROUP BY "GhiDanhId" HAVING COUNT(*) > 1
     ) x`
  ],
  [
    'Ma lop theo quy uoc <MA NGON NGU><BAC>-<STT>-<NAM KHAI GIANG> (vd ENG1-01-2026, CN1-01-2026)',
    `SELECT COUNT(*)::int AS n
     FROM "LopHoc" l
     JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
     JOIN "MonHoc" m ON m."MonHocId" = k."MonId"
     WHERE l."MaLop" !~ '^(ENG|CN|JP|KR|FR|IT)([1-9][0-9]?)-(0[1-9]|[1-9][0-9])-([0-9]{4})$'
        OR NOT (
          (m."Ten" = 'Tiếng Anh' AND split_part(l."MaLop", '-', 1) ~ '^ENG[0-9]+$') OR
          (m."Ten" = 'Tin học' AND split_part(l."MaLop", '-', 1) ~ '^IT[0-9]+$') OR
          (m."Ten" = 'Tiếng Nhật' AND split_part(l."MaLop", '-', 1) ~ '^JP[0-9]+$') OR
          (m."Ten" = 'Tiếng Hàn' AND split_part(l."MaLop", '-', 1) ~ '^KR[0-9]+$') OR
          (m."Ten" = 'Tiếng Trung' AND split_part(l."MaLop", '-', 1) ~ '^CN[0-9]+$') OR
          (m."Ten" = 'Tiếng Pháp' AND split_part(l."MaLop", '-', 1) ~ '^FR[0-9]+$')
        )
        OR substring(split_part(l."MaLop", '-', 1) from '[0-9]+$')::int <>
           (SELECT COUNT(*)::int FROM "KhoaHoc" k2 WHERE k2."MonId" = k."MonId" AND k2."KhoaHocId" <= k."KhoaHocId")
        OR split_part(l."MaLop", '-', 3) <> to_char(l."KhaiGiang", 'YYYY')`
  ],
  [
    'Ma lop du 20 lop, khong trung, du 6 ngon ngu (ENG 4, IT 4, JP/KR/CN/FR moi ngon ngu 3)',
    `SELECT CASE WHEN COUNT(*) = 20 AND COUNT(DISTINCT "MaLop") = 20
        AND COUNT(*) FILTER (WHERE "MaLop" LIKE 'ENG1-%-%') = 4
        AND COUNT(*) FILTER (WHERE "MaLop" LIKE 'IT1-%-%') = 4
        AND COUNT(*) FILTER (WHERE "MaLop" LIKE 'JP1-%-%') = 3
        AND COUNT(*) FILTER (WHERE "MaLop" LIKE 'KR1-%-%') = 3
        AND COUNT(*) FILTER (WHERE "MaLop" LIKE 'CN1-%-%') = 3
        AND COUNT(*) FILTER (WHERE "MaLop" LIKE 'FR1-%-%') = 3
      THEN 0 ELSE 1 END AS n
     FROM "LopHoc"`
  ],
  [
    'Khong co hoc vien nao dang hoc / bao luu 2 lop trung thu + gio + khoang ngay',
    `SELECT COUNT(*)::int AS n
     FROM "GhiDanh" a
     JOIN "GhiDanh" b ON a."HocVienId" = b."HocVienId" AND a."GhiDanhId" < b."GhiDanhId"
     JOIN "LopHoc" la ON la."LopHocId" = a."LopHocId"
     JOIN "LopHoc" lb ON lb."LopHocId" = b."LopHocId"
     WHERE a."TrangThai" IN ('DangHoc', 'BaoLuu')
       AND b."TrangThai" IN ('DangHoc', 'BaoLuu')
       AND la."TrangThai" NOT IN ('HUY', 'DA_KET_THUC')
       AND lb."TrangThai" NOT IN ('HUY', 'DA_KET_THUC')
       AND la."KhaiGiang" <= lb."BeGiang"
       AND lb."KhaiGiang" <= la."BeGiang"
       AND EXISTS (
         SELECT 1 FROM "LichLop" lla
         JOIN "LichLop" llb ON llb."LopHocId" = lb."LopHocId"
           AND llb."ThuTrongTuan" = lla."ThuTrongTuan"
           AND lla."GioBatDau" < llb."GioKetThuc"
           AND lla."GioKetThuc" > llb."GioBatDau"
         WHERE lla."LopHocId" = la."LopHocId"
       )`
  ],
  [
    'ThongBaoDaDoc chi cua thong bao hop le, khong o tuong lai',
    `SELECT COUNT(*)::int AS n
     FROM "ThongBaoDaDoc" tbd
     JOIN "ThongBaoLop" t ON t."ThongBaoId" = tbd."ThongBaoId"
     WHERE tbd."ThoiDiemDoc" > ${VN_NOW}
        OR tbd."ThoiDiemDoc" < t."DangLuc"
        OR NOT EXISTS (
          SELECT 1 FROM "GhiDanh" gd
          JOIN "HocVien" hv ON hv."HocVienId" = gd."HocVienId"
          WHERE gd."LopHocId" = t."LopHocId"
            AND gd."TrangThai" IN ('DangHoc', 'HoanThanh')
            AND (hv."NguoiDungId" = tbd."NguoiDungId" OR hv."PhuHuynhNguoiDungId" = tbd."NguoiDungId")
        )`
  ],
  [
    'Thong bao lop / tai lieu / tin tuc khong o tuong lai',
    `SELECT (
       (SELECT COUNT(*) FROM "ThongBaoLop" WHERE "DangLuc" > ${VN_NOW}) +
       (SELECT COUNT(*) FROM "TaiLieu" WHERE "NgayDang" > ${VN_NOW}) +
       (SELECT COUNT(*) FROM "TinTuc" WHERE "NgayDang" > ${VN_NOW})
     )::int AS n`
  ],
  [
    'Bai tap: NgayTao <= now, NgayTao <= HanNop, TrangThai khop HanNop',
    `SELECT COUNT(*)::int AS n
     FROM "BaiTap"
     WHERE "NgayTao" > ${VN_NOW}
        OR "NgayTao" > "HanNop"
        OR ("TrangThai" = 'DangMo' AND "HanNop" <= ${VN_NOW})
        OR ("TrangThai" = 'DaDong' AND "HanNop" > ${VN_NOW})`
  ],
  [
    'Bai lam chi nop cho bai da het han, dung khoang thoi gian',
    `SELECT COUNT(*)::int AS n
     FROM "BaiLam" bl
     JOIN "BaiTap" bt ON bt."BaiTapId" = bl."BaiTapId"
     WHERE bt."HanNop" >= ${VN_NOW}
        OR bl."NgayNop" > ${VN_NOW}
        OR bl."NgayNop" < bt."NgayTao"
        OR bl."NgayNop" > bt."HanNop"
        OR NOT EXISTS (
          SELECT 1 FROM "GhiDanh" gd
          WHERE gd."LopHocId" = bt."LopHocId"
            AND gd."HocVienId" = bl."HocVienId"
            AND gd."TrangThai" IN ('DangHoc', 'HoanThanh')
            AND gd."NgayGhiDanh" <= bt."HanNop"::date
        )`
  ],
  [
    'Yeu cau ho tro: NgayTao <= NgayCapNhat <= now',
    `SELECT COUNT(*)::int AS n
     FROM "YeuCauHoTro"
     WHERE "NgayTao" > ${VN_NOW}
        OR "NgayCapNhat" > ${VN_NOW}
        OR "NgayCapNhat" < "NgayTao"`
  ],
  [
    'He so kho lop hoc trong khoang (0, 3]',
    `SELECT COUNT(*)::int AS n
     FROM "LopHoc"
     WHERE "HeSoKho" IS NULL OR "HeSoKho" <= 0 OR "HeSoKho" > 3`
  ],
  [
    'Don gia thu lao: mon hoc ton tai, trinh do hop le, don gia > 0',
    `SELECT COUNT(*)::int AS n
     FROM "DonGiaThuLao" dg
     LEFT JOIN "MonHoc" m ON m."MonHocId" = dg."MonHocId"
     WHERE m."MonHocId" IS NULL
        OR length(trim(dg."TrinhDo")) = 0
        OR dg."DonGiaMoiTiet" <= 0`
  ],
  [
    'Giao vien co ho so trinh do khop don gia thu lao cua mon dang day',
    `SELECT COUNT(*)::int AS n
     FROM "GiaoVien" gv
     WHERE gv."TrinhDo" IS NULL
        OR length(trim(gv."TrinhDo")) = 0
        OR gv."BangCap" IS NULL OR length(trim(gv."BangCap")) = 0
        OR gv."LichLamViec" IS NULL OR length(trim(gv."LichLamViec")) = 0
        OR gv."HopDong" IS NULL OR length(trim(gv."HopDong")) = 0
        OR NOT EXISTS (
          SELECT 1 FROM "LopHoc" l
          JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
          JOIN "DonGiaThuLao" dg ON dg."MonHocId" = k."MonId" AND dg."TrinhDo" = gv."TrinhDo"
          WHERE l."GiaoVienId" = gv."GiaoVienId"
        )`
  ],
  [
    'Bao cao thu lao: so buoi len lich khop so buoi khong huy',
    `SELECT COUNT(*)::int AS n
     FROM public."BaoCaoThuLaoGiaoVien"() bc
     JOIN "GiaoVien" gv ON gv."GiaoVienId" = bc."GiaoVienId"
     LEFT JOIN (
       SELECT l."GiaoVienId", COUNT(b."BuoiHocId") AS so_buoi
       FROM "LopHoc" l
       JOIN "BuoiHoc" b ON b."LopHocId" = l."LopHocId"
       WHERE l."TrangThai" <> 'HUY' AND b."TrangThai" <> 'Huy'
       GROUP BY l."GiaoVienId"
     ) x ON x."GiaoVienId" = gv."GiaoVienId"
     WHERE bc."SoBuoiDaLenLich" <> COALESCE(x.so_buoi, 0)`
  ]
];

(async () => {
  let failed = 0;
  console.log('=== Kiem tra so luong du lieu mau ===');
  console.log('Bang'.padEnd(16) + 'Thuc te'.padStart(10) + 'Toi thieu'.padStart(12) + '  Ket qua');

  for (const [table, minimum] of Object.entries(EXPECTED)) {
    const result = await db.query(`SELECT COUNT(*)::int AS n FROM "${table}"`);
    const actual = result.rows[0].n;
    const ok = actual >= minimum;
    if (!ok) failed++;
    console.log(
      table.padEnd(16) +
      String(actual).padStart(10) +
      String(minimum).padStart(12) +
      (ok ? '  OK' : '  THIEU')
    );
  }

  console.log('\n=== Kiem tra nghiep vu / thoi gian (gio Viet Nam) ===');

  const checkValue = async (label, sql) => {
    const result = await db.query(sql);
    const value = Object.values(result.rows[0])[0];
    const ok = value === 0;
    if (!ok) failed++;
    console.log(`${label.padEnd(58)}: ${value} ${ok ? 'OK' : 'LOI'}`);
    return value;
  };

  const attendance = await db.query(`SELECT COUNT(DISTINCT "TrangThai")::int AS n FROM "DiemDanh"`);
  const attendanceOk = attendance.rows[0].n >= 4;
  if (!attendanceOk) failed++;
  console.log(`${'Du 4 trang thai diem danh'.padEnd(58)}: ${attendance.rows[0].n}/4 ${attendanceOk ? 'OK' : 'LOI'}`);

  const graded = await db.query(`SELECT COUNT(DISTINCT "LopHocId")::int AS n FROM "Diem"`);
  const gradedOk = graded.rows[0].n >= 6;
  if (!gradedOk) failed++;
  console.log(`${'So lop da co diem'.padEnd(58)}: ${graded.rows[0].n} ${gradedOk ? 'OK' : 'LOI'}`);

  for (const [label, sql] of CONSISTENCY_CHECKS) {
    await checkValue(label, sql);
  }

  const demo = await db.query(`
    SELECT
      (SELECT COUNT(*)::int FROM "GhiDanh" gd
       JOIN "HocVien" hv ON hv."HocVienId" = gd."HocVienId"
       JOIN "NguoiDung" nd ON nd."NguoiDungId" = hv."NguoiDungId"
       JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
       WHERE nd."TenDangNhap" = 'hocvien001' AND l."TrangThai" = 'DANG_HOC') AS dang_hoc,
      (SELECT COUNT(*)::int FROM "GhiDanh" gd
       JOIN "HocVien" hv ON hv."HocVienId" = gd."HocVienId"
       JOIN "NguoiDung" nd ON nd."NguoiDungId" = hv."NguoiDungId"
       JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
       WHERE nd."TenDangNhap" = 'hocvien001' AND l."TrangThai" = 'DA_KET_THUC') AS da_ket_thuc,
      (SELECT COUNT(*)::int FROM "GhiDanh" gd
       JOIN "HocVien" hv ON hv."HocVienId" = gd."HocVienId"
       JOIN "NguoiDung" nd ON nd."NguoiDungId" = hv."NguoiDungId"
       JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
       WHERE nd."TenDangNhap" = 'hocvien001' AND l."TrangThai" = 'SAP_KHAI_GIANG') AS sap_khai_giang,
      (SELECT COUNT(*)::int FROM "BuoiHoc" WHERE "TrangThai" = 'Huy') AS buoi_huy,
      (SELECT COUNT(DISTINCT "TrangThai")::int FROM "LopHoc") AS tt_lop,
      (SELECT COUNT(*)::int FROM "ThongBaoDaDoc" tbd JOIN "HocVien" hv ON hv."NguoiDungId" = tbd."NguoiDungId"
        JOIN "NguoiDung" nd ON nd."NguoiDungId" = hv."NguoiDungId"
        WHERE nd."TenDangNhap" = 'hocvien001') AS tb_da_doc,
      (SELECT COUNT(*)::int FROM "ThongBaoLop" t
        JOIN "GhiDanh" gd ON gd."LopHocId" = t."LopHocId"
        JOIN "HocVien" hv ON hv."HocVienId" = gd."HocVienId"
        JOIN "NguoiDung" nd ON nd."NguoiDungId" = hv."NguoiDungId"
        WHERE nd."TenDangNhap" = 'hocvien001' AND gd."TrangThai" IN ('DangHoc', 'HoanThanh')
          AND t."DangLuc" <= ${VN_NOW}
          AND NOT EXISTS (SELECT 1 FROM "ThongBaoDaDoc" x WHERE x."ThongBaoId" = t."ThongBaoId" AND x."NguoiDungId" = nd."NguoiDungId")) AS tb_chua_doc,
      (SELECT COUNT(*)::int FROM "GhiDanh" gd
        JOIN "HocVien" hv ON hv."HocVienId" = gd."HocVienId"
        JOIN "NguoiDung" nd ON nd."NguoiDungId" = hv."NguoiDungId"
        JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
        JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
        WHERE nd."TenDangNhap" = 'hocvien001' AND (l."MaLop" LIKE 'ENG1-04-%' OR l."MaLop" LIKE 'JP1-02-%')
          AND COALESCE((SELECT SUM(pt."SoTien") FROM "PhieuThu" pt WHERE pt."GhiDanhId" = gd."GhiDanhId"), 0) >= k."HocPhi") AS hv001_da_thu_du,
      (SELECT COUNT(*)::int FROM "GhiDanh" gd
        JOIN "HocVien" hv ON hv."HocVienId" = gd."HocVienId"
        JOIN "NguoiDung" nd ON nd."NguoiDungId" = hv."NguoiDungId"
        JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
        WHERE nd."TenDangNhap" = 'hocvien001' AND l."MaLop" LIKE 'CN1-01-%'
          AND NOT EXISTS (SELECT 1 FROM "PhieuThu" pt WHERE pt."GhiDanhId" = gd."GhiDanhId")) AS hv001_chua_thu,
      (SELECT COUNT(*)::int FROM "YeuCauHuyDangKy" WHERE "TrangThai" = 'ChoDuyet') AS yc_cho_duyet,
      (SELECT COUNT(*)::int FROM "YeuCauHuyDangKy" WHERE "TrangThai" = 'TuChoi') AS yc_tu_choi
  `);
  const d = demo.rows[0];
  const demoChecks = [
    ['hocvien001 co lop dang hoc', d.dang_hoc > 0],
    ['hocvien001 co lop da ket thuc (lich su)', d.da_ket_thuc > 0],
    ['hocvien001 co lop sap khai giang', d.sap_khai_giang > 0],
    ['Co buoi hoc bi huy de minh hoa', d.buoi_huy > 0],
    ['Co du 3 trang thai lop (sap khai giang / dang hoc / ket thuc)', d.tt_lop >= 3],
    ['hocvien001 co ca thong bao da doc va chua doc', d.tb_da_doc > 0 && d.tb_chua_doc > 0],
    ['hocvien001: ENG1-04-2026 + JP1-02-2026 da thu du, CN1-01-2026 chua thanh toan', d.hv001_da_thu_du === 2 && d.hv001_chua_thu === 1],
    ['Co yeu cau huy mau cho duyet va bi tu choi', d.yc_cho_duyet === 1 && d.yc_tu_choi === 1]
  ];
  for (const [label, ok] of demoChecks) {
    if (!ok) failed++;
    console.log(`${label.padEnd(58)}: ${ok ? 'OK' : 'LOI'}`);
  }

  await db.pool.end();

  if (failed) {
    console.error(`\nThat bai: ${failed} muc chua dat.`);
    process.exit(1);
  }
  console.log('\nDu lieu mau dat yeu cau.');
})().catch(async (err) => {
  console.error('Kiem tra du lieu mau that bai:', err.message);
  try {
    await db.pool.end();
  } catch (_) {
    // ignore
  }
  process.exit(1);
});
