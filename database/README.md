# CƠ SỞ DỮ LIỆU – HỆ THỐNG QUẢN LÝ TRUNG TÂM NGOẠI NGỮ – TIN HỌC

## 1. Giới thiệu

Thư mục này chứa mã nguồn SQL của phần cơ sở dữ liệu, được đồng bộ với bản chuẩn `trung_tam_ngoai_ngu_backend/schema.sql` (cập nhật 26/12/2026): **23 bảng** (15 bảng lõi + 8 bảng mở rộng), 22 cột identity, 23 khóa chính, 12 ràng buộc UNIQUE + 1 unique index bộ phận, 31 khóa ngoại, 33 ràng buộc CHECK, 11 chỉ mục, **10 hàm SQL**, **3 trigger** và 23 bảng bật RLS.

Hệ quản trị cơ sở dữ liệu sử dụng: **PostgreSQL 17 / Supabase** (bản demo dùng PGlite tương thích PostgreSQL).

## 2. Cấu trúc thư mục

| Thư mục | Nội dung |
|---|---|
| `00_Backup/` | Bản sao schema đầy đủ (`schema_full_backup.sql`, đồng bộ với `schema.sql`) để đối chiếu. |
| `01_CauTrucCoBan/` | `01_TaoBang.sql` (23 bảng + cột bổ sung + identity), `02_KhoaChinh_Unique.sql`, `03_KhoaNgoai.sql`, `04_BatRLS.sql`, `05_ChiMuc.sql` và file tổng hợp `00_TaoMoiCSDL_TheoThuTu.sql`. |
| `02_DuLieuMau/` | Ghi chú về dữ liệu mẫu (`trung_tam_ngoai_ngu_backend/seed.sql`). |
| `03_NghiepVuCoBan/` | `DiemDanhNhieuHocVien`, `TinhDiemTongKet`. |
| `04_NghiepVuDacThu/` | `KiemTraSiSoGhiDanh`, `KiemTraTrungLich`, `KiemTraTrungLichHocVien` và 3 trigger tương ứng (`TriggerKiemTraSiSo`, `TriggerKiemTraTrungLichHocVien`, `TriggerKiemTraTrungLich`). |
| `05_BaoCaoThongKe/` | `BaoCaoChuyenCan`, `BaoCaoCongNo`, `BaoCaoDoanhThu`, `BaoCaoThuLaoGiaoVien`, `CanhBaoVangQua20`. |
| `06_KiemThu/` | Ghi chú kiểm thử CSDL và nơi lưu kết quả kiểm thử. |

## 3. Hướng dẫn triển khai

Có hai cách tham khảo mã nguồn:

**Cách 1 – Sử dụng file tổng hợp**

Chạy `01_CauTrucCoBan/00_TaoMoiCSDL_TheoThuTu.sql` — file tổng hợp theo đúng thứ tự: tạo bảng → khóa chính/UNIQUE → khóa ngoại → bật RLS → chỉ mục → function → trigger → function báo cáo.

**Cách 2 – Theo dõi từng thành phần**

Chạy lần lượt trên CSDL mới:

1. `01_CauTrucCoBan/01_TaoBang.sql`
2. `01_CauTrucCoBan/02_KhoaChinh_Unique.sql`
3. `01_CauTrucCoBan/03_KhoaNgoai.sql`
4. `01_CauTrucCoBan/04_BatRLS.sql`
5. `01_CauTrucCoBan/05_ChiMuc.sql`
6. `03_NghiepVuCoBan/01_Function_NghiepVu.sql`
7. `04_NghiepVuDacThu/01_Function_KiemTra.sql` rồi `04_NghiepVuDacThu/02_Trigger.sql`
8. `05_BaoCaoThongKe/01_Function_BaoCao.sql`

**Lưu ý:** Hai cách trên là hai phương án thay thế nhau. Không chạy file tổng hợp rồi chạy lại các file thành phần trên cùng một CSDL, vì có thể phát sinh lỗi do đối tượng đã tồn tại.

Các script tạo mới chỉ dành cho môi trường chưa có các đối tượng tương ứng. **Không chạy thô `schema.sql`/`seed.sql` hoặc các script trong thư mục này trên Supabase đang chứa dữ liệu của dự án** — với DB đã có dữ liệu chỉ chạy `npm run migrate` trong `trung_tam_ngoai_ngu_backend`.

## 4. Các thành phần cơ sở dữ liệu

Cấu trúc hiện tại gồm:

- 23 bảng dữ liệu (15 bảng lõi + 8 bảng mở rộng: `DonGiaThuLao`, `TaiLieu`, `BaiTap`, `BaiLam`, `TinTuc`, `YeuCauHoTro`, `ThongBaoDaDoc`, `YeuCauHuyDangKy`).
- 22 cột identity (bảng `ThongBaoDaDoc` dùng khóa chính ghép).
- 23 khóa chính.
- 12 ràng buộc UNIQUE + 1 unique index bộ phận `UX_YeuCauHuyDangKy_ChoDuyet`.
- 31 khóa ngoại thật.
- 33 ràng buộc CHECK.
- 11 chỉ mục.
- 10 hàm SQL phục vụ nghiệp vụ và báo cáo.
- 3 trigger xử lý nghiệp vụ.
- 23 bảng được bật Row Level Security (RLS).

Các nghiệp vụ đáng chú ý:

- Kiểm tra sĩ số khi học viên đăng ký lớp (`TriggerKiemTraSiSo`).
- Chặn trùng lịch giáo viên/phòng học (`TriggerKiemTraTrungLich`).
- Chặn học viên đang học/bảo lưu đăng ký hai lớp trùng thứ + giờ + khoảng ngày (`TriggerKiemTraTrungLichHocVien`).
- Điểm danh nhiều học viên; tính điểm tổng kết.
- Theo dõi chuyên cần và cảnh báo tình trạng vắng học.
- Tổng hợp công nợ, doanh thu và thù lao giáo viên (có đơn giá theo môn + trình độ giáo viên).

## 5. Lưu ý về dữ liệu và bảo mật

- `00_Backup/schema_full_backup.sql` là bản sao đầy đủ của `trung_tam_ngoai_ngu_backend/schema.sql` (schema-only, không chứa `INSERT`/`COPY` dữ liệu mẫu).
- Dữ liệu mẫu nằm ở `trung_tam_ngoai_ngu_backend/seed.sql` (kèm `pglite-data.tar.gz` cho bản demo Render); chỉ chạy trên CSDL mới.
- Các bảng đã bật RLS nhưng schema không định nghĩa policy; backend kiểm soát quyền truy cập bằng JWT + middleware `authorize(...)` (kết nối owner). Việc cấu hình policy cần được thực hiện và đánh giá riêng khi triển khai quyền truy cập.
- Không đưa thông tin kết nối, mật khẩu hoặc khóa bí mật của Supabase vào repository.

## 6. Kiểm chứng

Cấu trúc trong thư mục này đã được chạy thử trên PGlite mới (nạp `00_TaoMoiCSDL_TheoThuTu.sql` rồi `seed.sql`): 23 bảng, 22 identity, 23 PK, 12 UNIQUE, 31 FK, 33 CHECK, 11 chỉ mục, 10 function, 3 trigger, 23 bảng RLS; dữ liệu mẫu khớp 262 người dùng, 20 lớp, 252 ghi danh, 2.110 điểm danh, 247 phiếu thu. Kết quả kiểm thử chi tiết ở `docs/KIEM_THU.md` và `docs/test-results.txt`.
