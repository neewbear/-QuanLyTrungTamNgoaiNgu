-- ============================================================
-- SCRIPT TONG HOP TAO CAU TRUC CSDL TREN MOI TRUONG MOI
-- CHI CHAY TREN DATABASE MOI / CHUA CO CAC BANG TUONG UNG.
-- KHONG CHAY LAI TREN SUPABASE DANG CO DU LIEU.
-- Dong bo tu trung_tam_ngoai_ngu_backend/schema.sql (ban chuan, 26/12/2026):
--   23 bang, 22 cot identity, 23 PK, 12 UNIQUE, 31 FK, 33 CHECK,
--   11 chi muc, 10 function, 3 trigger, 23 bang bat RLS.
-- Thu tu chay: 01_TaoBang -> 02_KhoaChinh_Unique -> 03_KhoaNgoai
--   -> 04_BatRLS -> 05_ChiMuc -> 03_NghiepVuCoBan
--   -> 04_NghiepVuDacThu (function, trigger) -> 05_BaoCaoThongKe.
-- Du lieu mau: trung_tam_ngoai_ngu_backend/seed.sql (chi chay sau schema tren CSDL moi).
-- ============================================================

-- ============================================================
-- HE THONG QUAN LY TRUNG TAM NGOAI NGU - TIN HOC
-- TAO 23 BANG, COT BO SUNG VA CAU HINH IDENTITY
-- PostgreSQL / Supabase
-- Dong bo tu trung_tam_ngoai_ngu_backend/schema.sql (ban chuan, 26/12/2026).
-- 15 bang loi + 8 bang mo rong (DonGiaThuLao, TaiLieu, BaiTap, BaiLam, TinTuc, YeuCauHoTro, ThongBaoDaDoc, YeuCauHuyDangKy).
-- ============================================================

-- 1) Tao 23 bang (8 bang mo rong khai bao san PK / UNIQUE / CHECK / IDENTITY inline).

CREATE TABLE public."BuoiHoc" (
    "BuoiHocId" integer NOT NULL,
    "LopHocId" integer NOT NULL,
    "Ngay" date NOT NULL,
    "SoThuTu" integer NOT NULL,
    "TrangThai" character varying(30) DEFAULT 'DaLenLich'::character varying NOT NULL,
    "GhiChu" character varying(255),
    CONSTRAINT "CK_BuoiHoc_SoThuTu" CHECK (("SoThuTu" > 0)),
    CONSTRAINT "CK_BuoiHoc_TrangThai" CHECK ((("TrangThai")::text = ANY ((ARRAY['Huy'::character varying, 'DaHoanThanh'::character varying, 'DaLenLich'::character varying])::text[])))
);

CREATE TABLE public."DauDiem" (
    "DauDiemId" integer NOT NULL,
    "KhoaHocId" integer NOT NULL,
    "Ten" character varying(100) NOT NULL,
    "HeSo" numeric(5,2) NOT NULL,
    CONSTRAINT "CK_DauDiem_HeSo" CHECK (("HeSo" > (0)::numeric))
);

CREATE TABLE public."Diem" (
    "DiemId" integer NOT NULL,
    "HocVienId" integer NOT NULL,
    "LopHocId" integer NOT NULL,
    "DauDiemId" integer NOT NULL,
    "DiemSo" numeric(4,2) NOT NULL,
    "NgayCapNhat" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "GhiChu" character varying(255),
    CONSTRAINT "CK_Diem_DiemSo" CHECK ((("DiemSo" >= (0)::numeric) AND ("DiemSo" <= (10)::numeric)))
);

CREATE TABLE public."DiemDanh" (
    "DiemDanhId" integer NOT NULL,
    "BuoiHocId" integer NOT NULL,
    "HocVienId" integer NOT NULL,
    "TrangThai" character varying(30) NOT NULL,
    "GhiChu" character varying(255),
    CONSTRAINT "CK_DiemDanh_TrangThai" CHECK ((("TrangThai")::text = ANY ((ARRAY['DiMuon'::character varying, 'VangKhongPhep'::character varying, 'VangCoPhep'::character varying, 'CoMat'::character varying])::text[])))
);

CREATE TABLE public."GhiDanh" (
    "GhiDanhId" integer NOT NULL,
    "HocVienId" integer NOT NULL,
    "LopHocId" integer NOT NULL,
    "NgayGhiDanh" date DEFAULT CURRENT_DATE NOT NULL,
    "TrangThai" character varying(30) DEFAULT 'DangHoc'::character varying NOT NULL,
    CONSTRAINT "CK_GhiDanh_TrangThai" CHECK ((("TrangThai")::text = ANY ((ARRAY['Huy'::character varying, 'HoanThanh'::character varying, 'BaoLuu'::character varying, 'DangHoc'::character varying])::text[])))
);

CREATE TABLE public."GiaoVien" (
    "GiaoVienId" integer NOT NULL,
    "NguoiDungId" integer NOT NULL,
    "HoTen" character varying(100) NOT NULL,
    "ChuyenMon" character varying(100),
    "ThuLaoMoiTiet" numeric(18,2) DEFAULT 0 NOT NULL,
    "TrinhDo" character varying(50),
    "BangCap" character varying(200),
    "CvUrl" character varying(500),
    "LichLamViec" character varying(300),
    "HopDong" character varying(300),
    CONSTRAINT "CK_GiaoVien_ThuLao" CHECK (("ThuLaoMoiTiet" >= (0)::numeric))
);

CREATE TABLE public."HocVien" (
    "HocVienId" integer NOT NULL,
    "NguoiDungId" integer NOT NULL,
    "HoTen" character varying(100) NOT NULL,
    "NgaySinh" date,
    "SoDienThoai" character varying(15)
);

CREATE TABLE public."KhoaHoc" (
    "KhoaHocId" integer NOT NULL,
    "MonId" integer NOT NULL,
    "Ten" character varying(150) NOT NULL,
    "TrinhDo" character varying(50),
    "MoTa" character varying(500),
    "SoBuoi" integer NOT NULL,
    "HocPhi" numeric(18,2) NOT NULL,
    CONSTRAINT "CK_KhoaHoc_HocPhi" CHECK (("HocPhi" >= (0)::numeric)),
    CONSTRAINT "CK_KhoaHoc_SoBuoi" CHECK (("SoBuoi" > 0))
);

