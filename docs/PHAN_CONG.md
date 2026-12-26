# Phân công công việc và tiến độ

**Đồ án INT4211 – Đề tài 20:** Hệ thống quản lý trung tâm ngoại ngữ – tin học
**Nhóm:** Sào La
**Thời gian thực hiện:** 15/10/2026 – 24/12/2026 (bổ sung hoàn thiện 25–26/12/2026)
**Bảo vệ:** 25/12/2026

## 1. Thành viên

| STT | Họ và tên | MSSV | Vai trò | Tỷ lệ |
|---|---|---|---|---:|
| 1 | Nguyễn Công Hòa | 231A290086 | CSDL, backend, Flutter, báo cáo, deploy | **40%** |
| 2 | Tô Thanh Lâm | 231A290080 | Backend lõi, xác thực, dữ liệu mẫu, API nội dung lớp, Postman | **30%** |
| 3 | Thành Huỳnh Tấn | 211A290021 | **Nhóm trưởng** – Android Admin, kiểm thử, ảnh minh họa | **30%** |
| 4 | Nguyễn Hoàng Bửu | 231A010034 | Không tham gia | **0%** |
| | | | **Tổng** | **100%** |

> Lớp đăng ký 4 thành viên; 3 thành viên thực hiện. Nguyễn Hoàng Bửu không tham gia (0%).

## 2. Phân công theo hạng mục

| Hạng mục | Công việc cụ thể | Người chính | Người hỗ trợ | Tỷ lệ hạng mục |
|---|---|---|---|---:|
| **Khảo sát & phân tích** | Khảo sát nghiệp vụ trung tâm, viết yêu cầu chức năng/phi chức năng, use case | Hòa | Lâm, Tấn | 5% |
| **Thiết kế CSDL** | 23 bảng (15 bảng lõi + 8 bảng mở rộng), khóa ngoại thật, ERD, 10 function, 3 trigger, RLS, chỉ mục, migration | Hòa | Lâm | 15% |
| **Dữ liệu mẫu** | `seed.sql`: 6 môn, 6 khóa, 20 lớp, 40 lịch, 10 GV, 8 phòng, 250 HV, 400 buổi, 2.110 điểm danh, 264 điểm, 247 phiếu thu, 80 tài liệu, 80 bài tập, 303 bài làm, 8 tin tức, 6 yêu cầu hỗ trợ | Lâm | Hòa | 10% |
| **Backend lõi** | Khung Express, JWT, bcrypt, middleware phân quyền, xử lý lỗi, `/health`, CORS/rate limit, tắt server an toàn | Lâm | Hòa | 10% |
| **Backend nghiệp vụ** | 22 nhóm route (gồm `/health`), 119 endpoint: khóa học, phòng học, lớp, lịch, ghi danh, điểm danh, điểm, học phí, hủy đăng ký, báo cáo, client, quản trị nội dung lớp (thông báo, hỗ trợ, tài liệu, bài tập, tin tức); `utils/tuition.js`, mã lớp, chặn trùng lịch học viên | Hòa | Lâm | 15% |
| **Android Admin** | 21 màn hình Java + XML, 13 adapter, biểu đồ, xử lý 3 trạng thái, xoay màn hình; quản trị nội dung lớp, duyệt hủy đăng ký, khóa học phí, toolbar Android 15–17 | Tấn | Hòa | 20% |
| **Flutter Client** | 19 màn hình: đăng nhập/đăng ký, tổng quan, lịch (danh sách/tuần/tháng), chuyên cần, điểm, học phí, thông báo, tài liệu/bài tập/tin tức/hỗ trợ, đăng ký học phần + yêu cầu hủy, khóa học phí | Hòa | Tấn | 10% |
| **Kiểm thử** | 621/621 lượt kiểm tra: 284 API client, 130 API admin, 44 `test-25-cases`, 49 `test-admin-content`, 38 `test-tuition-gate`, 9 `test-grade-rules`, 10 tính năng mới, 11 trùng lịch, 44 giao diện (UI01–UI44), `check-seed` + `check-schedule`; viết `KIEM_THU.md`, chụp ảnh minh họa | Tấn | Hòa, Lâm | 7% |
| **Báo cáo & tài liệu** | Báo cáo 9 mục, ERD, ảnh, README, hướng dẫn deploy, biên soạn kịch bản video demo (video chưa quay) | Hòa | Lâm, Tấn | 5% |
| **Triển khai** | Render blueprint, Supabase, build APK release, kiểm tra link công khai | Hòa | Lâm | 3% |
| | | | **Tổng** | **100%** |

