-- ============================================================
-- INT4211 - DE TAI 20: QUAN LY TRUNG TAM NGOAI NGU - TIN HOC
-- SEED DATA DAY DU (PascalCase) - CHAY SAU schema.sql
-- ============================================================
-- CHI chay tren CSDL MOI. KHONG chay tren Supabase dang co du lieu.
-- Du lieu tao ra:
--   - 6 mon hoc, 6 khoa hoc
--   - 20 lop hoc, 40 lich hoc (2 buoi/tuan/lop)
--   - 10 giao vien, 8 phong hoc
--   - 250 hoc vien, 250 ghi danh
--   - 400 buoi hoc
--   - diem danh cho tat ca buoi hoc
--   - dau diem + diem cho 10 lop dau tien
--   - phieu thu, thong bao lop
-- Tai khoan demo:
--   admin       / Admin@123
--   giaovien01  / GiaoVien@123
--   hocvien001  / HocVien@123
--   phuhuynh1   / PhuHuynh@123
-- ============================================================

SET client_encoding = 'UTF8';

BEGIN;

-- ------------------------------------------------------------
-- 1. NGUOI DUNG
-- ------------------------------------------------------------
INSERT INTO "NguoiDung" ("TenDangNhap", "MatKhau", "Email", "VaiTro", "TrangThai")
VALUES
  ('admin', '$2b$10$p8EFukW1cRrLJksKI4uvFuuY.xtHdHVj.3Fzc0n0vKPpGo7oCxD4S', 'admin@trungtam.local', 'ADMIN', TRUE),
  ('phuhuynh1', '$2b$10$FLrpf/W7t//4/P63nRjWRuAEoXNdz8v0EaNCvtkwBNnt/71JBqVHy', 'phuhuynh1@trungtam.local', 'PHU_HUYNH', TRUE)
ON CONFLICT ("TenDangNhap") DO NOTHING;

INSERT INTO "NguoiDung" ("TenDangNhap", "MatKhau", "Email", "VaiTro", "TrangThai")
SELECT
  'giaovien' || lpad(i::text, 2, '0'),
  '$2b$10$a06m7hCcW2FxfZHQPnxWG.4geuelw2/J1BR5Sfy6eku2SNqA5UHbG',
  'giaovien' || lpad(i::text, 2, '0') || '@trungtam.local',
  'GIAO_VIEN',
  TRUE
FROM generate_series(1, 10) AS i
ON CONFLICT ("TenDangNhap") DO NOTHING;

INSERT INTO "NguoiDung" ("TenDangNhap", "MatKhau", "Email", "VaiTro", "TrangThai")
SELECT
  'hocvien' || lpad(i::text, 3, '0'),
  '$2b$10$yHregaW05t0jiHtaDSVPeenMov9fgFvliYxda3EBYqb253nLUx7u.',
  'hocvien' || lpad(i::text, 3, '0') || '@trungtam.local',
  'HOC_VIEN',
  TRUE
FROM generate_series(1, 250) AS i
ON CONFLICT ("TenDangNhap") DO NOTHING;

-- ------------------------------------------------------------
-- 2. GIAO VIEN
-- ------------------------------------------------------------
INSERT INTO "GiaoVien" ("NguoiDungId", "HoTen", "ChuyenMon", "ThuLaoMoiTiet")
SELECT
  nd."NguoiDungId",
  'Giáo viên ' || lpad(i::text, 2, '0'),
  (ARRAY['Tiếng Anh', 'Tin học', 'Tiếng Nhật', 'Tiếng Hàn', 'Tiếng Trung', 'Tiếng Pháp'])[1 + ((i - 1) % 6)],
  150000 + ((i - 1) % 5) * 20000
FROM generate_series(1, 10) AS i
JOIN "NguoiDung" nd ON nd."TenDangNhap" = 'giaovien' || lpad(i::text, 2, '0')
WHERE NOT EXISTS (
  SELECT 1 FROM "GiaoVien" g WHERE g."NguoiDungId" = nd."NguoiDungId"
);

