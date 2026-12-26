-- ============================================================
-- HE THONG QUAN LY TRUNG TAM NGOAI NGU - TIN HOC
-- FUNCTION KIEM TRA SI SO VA XUNG DOT LICH
-- PostgreSQL / Supabase
-- Dong bo tu trung_tam_ngoai_ngu_backend/schema.sql (ban chuan, 26/12/2026).
-- KiemTraSiSoGhiDanh, KiemTraTrungLich, KiemTraTrungLichHocVien.
-- ============================================================

CREATE OR REPLACE FUNCTION public."KiemTraSiSoGhiDanh"() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    SiSoHienTai INTEGER;
    SiSoToiDa INTEGER;
    LopTrangThai TEXT;
BEGIN
    -- Khóa theo lớp để tránh hai lượt ghi danh đồng thời vượt sĩ số
    PERFORM pg_advisory_xact_lock(NEW."LopHocId"::BIGINT);

    SELECT "SiSoToiDa", "TrangThai"
    INTO SiSoToiDa, LopTrangThai
    FROM public."LopHoc"
    WHERE "LopHocId" = NEW."LopHocId";

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Lớp học không tồn tại';
    END IF;

    -- Chỉ kiểm tra khi học viên đang học
    IF NEW."TrangThai" = 'DangHoc' THEN
        IF LopTrangThai = 'HUY' THEN
            RAISE EXCEPTION 'Lớp học đã bị hủy, không thể ghi danh';
        END IF;
        IF LopTrangThai = 'DA_KET_THUC' THEN
            RAISE EXCEPTION 'Lớp học đã kết thúc, không thể ghi danh';
        END IF;

        SELECT COUNT(*)
        INTO SiSoHienTai
        FROM public."GhiDanh"
        WHERE "LopHocId" = NEW."LopHocId"
          AND "TrangThai" = 'DangHoc'
          AND "GhiDanhId" <> COALESCE(NEW."GhiDanhId", -1);

        IF SiSoHienTai >= SiSoToiDa THEN
            RAISE EXCEPTION
                'Lớp đã đủ sĩ số tối đa (% học viên)', SiSoToiDa;
        END IF;
    END IF;

    RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION public."KiemTraTrungLich"() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    LopMoi RECORD;
    CoXungDot BOOLEAN;
BEGIN
    SELECT
        "GiaoVienId",
        "PhongId",
        "KhaiGiang",
        "BeGiang",
        "TrangThai"
    INTO LopMoi
    FROM public."LopHoc"
    WHERE "LopHocId" = NEW."LopHocId";

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Lớp học không tồn tại';
    END IF;

    -- Lớp đã hủy không còn chiếm lịch giáo viên / phòng học
    IF LopMoi."TrangThai" = 'HUY' THEN
        RETURN NEW;
    END IF;

    PERFORM pg_advisory_xact_lock(NEW."LopHocId"::BIGINT);

    SELECT EXISTS (
        SELECT 1
        FROM public."LichLop" LL
        JOIN public."LopHoc" LH
            ON LH."LopHocId" = LL."LopHocId"
        WHERE LL."LopHocId" <> NEW."LopHocId"
          AND LH."TrangThai" <> 'HUY'
          AND LL."ThuTrongTuan" = NEW."ThuTrongTuan"
          AND LH."KhaiGiang" <= LopMoi."BeGiang"
          AND LH."BeGiang" >= LopMoi."KhaiGiang"
          AND NEW."GioBatDau" < LL."GioKetThuc"
          AND NEW."GioKetThuc" > LL."GioBatDau"
          AND (
              LH."GiaoVienId" = LopMoi."GiaoVienId"
              OR LH."PhongId" = LopMoi."PhongId"
          )
    )
    INTO CoXungDot;

    IF CoXungDot THEN
        RAISE EXCEPTION
            'Trùng lịch giáo viên hoặc phòng học với lớp khác';
    END IF;

    RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION public."KiemTraTrungLichHocVien"() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    LopMoi RECORD;
    XungDot RECORD;
BEGIN
    -- Chỉ chặn với ghi danh đang học / bảo lưu.
    IF NEW."TrangThai" NOT IN ('DangHoc', 'BaoLuu') THEN
        RETURN NEW;
    END IF;

    SELECT l."KhaiGiang", l."BeGiang", l."TrangThai"
      INTO LopMoi
      FROM public."LopHoc" l
     WHERE l."LopHocId" = NEW."LopHocId";
    IF NOT FOUND OR LopMoi."TrangThai" IN ('HUY', 'DA_KET_THUC') THEN
        RETURN NEW;
    END IF;

    SELECT l2."MaLop" AS ma_lop,
           ll2."ThuTrongTuan" AS db_thu,
           ll2."GioBatDau" AS gio_bat_dau,
           ll2."GioKetThuc" AS gio_ket_thuc
      INTO XungDot
      FROM public."GhiDanh" gd2
      JOIN public."LopHoc" l2 ON l2."LopHocId" = gd2."LopHocId"
      JOIN public."LichLop" ll1 ON ll1."LopHocId" = NEW."LopHocId"
      JOIN public."LichLop" ll2 ON ll2."LopHocId" = gd2."LopHocId"
           AND ll2."ThuTrongTuan" = ll1."ThuTrongTuan"
           AND ll1."GioBatDau" < ll2."GioKetThuc"
           AND ll1."GioKetThuc" > ll2."GioBatDau"
     WHERE gd2."HocVienId" = NEW."HocVienId"
       AND gd2."GhiDanhId" <> COALESCE(NEW."GhiDanhId", -1)
       AND gd2."TrangThai" IN ('DangHoc', 'BaoLuu')
       AND l2."TrangThai" NOT IN ('HUY', 'DA_KET_THUC')
       AND l2."LopHocId" <> NEW."LopHocId"
       AND l2."KhaiGiang" <= LopMoi."BeGiang"
       AND l2."BeGiang" >= LopMoi."KhaiGiang"
     LIMIT 1;

    IF FOUND THEN
        RAISE EXCEPTION 'Trùng lịch học với lớp % vào % (%) - (%)',
            XungDot.ma_lop,
            CASE XungDot.db_thu
                WHEN 2 THEN 'Thứ Hai' WHEN 3 THEN 'Thứ Ba' WHEN 4 THEN 'Thứ Tư'
                WHEN 5 THEN 'Thứ Năm' WHEN 6 THEN 'Thứ Sáu' WHEN 7 THEN 'Thứ Bảy'
                WHEN 8 THEN 'Chủ Nhật' ELSE 'thứ ' || XungDot.db_thu::text
            END,
            to_char(XungDot.gio_bat_dau, 'HH24:MI'),
            to_char(XungDot.gio_ket_thuc, 'HH24:MI');
    END IF;

    RETURN NEW;
END;
$$;