## 3. Chi tiết phần việc từng thành viên

### 3.1. Nguyễn Công Hòa – 231A290086 (40%)

**Phần đã làm:**

- Thiết kế toàn bộ CSDL 23 bảng (15 bảng lõi + 8 bảng mở rộng) theo chuẩn 3NF, khóa ngoại thật, 10 function, 3 trigger, RLS; bổ sung ràng buộc mã lớp `CK_LopHoc_MaLop`, trigger `TriggerKiemTraTrungLichHocVien`.
- Viết `database/` chia theo chức năng (cấu trúc, dữ liệu mẫu, nghiệp vụ, báo cáo, kiểm thử) và đồng bộ bản chuẩn `schema.sql` ngày 26/12/2026 (23 bảng, 22 identity, 23 PK, 12 UNIQUE, 31 FK, 33 CHECK, 11 chỉ mục, 10 function, 3 trigger, 23 bảng RLS).
- Viết backend nghiệp vụ: khóa học, phòng học, lớp + lịch, ghi danh, điểm danh, điểm, học phí, yêu cầu hủy đăng ký, báo cáo, API client; quản trị nội dung lớp (thông báo, hỗ trợ, tài liệu, bài tập, tin tức); các tiện ích `utils/tuition.js` (quy ước học phí trước khai giảng), `utils/scheduleConflict.js`, `utils/classCode.js`.
- Cài đặt chống trùng phòng/GV bằng transaction + `pg_advisory_xact_lock`; kiểm tra sĩ số trong transaction; chặn trùng lịch học viên khi đăng ký/ghi danh và khi Admin sửa lịch lớp; khóa học khi chưa hoàn tất học phí ở API + 2 app; quy tắc thời điểm nhập điểm ở backend (`POST /diem`, `PATCH /diem/cong-bo`: chặn lớp `SAP_KHAI_GIANG`/`HUY`, Chuyên cần/Giữa kỳ sau buổi 10 + 3 ngày, Cuối kỳ khi lớp kết thúc).
- Viết Flutter client 19 màn hình: tổng quan, lịch học 3 chế độ (danh sách/tuần/tháng), chuyên cần, điểm, học phí, thông báo, đăng ký học phần + yêu cầu hủy, tài liệu/bài tập/tin tức/hỗ trợ, hồ sơ; `shared_preferences`, `ListView.builder`, Form/validator, chip mã lớp, banner khóa học phí.
- Viết báo cáo, README, hướng dẫn deploy; build APK release client + Flutter Web (`public/`); deploy Render + PGlite.
- Đồng bộ tài liệu bản mới ngày 26/12: `README.md`, `docs/BAO_CAO.md`, `docs/PHAN_CONG.md` (bổ sung quy tắc thời điểm nhập điểm, chia khối ngôn ngữ, tìm kiếm không dấu, tổng 621/621).
- Chuẩn bị kịch bản video demo 3 phần (Admin, Flutter, API); **video chưa quay**.
- Sửa các lỗi tích hợp: lịch lớp không hiển thị, xóa lớp vướng khóa ngoại, đăng ký trùng, hiển thị học phí, mã lớp.

**Minh chứng:** commit backend/CSDL/Flutter/docs trên `main`; ảnh trong `docs/assets`; link demo trong README; `docs/test-results.txt`.

### 3.2. Tô Thanh Lâm – 231A290080 (30%)

**Phần đã làm:**