-- ------------------------------------------------------------
-- 3. HOC VIEN
-- ------------------------------------------------------------
INSERT INTO "HocVien" ("NguoiDungId", "HoTen", "NgaySinh", "SoDienThoai")
SELECT
  nd."NguoiDungId",
  'Học viên ' || lpad(i::text, 3, '0'),
  DATE '2000-01-01' + ((i * 37) % 7300),
  '09' || lpad((10000000 + i)::text, 8, '0')
FROM generate_series(1, 250) AS i
JOIN "NguoiDung" nd ON nd."TenDangNhap" = 'hocvien' || lpad(i::text, 3, '0')
WHERE NOT EXISTS (
  SELECT 1 FROM "HocVien" hv WHERE hv."NguoiDungId" = nd."NguoiDungId"
);

-- Lien ket tai khoan phu huynh demo voi hoc vien dau tien
UPDATE "HocVien"
SET "PhuHuynhNguoiDungId" = (
  SELECT "NguoiDungId" FROM "NguoiDung" WHERE "TenDangNhap" = 'phuhuynh1'
)
WHERE "HocVienId" = (SELECT MIN("HocVienId") FROM "HocVien")
  AND "PhuHuynhNguoiDungId" IS NULL;

-- ------------------------------------------------------------
-- 4. PHONG HOC
-- ------------------------------------------------------------
INSERT INTO "PhongHoc" ("TenPhong", "SucChua")
VALUES
  ('P101', 30), ('P102', 30), ('P103', 30), ('P104', 30),
  ('Lab01', 25), ('Lab02', 25), ('P201', 40), ('P202', 40)
ON CONFLICT ("TenPhong") DO NOTHING;

-- ------------------------------------------------------------
-- 5. MON HOC + KHOA HOC
-- ------------------------------------------------------------
INSERT INTO "MonHoc" ("Ten")
VALUES
  ('Tiếng Anh'), ('Tin học'), ('Tiếng Nhật'),
  ('Tiếng Hàn'), ('Tiếng Trung'), ('Tiếng Pháp')
ON CONFLICT ("Ten") DO NOTHING;

INSERT INTO "KhoaHoc" ("MonId", "Ten", "TrinhDo", "SoBuoi", "HocPhi")
SELECT m."MonHocId", v.ten, v.trinh_do, 20, v.hoc_phi
FROM (VALUES
  ('Tiếng Anh', 'Tiếng Anh giao tiếp A1', 'A1', 3000000),
  ('Tin học', 'Tin học văn phòng MOS', 'Cơ bản', 2500000),
  ('Tiếng Nhật', 'Tiếng Nhật N5', 'N5', 3500000),
  ('Tiếng Hàn', 'Tiếng Hàn sơ cấp 1', 'Sơ cấp', 3200000),
  ('Tiếng Trung', 'Tiếng Trung HSK 1', 'HSK 1', 3000000),
  ('Tiếng Pháp', 'Tiếng Pháp A1', 'A1', 3300000)
) AS v(mon, ten, trinh_do, hoc_phi)
JOIN "MonHoc" m ON m."Ten" = v.mon
WHERE NOT EXISTS (
  SELECT 1 FROM "KhoaHoc" k WHERE k."Ten" = v.ten
);

-- ------------------------------------------------------------
-- 6. LOP HOC (20 lop, moi lop 1 GV + 1 phong khac nhau)
-- ------------------------------------------------------------
DO $$
DECLARE
  v_khoa INTEGER[];
  v_gv INTEGER[];
  v_phong INTEGER[];
  i INTEGER;
  v_start DATE;
  v_ma TEXT;
