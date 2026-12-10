# Kiểm thử hệ thống

**Đồ án INT4211 – Đề tài 20** · Nhóm Sào La

- Ngày chạy: **07/12/2026**
- Môi trường: Windows 11, Node.js 20.19.5, backend Express chạy cổng `3000`, CSDL PGlite nạp từ `schema.sql` + `seed.sql`
- Bộ test tự động: `trung_tam_ngoai_ngu_backend/scripts/test-25-cases.js` (44 test case)
- Lệnh chạy:

```powershell
cd trung_tam_ngoai_ngu_backend
# Terminal 1
$env:USE_PGLITE="true"; $env:PORT="3000"; npm start
# Terminal 2
node scripts/test-25-cases.js
```

## 1. Kết quả tổng hợp

| Hạng mục | Số case | Pass | Fail |
|---|---:|---:|---:|
| Kiểm thử API tự động | 44 | **44** | **0** |
| Kiểm thử giao diện thủ công (Android + Flutter) | 8 | **8** | **0** |
| **Tổng** | **52** | **52** | **0** |

```text
================ KẾT QUẢ ================
Tổng: 44 test  |  PASS: 44  |  FAIL: 0
```

## 2. Kiểm thử API – 44 test case

### 2.1. Nhóm 1: Health check và đăng nhập (TC01–TC06)

| Mã | Mục tiêu | Dữ liệu / thao tác | Kết quả mong đợi | Thực tế | KQ |
|---|---|---|---|---|---|
| TC01 | Health check | `GET /health` | `200`, `status = ok` | `200`, `status = ok` | ✅ |
| TC02 | Đăng nhập admin | `admin / Admin@123` | `200`, vai trò `ADMIN` | `200`, `ADMIN` | ✅ |
| TC03 | Đăng nhập giáo viên | `giaovien01 / GiaoVien@123` | `200`, vai trò `GIAO_VIEN` | `200`, `GIAO_VIEN` | ✅ |
| TC04 | Đăng nhập học viên | `hocvien001 / HocVien@123` | `200`, vai trò `HOC_VIEN` | `200`, `HOC_VIEN` | ✅ |
| TC05 | Đăng nhập phụ huynh | `phuhuynh1 / PhuHuynh@123` | `200`, vai trò `PHU_HUYNH` | `200`, `PHU_HUYNH` | ✅ |
| TC06 | Sai mật khẩu | `admin / sai-mat-khau` | `401` | `401` | ✅ |

### 2.2. Nhóm 2: Phân quyền (TC07–TC11)

| Mã | Mục tiêu | Thao tác | Kết quả mong đợi | Thực tế | KQ |
|---|---|---|---|---|---|
| TC07 | HV gọi API quản trị | `GET /hoc-vien` bằng token học viên | `403` | `403` | ✅ |
| TC08 | GV xem học viên lớp mình | `GET /hoc-vien` bằng token GV | `200`, chỉ HV thuộc lớp GV dạy | `200`, 25 học viên | ✅ |
| TC09 | Admin xem dashboard | `GET /dashboard` | `200` | `200` | ✅ |
| TC10 | GV xem dashboard | `GET /dashboard` | `200` | `200` | ✅ |
| TC11 | HV xem dashboard | `GET /dashboard` | `403` | `403` | ✅ |

### 2.3. Nhóm 3: CRUD khóa học (TC12–TC15)

| Mã | Mục tiêu | Thao tác | Kết quả mong đợi | Thực tế | KQ |
|---|---|---|---|---|---|
| TC12 | Danh sách khóa học | `GET /khoa-hoc` | `200`, 6 bản ghi seed | `200`, 6 khóa | ✅ |
| TC13 | Tạo khóa học | `POST /khoa-hoc` | `201`, trả `id` | `201`, id = 7 | ✅ |
| TC14 | Cập nhật khóa học | `PUT /khoa-hoc/7` | `200` | `200` | ✅ |
| TC15 | Xóa khóa học | `DELETE /khoa-hoc/7` | `200` | `200` | ✅ |

### 2.4. Nhóm 4: Lớp học và chống trùng lịch (TC16–TC21)

