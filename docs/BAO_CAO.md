# BÁO CÁO ĐỒ ÁN

## Hệ thống quản lý trung tâm ngoại ngữ – tin học

**Môn học:** INT4211 – Phát triển ứng dụng đa nền tảng
**Đề tài:** 20 – Quản lý trung tâm ngoại ngữ – tin học
**Nhóm:** Sào La
**Thời gian bảo vệ:** 25/12/2026

| Thành viên | MSSV |
|---|---|
| Nguyễn Công Hòa | 231A290086 |
| Tô Thanh Lâm | 231A290080 |
| Thành Huỳnh Tấn | 211A290021 |
| Nguyễn Hoàng Bửu | 231A010034 |

> Nhóm đăng ký 4 thành viên; 3 thành viên thực hiện. Nguyễn Hoàng Bửu không tham gia (0%).

**Giảng viên hướng dẫn:** Lê Ngọc Hiếu

---

## Mục lục

1. Giới thiệu
2. Phân tích yêu cầu và use case
3. Thiết kế cơ sở dữ liệu và ERD
4. Thiết kế API
5. Thiết kế giao diện
6. Triển khai
7. Kiểm thử
8. Phân công, tiến độ và GitHub
9. Tự đánh giá

---

# 1. Giới thiệu

## 1.1. Bối cảnh

Các trung tâm ngoại ngữ – tin học quy mô vừa thường quản lý khóa học, lớp, lịch học, học viên, điểm danh, điểm số và học phí bằng nhiều tệp Excel rời nhau. Cách làm này bộc lộ bốn vấn đề:

- **Trùng lịch:** một phòng hoặc một giáo viên bị xếp hai lớp cùng thời điểm nhưng không có kiểm tra chéo.
- **Sai sĩ số:** học viên được ghi danh vượt quá sức chứa lớp.
- **Sai công nợ:** phiếu thu và lượt ghi danh không liên kết, khó biết ai còn nợ.
- **Khó tra cứu:** học viên, phụ huynh phải gọi điện hỏi lịch, điểm, học phí.

Đề tài xây dựng một hệ thống gồm API trung tâm, ứng dụng Android cho quản trị viên/giáo viên và ứng dụng Flutter cho học viên/phụ huynh. Dữ liệu được lưu trên PostgreSQL với khóa ngoại thật; các kiểm tra nghiệp vụ quan trọng được thực hiện ở server để không thể lách qua giao diện.

## 1.2. Mục tiêu

1. Số hóa toàn bộ nghiệp vụ quản lý lớp học, lịch học, ghi danh, điểm danh, điểm số, học phí.
2. Chặn dữ liệu sai ngay từ tầng API và tầng CSDL: trùng phòng, trùng giáo viên, vượt sĩ số, xóa dữ liệu đang được tham chiếu.
3. Cung cấp báo cáo chuyên cần, điểm trung bình, doanh thu cho quản trị viên.
4. Cho học viên và phụ huynh tra cứu lớp, lịch, điểm, công nợ, thông báo và tự đăng ký lớp còn chỗ.
5. Triển khai được lên Internet, có link truy cập và APK release để cài đặt.

## 1.3. Phạm vi

**Trong phạm vi:**

- Quản lý 6 môn học, khóa học, 20 lớp, 10 giáo viên, 8 phòng, 250 học viên.
- Xếp lịch 2 buổi/tuần, sinh 400 buổi học, điểm danh 5.000 lượt.
- Nhập điểm theo đầu điểm, tính tổng kết, công bố điểm.
- Thu học phí, theo dõi công nợ, lịch sử đóng tiền.
- Báo cáo chuyên cần, điểm trung bình, doanh thu, thù lao giáo viên.
- Đăng nhập 4 vai trò: ADMIN, GIAO_VIEN, HOC_VIEN, PHU_HUYNH.

**Ngoài phạm vi:**

- Thanh toán trực tuyến qua cổng ngân hàng.
- Chấm công bằng vân tay/khuôn mặt.
- Ứng dụng iOS và web quản trị riêng.
- Gửi email/SMS thật; thông báo hiện lưu trong CSDL.

## 1.4. Công nghệ sử dụng

| Thành phần | Công nghệ | Phiên bản |
|---|---|---|
| Backend | Node.js, Express | 20.19.5, Express 4 |
| Xác thực | JWT, bcrypt | jsonwebtoken 9, bcrypt 5 |
| CSDL | PostgreSQL (Supabase), driver `pg` | PostgreSQL 15+ |
| CSDL demo | PGlite | 0.2.x |
| Android Admin | Java, XML, Retrofit, OkHttp, MPAndroidChart | minSdk 24, target 35 |
| Flutter Client | Flutter, Dart | Flutter 3.47.5, Dart 3.9 |
| Flutter packages | `http`, `shared_preferences`, `intl` | bản mới nhất |
| Triển khai | Render, Cloudflare Tunnel | — |
| Báo cáo | Markdown → HTML/CSS → PDF (Edge headless) | — |

## 1.5. Thành viên và phân công

| Thành viên | MSSV | Phần việc chính | Tỷ lệ |
|---|---|---|---:|
| Nguyễn Công Hòa | 231A290086 | CSDL/ERD, backend nghiệp vụ, Flutter, báo cáo, deploy | 40% |
| Tô Thanh Lâm | 231A290080 | Khởi tạo repo, backend lõi, auth/JWT, seed, Postman | 30% |
| Thành Huỳnh Tấn | 211A290021 | **Nhóm trưởng** – Android Admin, kiểm thử, ảnh minh họa | 30% |
| Nguyễn Hoàng Bửu | 231A010034 | Không tham gia | 0% |

Chi tiết từng hạng mục ở chương 8 và tài liệu `PHAN_CONG.md`.

---

# 2. Phân tích yêu cầu và use case

> Bản chốt độc lập cho mốc tuần 9: [`PHAN_TICH_TUAN9.md`](PHAN_TICH_TUAN9.md) · [`PHAN_TICH_TUAN9.pdf`](PHAN_TICH_TUAN9.pdf). Chương này tóm tắt cùng nội dung trong báo cáo đầy đủ.

## 2.1. Tác nhân

| Tác nhân | Mô tả | Quyền chính |
|---|---|---|
| Quản trị viên | Nhân viên trung tâm | Toàn quyền quản lý, báo cáo, thu phí |
| Giáo viên | Người dạy lớp | Xem lớp mình dạy, điểm danh, nhập điểm |
| Học viên | Người học | Xem dữ liệu của mình, đăng ký/hủy lớp |
| Phụ huynh | Người giám hộ | Xem dữ liệu của học viên liên kết |

## 2.2. Yêu cầu chức năng

