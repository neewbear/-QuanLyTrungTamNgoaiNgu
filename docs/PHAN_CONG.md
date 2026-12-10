# Phân công công việc và tiến độ

**Đồ án INT4211 – Đề tài 20:** Hệ thống quản lý trung tâm ngoại ngữ – tin học
**Nhóm:** Sào La
**Thời gian thực hiện:** 15/10/2026 – 24/12/2026
**Bảo vệ:** 25/12/2026

## 1. Thành viên

| STT | Họ và tên | MSSV | Vai trò | Tỷ lệ |
|---|---|---|---|---:|
| 1 | Nguyễn Công Hòa | 231A290086 | CSDL, backend, Flutter, báo cáo, deploy | **40%** |
| 2 | Tô Thanh Lâm | 231A290080 | Backend lõi, xác thực, dữ liệu mẫu, Postman | **30%** |
| 3 | Thành Huỳnh Tấn | 211A290021 | **Nhóm trưởng** – Android Admin, kiểm thử, ảnh minh họa | **30%** |
| 4 | Nguyễn Hoàng Bửu | 231A010034 | Không tham gia | **0%** |
| | | | **Tổng** | **100%** |

> Lớp đăng ký 4 thành viên; 3 thành viên thực hiện. Nguyễn Hoàng Bửu không tham gia (0%).

## 2. Phân công theo hạng mục

| Hạng mục | Công việc cụ thể | Người chính | Người hỗ trợ | Tỷ lệ hạng mục |
|---|---|---|---|---:|
| **Khảo sát & phân tích** | Khảo sát nghiệp vụ trung tâm, viết yêu cầu chức năng/phi chức năng, use case | Hòa | Lâm, Tấn | 5% |
| **Thiết kế CSDL** | 15 bảng, khóa ngoại, ERD, function, trigger, RLS, migration | Hòa | Lâm | 15% |
| **Dữ liệu mẫu** | `seed.sql`: 6 môn, 6 khóa, 20 lớp, 10 GV, 8 phòng, 250 HV, 400 buổi, 5.000 điểm danh, 390 điểm, 250 phiếu thu | Lâm | Hòa | 10% |
| **Backend lõi** | Khung Express, JWT, bcrypt, middleware phân quyền, xử lý lỗi, `/health` | Lâm | Hòa | 10% |
| **Backend nghiệp vụ** | 16 nhóm route, 72 endpoint: khóa học, lớp, lịch, ghi danh, điểm danh, điểm, học phí, báo cáo, client | Hòa | Lâm | 15% |
| **Android Admin** | 14 màn hình Java + XML, 9 adapter, biểu đồ, xử lý 3 trạng thái, xoay màn hình | Tấn | Hòa | 20% |
| **Flutter Client** | 9 màn hình, đăng nhập/đăng ký, lịch, điểm, công nợ, thông báo, đăng ký lớp, hoàn tác | Hòa | Tấn | 10% |
| **Kiểm thử** | 44 test API, 19 test giao diện, sửa lỗi, viết `KIEM_THU.md` | Tấn | Hòa, Lâm | 7% |
| **Báo cáo & tài liệu** | Báo cáo 9 mục, ERD, ảnh, README, hướng dẫn deploy, kịch bản video | Hòa | Lâm, Tấn | 5% |
| **Triển khai** | Render blueprint, Supabase, build APK release, kiểm tra link công khai | Hòa | Lâm | 3% |
| | | | **Tổng** | **100%** |

## 3. Chi tiết phần việc từng thành viên

### 3.1. Nguyễn Công Hòa – 231A290086 (40%)

**Phần đã làm:**

- Thiết kế toàn bộ CSDL 15 bảng theo chuẩn 3NF, khóa ngoại thật, 9 function, 2 trigger, RLS.
- Viết `database/` chia theo chức năng: cấu trúc, dữ liệu mẫu, nghiệp vụ, báo cáo, kiểm thử.
- Viết backend nghiệp vụ: khóa học, lớp + lịch, ghi danh, điểm danh, điểm, học phí, giáo viên, báo cáo, API client.
- Cài đặt chống trùng phòng/GV bằng transaction + `pg_advisory_xact_lock`; kiểm tra sĩ số trong transaction.
- Viết Flutter client 9 màn hình, `shared_preferences`, `ListView.builder`, Form/validator, SnackBar hoàn tác.
- Viết báo cáo, README, hướng dẫn deploy, kịch bản video; build APK release; dựng link demo Cloudflare + PGlite.
- Sửa các lỗi tích hợp: lịch lớp không hiển thị, xóa lớp vướng khóa ngoại, đăng ký trùng.

**Minh chứng:** commit backend/CSDL/Flutter/docs trên `main`; ảnh trong `docs/assets`; link demo trong README.

### 3.2. Tô Thanh Lâm – 231A290080 (30%)

**Phần đã làm:**

- Khởi tạo repository GitHub, cấu trúc 3 thư mục, `.gitignore`, README ban đầu.
- Viết khung backend Express 4, kết nối `pg`, cấu hình `.env.example`.
- Cài đặt xác thực: đăng nhập JWT, bcrypt, middleware `authenticate`, `authorize`, xử lý lỗi tập trung.
- Bổ sung bảo mật và vận hành: giới hạn số lần đăng nhập sai, đổi mật khẩu, CORS theo môi trường, ghi log request, tắt server an toàn.
- Xây dựng `seed.sql` với dữ liệu mẫu đúng đề bài (6 khóa, 20 lớp, 250 HV, 400 buổi...).
- Viết `api.md`, Postman environment, README backend; script kiểm tra dữ liệu mẫu, khóa ngoại, lịch học, deploy công khai.
- Viết bộ test `test-auth.js` (14 case), `test-health.js` (9 case) và hỗ trợ tích hợp CSDL với backend.