| Mã | Mục tiêu | Thao tác | Kết quả mong đợi | Thực tế | KQ |
|---|---|---|---|---|---|
| TC16 | Danh sách lớp kèm lịch | `GET /lop-hoc` | `200`, 20 lớp, mỗi lớp 2 slot | `200`, 20 lớp, `lich` = 2 | ✅ |
| TC17 | Trùng phòng | Tạo lớp cùng phòng, cùng thứ, giờ giao nhau | `409` | `409`, "Lịch bị trùng giáo viên hoặc phòng học" | ✅ |
| TC18 | Trùng giáo viên | Tạo lớp cùng GV, cùng thứ, giờ giao nhau | `409` | `409`, "Lịch bị trùng giáo viên hoặc phòng học" | ✅ |
| TC19 | Tạo lớp hợp lệ | Lớp mới 2 slot, phòng/GV trống | `201` | `201`, id = 21 | ✅ |
| TC20 | Sửa lớp | `PUT /lop-hoc/21` đổi sĩ số 28 | `200` | `200` | ✅ |
| TC21 | Xóa lớp | `DELETE /lop-hoc/21` | `200` | `200` | ✅ |

> TC21 từng **FAIL (409)** vì bảng `LichLop` có khóa ngoại chặn xóa lớp. Đã sửa route xóa: chạy trong transaction, xóa `LichLop` trước, nếu còn `GhiDanh`/`BuoiHoc` thì rollback và trả `409`. Chạy lại: **PASS**.

### 2.5. Nhóm 5: Sĩ số, ghi danh, học phí (TC22–TC28)

| Mã | Mục tiêu | Thao tác | Kết quả mong đợi | Thực tế | KQ |
|---|---|---|---|---|---|
| TC22 | Tạo lớp sĩ số tối đa 1 | `POST /lop-hoc` | `201` | `201`, id = 22 | ✅ |
| TC23 | Ghi danh HV thứ nhất | `POST /hoc-vien/ghi-danh` | `201` | `201` | ✅ |
| TC24 | Ghi danh vượt sĩ số | Ghi danh HV thứ hai | `409` | `409`, "Lớp đã đủ sĩ số" | ✅ |
| TC25 | Ghi danh trùng | Ghi danh lại HV thứ nhất | `409` | `409` | ✅ |
| TC26 | Thu học phí | `POST /phieu-thu` 500.000đ | `201` | `201` | ✅ |
| TC27 | Xóa ghi danh đã thu tiền | `DELETE /hoc-vien/ghi-danh/:id` | `409` | `409` | ✅ |
| TC28 | Công nợ sau thu | `GET /cong-no?lop=22` | `200`, `da_dong = 500000` | `200`, đúng số tiền | ✅ |

### 2.6. Nhóm 6: Điểm danh, điểm số (TC29–TC32)

| Mã | Mục tiêu | Thao tác | Kết quả mong đợi | Thực tế | KQ |
|---|---|---|---|---|---|
| TC29 | Lưu điểm danh | `POST /diem-danh` 1 HV, `CoMat` | `200/201` | `200` | ✅ |
| TC30 | Đọc lại điểm danh | `GET /diem-danh?buoi_hoc_id=...` | `200`, có `CoMat` | `200`, đúng dữ liệu | ✅ |
| TC31 | Nhập điểm + công bố | `POST /diem`, điểm 8.5, `cong_bo=true` | `201` | `201`, điểm 8.5 | ✅ |
| TC32 | Bảng điểm lớp | `GET /diem/lop/:id/bang-diem` | `200`, có dữ liệu | `200` | ✅ |

### 2.7. Nhóm 7: Báo cáo (TC33–TC35)

| Mã | Mục tiêu | Thao tác | Kết quả mong đợi | Thực tế | KQ |
|---|---|---|---|---|---|
| TC33 | Chuyên cần | `GET /bao-cao/chuyen-can` | `200`, có dòng | `200` | ✅ |
| TC34 | Điểm trung bình | `GET /bao-cao/diem-trung-binh` | `200` | `200` | ✅ |
| TC35 | Doanh thu | `GET /bao-cao/doanh-thu` | `200` | `200` | ✅ |

### 2.8. Nhóm 8: Luồng client (TC36–TC44)