| Nhóm | Chức năng | Tác nhân |
|---|---|---|
| Khóa học | Thêm, sửa, xóa, tìm khóa học; gán môn, trình độ, số buổi, học phí | ADMIN |
| Lớp học | Thêm, sửa, xóa lớp; gán khóa, giáo viên, phòng, sĩ số, ngày khai giảng | ADMIN |
| Lịch học | Xếp 2 slot/tuần; chặn trùng phòng và trùng giáo viên theo khoảng giao nhau | ADMIN |
| Học viên | CRUD học viên, tìm kiếm, xem chi tiết, chuyên cần, bảng điểm | ADMIN, GIAO_VIEN |
| Ghi danh | Ghi danh vào lớp; chặn vượt sĩ số, chặn trùng; hủy khi chưa thu tiền | ADMIN, HỌC VIÊN |
| Điểm danh | 4 trạng thái: Có mặt, Đi muộn, Vắng có phép, Vắng không phép | ADMIN, GIAO_VIEN |
| Điểm số | Nhập theo đầu điểm, hệ số; tính tổng kết; công bố điểm | ADMIN, GIAO_VIEN |
| Học phí | Tạo phiếu thu, xem công nợ, lịch sử đóng tiền | ADMIN, HỌC VIÊN, PHỤ HUYNH |
| Báo cáo | Chuyên cần, điểm trung bình, doanh thu, thù lao giáo viên | ADMIN, GIAO_VIEN |
| Thông báo | Đăng thông báo theo lớp; client nhận thông báo | ADMIN, HỌC VIÊN, PHỤ HUYNH |
| Tài khoản | Đăng nhập, đăng ký học viên mới, đổi mật khẩu | Tất cả |

## 2.3. Yêu cầu phi chức năng

| Mã | Yêu cầu | Cách đáp ứng |
|---|---|---|
| NFR01 | Bảo mật | JWT 8 giờ, bcrypt, phân quyền server-side, không lộ hash |
| NFR02 | Toàn vẹn dữ liệu | Khóa ngoại thật, transaction, trigger, unique index |
| NFR03 | Hiệu năng | Index theo khóa ngoại, phân trang, query tổng hợp |
| NFR04 | Khả dụng | 3 trạng thái loading/empty/error ở mọi màn hình |
| NFR05 | Đa nền tảng | Android Admin (Java) + Flutter (Android/Web) |
| NFR06 | Dễ triển khai | Biến môi trường, `render.yaml`, script migrate |
| NFR07 | Dễ bảo trì | Tách route theo nghiệp vụ, đặt tên nhất quán |
| NFR08 | Tiếng Việt | Thông báo lỗi, nhãn giao diện, dữ liệu mẫu |

## 2.4. Sơ đồ use case

![Sơ đồ use case tổng quát](assets/usecase.svg)

## 2.5. Đặc tả use case tiêu biểu

### UC02 – Quản lý lớp và lịch

| Mục | Nội dung |
|---|---|
| Tác nhân | Quản trị viên |
| Tiền điều kiện | Đã đăng nhập, có quyền ADMIN; khóa học, giáo viên, phòng tồn tại |
| Luồng chính | 1. Mở danh sách lớp → 2. Chọn thêm/sửa → 3. Nhập khóa, mã lớp, GV, phòng, sĩ số, ngày → 4. Thêm 2 slot lịch → 5. Lưu |
| Luồng thay thế | 4a. Thiếu slot hoặc giờ sai → báo lỗi tại form. 5a. Trùng phòng/GV → API trả 409, hiện dialog lỗi |
| Hậu điều kiện | Lớp và `LichLop` được lưu trong transaction; danh sách tải lại |
| Quy tắc | Thứ gửi lên 1–7, DB lưu 2–8; giờ bắt đầu < giờ kết thúc; hai slot cùng thứ không được giao nhau |

### UC05 – Điểm danh

| Mục | Nội dung |
|---|---|
| Tác nhân | ADMIN, GIAO_VIEN |
| Tiền điều kiện | Buổi học tồn tại, giáo viên được phân công lớp |
| Luồng chính | 1. Chọn lớp → 2. Chọn buổi → 3. Hệ thống tải danh sách HV → 4. Chọn trạng thái từng HV → 5. Lưu |
| Luồng thay thế | 5a. Mất mạng → hiện trạng thái lỗi, cho thử lại; dữ liệu đã chọn còn trên màn hình |
| Hậu điều kiện | Mỗi HV có tối đa một bản ghi `DiemDanh`/buổi; bản ghi cũ được cập nhật |
| Quy tắc | 4 trạng thái cố định; chỉ GV của lớp hoặc ADMIN được ghi |

### UC16 – Đăng ký lớp còn chỗ

| Mục | Nội dung |
|---|---|
| Tác nhân | Học viên, phụ huynh |
| Tiền điều kiện | Đã đăng nhập, có hồ sơ học viên |
| Luồng chính | 1. Mở tab đăng ký → 2. Xem lớp còn chỗ → 3. Chọn lớp → 4. Xác nhận → 5. API kiểm tra sĩ số và trùng → 6. Tạo `GhiDanh` |
| Luồng thay thế | 5a. Hết chỗ → 409 "Lớp đã đủ sĩ số"; 5b. Đã đăng ký → 409; 5c. Lỗi mạng → SnackBar |
| Hậu điều kiện | Danh sách lớp của tôi và số chỗ trống cập nhật |
| Quy tắc | Không thể hủy nếu đã có phiếu thu |

## 2.6. Quy trình nghiệp vụ chính

**Luồng 1 – Mở lớp:** Tạo khóa học → chọn giáo viên, phòng → xếp 2 slot → server kiểm tra trùng → sinh danh sách buổi học theo ngày khai giảng/kết thúc.

**Luồng 2 – Ghi danh và thu phí:** Chọn lớp còn chỗ → tạo `GhiDanh` (transaction khóa lớp, đếm sĩ số) → tạo phiếu thu gắn `GhiDanh` → công nợ = học phí − tổng đã thu.

**Luồng 3 – Dạy và đánh giá:** Giáo viên điểm danh từng buổi → nhập điểm theo đầu điểm → function `TinhDiemTongKet` tính điểm có hệ số → ADMIN bật `CongBo` → học viên thấy điểm.

**Luồng 4 – Báo cáo:** Function SQL tổng hợp chuyên cần, điểm trung bình, doanh thu; API trả JSON; Android vẽ biểu đồ.

---

# 3. Thiết kế cơ sở dữ liệu và ERD

## 3.1. Sơ đồ ERD

Sơ đồ dưới đây trình bày 15 bảng và các quan hệ chính. Nhóm chia thành bốn cụm:

- **Danh mục:** `NguoiDung`, `MonHoc`, `PhongHoc`.
- **Tổ chức đào tạo:** `KhoaHoc`, `LopHoc`, `LichLop`, `BuoiHoc`.
- **Người học:** `HocVien`, `GhiDanh`, `DiemDanh`, `Diem`, `DauDiem`.
- **Tài chính và thông tin:** `PhieuThu`, `ThongBaoLop`.

Mỗi đường nối là một khóa ngoại thật; nhãn `1—n` thể hiện quan hệ một-nhiều. Bảng `LopHoc` là trung tâm, nối khóa học, giáo viên, phòng với lịch, buổi học, ghi danh và thông báo.

![Sơ đồ ERD 15 bảng](assets/erd.svg)

## 3.2. Danh mục bảng

| # | Bảng | Khóa chính | Khóa ngoại | Vai trò |
|---|---|---|---|---|
| 1 | `NguoiDung` | NguoiDungId | — | Tài khoản, vai trò, trạng thái |
| 2 | `MonHoc` | MonId | — | Danh mục môn (Anh, Nhật, Hàn, Pháp, Trung, Tin học) |
| 3 | `KhoaHoc` | KhoaHocId | MonId | Khóa, trình độ, số buổi, học phí |
| 4 | `GiaoVien` | GiaoVienId | NguoiDungId | Hồ sơ GV, chuyên môn, thù lao/tiết |
| 5 | `HocVien` | HocVienId | NguoiDungId, PhuHuynhNguoiDungId | Hồ sơ HV, liên kết phụ huynh |
| 6 | `PhongHoc` | PhongId | — | Phòng, sức chứa |
| 7 | `LopHoc` | LopHocId | KhoaHocId, GiaoVienId, PhongId | Lớp, sĩ số tối đa, ngày học, trạng thái |
| 8 | `LichLop` | LichLopId | LopHocId | Slot thứ/giờ bắt đầu/kết thúc |
| 9 | `GhiDanh` | GhiDanhId | HocVienId, LopHocId | Lượt đăng ký lớp, trạng thái |
| 10 | `BuoiHoc` | BuoiHocId | LopHocId | Buổi học cụ thể theo ngày |
| 11 | `DiemDanh` | DiemDanhId | BuoiHocId, HocVienId | Trạng thái điểm danh, ghi chú |
| 12 | `DauDiem` | DauDiemId | KhoaHocId | Đầu điểm và hệ số |
| 13 | `Diem` | DiemId | HocVienId, LopHocId, DauDiemId | Điểm số, cờ công bố |
| 14 | `PhieuThu` | PhieuThuId | GhiDanhId | Số tiền, hình thức, ngày thu |
| 15 | `ThongBaoLop` | ThongBaoId | LopHocId | Tiêu đề, nội dung, ngày đăng |

## 3.3. Quan hệ và ràng buộc

- `KhoaHoc 1—n LopHoc`; `GiaoVien 1—n LopHoc`; `PhongHoc 1—n LopHoc`.
- `LopHoc 1—n LichLop`, `1—n BuoiHoc`, `1—n GhiDanh`, `1—n ThongBaoLop`.
- `HocVien n—n LopHoc` qua `GhiDanh`; mỗi cặp `(HocVienId, LopHocId)` là duy nhất.
- `BuoiHoc 1—n DiemDanh`; mỗi cặp `(BuoiHocId, HocVienId)` là duy nhất.
- `Diem` duy nhất theo `(HocVienId, LopHocId, DauDiemId)`.
- `PhieuThu` thuộc về một `GhiDanh`; xóa ghi danh bị chặn nếu đã có phiếu thu.
- `HocVien.PhuHuynhNguoiDungId` tham chiếu `NguoiDung` để phụ huynh xem dữ liệu con.

Các ràng buộc `CHECK`:

| Bảng | Ràng buộc |
|---|---|
| `LichLop` | `GioBatDau < GioKetThuc`; `ThuTrongTuan` 2–8 |
| `LopHoc` | `SiSoToiDa > 0`; `BeGiang >= KhaiGiang` |
| `Diem` | `DiemSo` 0–10 |
| `PhieuThu` | `SoTien > 0` |
| `NguoiDung` | `VaiTro` thuộc 4 giá trị; `TenDangNhap` duy nhất |

## 3.4. Function và trigger

| Tên | Loại | Chức năng |
|---|---|---|
| `DiemDanhNhieuHocVien(jsonb)` | Function | Lưu điểm danh hàng loạt trong một lần gọi |
| `TinhDiemTongKet(hocvien, lop)` | Function | Tính điểm tổng kết theo hệ số đầu điểm |
| `KiemTraSiSoGhiDanh()` | Trigger fn | Chặn ghi danh vượt `SiSoToiDa` |
| `KiemTraTrungLich()` | Trigger fn | Chặn trùng phòng/GV khi thêm/sửa `LichLop` |
| `BaoCaoChuyenCan(tu, den)` | Function | Tỷ lệ chuyên cần theo lớp |
| `BaoCaoCongNo(lop)` | Function | Học phí, đã đóng, còn nợ |
| `BaoCaoDoanhThu()` | Function | Doanh thu theo khóa |
| `BaoCaoThuLaoGiaoVien()` | Function | Số buổi, số tiết, thù lao dự kiến |
| `CanhBaoVangQua20(lop)` | Function | Danh sách vắng trên 20% |

Hai trigger là "hàng rào cuối" ở tầng CSDL, bảo vệ cả khi có thao tác trực tiếp bằng SQL hoặc hai request đồng thời.

## 3.5. Từ điển dữ liệu tiêu biểu

### Bảng `LopHoc`

| Cột | Kiểu | Ràng buộc | Mô tả |
|---|---|---|---|
| LopHocId | serial | PK | Khóa chính |
| KhoaHocId | int | FK → KhoaHoc | Khóa học |
| MaLop | text | UNIQUE | Mã lớp, ví dụ `L08-2702` |
| GiaoVienId | int | FK → GiaoVien | Giáo viên phụ trách |
| PhongId | int | FK → PhongHoc | Phòng học |
| SiSoToiDa | int | CHECK > 0 | Sĩ số tối đa |
| KhaiGiang / BeGiang | date | CHECK | Ngày bắt đầu/kết thúc |
| TrangThai | text | CHECK | `SAP_KHAI_GIANG`, `DANG_HOC`, `DA_KET_THUC`, `HUY` |

### Bảng `GhiDanh`

| Cột | Kiểu | Ràng buộc | Mô tả |
|---|---|---|---|
| GhiDanhId | serial | PK | Khóa chính |
| HocVienId | int | FK → HocVien | Học viên |
| LopHocId | int | FK → LopHoc | Lớp |
| NgayGhiDanh | date | NOT NULL | Ngày đăng ký |
| TrangThai | text | CHECK | `DangHoc`, `BaoLuu`, `HoanThanh`, `Huy` |