CREATE TABLE public."LichLop" (
    "LichLopId" integer NOT NULL,
    "LopHocId" integer NOT NULL,
    "ThuTrongTuan" smallint NOT NULL,
    "GioBatDau" time without time zone NOT NULL,
    "GioKetThuc" time without time zone NOT NULL,
    CONSTRAINT "CK_LichLop_Gio" CHECK (("GioKetThuc" > "GioBatDau")),
    CONSTRAINT "CK_LichLop_Thu" CHECK ((("ThuTrongTuan" >= 2) AND ("ThuTrongTuan" <= 8)))
);

CREATE TABLE public."LopHoc" (
    "LopHocId" integer NOT NULL,
    "KhoaHocId" integer NOT NULL,
    "MaLop" character varying(30) NOT NULL,
    "GiaoVienId" integer NOT NULL,
    "PhongId" integer NOT NULL,
    "SiSoToiDa" integer NOT NULL,
    "KhaiGiang" date NOT NULL,
    "BeGiang" date NOT NULL,
    "TrangThai" character varying(30) DEFAULT 'SAP_KHAI_GIANG'::character varying NOT NULL,
    "HeSoKho" numeric(5,2) DEFAULT 1.00 NOT NULL,
    CONSTRAINT "CK_LopHoc_MaLop" CHECK ((("MaLop")::text ~ '^(ENG|CN|JP|KR|FR|IT)([1-9][0-9]?)-(0[1-9]|[1-9][0-9])-([0-9]{4})$'::text)),
    CONSTRAINT "CK_LopHoc_Ngay" CHECK (("BeGiang" >= "KhaiGiang")),
    CONSTRAINT "CK_LopHoc_HeSoKho" CHECK ((("HeSoKho" > (0)::numeric) AND ("HeSoKho" <= (3)::numeric))),
    CONSTRAINT "CK_LopHoc_SiSo" CHECK (("SiSoToiDa" > 0)),
    CONSTRAINT "CK_LopHoc_TrangThai" CHECK ((("TrangThai")::text = ANY ((ARRAY['HUY'::character varying, 'DA_KET_THUC'::character varying, 'DANG_HOC'::character varying, 'SAP_KHAI_GIANG'::character varying])::text[])))
);

CREATE TABLE public."MonHoc" (
    "MonHocId" integer NOT NULL,
    "Ten" character varying(100) NOT NULL
);

CREATE TABLE public."NguoiDung" (
    "NguoiDungId" integer NOT NULL,
    "TenDangNhap" character varying(50) NOT NULL,
    "MatKhau" character varying(255) NOT NULL,
    "Email" character varying(100),
    "VaiTro" character varying(30) NOT NULL,
    "HoTen" character varying(100),
    "TrangThai" boolean DEFAULT true NOT NULL,
    CONSTRAINT "CK_NguoiDung_VaiTro" CHECK ((("VaiTro")::text = ANY ((ARRAY['PHU_HUYNH'::character varying, 'HOC_VIEN'::character varying, 'GIAO_VIEN'::character varying, 'ADMIN'::character varying])::text[])))
);

CREATE TABLE public."PhieuThu" (
    "PhieuThuId" integer NOT NULL,
    "GhiDanhId" integer NOT NULL,
    "SoTien" numeric(18,2) NOT NULL,
    "HinhThuc" character varying(50) NOT NULL,
    "ThoiDiem" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "NguoiThuId" integer,
    CONSTRAINT "CK_PhieuThu_HinhThuc" CHECK ((("HinhThuc")::text = ANY ((ARRAY['THE'::character varying, 'CHUYEN_KHOAN'::character varying, 'TIEN_MAT'::character varying])::text[]))),
    CONSTRAINT "CK_PhieuThu_SoTien" CHECK (("SoTien" > (0)::numeric))
);

CREATE TABLE public."PhongHoc" (
    "PhongHocId" integer NOT NULL,
    "TenPhong" character varying(50) NOT NULL,
    "SucChua" integer NOT NULL,
    CONSTRAINT "CK_PhongHoc_SucChua" CHECK (("SucChua" > 0))
);

CREATE TABLE public."ThongBaoLop" (
    "ThongBaoId" integer NOT NULL,
    "LopHocId" integer NOT NULL,
    "TieuDe" character varying(200) NOT NULL,
    "NoiDung" character varying(1000) NOT NULL,
    "DangLuc" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);

CREATE TABLE public."DonGiaThuLao" (
    "DonGiaId" integer GENERATED BY DEFAULT AS IDENTITY,
    "MonHocId" integer NOT NULL,
    "TrinhDo" character varying(50) NOT NULL,
    "DonGiaMoiTiet" numeric(18,2) NOT NULL,
    "GhiChu" character varying(200),
    CONSTRAINT "DonGiaThuLao_pkey" PRIMARY KEY ("DonGiaId"),
    CONSTRAINT "UQ_DonGiaThuLao_Mon_TrinhDo" UNIQUE ("MonHocId", "TrinhDo"),
    CONSTRAINT "CK_DonGiaThuLao_DonGia" CHECK (("DonGiaMoiTiet" >= (0)::numeric)),
    CONSTRAINT "CK_DonGiaThuLao_TrinhDo" CHECK ((length(trim(("TrinhDo")::text)) > 0))
);

CREATE TABLE public."TaiLieu" (
    "TaiLieuId" integer GENERATED BY DEFAULT AS IDENTITY,
    "LopHocId" integer NOT NULL,
    "TieuDe" character varying(200) NOT NULL,
    "MoTa" character varying(500),
    "Loai" character varying(30) DEFAULT 'PDF' NOT NULL,
    "DungLuong" character varying(30),
    "DuongDan" character varying(500),
    "NgayDang" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT "TaiLieu_pkey" PRIMARY KEY ("TaiLieuId"),
    CONSTRAINT "CK_TaiLieu_Loai" CHECK (("Loai")::text = ANY ((ARRAY['PDF'::character varying, 'BAI_DOC'::character varying, 'VIDEO'::character varying, 'BAI_TAP'::character varying, 'KHAC'::character varying])::text[]))
);