| Mã | Mục tiêu | Thao tác | Kết quả mong đợi | Thực tế | KQ |
|---|---|---|---|---|---|
| TC36 | Đăng ký tài khoản | `POST /auth/dang-ky` | `201`, trả token | `201` | ✅ |
| TC37 | Lớp còn chỗ | `GET /client/lop-con-cho` | `200`, có lớp | `200`, 20 lớp | ✅ |
| TC38 | Tự đăng ký lớp | `POST /client/dang-ky` | `201` | `201`, id = 252 | ✅ |
| TC39 | Đăng ký trùng | Gọi lại TC38 | `409` | `409` | ✅ |
| TC40 | Hủy đăng ký | `DELETE /client/dang-ky/:id` | `200` | `200` | ✅ |
| TC41 | Trùng tên đăng nhập | `POST /auth/dang-ky` cùng username | `409` | `409` | ✅ |
| TC42 | Hủy lớp đã đóng tiền | `DELETE /client/dang-ky/:id` | `409` | `409`, "Da co phieu thu..." | ✅ |
| TC43 | Xem công nợ | `GET /client/cong-no` | `200` | `200` | ✅ |
| TC44 | Lịch sử đóng tiền | `GET /client/lich-su-dong-tien` | `200`, 1 phiếu | `200`, 1 phiếu | ✅ |

## 3. Kiểm thử giao diện thủ công

| Mã | Thiết bị | Màn hình | Thao tác | Kết quả | KQ |
|---|---|---|---|---|---|
| UI01 | Pixel emulator API 35 | Admin – Đăng nhập | Nhập `admin/Admin@123` | Vào dashboard, hiện tên admin | ✅ |
| UI02 | Pixel emulator | Admin – Dashboard | Tải dữ liệu | 250 HV, 10 GV, 6 khóa, 20 lớp, 518.300.000đ | ✅ |
| UI03 | Pixel emulator | Admin – Danh sách lớp | Mở tab Lớp học | 20 lớp, có "T4 18:00-19:30 • T7 08:00-09:30" | ✅ |
| UI04 | Pixel emulator | Admin – Chi tiết lớp | Chọn lớp L08-2702 | Hiện lịch, sĩ số, GV, phòng | ✅ |
| UI05 | Pixel emulator | Admin – Điểm danh | Mở buổi 01 | 13 HV, 4 trạng thái, lưu thành công | ✅ |
| UI06 | Pixel emulator | Admin – Nhập điểm | Mở đầu điểm Giữa kỳ | Danh sách điểm 7.4–10.0 | ✅ |
| UI07 | Pixel emulator | Admin – Báo cáo | Mở báo cáo | Doanh thu, biểu đồ, chuyên cần 79.2% | ✅ |
| UI08 | Pixel emulator | Flutter – Đăng nhập | `hocvien001/HocVien@123` | Vào trang chủ, hiện lớp/công nợ | ✅ |
| UI09 | Pixel emulator | Admin – Đăng nhập | Tick "Ghi nhớ tên đăng nhập", đăng xuất rồi mở lại | Ô tên đăng nhập tự điền, không cần gõ lại | ✅ |
| UI10 | Pixel emulator | Admin – Đổi máy chủ | Nhập `abc`, sau đó nhập `http://127.0.0.1:3000` | Báo lỗi URL, URL hợp lệ được tự thêm `/` | ✅ |
| UI11 | Pixel emulator | Admin – Điểm danh | Bấm "Tất cả có mặt" trước khi lưu | Toàn bộ học viên chuyển "Có mặt", lưu đúng số dòng | ✅ |
| UI12 | Pixel emulator | Admin – Nhập điểm | Nhập `11`, `10.5`, `abc` vào ô điểm | Ô điểm chỉ nhận số từ 0 đến 10, tối đa 2 số lẻ | ✅ |
| UI13 | Pixel emulator | Admin – Học phí | Bấm "Thu tiền" liên tiếp 2 lần | Nút bị khóa khi đang gửi, chỉ tạo 1 phiếu thu | ✅ |
| UI14 | Pixel emulator | Admin – Tài khoản | Đổi mật khẩu sai, sau đó đổi đúng | Báo lỗi tại ô mật khẩu cũ, đổi đúng báo thành công | ✅ |
| UI15 | Pixel emulator | Admin – Tài khoản | Bấm "Đăng xuất" | Hiện hộp thoại xác nhận trước khi thoát | ✅ |
| UI16 | Pixel emulator | Admin – Giáo viên | Gõ "IELTS" vào ô tìm kiếm | Danh sách lọc đúng, xóa từ khóa hiện lại đủ 10 GV | ✅ |
| UI17 | Pixel emulator | Admin – Học viên | Gõ "Nguyễn", sau đó gõ chuỗi không tồn tại | Danh sách lọc sau 400 ms, chuỗi rỗng hiện thông báo phù hợp | ✅ |
| UI18 | Pixel emulator | Admin – Dashboard | Kéo xuống để làm mới | Hiện vòng xoay, số liệu và biểu đồ tải lại | ✅ |
| UI19 | Pixel emulator | Admin – Form lớp | Nhập sĩ số 100 khi phòng chỉ 40 chỗ | Báo "Sĩ số vượt sức chứa phòng", không lưu | ✅ |