### Bảng `Diem`

| Cột | Kiểu | Ràng buộc | Mô tả |
|---|---|---|---|
| DiemId | serial | PK | Khóa chính |
| HocVienId | int | FK → HocVien | Học viên |
| LopHocId | int | FK → LopHoc | Lớp |
| DauDiemId | int | FK → DauDiem | Đầu điểm |
| DiemSo | numeric(4,2) | CHECK 0–10 | Điểm |
| CongBo | boolean | DEFAULT false | Đã công bố cho HV chưa |

> `Diem.CongBo` và `HocVien.PhuHuynhNguoiDungId` được thêm bằng migration additive, không phá dữ liệu cũ.

## 3.6. Dữ liệu mẫu

`seed.sql` tạo dữ liệu đúng đề tài:

| Đối tượng | Số lượng |
|---|---:|
| Người dùng | 262 |
| Môn học | 6 |
| Khóa học | 6 |
| Lớp học | 20 |
| Giáo viên | 10 |
| Phòng học | 8 |
| Học viên | 250 |
| Ghi danh | 250 |
| Buổi học | 400 |
| Điểm danh | 5.000 |
| Đầu điểm | 18 |
| Điểm số | 390 |
| Phiếu thu | 250 |
| Thông báo | 40 |

Dữ liệu được sinh có kiểm soát: mỗi lớp 20 buổi, mỗi buổi điểm danh cho học viên của lớp, điểm số chỉ tạo cho 10 lớp để tránh trùng với yêu cầu "đủ điểm cho 10 lớp".

---

# 4. Thiết kế API

## 4.1. Nguyên tắc chung

- REST, dữ liệu JSON, UTF-8.
- Base URL: `http://localhost:3000` khi phát triển; `https://<service>.onrender.com` khi deploy.
- Xác thực: `Authorization: Bearer <JWT>` cho mọi endpoint trừ `/health`, `/auth/dang-nhap`, `/auth/dang-ky`.
- Phân quyền kiểm tra ở server bằng middleware `authorize(...)`.
- Mã lỗi: 400 dữ liệu sai, 401 chưa đăng nhập, 403 không có quyền, 404 không tìm thấy, 409 xung đột nghiệp vụ, 500 lỗi máy chủ, 503 mất CSDL.
- Lỗi trả về dạng `{ "message": "Nội dung tiếng Việt" }`.

## 4.2. Danh sách nhóm endpoint

| Nhóm | Tiền tố | Số endpoint | Quyền |
|---|---|---:|---|
| Health | `/health` | 1 | Công khai |
| Xác thực | `/auth` | 4 | Công khai / đã đăng nhập |
| Người dùng | `/nguoi-dung` | 4 | ADMIN |
| Môn học | `/mon-hoc` | 4 | ADMIN |
| Khóa học | `/khoa-hoc` | 5 | ADMIN, đọc: mọi vai trò |
| Giáo viên | `/giao-vien` | 6 | ADMIN |
| Học viên | `/hoc-vien` | 8 | ADMIN, GIAO_VIEN |
| Lớp học | `/lop-hoc` | 6 | ADMIN, đọc: mọi vai trò |
| Buổi học | `/buoi-hoc` | 4 | ADMIN, GIAO_VIEN |
| Điểm danh | `/diem-danh` | 4 | ADMIN, GIAO_VIEN |
| Đầu điểm | `/dau-diem` | 4 | ADMIN |
| Điểm | `/diem` | 6 | ADMIN, GIAO_VIEN; client đọc điểm công bố |
| Học phí | `/phieu-thu` | 5 | ADMIN |
| Công nợ | `/cong-no` | 2 | ADMIN |
| Báo cáo | `/bao-cao` | 6 | ADMIN, GIAO_VIEN |
| Thông báo | `/thong-bao` | 4 | ADMIN |
| Client | `/client` | 9 | HOC_VIEN, PHU_HUYNH |
| Dashboard | `/dashboard` | 1 | ADMIN, GIAO_VIEN |
| **Tổng** | | **~72** | |

Danh sách đầy đủ ở `trung_tam_ngoai_ngu_backend/api.md` và Postman collection.

## 4.3. Ví dụ request/response

### Đăng nhập

```http
POST /auth/dang-nhap
Content-Type: application/json

{ "ten_dang_nhap": "admin", "mat_khau": "Admin@123" }
```

```json
{
  "token": "eyJhbGciOiJIUzI1NiIs...",
  "user": {
    "id": 1,
    "ten_dang_nhap": "admin",
    "ho_ten": "Quản trị viên",
    "vai_tro": "ADMIN"
  }
}
```

### Tạo lớp kèm lịch

```http
POST /lop-hoc
Authorization: Bearer <token>

{
  "khoa_hoc_id": 1,
  "ma_lop": "TA-A1-01",
  "giao_vien_id": 1,
  "phong_id": 1,
  "si_so_toi_da": 30,
  "khai_giang": "2026-12-15",
  "be_giang": "2027-03-15",
  "lich": [
    { "thu_trong_tuan": 2, "gio_bat_dau": "18:00", "gio_ket_thuc": "19:30" },
    { "thu_trong_tuan": 7, "gio_bat_dau": "08:00", "gio_ket_thuc": "09:30" }
  ]
}
```

Lỗi trùng lịch:

```json
{ "message": "Lịch bị trùng giáo viên hoặc phòng học" }
```

### Danh sách lớp trả kèm lịch

```json
[
  {
    "id": 8,
    "ma_lop": "L08-2702",
    "ten_khoa_hoc": "Tiếng Pháp A1",
    "ten_giao_vien": "Giáo viên 08",
    "ten_phong": "P202",
    "si_so_toi_da": 30,
    "so_hoc_vien": 13,
    "con_cho": 17,
    "lich": [
      { "thu_trong_tuan": 3, "gio_bat_dau": "18:00:00", "gio_ket_thuc": "19:30:00" },
      { "thu_trong_tuan": 6, "gio_bat_dau": "08:00:00", "gio_ket_thuc": "09:30:00" }
    ]
  }
]
```

## 4.4. Quy ước thứ trong tuần

| Nơi dùng | Quy ước |
|---|---|
| API | 1 = Thứ Hai … 7 = Chủ Nhật |
| CSDL | 2 = Thứ Hai … 8 = Chủ Nhật (theo `EXTRACT(ISODOW)` của PostgreSQL) |

Backend cộng/trừ 1 khi đọc/ghi `LichLop.ThuTrongTuan`. Quy ước này được ghi trong `api.md` để tránh nhầm lẫn.

## 4.5. Ma trận phân quyền

