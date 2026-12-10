# Kiểm thử giao diện Android Admin

Tài liệu này dùng khi kiểm thử thủ công ứng dụng `admin-android` trên emulator
hoặc máy thật. Kết quả tổng hợp được ghi vào `docs/KIEM_THU.md`.

## 1. Chuẩn bị

```powershell
# 1. Chạy backend demo
cd trung_tam_ngoai_ngu_backend
$env:USE_PGLITE='true'; $env:PORT='3000'; node src/server.js

# 2. Emulator dùng 10.0.2.2 hoặc adb reverse
adb reverse tcp:3000 tcp:3000
```

- Cài APK: `adb install -r docs\dist\admin-release.apk`
- Địa chỉ API mặc định trên emulator: `http://127.0.0.1:3000/` (sau `adb reverse`)
  hoặc `http://10.0.2.2:3000/`.
- Tài khoản: `admin / Admin@123`, `giaovien01 / GiaoVien@123`.

## 2. Bộ test giao diện

| Mã | Màn hình | Thao tác | Kết quả mong đợi |
|---|---|---|---|
| UI01 | Đăng nhập | Nhập sai mật khẩu | Báo lỗi trong form, không vào dashboard |
| UI02 | Đăng nhập | `admin / Admin@123` | Vào dashboard, hiện tên và vai trò |
| UI03 | Dashboard | Kéo xuống để làm mới | Số liệu tải lại, không mất dữ liệu cũ |
| UI04 | Dashboard | Chạm thẻ "Học viên" | Mở danh sách học viên |
| UI05 | Danh sách lớp | Gõ "L08" vào ô tìm | Danh sách lọc đúng, không crash |
| UI06 | Chi tiết lớp | Mở lớp L08-2702 | Hiện lịch, sĩ số, giáo viên, phòng |
| UI07 | Điểm danh | Chọn lớp + buổi, bấm "Tất cả có mặt" | 4 trạng thái chuyển hết sang "Có mặt" |
| UI08 | Điểm danh | Lưu sau khi sửa trạng thái | Toast "Đã lưu điểm danh N học viên" |
| UI09 | Nhập điểm | Nhập 11 hoặc chữ vào ô điểm | Chặn lưu, báo điểm phải từ 0 đến 10 |
| UI10 | Học phí | Thu số tiền lớn hơn công nợ | Ô tiền báo lỗi, không tạo phiếu thu |
| UI11 | Tài khoản | Bấm "Đăng xuất" | Hiện hộp thoại xác nhận trước khi thoát |
| UI12 | Form lớp học | Xoay màn hình khi đang nhập | Dữ liệu form được giữ nguyên |

## 3. Kiểm tra trạng thái API

Mỗi màn hình danh sách cần kiểm tra đủ 3 trạng thái:

1. **Loading:** hiện `ProgressBar` khi đang tải.
2. **Empty:** hiện thông báo khi danh sách rỗng.
3. **Error:** ngắt backend rồi mở lại màn hình, phải có Toast/thông báo lỗi
   thay vì màn hình trắng.

## 4. Ghi nhận kết quả

- Chụp ảnh màn hình vào `docs/assets/` theo mẫu `admin-*.png`.
- Ghi mã UI, thiết bị, kết quả vào mục 3 của `docs/KIEM_THU.md`.
- Nếu phát hiện lỗi, thêm dòng vào mục 4 (lỗi phát hiện và đã sửa).