CREATE TABLE public."BaiTap" (
    "BaiTapId" integer GENERATED BY DEFAULT AS IDENTITY,
    "LopHocId" integer NOT NULL,
    "TieuDe" character varying(200) NOT NULL,
    "MoTa" character varying(1000),
    "Loai" character varying(30) DEFAULT 'BAI_TAP' NOT NULL,
    "HanNop" timestamp without time zone,
    "DiemToiDa" numeric(5,2) DEFAULT 10 NOT NULL,
    "TrangThai" character varying(30) DEFAULT 'DangMo' NOT NULL,
    "NgayTao" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT "BaiTap_pkey" PRIMARY KEY ("BaiTapId"),
    CONSTRAINT "CK_BaiTap_Loai" CHECK (("Loai")::text = ANY ((ARRAY['BAI_TAP'::character varying, 'BAI_KIEM_TRA'::character varying, 'TEST_ONLINE'::character varying])::text[])),
    CONSTRAINT "CK_BaiTap_TrangThai" CHECK (("TrangThai")::text = ANY ((ARRAY['DangMo'::character varying, 'DaDong'::character varying])::text[])),
    CONSTRAINT "CK_BaiTap_DiemToiDa" CHECK (("DiemToiDa" > (0)::numeric))
);

CREATE TABLE public."BaiLam" (
    "BaiLamId" integer GENERATED BY DEFAULT AS IDENTITY,
    "BaiTapId" integer NOT NULL,
    "HocVienId" integer NOT NULL,
    "NoiDung" character varying(3000) NOT NULL,
    "Diem" numeric(5,2),
    "NhanXet" character varying(500),
    "TrangThai" character varying(30) DEFAULT 'DaNop' NOT NULL,
    "NgayNop" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT "BaiLam_pkey" PRIMARY KEY ("BaiLamId"),
    CONSTRAINT "CK_BaiLam_TrangThai" CHECK (("TrangThai")::text = ANY ((ARRAY['DaNop'::character varying, 'DaCham'::character varying])::text[])),
    CONSTRAINT "CK_BaiLam_Diem" CHECK ((("Diem" IS NULL) OR (("Diem" >= (0)::numeric) AND ("Diem" <= (10)::numeric)))),
    CONSTRAINT "UQ_BaiLam_BaiTap_HocVien" UNIQUE ("BaiTapId", "HocVienId")
);

CREATE TABLE public."TinTuc" (
    "TinTucId" integer GENERATED BY DEFAULT AS IDENTITY,
    "TieuDe" character varying(250) NOT NULL,
    "TomTat" character varying(500),
    "NoiDung" text NOT NULL,
    "DanhMuc" character varying(50) DEFAULT 'Tin tức' NOT NULL,
    "NgayDang" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "Ghim" boolean DEFAULT false NOT NULL,
    CONSTRAINT "TinTuc_pkey" PRIMARY KEY ("TinTucId")
);

CREATE TABLE public."YeuCauHoTro" (
    "YeuCauId" integer GENERATED BY DEFAULT AS IDENTITY,
    "NguoiDungId" integer NOT NULL,
    "TieuDe" character varying(200) NOT NULL,
    "Loai" character varying(30) DEFAULT 'HO_TRO' NOT NULL,
    "NoiDung" character varying(2000) NOT NULL,
    "TrangThai" character varying(30) DEFAULT 'Moi' NOT NULL,
    "PhanHoi" character varying(2000),
    "NgayTao" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "NgayCapNhat" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT "YeuCauHoTro_pkey" PRIMARY KEY ("YeuCauId"),
    CONSTRAINT "CK_YeuCauHoTro_Loai" CHECK (("Loai")::text = ANY ((ARRAY['GOP_Y'::character varying, 'HO_TRO'::character varying, 'BAO_LOI'::character varying])::text[])),
    CONSTRAINT "CK_YeuCauHoTro_TrangThai" CHECK (("TrangThai")::text = ANY ((ARRAY['Moi'::character varying, 'DangXuLy'::character varying, 'DaXuLy'::character varying])::text[]))
);

CREATE TABLE public."ThongBaoDaDoc" (
    "ThongBaoId" integer NOT NULL,
    "NguoiDungId" integer NOT NULL,
    "ThoiDiemDoc" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT "ThongBaoDaDoc_pkey" PRIMARY KEY ("ThongBaoId", "NguoiDungId")
);

CREATE TABLE public."YeuCauHuyDangKy" (
    "YeuCauHuyId" integer GENERATED BY DEFAULT AS IDENTITY,
    "GhiDanhId" integer NOT NULL,
    "HocVienId" integer NOT NULL,
    "LopHocId" integer NOT NULL,
    "LyDo" character varying(500) NOT NULL,
    "TrangThai" character varying(30) DEFAULT 'ChoDuyet' NOT NULL,
    "PhanHoi" character varying(500),
    "NguoiXuLyId" integer,
    "NgayTao" timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    "NgayXuLy" timestamp without time zone,
    "HoanHocPhi" numeric(18,2) DEFAULT 0 NOT NULL,
    CONSTRAINT "YeuCauHuyDangKy_pkey" PRIMARY KEY ("YeuCauHuyId"),
    CONSTRAINT "CK_YeuCauHuyDangKy_TrangThai" CHECK (("TrangThai")::text = ANY ((ARRAY['ChoDuyet'::character varying, 'DaDuyet'::character varying, 'TuChoi'::character varying])::text[])),
    CONSTRAINT "CK_YeuCauHuyDangKy_LyDo" CHECK (length(trim("LyDo"::text)) > 0),
    CONSTRAINT "CK_YeuCauHuyDangKy_HoanHocPhi" CHECK ("HoanHocPhi" >= (0)::numeric)
);

-- 2) Cot bo sung cho backend (migration additive, an toan voi du lieu cu).

ALTER TABLE public."Diem" ADD COLUMN IF NOT EXISTS "CongBo" boolean NOT NULL DEFAULT false;

ALTER TABLE public."HocVien" ADD COLUMN IF NOT EXISTS "PhuHuynhNguoiDungId" integer;

-- 3) Cau hinh identity cho 15 bang loi (7 bang mo rong da co identity inline; ThongBaoDaDoc dung khoa chinh ghep).

ALTER TABLE public."BuoiHoc" ALTER COLUMN "BuoiHocId" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public."BuoiHoc_BuoiHocId_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

ALTER TABLE public."DauDiem" ALTER COLUMN "DauDiemId" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public."DauDiem_DauDiemId_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

ALTER TABLE public."DiemDanh" ALTER COLUMN "DiemDanhId" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public."DiemDanh_DiemDanhId_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

ALTER TABLE public."Diem" ALTER COLUMN "DiemId" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public."Diem_DiemId_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

ALTER TABLE public."GhiDanh" ALTER COLUMN "GhiDanhId" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public."GhiDanh_GhiDanhId_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

ALTER TABLE public."GiaoVien" ALTER COLUMN "GiaoVienId" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public."GiaoVien_GiaoVienId_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

ALTER TABLE public."HocVien" ALTER COLUMN "HocVienId" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public."HocVien_HocVienId_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