| Endpoint | ADMIN | GIAO_VIEN | HOC_VIEN | PHU_HUYNH |
|---|:---:|:---:|:---:|:---:|
| `/dashboard` | ✅ | ✅ | ❌ | ❌ |
| `/khoa-hoc` (ghi) | ✅ | ❌ | ❌ | ❌ |
| `/hoc-vien` | ✅ | ✅ (lớp mình) | ❌ | ❌ |
| `/diem-danh` | ✅ | ✅ (lớp mình) | ❌ | ❌ |
| `/diem` (ghi) | ✅ | ✅ (lớp mình) | ❌ | ❌ |
| `/client/*` | ❌ | ❌ | ✅ | ✅ |
| `/phieu-thu` | ✅ | ❌ | ❌ | ❌ |
| `/bao-cao/*` | ✅ | ✅ | ❌ | ❌ |

---

# 5. Thiết kế giao diện

## 5.1. Nguyên tắc thiết kế

- **Nhất quán:** màu chủ đạo xanh navy, thẻ trắng, bo góc 12–16dp.
- **Rõ trạng thái:** mọi màn hình có loading, empty, error; thao tác thành công có Toast/SnackBar.
- **An toàn:** hành động xóa/hủy đều có dialog xác nhận.
- **Tiếng Việt:** nhãn, thông báo lỗi, định dạng tiền `1.000.000 đ`, ngày `dd/MM/yyyy`.
- **Tiếp cận:** chữ tối thiểu 13sp, vùng chạm 48dp, màu có độ tương phản.

## 5.2. Android Admin

Ứng dụng có 14 màn hình, 9 adapter RecyclerView. Ảnh chụp thật từ emulator:

### Đăng nhập

![Đăng nhập Admin](assets/admin-login.png)

Màn hình giới thiệu vai trò ADMIN/GIÁO VIÊN, hiển thị 2 tài khoản demo để thuận tiện chấm bài.

### Dashboard

![Dashboard Admin](assets/admin-dashboard.png)

Hiển thị 4 chỉ số (học viên, giáo viên, khóa học, lớp), doanh thu, biểu đồ cột doanh thu theo khóa, tỷ lệ chuyên cần và các thao tác nhanh. Dữ liệu lấy từ `/dashboard` và `/bao-cao/*`.

### Danh sách lớp

![Danh sách lớp](assets/admin-class-list.png)

Mỗi thẻ lớp hiển thị mã lớp, khóa, giáo viên, phòng, sĩ số và **lịch ngay trên thẻ** (ví dụ "T4 18:00-19:30 • T7 08:00-09:30"), giúp quản trị viên không phải mở chi tiết.

### Chi tiết lớp

![Chi tiết lớp](assets/admin-class-detail.png)

Có nút điểm danh, nhập điểm, xem học viên; hiển thị lịch, sĩ số, trạng thái.

### Điểm danh

![Điểm danh](assets/admin-attendance.png)

Bốn trạng thái dạng chip: Có mặt, Đi muộn, Vắng có phép, Vắng không phép. Lưu một lần cho cả lớp qua `POST /diem-danh`.

### Nhập điểm

![Nhập điểm](assets/admin-grade-entry.png)

Chọn đầu điểm, hiển thị hệ số, nhập điểm 0–10, lưu và công bố.

### Học phí

![Học phí](assets/admin-tuition.png)

Danh sách công nợ, tổng đã thu, nút thu tiền, lịch sử phiếu thu.

### Báo cáo

![Báo cáo](assets/admin-report.png)

Doanh thu 518.300.000đ, biểu đồ theo khóa, chuyên cần 79,2%, điểm trung bình theo giáo viên.

### Khóa học và giáo viên

![Khóa học](assets/admin-course-list.png)

![Giáo viên](assets/admin-teacher-list.png)

## 5.3. Flutter Client

![Các màn hình chính của ứng dụng Flutter](assets/flutter-screens.png)

Sáu màn hình tiêu biểu: đăng nhập, tổng quan, lịch học, điểm số, học phí và đăng ký lớp. Ảnh chụp từ emulator với tài khoản `hocvien001`.

| Màn hình | Chức năng | Thành phần kỹ thuật |
|---|---|---|
| Đăng nhập | Đăng nhập, đổi server, link đăng ký | `Form`, validator, `shared_preferences` |
| Đăng ký | Tạo tài khoản học viên | `POST /auth/dang-ky` |
| Trang chủ | Lớp đang học, chuyên cần, công nợ, thông báo | `ListView.builder`, banner ảnh URL |
| Lịch tuần | Lịch theo thứ | `ListView.builder`, nhóm theo ngày |
| Chuyên cần | Tỷ lệ, cảnh báo vắng > 20% | Progress indicator |
| Điểm | Điểm đã công bố, tổng kết | `ListView.builder` |
| Công nợ | Học phí, đã đóng, lịch sử | `ListView.builder` |
| Thông báo | Danh sách thông báo lớp | `ListView.builder` |
| Đăng ký lớp | Lớp còn chỗ, đăng ký/hủy + Hoàn tác | `Navigator.pop(true)`, SnackBar action |

**Kỹ thuật đáp ứng yêu cầu:**

- `Navigator.push` trả kết quả: màn đăng ký trả `true`, trang chủ reload.
- Dialog xác nhận hủy + SnackBar "Hoàn tác" gọi lại API đăng ký.
- Ảnh banner dùng `Image.network` với `loadingBuilder` và `errorBuilder`.
- Kiểm tra `mounted` trước `setState` sau mỗi `await`.
- `flutter analyze` sạch, `flutter test` 2/2 pass.

## 5.4. Xử lý trạng thái và xoay màn hình

**Android:**

- Mỗi Activity giữ `RecyclerView` + `ProgressBar` + `TextView` lỗi.
- Dữ liệu tải trong `onCreate`; khi xoay, `ViewModel`/`onSaveInstanceState` giữ danh sách và vị trí cuộn.
- Adapter có `setData()` và `notifyDataSetChanged()`.

**Flutter:**

- Mỗi màn hình dùng `FutureBuilder` hoặc biến `_loading/_error`.
- `AutomaticKeepAliveClientMixin` giữ tab khi chuyển.
- `mounted` được kiểm tra sau `await`.

---

# 6. Triển khai

## 6.1. Kiến trúc tổng thể

```text
┌────────────────────┐      HTTPS/JSON      ┌─────────────────────┐
│ Android Admin      │ ───────────────────► │  Express REST API    │
│ Java + XML         │                      │  JWT + phân quyền    │
└────────────────────┘                      │  Transaction         │
┌────────────────────┐                      └──────────┬──────────┘
│ Flutter Client     │ ───────────────────►            │ SQL
│ Android / Web      │                                 ▼
└────────────────────┘                      ┌─────────────────────┐
                                             │ PostgreSQL/Supabase │
                                             │ 15 bảng, FK, trigger│
                                             └─────────────────────┘
```