- Khởi tạo repository GitHub, cấu trúc 3 thư mục, `.gitignore`, README ban đầu.
- Viết khung backend Express 4, kết nối `pg`, cấu hình `.env.example`; xác thực JWT, bcrypt, middleware `authenticate`, `authorize`, xử lý lỗi tập trung.
- Bổ sung bảo mật và vận hành: giới hạn số lần đăng nhập sai, đổi mật khẩu, CORS theo môi trường, ghi log request, tắt server an toàn.
- Xây dựng `schema.sql` (23 bảng, 10 function, 3 trigger) và `scripts/migrate-db.js` (bổ sung bảng mở rộng, ràng buộc, trigger trùng lịch, chuyển mã lớp cũ sang quy ước mới); đồng bộ lại `database/` theo bản chuẩn ngày 26/12/2026.
- Xây dựng `seed.sql` với dữ liệu mẫu đúng đề bài (6 khóa, 20 lớp, 250 HV, 400 buổi, 2.110 điểm danh, 264 điểm, 247 phiếu thu, 80 tài liệu, 80 bài tập, 303 bài làm, 8 tin tức, 6 yêu cầu hỗ trợ); công nợ mẫu chỉ còn ở 5 lớp `SAP_KHAI_GIANG`; bổ sung rule kiểm tra quy ước học phí trong `check-seed`.
- Viết API quản trị nội dung lớp (`/thong-bao`, `/ho-tro`, `/tai-lieu`, `/bai-tap` gồm chấm bài, `/tin-tuc`) + `utils/access.js`; cập nhật học phí, hủy đăng ký, chặn trùng lịch, client, điểm, điểm danh, cấu hình/server; bổ sung 29 học liệu trong `public/tai-lieu`.
- Viết `api.md`, Postman collection (19 folder, 74 request), README backend; bộ test `test-auth.js` (14 case), `test-health.js` (9 case), `test-admin-content.js` (49 kiểm tra), `test-tuition-gate.js` (38 kiểm tra), `test-grade-rules.js` (9 kiểm tra quy tắc thời điểm nhập điểm), cập nhật `test-25-cases.js` (44 test).
- Chạy lại các bộ test trên seed rebuild 26/12/2026 và lưu log vào `docs/test-results.txt` (44/44 + 49/49 + 38/38 + 9/9, `check-seed`, `check-schedule` đạt).

**Minh chứng:** các commit `feat(database)`, `feat(backend)`, `test(database)`, `docs(api)` trên nhánh `main` (tài khoản `neewbear`) từ 03/11 đến 26/12/2026; mã nguồn backend, `database/`, `api.md`, bộ test và `docs/test-results.txt`.

### 3.3. Thành Huỳnh Tấn – 211A290021 (30%)

**Phần đã làm:**

- Dựng Android Admin Java + XML, minSdk 24, package `com.saola.quanly`.
- Phát triển **21 màn hình**: đăng nhập, dashboard, khóa học, lớp học, chi tiết lớp, form lớp, học viên, chi tiết học viên, giáo viên, điểm danh, nhập điểm, học phí, báo cáo, tài khoản, yêu cầu hủy đăng ký, thông báo lớp, hỗ trợ học viên, tài liệu lớp, bài tập & chấm bài, tin tức, thêm/sửa.
- **13 adapter RecyclerView**, biểu đồ doanh thu, xử lý loading/empty/error, giữ dữ liệu khi xoay màn hình; `QuanLyApp` xử lý toolbar dưới thanh trạng thái trên Android 15–17; `LocalNetworkPermission` xử lý quyền `ACCESS_LOCAL_NETWORK` khi trỏ máy chủ nội bộ.
- Bổ sung nghiệp vụ: mã lớp theo quy ước mới + gợi ý mã kế tiếp; duyệt/từ chối yêu cầu hủy đăng ký kèm phản hồi; khóa học phí trước khai giảng ở Học phí (nhãn “Chưa đủ điều kiện học”), Điểm danh (khóa dòng), Nhập điểm (khóa ô “Chưa ĐK”); 5 nhóm màn hình quản trị nội dung lớp + chấm bài; Dashboard khối “Nội dung & hỗ trợ”, “Giao dịch gần đây”, badge yêu cầu hỗ trợ mới; **Lớp học chia 6 khối ngôn ngữ thu gọn (chạm khối để mở), tìm kiếm không dấu**; **Nhập điểm xếp alphabetic tiếng Việt, tìm học viên không dấu, chỉ chọn lớp đang học/đã kết thúc, hiện mốc mở từng đầu điểm, khóa nút Nhập điểm “Chưa mở” ở lớp sắp khai giảng/đã hủy**.
- Điểm danh nhanh tất cả có mặt, đổi mật khẩu, ghi nhớ đăng nhập, kéo xuống làm mới, tìm kiếm giáo viên/học viên.
- Rà soát validation: chặn điểm ngoài 0–10, chặn thu vượt công nợ và bấm trùng, chặn sĩ số vượt sức chứa phòng, kiểm tra URL máy chủ.
- Cải thiện trải nghiệm: xác nhận đăng xuất, thông báo lỗi mạng chi tiết, mô tả truy cập cho thanh điều hướng.
- Kiểm thử 621/621 lượt (gồm 44 test API, 49 kiểm tra quản trị nội dung, 38 kiểm tra học phí, 9 kiểm tra quy tắc thời điểm nhập điểm, 284 + 130 API client/admin, 10 tính năng mới, 11 trùng lịch, 44 mục giao diện UI01–UI44), viết `KIEM_THU.md`, chụp ảnh minh họa, build APK admin release.