ALTER TABLE public."KhoaHoc" ALTER COLUMN "KhoaHocId" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public."KhoaHoc_KhoaHocId_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

ALTER TABLE public."LichLop" ALTER COLUMN "LichLopId" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public."LichLop_LichLopId_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

ALTER TABLE public."LopHoc" ALTER COLUMN "LopHocId" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public."LopHoc_LopHocId_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

ALTER TABLE public."MonHoc" ALTER COLUMN "MonHocId" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public."MonHoc_MonHocId_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

ALTER TABLE public."NguoiDung" ALTER COLUMN "NguoiDungId" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public."NguoiDung_NguoiDungId_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

ALTER TABLE public."PhieuThu" ALTER COLUMN "PhieuThuId" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public."PhieuThu_PhieuThuId_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

ALTER TABLE public."PhongHoc" ALTER COLUMN "PhongHocId" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public."PhongHoc_PhongHocId_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

ALTER TABLE public."ThongBaoLop" ALTER COLUMN "ThongBaoId" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public."ThongBaoLop_ThongBaoId_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- ============================================================
-- HE THONG QUAN LY TRUNG TAM NGOAI NGU - TIN HOC
-- KHOA CHINH VA RANG BUOC UNIQUE
-- PostgreSQL / Supabase
-- Dong bo tu trung_tam_ngoai_ngu_backend/schema.sql (ban chuan, 26/12/2026).
-- 15 PK + 10 UNIQUE cua 15 bang loi; 8 bang mo rong da khai bao PK/UNIQUE inline trong 01_TaoBang.sql.
-- ============================================================

ALTER TABLE ONLY public."BuoiHoc"
    ADD CONSTRAINT "BuoiHoc_pkey" PRIMARY KEY ("BuoiHocId");

ALTER TABLE ONLY public."DauDiem"
    ADD CONSTRAINT "DauDiem_pkey" PRIMARY KEY ("DauDiemId");

ALTER TABLE ONLY public."DiemDanh"
    ADD CONSTRAINT "DiemDanh_pkey" PRIMARY KEY ("DiemDanhId");

ALTER TABLE ONLY public."Diem"
    ADD CONSTRAINT "Diem_pkey" PRIMARY KEY ("DiemId");

ALTER TABLE ONLY public."GhiDanh"
    ADD CONSTRAINT "GhiDanh_pkey" PRIMARY KEY ("GhiDanhId");

ALTER TABLE ONLY public."GiaoVien"
    ADD CONSTRAINT "GiaoVien_pkey" PRIMARY KEY ("GiaoVienId");

ALTER TABLE ONLY public."HocVien"
    ADD CONSTRAINT "HocVien_pkey" PRIMARY KEY ("HocVienId");

ALTER TABLE ONLY public."KhoaHoc"
    ADD CONSTRAINT "KhoaHoc_pkey" PRIMARY KEY ("KhoaHocId");

ALTER TABLE ONLY public."LichLop"
    ADD CONSTRAINT "LichLop_pkey" PRIMARY KEY ("LichLopId");

ALTER TABLE ONLY public."LopHoc"
    ADD CONSTRAINT "LopHoc_pkey" PRIMARY KEY ("LopHocId");

ALTER TABLE ONLY public."MonHoc"
    ADD CONSTRAINT "MonHoc_pkey" PRIMARY KEY ("MonHocId");

ALTER TABLE ONLY public."NguoiDung"
    ADD CONSTRAINT "NguoiDung_pkey" PRIMARY KEY ("NguoiDungId");

ALTER TABLE ONLY public."PhieuThu"
    ADD CONSTRAINT "PhieuThu_pkey" PRIMARY KEY ("PhieuThuId");

ALTER TABLE ONLY public."PhongHoc"
    ADD CONSTRAINT "PhongHoc_pkey" PRIMARY KEY ("PhongHocId");

ALTER TABLE ONLY public."ThongBaoLop"
    ADD CONSTRAINT "ThongBaoLop_pkey" PRIMARY KEY ("ThongBaoId");

ALTER TABLE ONLY public."BuoiHoc"
    ADD CONSTRAINT "UQ_BuoiHoc_Lop_Ngay" UNIQUE ("LopHocId", "Ngay");

ALTER TABLE ONLY public."DiemDanh"
    ADD CONSTRAINT "UQ_DiemDanh_BuoiHoc_HocVien" UNIQUE ("BuoiHocId", "HocVienId");

ALTER TABLE ONLY public."Diem"
    ADD CONSTRAINT "UQ_Diem_HocVien_Lop_DauDiem" UNIQUE ("HocVienId", "LopHocId", "DauDiemId");

ALTER TABLE ONLY public."GhiDanh"
    ADD CONSTRAINT "UQ_GhiDanh_HocVien_Lop" UNIQUE ("HocVienId", "LopHocId");

ALTER TABLE ONLY public."GiaoVien"
    ADD CONSTRAINT "UQ_GiaoVien_NguoiDung" UNIQUE ("NguoiDungId");

ALTER TABLE ONLY public."HocVien"
    ADD CONSTRAINT "UQ_HocVien_NguoiDung" UNIQUE ("NguoiDungId");

ALTER TABLE ONLY public."LopHoc"
    ADD CONSTRAINT "UQ_LopHoc_MaLop" UNIQUE ("MaLop");

ALTER TABLE ONLY public."MonHoc"
    ADD CONSTRAINT "UQ_MonHoc_Ten" UNIQUE ("Ten");

ALTER TABLE ONLY public."NguoiDung"
    ADD CONSTRAINT "UQ_NguoiDung_TenDangNhap" UNIQUE ("TenDangNhap");

ALTER TABLE ONLY public."PhongHoc"
    ADD CONSTRAINT "UQ_PhongHoc_TenPhong" UNIQUE ("TenPhong");

-- Tong cong toan schema: 23 khoa chinh + 12 rang buoc UNIQUE (10 ALTER o tren + UQ_DonGiaThuLao_Mon_TrinhDo, UQ_BaiLam_BaiTap_HocVien inline).
-- Unique index bo phan UX_YeuCauHuyDangKy_ChoDuyet nam trong 05_ChiMuc.sql.

-- ============================================================
-- HE THONG QUAN LY TRUNG TAM NGOAI NGU - TIN HOC
-- CAC KHOA NGOAI GIUA CAC BANG
-- PostgreSQL / Supabase
-- Dong bo tu trung_tam_ngoai_ngu_backend/schema.sql (ban chuan, 26/12/2026).
-- 31 khoa ngoai that (gom FK_HocVien_PhuHuynh va cac FK cua 8 bang mo rong).
-- ============================================================