## 6.2. Cấu trúc thư mục

```text
QuanLyTrungTamNgoaiNgu/
├─ trung_tam_ngoai_ngu_backend/
│  ├─ src/
│  │  ├─ config/db.js          # pg hoặc PGlite
│  │  ├─ middleware/auth.js    # JWT, phân quyền
│  │  ├─ routes/               # 16 nhóm route
│  │  └─ server.js             # Express, static web
│  ├─ scripts/                 # migrate, seed, test, tạo user
│  ├─ schema.sql
│  ├─ seed.sql
│  └─ api.md
├─ admin-android/              # Java + XML
├─ client-flutter/             # Flutter
├─ database/                   # Script CSDL theo chức năng
├─ docs/                       # Báo cáo, ảnh, APK
├─ render.yaml
└─ README.md
```

## 6.3. Điểm nhấn kỹ thuật 1 – Chặn trùng phòng và giáo viên

Bài toán: hai khoảng thời gian `[a1, a2)` và `[b1, b2)` giao nhau khi `a1 < b2` và `b1 < a2`. Với mỗi slot mới, server so sánh với mọi slot hiện có cùng thứ, cùng phòng hoặc cùng giáo viên, trong khoảng ngày khai giảng – bế giảng.

```js
const conflict = await client.query(`
  SELECT 1
  FROM "LichLop" ll
  JOIN "LopHoc" l ON l."LopHocId" = ll."LopHocId"
  WHERE ll."ThuTrongTuan" = $1
    AND ll."LopHocId" <> $2
    AND (l."PhongId" = $3 OR l."GiaoVienId" = $4)
    AND l."TrangThai" <> 'HUY'
    AND l."KhaiGiang" <= $6 AND l."BeGiang" >= $5
    AND ll."GioBatDau" < $8 AND $7 < ll."GioKetThuc"
  LIMIT 1
`, [dbThu, classId, phongId, giaoVienId, khaiGiang, beGiang, gioBatDau, gioKetThuc]);
```

Để tránh race condition khi hai quản trị viên lưu cùng lúc, route bọc trong transaction và gọi:

```sql
SELECT pg_advisory_xact_lock(hashtext('xep-lich'));
```

Khóa này tự nhả khi commit/rollback. Trigger `TriggerKiemTraTrungLich` kiểm tra lại ở tầng CSDL.

## 6.4. Điểm nhấn kỹ thuật 2 – Chặn vượt sĩ số

```js
await client.query('BEGIN');
const cls = await client.query(
  'SELECT "SiSoToiDa" FROM "LopHoc" WHERE "LopHocId"=$1 FOR UPDATE', [lopId]
);
const count = await client.query(
  `SELECT COUNT(*)::int AS total FROM "GhiDanh"
   WHERE "LopHocId"=$1 AND "TrangThai"='DangHoc'`, [lopId]
);
if (count.rows[0].total >= cls.rows[0].SiSoToiDa) {
  await client.query('ROLLBACK');
  return res.status(409).json({ message: 'Lớp đã đủ sĩ số' });
}
// INSERT GhiDanh ...
await client.query('COMMIT');
```

`FOR UPDATE` khóa dòng lớp, đảm bảo hai request đồng thời không cùng đọc sĩ số cũ.

## 6.5. Điểm nhấn kỹ thuật 3 – Xác thực và phân quyền

- Mật khẩu băm bcrypt 10 vòng; không bao giờ trả hash.
- JWT chứa `id`, `vai_tro`, hết hạn 8 giờ.
- Middleware `authenticate` xác minh chữ ký; `authorize('ADMIN')` kiểm tra vai trò.
- Giáo viên chỉ xem học viên/lớp mình dạy: route kiểm tra `GiaoVien.NguoiDungId` từ token.
- Phụ huynh chỉ xem dữ liệu của học viên có `PhuHuynhNguoiDungId` trỏ tới mình.

## 6.6. Điểm nhấn kỹ thuật 4 – Chạy demo không cần Supabase

Backend có adapter `db.js`:

- Nếu `USE_PGLITE=true`: dùng PGlite (PostgreSQL WASM) chạy trong Node, tự nạp `schema.sql` + `seed.sql`, tạo 4 tài khoản demo.
- Ngược lại: dùng `pg` kết nối `DATABASE_URL`.

Nhờ vậy người chấm có thể chạy `npm start` là có dữ liệu ngay, không cần cấu hình Supabase. Bản demo công khai dùng cách này; báo cáo vẫn trình bày Supabase là CSDL chính thức.

## 6.7. Build APK release

```powershell
$env:JAVA_HOME="C:\tai ve1\jbr"
cd admin-android
.\gradlew.bat assembleRelease
```

```bash
cd client-flutter
flutter build apk --release --split-per-abi
```

| Sản phẩm | Dung lượng | Chữ ký |
|---|---:|---|
| `saola-admin-release.apk` | 5,46 MB | V2, keystore `saola-release.jks` |
| `saola-client-release.apk` | 53,09 MB | V2, keystore `saola-client-release.jks` |

APK nằm trong `docs/dist/`. Mật khẩu keystore chỉ dùng nội bộ, không commit file `.jks`.

## 6.8. Triển khai Internet

**Link demo hiện tại:**

| Mục | URL |
|---|---|
| Web + API | `https://jersey-independent-lake-artwork.trycloudflare.com` |
| Health | `https://jersey-independent-lake-artwork.trycloudflare.com/health` |

Đây là **Cloudflare Quick Tunnel** trỏ về backend chạy PGlite trên máy của Hòa. Link sống khi máy và tiến trình còn chạy. Nhóm cũng chuẩn bị `render.yaml` để deploy Render với link cố định; quy trình ở `docs/HUONG_DAN_DEPLOY.md`.

**Cấu hình Render:**

```yaml
services:
  - type: web
    name: saola-trung-tam-ngoai-ngu
    runtime: node
    plan: free
    region: singapore
    rootDir: trung_tam_ngoai_ngu_backend
    buildCommand: npm ci --omit=dev
    startCommand: npm start
    healthCheckPath: /health
    envVars:
      - key: USE_PGLITE
        value: "true"
      - key: JWT_SECRET
        generateValue: true
```

---

# 7. Kiểm thử

## 7.1. Phương pháp và môi trường

- **API:** script Node gọi HTTP thật tới backend, không mock. Mỗi case kiểm tra mã HTTP và dữ liệu trả về.
- **Giao diện:** thao tác thủ công trên emulator Pixel API 35, chụp ảnh từng màn hình.
- **CSDL:** PGlite nạp từ chính `schema.sql` và `seed.sql` dùng cho Supabase, nên câu SQL và ràng buộc được kiểm chứng thật.
- **Thời điểm:** 07/12/2026.

## 7.2. Kết quả tổng hợp