**Minh chứng:** các commit Android, test, docs trên nhánh `main` (tài khoản `Huynhtanthanh03`) từ 26/11 đến 26/12/2026; mã nguồn `admin-android/`, `docs/KIEM_THU.md`, ảnh trong `docs/assets/` và `docs/dist/saola-admin-release.apk`.

### 3.4. Nguyễn Hoàng Bửu – 231A010034 (0%)

Không tham gia thực hiện đồ án. Không có phần việc, không có commit, không ký bảng phân công.

## 4. Tiến độ

| Tuần | Thời gian | Công việc | Kết quả |
|---|---|---|---|
| 1 | 15–21/10 | Khảo sát, chốt đề tài, use case | Yêu cầu + use case |
| 2 | 22–28/10 | Thiết kế CSDL, ERD | 23 bảng (15 bảng lõi + 8 bảng mở rộng), ERD 15 bảng lõi |
| 3 | 29/10–04/11 | Backend lõi, auth, seed | Chạy được `/health`, đăng nhập |
| 4 | 05–11/11 | CRUD khóa học/lớp/lịch | 20 lớp + lịch |
| 5 | 12–18/11 | Ghi danh, điểm danh, điểm | Chặn sĩ số, 4 trạng thái |
| 6 | 19–25/11 | Học phí, báo cáo | Công nợ, 3 báo cáo |
| 7 | 26/11–02/12 | Android Admin | 21 màn hình, 13 adapter (bổ sung 26/12: quản trị nội dung lớp, duyệt hủy, khóa học phí) |
| 8 | 03–09/12 | Flutter Client | 19 màn hình (bổ sung 25–26/12: lịch tuần/tháng, LMS, khóa học phí) |
| 9 | 10–16/12 | Kiểm thử, sửa lỗi | 621/621 lượt kiểm tra: 284 API client + 130 API admin + 44 `test-25-cases` + 49 `test-admin-content` + 38 `test-tuition-gate` + 9 `test-grade-rules` + 10 tính năng mới + 11 trùng lịch + 44 giao diện (UI01–UI44) + `check-seed`/`check-schedule` |
| 10 | 17–24/12 | Báo cáo, APK, deploy, video | PDF + APK + link Render; video đã có kịch bản, chưa quay |

> **Bổ sung sau tuần 10 (25–26/12/2026):** hoàn thiện quản trị nội dung lớp (5 nhóm API + 6 màn Admin), quy ước “đóng học phí trước ngày khai giảng mới đủ điều kiện học” (API + Admin + Flutter, 38 kiểm tra + UI34–UI39), chặn trùng lịch học viên (11 kiểm tra), quy tắc thời điểm nhập điểm (9 kiểm tra `test-grade-rules.js` + UI40–UI44), lớp học chia 6 khối ngôn ngữ thu gọn, tìm kiếm không dấu, xếp alphabetic tiếng Việt, giao diện teal mới, toolbar Android 15–17, seed rebuild lần 2, đồng bộ `database/` + tài liệu + `docs/test-results.txt` (tổng 621/621).

## 5. Biểu đồ đóng góp

```text
Nguyễn Công Hòa  ████████████████████████████████████████  40%
Tô Thanh Lâm     ██████████████████████████████            30%
Thành Huỳnh Tấn  ██████████████████████████████            30%
Nguyễn Hoàng Bửu                                          0%
```

> Số commit trên nhánh `main` (tính đến 26/12/2026, trước đợt bổ sung nhập điểm/khối lớp và cập nhật tài liệu này): Hòa **40**, Tấn **28**, Lâm **23** — cả 3 thành viên đều đạt ≥ 15 commit thật. Ảnh chụp mục Contributors của GitHub được lưu tại `docs/assets/github-contributors.png` (chụp ngày 26/12/2026, hiển thị đúng 40 / 28 / 23 commit).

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
