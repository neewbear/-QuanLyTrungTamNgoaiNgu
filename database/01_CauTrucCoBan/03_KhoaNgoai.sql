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