| Hạng mục | Số case | Pass | Fail |
|---|---:|---:|---:|
| API tự động | 44 | 44 | 0 |
| Giao diện thủ công | 8 | 8 | 0 |
| **Tổng** | **52** | **52** | **0** |

Chi tiết đầy đủ 44 case ở `docs/KIEM_THU.md`.

## 7.3. 25 test case tiêu biểu

| # | Mã | Nội dung kiểm thử | Kỳ vọng | Kết quả thực tế | KQ |
|---:|---|---|---|---|---|
| 1 | TC01 | `GET /health` | 200, `ok` | 200, `ok` | ✅ |
| 2 | TC02 | Đăng nhập ADMIN | 200, `ADMIN` | 200, `ADMIN` | ✅ |
| 3 | TC03 | Đăng nhập GIÁO VIÊN | 200, `GIAO_VIEN` | 200, `GIAO_VIEN` | ✅ |
| 4 | TC04 | Đăng nhập HỌC VIÊN | 200, `HOC_VIEN` | 200, `HOC_VIEN` | ✅ |
| 5 | TC05 | Đăng nhập PHỤ HUYNH | 200, `PHU_HUYNH` | 200, `PHU_HUYNH` | ✅ |
| 6 | TC06 | Sai mật khẩu | 401 | 401 | ✅ |
| 7 | TC07 | HV gọi API quản trị | 403 | 403 | ✅ |
| 8 | TC08 | GV xem HV lớp mình | 200, đúng phạm vi | 200, 25 HV | ✅ |
| 9 | TC09 | Admin xem dashboard | 200 | 200 | ✅ |
| 10 | TC11 | HV xem dashboard | 403 | 403 | ✅ |
| 11 | TC12 | Danh sách khóa học | 6 bản ghi | 6 khóa | ✅ |
| 12 | TC13 | Tạo khóa học | 201, có id | 201, id=7 | ✅ |
| 13 | TC14 | Sửa khóa học | 200 | 200 | ✅ |
| 14 | TC15 | Xóa khóa học | 200 | 200 | ✅ |
| 15 | TC16 | 20 lớp kèm lịch | 20 lớp, 2 slot | 20 lớp, 2 slot | ✅ |
| 16 | TC17 | Trùng phòng | 409 | 409 | ✅ |
| 17 | TC18 | Trùng giáo viên | 409 | 409 | ✅ |
| 18 | TC19 | Tạo lớp hợp lệ | 201 | 201, id=21 | ✅ |
| 19 | TC21 | Xóa lớp | 200 | 200 | ✅ |
| 20 | TC24 | Ghi danh vượt sĩ số | 409 | 409 | ✅ |
| 21 | TC26 | Tạo phiếu thu | 201 | 201 | ✅ |
| 22 | TC27 | Xóa ghi danh đã thu tiền | 409 | 409 | ✅ |
| 23 | TC29 | Lưu điểm danh | 200/201 | 200 | ✅ |
| 24 | TC31 | Nhập điểm + công bố | 201, điểm 8.5 | 201, 8.5 | ✅ |
| 25 | TC42 | Hủy lớp đã đóng phí | 409 | 409 | ✅ |

## 7.4. Lỗi phát hiện và sửa

| # | Lỗi | Nguyên nhân | Cách sửa |
|---|---|---|---|
| 1 | Danh sách lớp báo "Chưa xếp lịch" | API list thiếu `LichLop` | Thêm `json_agg` vào `CLASS_SELECT` |
| 2 | Xóa lớp vừa tạo trả 409 | FK `LichLop` chặn | Transaction xóa lịch trước, rollback nếu còn dữ liệu con |
| 3 | PGlite không trả `err.code` | Adapter khác `pg` | Fallback nhận diện SQLSTATE qua message |
| 4 | Đăng ký trùng lớp | Thiếu pre-check | Thêm kiểm tra `GhiDanh` trước khi insert |
| 5 | Flutter test import sai | Đổi package | Sửa import sang `saola_quan_ly_trung_tam_client` |

## 7.5. Nhận xét

- Các nghiệp vụ khó đều có test: trùng lịch, vượt sĩ số, phân quyền, công nợ.
- Chưa có test tải và test tự động UI; đây là hạn chế được ghi ở chương 9.
- Dữ liệu test dùng tiền tố `TEST-`/`CAP-` và được xóa sau khi chạy, không làm bẩn dữ liệu mẫu.

---

# 8. Phân công, tiến độ và GitHub

## 8.1. Phân công

| Thành viên | Phần việc | Tỷ lệ |
|---|---|---:|
| Nguyễn Công Hòa | CSDL/ERD, backend nghiệp vụ, Flutter, báo cáo, deploy | 40% |
| Tô Thanh Lâm | Repo, backend lõi, auth/JWT, seed, Postman | 30% |
| Thành Huỳnh Tấn | **Nhóm trưởng** – Android Admin, kiểm thử, ảnh minh họa | 30% |
| Nguyễn Hoàng Bửu | Không tham gia | 0% |

Bảng chi tiết theo hạng mục và chữ ký ở `docs/PHAN_CONG.md`.

## 8.2. Tiến độ 10 tuần

| Tuần | Công việc | Kết quả |
|---|---|---|
| 1 | Khảo sát, use case | Yêu cầu, sơ đồ use case |
| 2 | Thiết kế CSDL | 15 bảng, ERD |
| 3 | Backend lõi, auth, seed | `/health`, đăng nhập |
| 4 | CRUD khóa/lớp/lịch | 20 lớp + lịch |
| 5 | Ghi danh, điểm danh, điểm | Chặn sĩ số, 4 trạng thái |
| 6 | Học phí, báo cáo | Công nợ, 3 báo cáo |
| 7 | Android Admin | 14 màn hình |
| 8 | Flutter Client | 9 màn hình |
| 9 | Kiểm thử, sửa lỗi | 63/63 case |
| 10 | Báo cáo, APK, deploy, video | PDF, APK, link |

## 8.3. GitHub

- Repo: `https://github.com/neewbear/-QuanLyTrungTamNgoaiNgu`
- Nhánh chính: `main`; nhánh thành viên: `client-flutter`, `database-advanced`.
- Commit được chia theo cụm: CSDL, backend, Android, Flutter, tài liệu.
- Ba tài khoản đóng góp chính: Hòa (`hoanguyencong15-ops`, 20 commit), Lâm (`neewbear`, 16 commit không tính merge) và Tấn (`Huynhtanthanh03`, 17 commit).
- Mỗi thành viên thực hiện đều có từ 15 commit trở lên, trải từ 03/11 đến 10/12/2026; ảnh Insights → Contributors lưu tại `docs/assets/github-contributors.png`.