ALTER TABLE ONLY public."BuoiHoc"
    ADD CONSTRAINT "FK_BuoiHoc_LopHoc" FOREIGN KEY ("LopHocId") REFERENCES public."LopHoc"("LopHocId");

ALTER TABLE ONLY public."DauDiem"
    ADD CONSTRAINT "FK_DauDiem_KhoaHoc" FOREIGN KEY ("KhoaHocId") REFERENCES public."KhoaHoc"("KhoaHocId");

ALTER TABLE ONLY public."DiemDanh"
    ADD CONSTRAINT "FK_DiemDanh_BuoiHoc" FOREIGN KEY ("BuoiHocId") REFERENCES public."BuoiHoc"("BuoiHocId");

ALTER TABLE ONLY public."DiemDanh"
    ADD CONSTRAINT "FK_DiemDanh_HocVien" FOREIGN KEY ("HocVienId") REFERENCES public."HocVien"("HocVienId");

ALTER TABLE ONLY public."Diem"
    ADD CONSTRAINT "FK_Diem_DauDiem" FOREIGN KEY ("DauDiemId") REFERENCES public."DauDiem"("DauDiemId");

ALTER TABLE ONLY public."Diem"
    ADD CONSTRAINT "FK_Diem_HocVien" FOREIGN KEY ("HocVienId") REFERENCES public."HocVien"("HocVienId");

ALTER TABLE ONLY public."Diem"
    ADD CONSTRAINT "FK_Diem_LopHoc" FOREIGN KEY ("LopHocId") REFERENCES public."LopHoc"("LopHocId");

ALTER TABLE ONLY public."GhiDanh"
    ADD CONSTRAINT "FK_GhiDanh_HocVien" FOREIGN KEY ("HocVienId") REFERENCES public."HocVien"("HocVienId");

ALTER TABLE ONLY public."GhiDanh"
    ADD CONSTRAINT "FK_GhiDanh_LopHoc" FOREIGN KEY ("LopHocId") REFERENCES public."LopHoc"("LopHocId");

ALTER TABLE ONLY public."GiaoVien"
    ADD CONSTRAINT "FK_GiaoVien_NguoiDung" FOREIGN KEY ("NguoiDungId") REFERENCES public."NguoiDung"("NguoiDungId");

ALTER TABLE ONLY public."HocVien"
    ADD CONSTRAINT "FK_HocVien_NguoiDung" FOREIGN KEY ("NguoiDungId") REFERENCES public."NguoiDung"("NguoiDungId");

ALTER TABLE ONLY public."KhoaHoc"
    ADD CONSTRAINT "FK_KhoaHoc_MonHoc" FOREIGN KEY ("MonId") REFERENCES public."MonHoc"("MonHocId");

ALTER TABLE ONLY public."DonGiaThuLao"
    ADD CONSTRAINT "FK_DonGiaThuLao_MonHoc" FOREIGN KEY ("MonHocId") REFERENCES public."MonHoc"("MonHocId");

ALTER TABLE ONLY public."LichLop"
    ADD CONSTRAINT "FK_LichLop_LopHoc" FOREIGN KEY ("LopHocId") REFERENCES public."LopHoc"("LopHocId");

ALTER TABLE ONLY public."LopHoc"
    ADD CONSTRAINT "FK_LopHoc_GiaoVien" FOREIGN KEY ("GiaoVienId") REFERENCES public."GiaoVien"("GiaoVienId");

ALTER TABLE ONLY public."LopHoc"
    ADD CONSTRAINT "FK_LopHoc_KhoaHoc" FOREIGN KEY ("KhoaHocId") REFERENCES public."KhoaHoc"("KhoaHocId");

ALTER TABLE ONLY public."LopHoc"
    ADD CONSTRAINT "FK_LopHoc_PhongHoc" FOREIGN KEY ("PhongId") REFERENCES public."PhongHoc"("PhongHocId");

ALTER TABLE ONLY public."PhieuThu"
    ADD CONSTRAINT "FK_PhieuThu_GhiDanh" FOREIGN KEY ("GhiDanhId") REFERENCES public."GhiDanh"("GhiDanhId");

ALTER TABLE ONLY public."PhieuThu"
    ADD CONSTRAINT "FK_PhieuThu_NguoiThu" FOREIGN KEY ("NguoiThuId") REFERENCES public."NguoiDung"("NguoiDungId");

ALTER TABLE ONLY public."ThongBaoLop"
    ADD CONSTRAINT "FK_ThongBaoLop_LopHoc" FOREIGN KEY ("LopHocId") REFERENCES public."LopHoc"("LopHocId");

ALTER TABLE ONLY public."HocVien"
    ADD CONSTRAINT "FK_HocVien_PhuHuynh" FOREIGN KEY ("PhuHuynhNguoiDungId") REFERENCES public."NguoiDung"("NguoiDungId");

ALTER TABLE ONLY public."TaiLieu"
    ADD CONSTRAINT "FK_TaiLieu_LopHoc" FOREIGN KEY ("LopHocId") REFERENCES public."LopHoc"("LopHocId");

ALTER TABLE ONLY public."BaiTap"
    ADD CONSTRAINT "FK_BaiTap_LopHoc" FOREIGN KEY ("LopHocId") REFERENCES public."LopHoc"("LopHocId");

ALTER TABLE ONLY public."BaiLam"
    ADD CONSTRAINT "FK_BaiLam_BaiTap" FOREIGN KEY ("BaiTapId") REFERENCES public."BaiTap"("BaiTapId");

ALTER TABLE ONLY public."BaiLam"
    ADD CONSTRAINT "FK_BaiLam_HocVien" FOREIGN KEY ("HocVienId") REFERENCES public."HocVien"("HocVienId");

ALTER TABLE ONLY public."YeuCauHoTro"
    ADD CONSTRAINT "FK_YeuCauHoTro_NguoiDung" FOREIGN KEY ("NguoiDungId") REFERENCES public."NguoiDung"("NguoiDungId");

ALTER TABLE ONLY public."ThongBaoDaDoc"
    ADD CONSTRAINT "FK_ThongBaoDaDoc_ThongBao" FOREIGN KEY ("ThongBaoId") REFERENCES public."ThongBaoLop"("ThongBaoId") ON DELETE CASCADE;

ALTER TABLE ONLY public."ThongBaoDaDoc"
    ADD CONSTRAINT "FK_ThongBaoDaDoc_NguoiDung" FOREIGN KEY ("NguoiDungId") REFERENCES public."NguoiDung"("NguoiDungId");