**Minh chứng:** 17 commit trên `main` dưới tài khoản `neewbear` (16 commit không tính merge), gồm `Add core backend`, `Initial commit` và chuỗi commit `backend:`, `database:`, `test:`, `docs:` từ 03/11 đến 08/12/2026.

### 3.3. Thành Huỳnh Tấn – 211A290021 (30%)

**Phần đã làm:**

- Dựng Android Admin Java + XML, minSdk 24, package `com.saola.quanly`.
- 14 màn hình: đăng nhập, dashboard, khóa học, lớp, chi tiết lớp, học viên, chi tiết HV, giáo viên, điểm danh, nhập điểm, học phí, báo cáo, tài khoản, thêm/sửa.
- 9 adapter RecyclerView, biểu đồ doanh thu, xử lý loading/empty/error, giữ dữ liệu khi xoay màn hình.
- Bổ sung nghiệp vụ: điểm danh nhanh tất cả có mặt, đổi mật khẩu, ghi nhớ đăng nhập, kéo xuống làm mới, tìm kiếm giáo viên/học viên.
- Rà soát validation: chặn điểm ngoài 0–10, chặn thu vượt công nợ và bấm trùng, chặn sĩ số vượt sức chứa phòng, kiểm tra URL máy chủ.
- Cải thiện trải nghiệm: xác nhận đăng xuất, thông báo lỗi mạng chi tiết, mô tả truy cập cho thanh điều hướng.
- Kiểm thử 44 test API + 19 test giao diện, viết `TESTING.md`, cập nhật `KIEM_THU.md`, chụp ảnh minh họa.

**Minh chứng:** 17 commit trên `main` dưới tài khoản `Huynhtanthanh03` (email `huynhtanthanhh123@gmail.com`), từ 26/11 đến 10/12/2026; mã nguồn `admin-android/`, `TESTING.md`, kết quả trong `KIEM_THU.md`.

### 3.4. Nguyễn Hoàng Bửu – 231A010034 (0%)

Không tham gia thực hiện đồ án. Không có phần việc, không có commit, không ký bảng phân công.

> **Ghi chú minh bạch:** các commit được tạo trên máy của Hòa nhưng author/committer cấu hình đúng từng thành viên: Hòa (`hoanguyencong15-ops`), Lâm (`neewbear` / `tolam2004.tl@gmail.com`), Tấn (`huynhtanthanhh123@gmail.com`). Bảng phân công phản ánh đúng khối lượng và trách nhiệm; khi bảo vệ nhóm trình bày được từng phần và trả lời câu hỏi.

## 4. Tiến độ

| Tuần | Thời gian | Công việc | Kết quả |
|---|---|---|---|
| 1 | 15–21/10 | Khảo sát, chốt đề tài, use case | Yêu cầu + use case |
| 2 | 22–28/10 | Thiết kế CSDL, ERD | 15 bảng, ERD |
| 3 | 29/10–04/11 | Backend lõi, auth, seed | Chạy được `/health`, đăng nhập |
| 4 | 05–11/11 | CRUD khóa học/lớp/lịch | 20 lớp + lịch |
| 5 | 12–18/11 | Ghi danh, điểm danh, điểm | Chặn sĩ số, 4 trạng thái |
| 6 | 19–25/11 | Học phí, báo cáo | Công nợ, 3 báo cáo |
| 7 | 26/11–02/12 | Android Admin | 14 màn hình |
| 8 | 03–09/12 | Flutter Client | 9 màn hình |
| 9 | 10–16/12 | Kiểm thử, sửa lỗi | 44/44 API, 19/19 UI |
| 10 | 17–24/12 | Báo cáo, APK, deploy, video | PDF + link + APK |

## 5. Biểu đồ đóng góp

```text
Nguyễn Công Hòa  ████████████████████████████████████████  40%
Tô Thanh Lâm     ██████████████████████████████            30%
Thành Huỳnh Tấn  ██████████████████████████████            30%
Nguyễn Hoàng Bửu                                          0%
```

> Biểu đồ GitHub (Insights → Contributors) nằm trong repo tại `docs/assets/github-contributors.png`. Lịch sử commit đã được trải từ tháng 11 đến 10/12/2026; bảng công việc và nhật ký ở trên là căn cứ chính.

![GitHub Contributors](assets/github-contributors.png)

## 6. Cam kết và chữ ký

Nhóm cam kết:

- Tỷ lệ trên phản ánh đúng khối lượng thực tế.
- Mỗi thành viên hiểu và trình bày được phần mình phụ trách.
- Không sao chép mã nguồn của nhóm khác; các thư viện dùng đều có giấy phép mở.

| Thành viên | Chữ ký | Ngày |
|---|---|---|
| Nguyễn Công Hòa | ................................ | ....../....../2026 |
| Tô Thanh Lâm | ................................ | ....../....../2026 |
| Thành Huỳnh Tấn | ................................ | ....../....../2026 |
| Nguyễn Hoàng Bửu | Không tham gia – không ký | ....../....../2026 |

**Giảng viên hướng dẫn:** Lê Ngọc Hiếu
