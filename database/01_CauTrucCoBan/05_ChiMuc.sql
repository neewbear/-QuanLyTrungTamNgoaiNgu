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
