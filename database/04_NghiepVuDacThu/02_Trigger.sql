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