BEGIN
  SELECT array_agg("KhoaHocId" ORDER BY "KhoaHocId") INTO v_khoa FROM "KhoaHoc";
  SELECT array_agg("GiaoVienId" ORDER BY "GiaoVienId") INTO v_gv FROM "GiaoVien";
  SELECT array_agg("PhongHocId" ORDER BY "PhongHocId") INTO v_phong FROM "PhongHoc";

  FOR i IN 1..20 LOOP
    v_start := DATE '2026-09-07' + ((i - 1) % 8) * 21;
    v_ma := 'L' || lpad(i::text, 2, '0') || '-' || to_char(v_start, 'YYMM');

    INSERT INTO "LopHoc" (
      "KhoaHocId", "MaLop", "GiaoVienId", "PhongId",
      "SiSoToiDa", "KhaiGiang", "BeGiang", "TrangThai"
    )
    VALUES (
      v_khoa[1 + ((i - 1) % array_length(v_khoa, 1))],
      v_ma,
      v_gv[1 + ((i - 1) % array_length(v_gv, 1))],
      v_phong[1 + ((i - 1) % array_length(v_phong, 1))],
      30,
      v_start,
      v_start + 84,
      CASE WHEN v_start > CURRENT_DATE THEN 'SAP_KHAI_GIANG' ELSE 'DANG_HOC' END
    )
    ON CONFLICT ("MaLop") DO NOTHING;
  END LOOP;
END $$;

-- ------------------------------------------------------------
-- 7. LICH HOC (2 buoi/tuan: 1 ngay trong tuan + Chu nhat)
-- ------------------------------------------------------------
DO $$
DECLARE
  r RECORD;
  i INTEGER := 0;
  v_thu SMALLINT;
  v_gio_bd TIME;
  v_cn TIME;
BEGIN
  FOR r IN SELECT "LopHocId" FROM "LopHoc" ORDER BY "LopHocId" LOOP
    i := i + 1;
    v_thu := (2 + ((i - 1) % 5))::SMALLINT;
    -- 10 lop dau hoc ca 18:00, 10 lop sau ca 19:45 de khong trung giao vien
    v_gio_bd := CASE WHEN i <= 10 THEN TIME '18:00' ELSE TIME '19:45' END;
    -- Chu nhat chia 3 ca theo nhom phong de khong trung phong hoc
    v_cn := CASE (i - 1) / 8
              WHEN 0 THEN TIME '08:00'
              WHEN 1 THEN TIME '09:45'
              ELSE TIME '13:30'
            END;

    INSERT INTO "LichLop" ("LopHocId", "ThuTrongTuan", "GioBatDau", "GioKetThuc")
    SELECT r."LopHocId", v_thu, v_gio_bd, v_gio_bd + INTERVAL '90 minutes'
    WHERE NOT EXISTS (
      SELECT 1 FROM "LichLop" ll
      WHERE ll."LopHocId" = r."LopHocId"
        AND ll."ThuTrongTuan" = v_thu
    );

    INSERT INTO "LichLop" ("LopHocId", "ThuTrongTuan", "GioBatDau", "GioKetThuc")
    SELECT r."LopHocId", 7::SMALLINT, v_cn, v_cn + INTERVAL '90 minutes'
    WHERE NOT EXISTS (
      SELECT 1 FROM "LichLop" ll
      WHERE ll."LopHocId" = r."LopHocId"
        AND ll."ThuTrongTuan" = 7
    );
  END LOOP;
END $$;

-- ------------------------------------------------------------
-- 8. GHI DANH (chia deu 250 hoc vien vao 20 lop)
-- ------------------------------------------------------------
INSERT INTO "GhiDanh" ("HocVienId", "LopHocId", "NgayGhiDanh", "TrangThai")
SELECT
  hv."HocVienId",
  l."LopHocId",
  GREATEST(l."KhaiGiang" - 7, DATE '2026-08-01'),
  'DangHoc'
FROM (
  SELECT "HocVienId", row_number() OVER (ORDER BY "HocVienId") AS rn
  FROM "HocVien"
) hv
JOIN (
  SELECT "LopHocId", "KhaiGiang",
         row_number() OVER (ORDER BY "LopHocId") AS rn,
         COUNT(*) OVER () AS n
  FROM "LopHoc"
) l ON l.rn = ((hv.rn - 1) % l.n) + 1
WHERE NOT EXISTS (
  SELECT 1 FROM "GhiDanh" gd
  WHERE gd."HocVienId" = hv."HocVienId" AND gd."LopHocId" = l."LopHocId"
);