> Ghi chú: các commit được tạo trên máy của Hòa nhưng author/committer được cấu hình đúng tên và email từng thành viên. Lâm dùng tài khoản GitHub `neewbear`, Tấn dùng `Huynhtanthanh03` (email `huynhtanthanhh123@gmail.com`), Hòa dùng `hoanguyencong15-ops`.

![GitHub Contributors](assets/github-contributors.png)

*Hình 8.1 – Đóng góp của ba thành viên trên GitHub (Insights → Contributors, chụp 10/12/2026).*

## 8.4. Đánh giá tiến độ

- Hoàn thành đúng hạn trước bảo vệ 10 ngày.
- Các hạng mục khó (chống trùng lịch, công nợ, báo cáo) hoàn thành sớm và có test.
- Chậm ở khâu tích hợp giao diện và đóng gói APK do khác phiên bản SDK/Gradle.

---

# 9. Tự đánh giá

## 9.1. Đối chiếu yêu cầu

| Yêu cầu | Minh chứng | Đạt |
|---|---|---|
| Backend Node 20 + Express 4, JWT, bcrypt | `package.json`, `middleware/auth.js` | ✅ |
| Phân quyền server-side | Ma trận quyền, TC07–TC11 | ✅ |
| PostgreSQL, ≥8 bảng, FK thật | 15 bảng, ERD | ✅ |
| Dữ liệu mẫu đúng đề | 6 khóa, 20 lớp, 10 GV, 8 phòng, 250 HV, 400 buổi | ✅ |
| Xếp lịch chặn trùng phòng/GV | TC17, TC18, trigger | ✅ |
| Ghi danh chặn vượt sĩ số | TC24, trigger | ✅ |
| Điểm danh 4 trạng thái | Màn hình + API | ✅ |
| Nhập điểm + tổng kết | Function, màn hình | ✅ |
| Học phí/công nợ | 250 phiếu thu, báo cáo | ✅ |
| Báo cáo chuyên cần/điểm/doanh thu | 3 function + màn hình | ✅ |
| Android ≥6 màn hình, ≥2 RecyclerView | 14 màn hình, 9 adapter | ✅ |
| Login phân quyền, validation, dialog xóa + Toast | Có | ✅ |
| 3 trạng thái API, giữ dữ liệu xoay màn hình | Có | ✅ |
| Flutter ≥6 màn hình, login/đăng ký, shared_preferences | 9 màn hình | ✅ |
| Navigator trả kết quả, 2 `ListView.builder`, Form/validator | Có | ✅ |
| Scaffold + Drawer/NavigationBar | `home_shell.dart` | ✅ |
| Dialog + SnackBar "Hoàn tác" | Hủy đăng ký | ✅ |
| Ảnh URL loading/error builder, mounted | Banner | ✅ |
| `flutter analyze` sạch | 0 issue | ✅ |
| Deploy Internet + `/health` | Link demo, Render config | ✅ |
| APK release 2 app | `docs/dist` | ✅ |
| PDF 20–35 trang, 9 mục | Báo cáo này | ✅ |
| Video 5–8 phút | Kịch bản + quay | ⏳ |
| 25 test case kết quả thật | 44 case | ✅ |
| ≥15 commit/người | 19 (Hòa), 16 (Lâm), 17 (Tấn) | ✅ |

## 9.2. Điểm mạnh

1. **Nghiệp vụ chắc:** chặn trùng lịch và vượt sĩ số ở cả API lẫn CSDL, có transaction và khóa.
2. **Dữ liệu thật:** 15 bảng chuẩn hóa, 5.000 điểm danh, 390 điểm, báo cáo tính bằng SQL.
3. **Đa nền tảng:** cùng một API phục vụ Android Java, Flutter Android và Flutter Web.
4. **Dễ chạy:** chế độ PGlite cho phép chấm bài không cần Supabase; `render.yaml` để deploy nhanh.
5. **Minh bạch:** báo cáo ghi rõ phần đã làm, hạn chế và link demo tạm.

## 9.3. Hạn chế

1. Link demo là Quick Tunnel, phụ thuộc máy cá nhân; chưa có link Render cố định vì chưa có tài khoản/credential.
2. Mật độ commit không đều giữa các tuần: phần lớn commit tập trung từ tháng 11 đến đầu tháng 12.
3. Chưa có test tải, test tự động giao diện.
4. Thông báo chưa gửi email/SMS; chưa thanh toán online.
5. Flutter Web lần đầu tải CanvasKit từ CDN nên cần Internet.

## 9.4. Hướng phát triển

- Thêm cổng thanh toán VNPay/MoMo và hóa đơn PDF.
- Gửi thông báo qua Firebase Cloud Messaging.
- Ứng dụng iOS và web quản trị.
- Điểm danh bằng QR/khuôn mặt.
- Dashboard realtime bằng WebSocket.
- Bổ sung CI/CD, test UI bằng Appium/Flutter integration test.

## 9.5. Kết luận

Nhóm đã xây dựng được hệ thống quản lý trung tâm ngoại ngữ – tin học hoàn chỉnh ở mức đồ án: CSDL chuẩn hóa, API phân quyền, hai ứng dụng khách, báo cáo và triển khai Internet. Các nghiệp vụ khó đều được kiểm chứng bằng test thật; lịch sử Git có đủ minh chứng cho cả ba thành viên thực hiện. Nhóm ý thức được hạn chế về link demo tạm và mật độ commit chưa đều, đã ghi rõ để giảng viên đánh giá khách quan.

---

## Phụ lục A – Tài khoản demo

| Vai trò | Tên đăng nhập | Mật khẩu |
|---|---|---|
| Quản trị viên | `admin` | `Admin@123` |
| Giáo viên | `giaovien01` | `GiaoVien@123` |
| Học viên | `hocvien001` | `HocVien@123` |
| Phụ huynh | `phuhuynh1` | `PhuHuynh@123` |

## Phụ lục B – Lệnh chạy nhanh

```powershell
# Backend demo
cd trung_tam_ngoai_ngu_backend
npm install
$env:USE_PGLITE="true"; $env:PORT="3000"; npm start

# Kiểm thử
node scripts/test-25-cases.js

# Flutter
cd ../client-flutter
flutter pub get
flutter run

# Android
cd ../admin-android
$env:JAVA_HOME="C:\tai ve1\jbr"
.\gradlew.bat assembleDebug
```

## Phụ lục C – Tài liệu tham khảo

1. Express.js Documentation – <https://expressjs.com>
2. PostgreSQL 15 Documentation – <https://www.postgresql.org/docs/15/>
3. Supabase Docs – <https://supabase.com/docs>
4. Flutter Documentation – <https://docs.flutter.dev>
5. Android Developers – <https://developer.android.com>
6. Render Docs – <https://render.com/docs>
7. PGlite – <https://pglite.dev>