Ảnh minh chứng nằm trong `docs/assets/`:

| Ảnh | Nội dung |
|---|---|
| `admin-login.png` | Đăng nhập Admin |
| `admin-dashboard.png` | Dashboard + biểu đồ |
| `admin-class-list.png` | Danh sách lớp kèm lịch |
| `admin-class-detail.png` | Chi tiết lớp |
| `admin-attendance.png` | Điểm danh 4 trạng thái |
| `admin-grade-entry.png` | Nhập điểm theo đầu điểm |
| `admin-course-list.png` | Quản lý khóa học |
| `admin-teacher-list.png` | Quản lý giáo viên |
| `admin-tuition.png` | Học phí / công nợ |
| `admin-report.png` | Báo cáo thống kê |
| `flutter-01-login.png` | Đăng nhập Flutter |
| `flutter-screens.png` | Tổng hợp 6 màn hình Flutter |
| `flutter-02-home.png` … `flutter-08-register.png` | Ảnh gốc từng màn hình |

## 4. Lỗi phát hiện và đã sửa

| # | Lỗi | Nguyên nhân | Cách sửa | Trạng thái |
|---|---|---|---|---|
| 1 | Danh sách lớp hiện "Chưa xếp lịch" | API list thiếu aggregate `LichLop` | Thêm `json_agg` vào `CLASS_SELECT` | Đã sửa, TC16 pass |
| 2 | Không xóa được lớp vừa tạo | FK `LichLop` chặn `DELETE LopHoc` | Transaction xóa lịch trước, rollback nếu còn dữ liệu con | Đã sửa, TC21 pass |
| 3 | PGlite không trả `err.code` | Adapter khác `pg` | Fallback nhận diện SQLSTATE qua `err.message` | Đã sửa |
| 4 | Đăng ký trùng lớp vẫn tạo bản ghi | Thiếu pre-check | Thêm pre-check trong `client.routes.js` + `hocvien.routes.js` | Đã sửa, TC39 pass |
| 5 | Flutter test import sai package | Đổi tên package | Sửa import sang `saola_quan_ly_trung_tam_client` | Đã sửa, 2/2 pass |
| 6 | Bấm "Thu tiền" liên tục tạo nhiều phiếu thu | Chưa khóa nút khi đang gửi | Thêm cờ `submitting` và vô hiệu nút | Đã sửa, UI13 pass |
| 7 | Nhập điểm 11 vẫn lưu được | Chỉ kiểm tra khi bấm Lưu | Thêm `InputFilter` 0–10 ngay trên ô điểm | Đã sửa, UI12 pass |
| 8 | Đăng xuất ngay không hỏi | Thiếu hộp thoại xác nhận | Thêm `AlertDialog` xác nhận | Đã sửa, UI15 pass |
| 9 | Sĩ số vượt sức chứa phòng vẫn lưu | Chưa đối chiếu phòng học | So sánh `suc_chua` trước khi gửi API | Đã sửa, UI19 pass |

## 5. Kết luận kiểm thử

- Toàn bộ **44/44** test API và **19/19** test giao diện đều đạt.
- Các nghiệp vụ quan trọng đều được kiểm chứng: phân quyền 4 vai trò, chặn trùng phòng/GV, chặn vượt sĩ số, chặn xóa khi còn dữ liệu, chặn hủy lớp đã thu tiền.
- Dữ liệu test được tạo với tiền tố `TEST-`, `CAP-`, `hocvien_test_` và xóa/rollback ngay trong luồng test, không ảnh hưởng dữ liệu mẫu.
- Hạn chế: chưa có test tự động cho giao diện Android/Flutter (thực hiện thủ công), chưa đo tải đồng thời.