ALTER TABLE ONLY public."YeuCauHuyDangKy"
    ADD CONSTRAINT "FK_YeuCauHuyDangKy_HocVien" FOREIGN KEY ("HocVienId") REFERENCES public."HocVien"("HocVienId");

ALTER TABLE ONLY public."YeuCauHuyDangKy"
    ADD CONSTRAINT "FK_YeuCauHuyDangKy_LopHoc" FOREIGN KEY ("LopHocId") REFERENCES public."LopHoc"("LopHocId");

ALTER TABLE ONLY public."YeuCauHuyDangKy"
    ADD CONSTRAINT "FK_YeuCauHuyDangKy_NguoiXuLy" FOREIGN KEY ("NguoiXuLyId") REFERENCES public."NguoiDung"("NguoiDungId");

-- ============================================================
-- HE THONG QUAN LY TRUNG TAM NGOAI NGU - TIN HOC
-- BAT ROW LEVEL SECURITY CHO CAC BANG
-- PostgreSQL / Supabase
-- Dong bo tu trung_tam_ngoai_ngu_backend/schema.sql (ban chuan, 26/12/2026).
-- 23 bang duoc bat RLS (backend kiem quyen bang JWT middleware; schema chua dinh nghia policy).
-- ============================================================

ALTER TABLE public."DonGiaThuLao" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."BuoiHoc" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."DauDiem" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."Diem" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."DiemDanh" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."GhiDanh" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."GiaoVien" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."HocVien" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."KhoaHoc" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."LichLop" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."LopHoc" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."MonHoc" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."NguoiDung" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."PhieuThu" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."PhongHoc" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."ThongBaoLop" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."TaiLieu" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."BaiTap" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."BaiLam" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."TinTuc" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."YeuCauHoTro" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."ThongBaoDaDoc" ENABLE ROW LEVEL SECURITY;

ALTER TABLE public."YeuCauHuyDangKy" ENABLE ROW LEVEL SECURITY;

-- ============================================================
-- HE THONG QUAN LY TRUNG TAM NGOAI NGU - TIN HOC
-- CHI MUC (INDEX) CHO CAC BANG MO RONG
-- PostgreSQL / Supabase
-- Dong bo tu trung_tam_ngoai_ngu_backend/schema.sql (ban chuan, 26/12/2026).
-- 10 chi muc thuong + 1 unique index bo phan UX_YeuCauHuyDangKy_ChoDuyet.
-- ============================================================

CREATE INDEX "IX_TaiLieu_LopHoc" ON public."TaiLieu" ("LopHocId");

CREATE INDEX "IX_BaiTap_LopHoc" ON public."BaiTap" ("LopHocId");

CREATE INDEX "IX_BaiLam_HocVien" ON public."BaiLam" ("HocVienId");

CREATE INDEX "IX_YeuCauHoTro_NguoiDung" ON public."YeuCauHoTro" ("NguoiDungId");

CREATE INDEX "IX_ThongBaoLop_LopHoc" ON public."ThongBaoLop" ("LopHocId");

CREATE INDEX "IX_ThongBaoDaDoc_NguoiDung" ON public."ThongBaoDaDoc" ("NguoiDungId");

CREATE INDEX "IX_YeuCauHuyDangKy_HocVien" ON public."YeuCauHuyDangKy" ("HocVienId");

CREATE INDEX "IX_YeuCauHuyDangKy_LopHoc" ON public."YeuCauHuyDangKy" ("LopHocId");

CREATE INDEX "IX_YeuCauHuyDangKy_GhiDanh" ON public."YeuCauHuyDangKy" ("GhiDanhId");

CREATE INDEX "IX_YeuCauHuyDangKy_NguoiXuLy" ON public."YeuCauHuyDangKy" ("NguoiXuLyId");

CREATE UNIQUE INDEX "UX_YeuCauHuyDangKy_ChoDuyet" ON public."YeuCauHuyDangKy" ("GhiDanhId") WHERE "TrangThai" = 'ChoDuyet';

-- ============================================================
-- HE THONG QUAN LY TRUNG TAM NGOAI NGU - TIN HOC
-- FUNCTION HO TRO DIEM DANH VA TINH DIEM
-- PostgreSQL / Supabase
-- Dong bo tu trung_tam_ngoai_ngu_backend/schema.sql (ban chuan, 26/12/2026).
-- DiemDanhNhieuHocVien, TinhDiemTongKet.
-- ============================================================

CREATE OR REPLACE FUNCTION public."DiemDanhNhieuHocVien"(danhsach jsonb) RETURNS integer
    LANGUAGE plpgsql
    AS $$
DECLARE
    BanGhi JSONB;
    SoLuong INTEGER := 0;
BEGIN
    FOR BanGhi IN
        SELECT value
        FROM jsonb_array_elements(DanhSach)
    LOOP
        INSERT INTO public."DiemDanh" (
            "BuoiHocId",
            "HocVienId",
            "TrangThai",
            "GhiChu"
        )
        VALUES (
            (BanGhi->>'BuoiHocId')::INTEGER,
            (BanGhi->>'HocVienId')::INTEGER,
            BanGhi->>'TrangThai',
            BanGhi->>'GhiChu'
        )
        ON CONFLICT ("BuoiHocId", "HocVienId")
        DO UPDATE SET
            "TrangThai" = EXCLUDED."TrangThai",
            "GhiChu" = EXCLUDED."GhiChu";

        SoLuong := SoLuong + 1;
    END LOOP;

    RETURN SoLuong;
END;
$$;

CREATE OR REPLACE FUNCTION public."TinhDiemTongKet"(p_hocvienid integer, p_lophocid integer) RETURNS numeric
    LANGUAGE plpgsql
    AS $$
DECLARE
    DiemTongKet NUMERIC;
    TongHeSo NUMERIC;
    SoDauDiem INTEGER;
    SoDiemDaNhap INTEGER;