-- ------------------------------------------------------------
-- 9. BUOI HOC (20 buoi/lop = 400 buoi)
-- ------------------------------------------------------------
INSERT INTO "BuoiHoc" ("LopHocId", "Ngay", "SoThuTu", "TrangThai", "GhiChu")
SELECT
  x."LopHocId",
  x.ngay,
  x.so_thu_tu,
  CASE WHEN x.ngay < CURRENT_DATE THEN 'DaHoanThanh' ELSE 'DaLenLich' END,
  NULL
FROM (
  SELECT
    ll."LopHocId",
    d::date AS ngay,
    row_number() OVER (PARTITION BY ll."LopHocId" ORDER BY d) AS so_thu_tu
  FROM "LichLop" ll
  JOIN "LopHoc" l ON l."LopHocId" = ll."LopHocId"
  CROSS JOIN LATERAL generate_series(l."KhaiGiang", l."BeGiang", interval '1 day') AS d
  WHERE EXTRACT(ISODOW FROM d) = ll."ThuTrongTuan"
) x
WHERE x.so_thu_tu <= 20
  AND NOT EXISTS (
    SELECT 1 FROM "BuoiHoc" b
    WHERE b."LopHocId" = x."LopHocId" AND b."Ngay" = x.ngay
  );

-- ------------------------------------------------------------
-- 10. DIEM DANH
-- ------------------------------------------------------------
INSERT INTO "DiemDanh" ("BuoiHocId", "HocVienId", "TrangThai", "GhiChu")
SELECT
  b."BuoiHocId",
  gd."HocVienId",
  CASE
    WHEN (b."BuoiHocId" + gd."HocVienId") % 13 = 0 THEN 'VangKhongPhep'
    WHEN (b."BuoiHocId" + gd."HocVienId") % 7 = 0 THEN 'VangCoPhep'
    WHEN (b."BuoiHocId" + gd."HocVienId") % 5 = 0 THEN 'DiMuon'
    ELSE 'CoMat'
  END,
  NULL
FROM "BuoiHoc" b
JOIN "GhiDanh" gd
  ON gd."LopHocId" = b."LopHocId" AND gd."TrangThai" = 'DangHoc'
WHERE NOT EXISTS (
  SELECT 1 FROM "DiemDanh" dd
  WHERE dd."BuoiHocId" = b."BuoiHocId" AND dd."HocVienId" = gd."HocVienId"
);

-- ------------------------------------------------------------
-- 11. DAU DIEM (3 dau diem/khoa hoc, tong he so = 1)
-- ------------------------------------------------------------
INSERT INTO "DauDiem" ("KhoaHocId", "Ten", "HeSo")
SELECT k."KhoaHocId", v.ten, v.he_so
FROM "KhoaHoc" k
CROSS JOIN (VALUES
  ('Chuyên cần', 0.2),
  ('Giữa kỳ', 0.3),
  ('Cuối kỳ', 0.5)
) AS v(ten, he_so)
WHERE NOT EXISTS (
  SELECT 1 FROM "DauDiem" dd
  WHERE dd."KhoaHocId" = k."KhoaHocId" AND dd."Ten" = v.ten
);

-- ------------------------------------------------------------
-- 12. DIEM CHO 10 LOP DAU TIEN
-- ------------------------------------------------------------
INSERT INTO "Diem" ("HocVienId", "LopHocId", "DauDiemId", "DiemSo", "CongBo", "GhiChu")
SELECT
  gd."HocVienId",
  gd."LopHocId",
  dd."DauDiemId",
  ROUND((5.0 + ((gd."HocVienId" * 7 + dd."DauDiemId" * 3) % 51) / 10.0)::numeric, 1),
  TRUE,
  NULL
