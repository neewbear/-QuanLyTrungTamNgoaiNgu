-- INT4211 - De tai 20: Quan ly trung tam ngoai ngu - tin hoc
-- Chay file nay tren PostgreSQL/Supabase truoc khi chay seed.sql.

CREATE TABLE IF NOT EXISTS nguoi_dung (
  id BIGSERIAL PRIMARY KEY,
  ho_ten VARCHAR(150) NOT NULL,
  email VARCHAR(150) NOT NULL UNIQUE,
  mat_khau_hash TEXT NOT NULL,
  vai_tro VARCHAR(20) NOT NULL CHECK (vai_tro IN ('ADMIN','STAFF','TEACHER','STUDENT','PARENT')),
  trang_thai BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS mon_hoc (
  id BIGSERIAL PRIMARY KEY,
  ten VARCHAR(120) NOT NULL UNIQUE,
  mo_ta TEXT
);

CREATE TABLE IF NOT EXISTS khoa_hoc (
  id BIGSERIAL PRIMARY KEY,
  mon_id BIGINT NOT NULL REFERENCES mon_hoc(id),
  ten VARCHAR(150) NOT NULL,
  trinh_do VARCHAR(80) NOT NULL,
  so_buoi INTEGER NOT NULL CHECK (so_buoi > 0),
  hoc_phi NUMERIC(12,2) NOT NULL CHECK (hoc_phi >= 0),
  trang_thai VARCHAR(20) NOT NULL DEFAULT 'DANG_MO'
    CHECK (trang_thai IN ('DANG_MO','TAM_DUNG','DA_DONG'))
);

CREATE TABLE IF NOT EXISTS phong_hoc (
  id BIGSERIAL PRIMARY KEY,
  ten VARCHAR(80) NOT NULL UNIQUE,
  suc_chua INTEGER NOT NULL CHECK (suc_chua > 0),
  trang_thai BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE IF NOT EXISTS giao_vien (
  id BIGSERIAL PRIMARY KEY,
  nguoi_dung_id BIGINT UNIQUE REFERENCES nguoi_dung(id),
  ho_ten VARCHAR(150) NOT NULL,
  chuyen_mon VARCHAR(150),
  thu_lao_moi_tiet NUMERIC(12,2) NOT NULL DEFAULT 0 CHECK (thu_lao_moi_tiet >= 0)
);

CREATE TABLE IF NOT EXISTS hoc_vien (
  id BIGSERIAL PRIMARY KEY,
  nguoi_dung_id BIGINT UNIQUE REFERENCES nguoi_dung(id),
  ho_ten VARCHAR(150) NOT NULL,
  ngay_sinh DATE,
  sdt VARCHAR(20),
  email_phu_huynh VARCHAR(150)
);

CREATE TABLE IF NOT EXISTS lop_hoc (
  id BIGSERIAL PRIMARY KEY,
  khoa_hoc_id BIGINT NOT NULL REFERENCES khoa_hoc(id),
  ma_lop VARCHAR(40) NOT NULL UNIQUE,
  giao_vien_id BIGINT NOT NULL REFERENCES giao_vien(id),
  phong_id BIGINT NOT NULL REFERENCES phong_hoc(id),
  si_so_toi_da INTEGER NOT NULL CHECK (si_so_toi_da > 0),
  khai_giang DATE NOT NULL,
  be_giang DATE NOT NULL,
  trang_thai VARCHAR(20) NOT NULL DEFAULT 'SAP_KHAI_GIANG'
    CHECK (trang_thai IN ('SAP_KHAI_GIANG','DANG_HOC','DA_KET_THUC','HUY')),
  CHECK (be_giang >= khai_giang)
);

CREATE TABLE IF NOT EXISTS lich_lop (
  id BIGSERIAL PRIMARY KEY,
  lop_id BIGINT NOT NULL REFERENCES lop_hoc(id) ON DELETE CASCADE,
  thu_trong_tuan SMALLINT NOT NULL CHECK (thu_trong_tuan BETWEEN 1 AND 7),
  gio_bat_dau TIME NOT NULL,
  gio_ket_thuc TIME NOT NULL,
  CHECK (gio_ket_thuc > gio_bat_dau),
  UNIQUE (lop_id, thu_trong_tuan, gio_bat_dau, gio_ket_thuc)
);

CREATE TABLE IF NOT EXISTS buoi_hoc (
  id BIGSERIAL PRIMARY KEY,
  lop_id BIGINT NOT NULL REFERENCES lop_hoc(id) ON DELETE CASCADE,
  ngay DATE NOT NULL,
  so_thu_tu INTEGER NOT NULL CHECK (so_thu_tu > 0),
  trang_thai VARCHAR(20) NOT NULL DEFAULT 'CHUA_HOC'
    CHECK (trang_thai IN ('CHUA_HOC','DA_HOC','HUY')),
  ghi_chu TEXT,
  UNIQUE (lop_id, ngay),
  UNIQUE (lop_id, so_thu_tu)
);

CREATE TABLE IF NOT EXISTS ghi_danh (
  id BIGSERIAL PRIMARY KEY,
  hoc_vien_id BIGINT NOT NULL REFERENCES hoc_vien(id),
  lop_id BIGINT NOT NULL REFERENCES lop_hoc(id),
  ngay_ghi_danh DATE NOT NULL DEFAULT CURRENT_DATE,
  trang_thai VARCHAR(20) NOT NULL DEFAULT 'DANG_HOC'
    CHECK (trang_thai IN ('DANG_HOC','BAO_LUU','DA_HOAN_THANH','HUY')),
  UNIQUE (hoc_vien_id, lop_id)
);

CREATE TABLE IF NOT EXISTS diem_danh (
  id BIGSERIAL PRIMARY KEY,
  buoi_hoc_id BIGINT NOT NULL REFERENCES buoi_hoc(id) ON DELETE CASCADE,
  hoc_vien_id BIGINT NOT NULL REFERENCES hoc_vien(id),
  trang_thai VARCHAR(20) NOT NULL
    CHECK (trang_thai IN ('CO_MAT','VANG_PHEP','VANG_KHONG_PHEP','DI_TRE')),
  ghi_chu TEXT,
  nguoi_diem_danh BIGINT REFERENCES nguoi_dung(id),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (buoi_hoc_id, hoc_vien_id)
);

CREATE TABLE IF NOT EXISTS dau_diem (
  id BIGSERIAL PRIMARY KEY,
  khoa_hoc_id BIGINT NOT NULL REFERENCES khoa_hoc(id) ON DELETE CASCADE,
  ten VARCHAR(80) NOT NULL,
  he_so NUMERIC(6,3) NOT NULL CHECK (he_so > 0),
  UNIQUE (khoa_hoc_id, ten)
);

CREATE TABLE IF NOT EXISTS diem (
  id BIGSERIAL PRIMARY KEY,
  hoc_vien_id BIGINT NOT NULL REFERENCES hoc_vien(id),
  lop_id BIGINT NOT NULL REFERENCES lop_hoc(id) ON DELETE CASCADE,
  dau_diem_id BIGINT NOT NULL REFERENCES dau_diem(id),
  diem_so NUMERIC(4,2) NOT NULL CHECK (diem_so BETWEEN 0 AND 10),
  cong_bo BOOLEAN NOT NULL DEFAULT FALSE,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (hoc_vien_id, lop_id, dau_diem_id)
);

CREATE TABLE IF NOT EXISTS phieu_thu (
  id BIGSERIAL PRIMARY KEY,
  ghi_danh_id BIGINT NOT NULL REFERENCES ghi_danh(id),
  so_tien NUMERIC(12,2) NOT NULL CHECK (so_tien > 0),
  hinh_thuc VARCHAR(30) NOT NULL CHECK (hinh_thuc IN ('TIEN_MAT','CHUYEN_KHOAN')),
  thoi_diem TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  nguoi_thu_id BIGINT REFERENCES nguoi_dung(id),
  ghi_chu TEXT
);

CREATE TABLE IF NOT EXISTS thong_bao_lop (
  id BIGSERIAL PRIMARY KEY,
  lop_id BIGINT NOT NULL REFERENCES lop_hoc(id) ON DELETE CASCADE,
  tieu_de VARCHAR(180) NOT NULL,
  noi_dung TEXT NOT NULL,
  dang_luc TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  nguoi_tao_id BIGINT REFERENCES nguoi_dung(id)
);

CREATE INDEX IF NOT EXISTS idx_lop_giao_vien ON lop_hoc(giao_vien_id);
CREATE INDEX IF NOT EXISTS idx_lop_phong ON lop_hoc(phong_id);
CREATE INDEX IF NOT EXISTS idx_lich_thu ON lich_lop(thu_trong_tuan);
CREATE INDEX IF NOT EXISTS idx_buoi_ngay ON buoi_hoc(ngay);
CREATE INDEX IF NOT EXISTS idx_ghi_danh_lop ON ghi_danh(lop_id);
CREATE INDEX IF NOT EXISTS idx_diem_danh_hoc_vien ON diem_danh(hoc_vien_id);
