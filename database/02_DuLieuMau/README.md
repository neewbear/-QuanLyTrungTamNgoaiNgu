# Dữ liệu mẫu

Dữ liệu mẫu của dự án nằm tại `trung_tam_ngoai_ngu_backend/seed.sql` (chạy sau `schema.sql` trên CSDL mới; kèm bước tạo 4 tài khoản demo trong backend). Bản demo trên Render dùng bộ dữ liệu đã nạp sẵn trong `pglite-data.tar.gz`.

- `seed.sql` sinh 6 môn, 6 khóa học, 20 lớp, 40 lịch học, 10 giáo viên, 8 phòng, 250 học viên, 400 buổi học, 2.110 lượt điểm danh, 18 đầu điểm, 264 điểm, 247 phiếu thu, 54 thông báo lớp, 80 tài liệu, 80 bài tập, 303 bài làm, 8 tin tức, 6 yêu cầu hỗ trợ, 12 đơn giá thù lao, 2 yêu cầu hủy đăng ký mẫu (1 chờ duyệt, 1 bị từ chối).
- Quy ước học phí mẫu: công nợ chỉ còn ở 5 lớp `SAP_KHAI_GIANG` (chưa tới ngày khai giảng nên chưa khóa học); mọi ghi danh lớp `DANG_HOC`/`DA_KET_THUC` đã đóng đủ học phí.
- Kiểm tra tự động: `npm run check-seed` và `npm run check-schedule` trong `trung_tam_ngoai_ngu_backend`.

Không chạy `seed.sql` trên CSDL đang có dữ liệu thật; không sửa `pglite-data` trực tiếp khi chạy test (sao chép sang thư mục tạm).
