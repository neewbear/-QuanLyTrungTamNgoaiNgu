# Kiểm thử cơ sở dữ liệu

Thư mục này ghi chú về kiểm thử CSDL. Bộ kiểm thử thực tế nằm trong `trung_tam_ngoai_ngu_backend/scripts/` và chạy trên bản sao PGlite tạm (không sửa `pglite-data` gốc):

- `npm run check-seed`: kiểm tra số lượng tối thiểu, quy tắc thời gian (giờ Việt Nam), quy ước học phí trước khai giảng, mã lớp, trùng lịch học viên.
- `npm run check-schedule`: kiểm tra trùng phòng/giáo viên, sĩ số, buổi học trong khoảng khai giảng – bế giảng, mã lớp.
- `node scripts/test-25-cases.js`, `node scripts/test-admin-content.js`, `node scripts/test-tuition-gate.js`: kiểm thử API thật (44 + 49 + 38 kiểm tra).

Kết quả kiểm thử tổng hợp: `docs/KIEM_THU.md`; log chạy lại ngày 26/12/2026: `docs/test-results.txt`.