FROM "GhiDanh" gd
JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
JOIN "DauDiem" dd ON dd."KhoaHocId" = l."KhoaHocId"
WHERE l."LopHocId" IN (
  SELECT "LopHocId" FROM "LopHoc" ORDER BY "LopHocId" LIMIT 10
)
AND gd."TrangThai" = 'DangHoc'
AND NOT EXISTS (
  SELECT 1 FROM "Diem" d
  WHERE d."HocVienId" = gd."HocVienId"
    AND d."LopHocId" = gd."LopHocId"
    AND d."DauDiemId" = dd."DauDiemId"
);

-- ------------------------------------------------------------
-- 13. PHIEU THU (moi ghi danh 1 phieu: 50% hoac 100% hoc phi)
-- ------------------------------------------------------------
INSERT INTO "PhieuThu" ("GhiDanhId", "SoTien", "HinhThuc", "NguoiThuId")
SELECT
  gd."GhiDanhId",
  ROUND(k."HocPhi" * CASE WHEN gd."GhiDanhId" % 3 = 0 THEN 1 ELSE 0.5 END, 0),
  (ARRAY['TIEN_MAT', 'CHUYEN_KHOAN', 'THE'])[1 + (gd."GhiDanhId" % 3)],
  (SELECT "NguoiDungId" FROM "NguoiDung" WHERE "TenDangNhap" = 'admin')
FROM "GhiDanh" gd
JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
WHERE gd."TrangThai" = 'DangHoc'
  AND NOT EXISTS (
    SELECT 1 FROM "PhieuThu" pt WHERE pt."GhiDanhId" = gd."GhiDanhId"
  );

-- ------------------------------------------------------------
-- 14. THONG BAO LOP (2 thong bao/lop)
-- ------------------------------------------------------------
INSERT INTO "ThongBaoLop" ("LopHocId", "TieuDe", "NoiDung")
SELECT
  l."LopHocId",
  'Thông báo khai giảng lớp ' || l."MaLop",
  'Lớp ' || l."MaLop" || ' khai giảng ngày ' ||
    to_char(l."KhaiGiang", 'DD/MM/YYYY') || '. Học viên có mặt đúng giờ.'
FROM "LopHoc" l
WHERE NOT EXISTS (
  SELECT 1 FROM "ThongBaoLop" t
  WHERE t."LopHocId" = l."LopHocId" AND t."TieuDe" LIKE 'Thông báo khai giảng%'
);

INSERT INTO "ThongBaoLop" ("LopHocId", "TieuDe", "NoiDung")
SELECT
  l."LopHocId",
  'Nhắc nhở lịch học lớp ' || l."MaLop",
  'Vui lòng theo dõi lịch học và thông báo của lớp trên ứng dụng.'
FROM "LopHoc" l
WHERE NOT EXISTS (
  SELECT 1 FROM "ThongBaoLop" t
  WHERE t."LopHocId" = l."LopHocId" AND t."TieuDe" LIKE 'Nhắc nhở lịch học%'
);

COMMIT;

-- ------------------------------------------------------------
-- 15. KIEM TRA NHANH SO LUONG
-- ------------------------------------------------------------
SELECT
  (SELECT COUNT(*) FROM "MonHoc")   AS so_mon_hoc,
  (SELECT COUNT(*) FROM "KhoaHoc")  AS so_khoa_hoc,
  (SELECT COUNT(*) FROM "LopHoc")   AS so_lop_hoc,
  (SELECT COUNT(*) FROM "LichLop")  AS so_lich_hoc,
  (SELECT COUNT(*) FROM "GiaoVien") AS so_giao_vien,
  (SELECT COUNT(*) FROM "PhongHoc") AS so_phong_hoc,
  (SELECT COUNT(*) FROM "HocVien")  AS so_hoc_vien,
  (SELECT COUNT(*) FROM "GhiDanh")  AS so_ghi_danh,
  (SELECT COUNT(*) FROM "BuoiHoc")  AS so_buoi_hoc,
  (SELECT COUNT(*) FROM "DiemDanh") AS so_diem_danh,
  (SELECT COUNT(*) FROM "Diem")     AS so_diem;