BEGIN
    -- Kiểm tra tổng hệ số của khóa học
    SELECT
        COALESCE(SUM("HeSo"), 0),
        COUNT(*)
    INTO TongHeSo, SoDauDiem
    FROM public."DauDiem" DD
    JOIN public."LopHoc" LH
        ON LH."KhoaHocId" = DD."KhoaHocId"
    WHERE LH."LopHocId" = p_LopHocId;

    IF SoDauDiem = 0 OR TongHeSo <> 1 THEN
        RAISE EXCEPTION
            'Cấu hình đầu điểm hoặc tổng hệ số không hợp lệ';
    END IF;

    -- Kiểm tra số đầu điểm đã nhập
    SELECT COUNT(*)
    INTO SoDiemDaNhap
    FROM public."Diem" D
    JOIN public."DauDiem" DD
        ON DD."DauDiemId" = D."DauDiemId"
    WHERE D."HocVienId" = p_HocVienId
      AND D."LopHocId" = p_LopHocId;

    IF SoDiemDaNhap <> SoDauDiem THEN
        RAISE EXCEPTION
            'Chưa nhập đủ điểm thành phần cho học viên';
    END IF;

    -- Tính điểm tổng kết theo hệ số
    SELECT ROUND(SUM(D."DiemSo" * DD."HeSo"), 2)
    INTO DiemTongKet
    FROM public."Diem" D
    JOIN public."DauDiem" DD
        ON DD."DauDiemId" = D."DauDiemId"
    WHERE D."HocVienId" = p_HocVienId
      AND D."LopHocId" = p_LopHocId;

    RETURN DiemTongKet;
END;
$$;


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


-- ============================================================
-- HE THONG QUAN LY TRUNG TAM NGOAI NGU - TIN HOC
-- TRIGGER KICH HOAT KIEM TRA NGHIEP VU
-- PostgreSQL / Supabase
-- Dong bo tu trung_tam_ngoai_ngu_backend/schema.sql (ban chuan, 26/12/2026).
-- TriggerKiemTraSiSo, TriggerKiemTraTrungLichHocVien, TriggerKiemTraTrungLich.
-- ============================================================

DROP TRIGGER IF EXISTS "TriggerKiemTraSiSo" ON public."GhiDanh";
CREATE TRIGGER "TriggerKiemTraSiSo" BEFORE INSERT OR UPDATE ON public."GhiDanh" FOR EACH ROW EXECUTE FUNCTION public."KiemTraSiSoGhiDanh"();

DROP TRIGGER IF EXISTS "TriggerKiemTraTrungLichHocVien" ON public."GhiDanh";
CREATE TRIGGER "TriggerKiemTraTrungLichHocVien" BEFORE INSERT OR UPDATE ON public."GhiDanh" FOR EACH ROW EXECUTE FUNCTION public."KiemTraTrungLichHocVien"();

DROP TRIGGER IF EXISTS "TriggerKiemTraTrungLich" ON public."LichLop";
CREATE TRIGGER "TriggerKiemTraTrungLich" BEFORE INSERT OR UPDATE ON public."LichLop" FOR EACH ROW EXECUTE FUNCTION public."KiemTraTrungLich"();


-- ============================================================
-- HE THONG QUAN LY TRUNG TAM NGOAI NGU - TIN HOC
-- FUNCTION BAO CAO VA CANH BAO
-- PostgreSQL / Supabase
-- Dong bo tu trung_tam_ngoai_ngu_backend/schema.sql (ban chuan, 26/12/2026).
-- BaoCaoChuyenCan, BaoCaoCongNo, BaoCaoDoanhThu, BaoCaoThuLaoGiaoVien, CanhBaoVangQua20.
-- ============================================================

CREATE OR REPLACE FUNCTION public."BaoCaoChuyenCan"(p_tu date DEFAULT NULL::date, p_den date DEFAULT NULL::date) RETURNS TABLE("LopHocId" integer, "MaLop" text, "TongLuotDiemDanh" bigint, "CoMat" bigint, "DiMuon" bigint, "VangCoPhep" bigint, "VangKhongPhep" bigint, "TyLeChuyenCan" numeric)
    LANGUAGE sql
    AS $$
    SELECT
        LH."LopHocId",
        LH."MaLop"::TEXT,
        COUNT(DD."DiemDanhId"),
        COUNT(DD."DiemDanhId") FILTER (
            WHERE DD."TrangThai" = 'CoMat'
        ),
        COUNT(DD."DiemDanhId") FILTER (
            WHERE DD."TrangThai" = 'DiMuon'
        ),
        COUNT(DD."DiemDanhId") FILTER (
            WHERE DD."TrangThai" = 'VangCoPhep'
        ),
        COUNT(DD."DiemDanhId") FILTER (
            WHERE DD."TrangThai" = 'VangKhongPhep'
        ),
        ROUND(
            100.0 * COUNT(DD."DiemDanhId") FILTER (
                WHERE DD."TrangThai" IN ('CoMat', 'DiMuon')
            ) / NULLIF(COUNT(DD."DiemDanhId"), 0),
            2
        )
    FROM public."LopHoc" LH
    LEFT JOIN public."BuoiHoc" BH
        ON BH."LopHocId" = LH."LopHocId"
    LEFT JOIN public."DiemDanh" DD
        ON DD."BuoiHocId" = BH."BuoiHocId"
    WHERE (p_Tu IS NULL OR BH."Ngay" >= p_Tu)
      AND (p_Den IS NULL OR BH."Ngay" <= p_Den)
    GROUP BY LH."LopHocId", LH."MaLop"
    ORDER BY LH."LopHocId";
$$;

CREATE OR REPLACE FUNCTION public."BaoCaoCongNo"(p_lophocid integer DEFAULT NULL::integer) RETURNS TABLE("HocVienId" integer, "HoTen" text, "MaLop" text, "HocPhi" numeric, "DaDong" numeric, "ConNo" numeric)
    LANGUAGE plpgsql
    AS $$
BEGIN
    RETURN QUERY
    SELECT
        HV."HocVienId",
        HV."HoTen"::TEXT,
        LH."MaLop"::TEXT,
        KH."HocPhi"::NUMERIC,
        COALESCE(SUM(PT."SoTien"), 0)::NUMERIC,
        GREATEST(
            KH."HocPhi"::NUMERIC
            - COALESCE(SUM(PT."SoTien"), 0),
            0
        )::NUMERIC
    FROM public."GhiDanh" GD
    JOIN public."HocVien" HV
        ON HV."HocVienId" = GD."HocVienId"
    JOIN public."LopHoc" LH
        ON LH."LopHocId" = GD."LopHocId"
    JOIN public."KhoaHoc" KH
        ON KH."KhoaHocId" = LH."KhoaHocId"
    LEFT JOIN public."PhieuThu" PT
        ON PT."GhiDanhId" = GD."GhiDanhId"
    WHERE LOWER(TRIM(GD."TrangThai")) = 'danghoc'
      AND (p_LopHocId IS NULL OR LH."LopHocId" = p_LopHocId)
    GROUP BY
        HV."HocVienId",
        HV."HoTen",
        LH."MaLop",
        KH."HocPhi";
END;
$$;

CREATE OR REPLACE FUNCTION public."BaoCaoDoanhThu"() RETURNS TABLE("KhoaHocId" integer, "TenKhoaHoc" text, "SoLuotGhiDanh" bigint, "TongDoanhThu" numeric)
    LANGUAGE sql
    AS $$
    SELECT
        KH."KhoaHocId",
        KH."Ten"::TEXT,
        COUNT(DISTINCT GD."GhiDanhId"),
        COALESCE(SUM(PT."SoTien"), 0)::NUMERIC
    FROM public."KhoaHoc" KH
    LEFT JOIN public."LopHoc" LH
        ON LH."KhoaHocId" = KH."KhoaHocId"
    LEFT JOIN public."GhiDanh" GD
        ON GD."LopHocId" = LH."LopHocId"
    LEFT JOIN public."PhieuThu" PT
        ON PT."GhiDanhId" = GD."GhiDanhId"
    GROUP BY KH."KhoaHocId", KH."Ten"
    ORDER BY KH."KhoaHocId";
$$;

CREATE OR REPLACE FUNCTION public."BaoCaoThuLaoGiaoVien"() RETURNS TABLE("GiaoVienId" integer, "HoTen" text, "SoBuoiDaLenLich" bigint, "SoTietDuKien" bigint, "ThuLaoMoiTiet" numeric, "TongThuLaoDuKien" numeric)
    LANGUAGE sql
    AS $$
    WITH buoi_tiet AS (
        SELECT
            LH."GiaoVienId",
            BH."BuoiHocId",
            CEIL(
                EXTRACT(EPOCH FROM (LL."GioKetThuc" - LL."GioBatDau"))
                / 60.0 / 45
            )::NUMERIC AS so_tiet,
            COALESCE(DG."DonGiaMoiTiet", GV."ThuLaoMoiTiet")::NUMERIC AS don_gia,
            LH."HeSoKho"::NUMERIC AS he_so_kho
        FROM public."LopHoc" LH
        JOIN public."GiaoVien" GV
            ON GV."GiaoVienId" = LH."GiaoVienId"
        JOIN public."KhoaHoc" KH
            ON KH."KhoaHocId" = LH."KhoaHocId"
        JOIN public."BuoiHoc" BH
            ON BH."LopHocId" = LH."LopHocId"
        JOIN LATERAL (
            SELECT X."GioBatDau", X."GioKetThuc"
            FROM public."LichLop" X
            WHERE X."LopHocId" = LH."LopHocId"
              AND X."ThuTrongTuan" = EXTRACT(ISODOW FROM BH."Ngay")::INT + 1
            ORDER BY X."GioBatDau"
            LIMIT 1
        ) LL ON TRUE
        LEFT JOIN public."DonGiaThuLao" DG
            ON DG."MonHocId" = KH."MonId"
           AND DG."TrinhDo" = COALESCE(GV."TrinhDo", '')
        WHERE LH."TrangThai" <> 'HUY'
          AND BH."TrangThai" <> 'Huy'
    ),
    tong AS (
        SELECT
            BT."GiaoVienId",
            COUNT(BT."BuoiHocId")::BIGINT AS so_buoi,
            COALESCE(SUM(BT.so_tiet), 0)::NUMERIC AS so_tiet,
            COALESCE(SUM(BT.so_tiet * BT.don_gia * BT.he_so_kho), 0)::NUMERIC AS tong_thu_lao
        FROM buoi_tiet BT
        GROUP BY BT."GiaoVienId"
    )
    SELECT
        GV."GiaoVienId",
        GV."HoTen"::TEXT,
        COALESCE(T.so_buoi, 0)::BIGINT,
        COALESCE(T.so_tiet, 0)::BIGINT,
        CASE
            WHEN COALESCE(T.so_tiet, 0) > 0
                THEN ROUND(T.tong_thu_lao / T.so_tiet, 2)
            ELSE GV."ThuLaoMoiTiet"::NUMERIC
        END,
        ROUND(COALESCE(T.tong_thu_lao, 0), 2)::NUMERIC
    FROM public."GiaoVien" GV
    LEFT JOIN tong T
        ON T."GiaoVienId" = GV."GiaoVienId"
    ORDER BY GV."GiaoVienId";
$$;

CREATE OR REPLACE FUNCTION public."CanhBaoVangQua20"(p_lophocid integer DEFAULT NULL::integer) RETURNS TABLE("HocVienId" integer, "HoTen" text, "LopHocId" integer, "MaLop" text, "TongSoBuoi" bigint, "SoBuoiVang" bigint, "TyLeVang" numeric)
    LANGUAGE sql
    AS $$
    SELECT
        HV."HocVienId",
        HV."HoTen"::TEXT,
        LH."LopHocId",
        LH."MaLop"::TEXT,
        COUNT(DD."DiemDanhId"),
        COUNT(DD."DiemDanhId") FILTER (
            WHERE DD."TrangThai" IN ('VangCoPhep', 'VangKhongPhep')
        ),
        ROUND(
            100.0 * COUNT(DD."DiemDanhId") FILTER (
                WHERE DD."TrangThai" IN ('VangCoPhep', 'VangKhongPhep')
            ) / NULLIF(COUNT(DD."DiemDanhId"), 0),
            2
        )
    FROM public."GhiDanh" GD
    JOIN public."HocVien" HV
        ON HV."HocVienId" = GD."HocVienId"
    JOIN public."LopHoc" LH
        ON LH."LopHocId" = GD."LopHocId"
    JOIN public."BuoiHoc" BH
        ON BH."LopHocId" = LH."LopHocId"
    JOIN public."DiemDanh" DD
        ON DD."BuoiHocId" = BH."BuoiHocId"
       AND DD."HocVienId" = HV."HocVienId"
    WHERE LOWER(TRIM(GD."TrangThai")) = 'danghoc'
      AND (p_LopHocId IS NULL OR LH."LopHocId" = p_LopHocId)
    GROUP BY
        HV."HocVienId",
        HV."HoTen",
        LH."LopHocId",
        LH."MaLop"
    HAVING
        COUNT(DD."DiemDanhId") FILTER (
            WHERE DD."TrangThai" IN ('VangCoPhep', 'VangKhongPhep')
        ) * 100.0 / NULLIF(COUNT(DD."DiemDanhId"), 0) > 20
    ORDER BY LH."LopHocId", HV."HocVienId";
$$;
