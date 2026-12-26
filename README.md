# Hệ thống quản lý trung tâm ngoại ngữ – tin học

**Đồ án INT4211 – Đề tài 20** · Nhóm **Sào La** · GVHD: **Lê Ngọc Hiếu**

| Thành viên | MSSV | Phần việc chính |
|---|---|---|
| Nguyễn Công Hòa | 231A290086 | CSDL/ERD, backend nghiệp vụ, Flutter client, báo cáo, deploy |
| Tô Thanh Lâm | 231A290080 | Khởi tạo repo, backend lõi (auth/JWT), seed, Postman |
| Thành Huỳnh Tấn | 211A290021 | **Nhóm trưởng** – Android Admin, kiểm thử chức năng, ảnh minh họa |
| Nguyễn Hoàng Bửu | 231A010034 | Không tham gia (0%) |

> Lớp đăng ký 4 thành viên; 3 thành viên thực hiện. Bảo vệ: **25/12/2026**

---

## 1. Link chạy thử (Public)

| Mục | Link |
|---|---|
| **Web client (Flutter Web)** | **https://saola-trung-tam-ngoai-ngu.onrender.com** |
| **API + Health check** | **https://saola-trung-tam-ngoai-ngu.onrender.com/health** |
| APK Admin (release, đã ký) | [`docs/dist/saola-admin-release.apk`](docs/dist/saola-admin-release.apk) |
| APK Client (release, đã ký) | [`docs/dist/saola-client-release.apk`](docs/dist/saola-client-release.apk) |
| Báo cáo | [`docs/BAO_CAO.md`](docs/BAO_CAO.md) |
| Chốt phân tích tuần 9 | [`docs/PHAN_TICH_TUAN9.md`](docs/PHAN_TICH_TUAN9.md) |

Link web ở trên phục vụ **cùng origin** cho Flutter Web và API, nên có thể đăng nhập và thao tác trực tiếp trên trình duyệt. Bản demo chạy trên **Render (Singapore) + PGlite** (PostgreSQL chạy trong Node; trên Render mở bộ dữ liệu đóng gói sẵn `pglite-data` được giải nén lúc build, còn khi chạy local lần đầu sẽ tự nạp `schema.sql` + `seed.sql`). Khi chạy chính thức, backend dùng **Supabase PostgreSQL** qua `DATABASE_URL` như mô tả ở mục 6.

> Render gói Free sẽ ngủ sau khoảng 15 phút không truy cập. Lần mở đầu tiên có thể chậm 30–60 giây, sau đó bình thường. Quy trình deploy ở [`docs/HUONG_DAN_DEPLOY.md`](docs/HUONG_DAN_DEPLOY.md).

### Tài khoản demo

| Vai trò | Tên đăng nhập | Mật khẩu | Ghi chú |
|---|---|---|---|
| Quản trị viên | `admin` | `Admin@123` | Toàn quyền |
| Giáo viên | `giaovien01` | `GiaoVien@123` | GiaoVienId = 1, có lớp dạy |
| Học viên | `hocvien001` | `HocVien@123` | HocVienId = 1 (Nguyễn Minh Anh), có lớp đang học đã đóng đủ + lớp sắp khai giảng chưa thanh toán |
| Phụ huynh | `phuhuynh1` | `PhuHuynh@123` | Xem dữ liệu của học viên liên kết |

---

## 2. Chức năng

### 2.1 Admin (Android Java + XML)

- Đăng nhập JWT, phân quyền `ADMIN` / `GIAO_VIEN`.
- Dashboard thống kê + biểu đồ doanh thu, tỷ lệ chuyên cần, **khối “Giao dịch gần đây”** và khối **“Nội dung & hỗ trợ”** (Thông báo lớp, Tài liệu, Bài tập & chấm bài, Tin tức, Hỗ trợ học viên kèm số yêu cầu mới).
- Quản lý khóa học, lớp học, giáo viên, học viên (thêm/sửa/xóa, tìm kiếm); **mã lớp theo quy ước `ENG1-01-2026`/`CN1-01-2026`…**, tự gợi ý mã kế tiếp và chặn sai ngôn ngữ/bậc/năm khai giảng.
- Xếp lịch lớp 2 slot/tuần; **server chặn trùng phòng và trùng giáo viên** theo khoảng thời gian giao nhau.
- Ghi danh học viên, **chặn vượt sĩ số**.
- Điểm danh 4 trạng thái: Có mặt / Đi muộn / Vắng có phép / Vắng không phép.
- Nhập điểm theo đầu điểm, tự tính tổng kết, công bố điểm; **chỉ nhập cho lớp đang học/đã kết thúc** (lớp sắp khai giảng hoặc đã hủy bị khóa — nút Nhập điểm ở Chi tiết lớp đổi thành “Chưa mở”): Chuyên cần/Giữa kỳ mở sau **buổi 10 + 3 ngày**, Cuối kỳ mở khi lớp kết thúc; danh sách học viên xếp **alphabetic tiếng Việt** + ô **tìm theo tên (không dấu vẫn tìm được)**, lọc không làm mất điểm đang nhập.
- Học phí, công nợ (lọc **Tất cả / Quá hạn / Chưa quá hạn**), thu tiền một phần/đủ 100%, lịch sử thu, **giao dịch gần đây ở Dashboard**, **lịch sử đóng tiền theo từng học viên**; **duyệt/từ chối yêu cầu hủy đăng ký kèm lý do của học viên** (duyệt sẽ hoàn 100% học phí đã thu nếu trước khai giảng).
- **Quy ước “đóng học phí rồi mới được học”**: học phí phải hoàn tất trước ngày khai giảng; từ ngày khai giảng mà còn nợ thì học viên bị khóa học — màn Học phí gắn nhãn đỏ **“Chưa đủ điều kiện học”** + cảnh báo trong hộp thoại thu tiền, **Điểm danh** khóa dòng học viên (tên đỏ, ghi chú chưa đủ điều kiện), **Nhập điểm** khóa ô điểm (“Chưa ĐK”); ADMIN thu đủ là mở khóa ngay (toast “Đã hoàn tất học phí — học viên được mở khóa học”).
- **Quản trị nội dung lớp** (ADMIN toàn quyền; GIÁO VIÊN chỉ lớp mình dạy): đăng/xóa **thông báo lớp**, xem và phản hồi **yêu cầu hỗ trợ** của học viên/phụ huynh (Mới → Đang xử lý → Đã xử lý, bắt buộc phản hồi khi hoàn tất), thêm/sửa/xóa **tài liệu lớp**, tạo/sửa/xóa **bài tập** và **chấm điểm bài làm** (0–10 và không vượt điểm tối đa, có xác nhận khi sửa điểm đã chấm, chặn xóa bài đã có bài nộp), đăng/sửa/xóa/**ghim tin tức** (chỉ ADMIN).
- **Lớp học chia khối ngôn ngữ** (Tiếng Anh, Trung, Nhật, Hàn, Pháp, Tin học): mặc định thu gọn từng khối kèm số lớp, **chạm vào khối để mở/thu danh sách lớp**; tìm kiếm không dấu tự mở đúng khối có kết quả; lớp trong khối xếp theo mã lớp. Các ô chọn lớp ở Điểm danh/Nhập điểm cũng xếp theo khối ngôn ngữ.
- Báo cáo chuyên cần, điểm trung bình theo lớp/giáo viên, doanh thu.
- 21 màn hình, 13 adapter RecyclerView, xử lý loading/empty/error, giữ trạng thái khi xoay màn hình; toolbar tự né thanh trạng thái trên Android 15–17 (`QuanLyApp`).

### 2.2 Client (Flutter)

- Đăng nhập, **đăng ký tài khoản mới**, lưu phiên bằng `shared_preferences`.
- Tổng quan: lớp đang học, chuyên cần, công nợ, **khối “Thông báo mới”**; thẻ lớp dùng chip mã lớp có màu theo ngôn ngữ.
- Lịch học giao diện mới: **Danh sách / Tuần / Tháng**, điều hướng kỳ, bộ lọc lớp + thời gian; nhiều lớp xen kẽ được phân biệt bằng màu/chip mã lớp.
- Chuyên cần theo lớp: kế hoạch / đã học / còn lại, lớp chưa học hiện “Chưa có buổi học” (không hiện 0%), chi tiết từng buổi kèm lý do; cảnh báo vắng.
- Điểm khi được công bố (chip “Đã công bố X/Y đầu điểm”, tổng kết chỉ khi lớp kết thúc); khi trung tâm công bố điểm sẽ có thông báo lớp.
- Học phí: nhãn **Chưa thanh toán học phí / Đã thanh toán N% / Đã hoàn tất học phí** (chỉ hoàn tất sau khi ADMIN thu đủ), chip quá hạn, lịch sử thu chi tiết (mã lớp, thời điểm, số tiền, hình thức, người thu); tiền hiển thị không số lẻ.
- **Đăng ký học phần** 2 tab: đăng ký lớp chưa khai giảng (hiện số buổi, lịch học, chỗ trống, mô tả; khóa khi đã bắt đầu/hết chỗ/**trùng lịch với lớp đang học – bảo lưu**, có chip cảnh báo rõ lớp bị trùng) + lớp đã đăng ký; **hủy đăng ký nằm trong đây, bắt buộc nhập lý do và chờ ADMIN duyệt/từ chối** (không còn nút hủy ở Tổng quan/Chi tiết lớp).
- **Khóa học khi chưa hoàn tất học phí**: lớp đã khai giảng mà còn nợ → Tổng quan hiện banner đỏ cảnh báo, thẻ lớp đổi chip “Chưa đủ ĐK học”, Học phí có chip “Chưa đủ điều kiện học” + banner, Chuyên cần có banner, Tài liệu/Bài tập bị tạm ẩn kèm giải thích, Chi tiết lớp báo “Chưa đủ điều kiện học” (2 tab Bài tập/Tài liệu thông báo cần hoàn tất học phí) — vẫn xem được lịch học, thông báo lớp, công nợ; ADMIN thu đủ là mọi nội dung hiện lại bình thường. Trước ngày khai giảng lớp chưa bị khóa (chỉ nhắc đóng).
- 19 màn hình, `ListView.builder`, `Form` + validator, `Drawer`/`NavigationBar`, ảnh URL có `loadingBuilder`/`errorBuilder`, kiểm tra `mounted`, `flutter analyze` sạch.

### 2.3 Backend

- Node.js 20 + Express 4, JWT, bcrypt, `pg` SQL thuần.
- 22 nhóm route (gồm `/health`), 119 endpoint; phân quyền server-side; API quản trị nội dung lớp (`/thong-bao`, `/ho-tro`, `/tai-lieu`, `/bai-tap`, `/tin-tuc`) kiểm tra quyền theo lớp cho GIÁO VIÊN và validate chặt dữ liệu.
- Transaction cho ghi danh/điểm danh/xếp lịch/hủy đăng ký; `pg_advisory_xact_lock` chống xếp lịch đồng thời.
- Mã lớp có quy ước + CHECK `CK_LopHoc_MaLop`; yêu cầu hủy lưu ở `YeuCauHuyDangKy` (bắt buộc lý do, tối đa 1 yêu cầu chờ duyệt/ghi danh).
- Chặn học viên đăng ký/được ghi danh lớp trùng thứ + giờ + khoảng ngày với lớp đang học/bảo lưu ở cả API lẫn trigger `TriggerKiemTraTrungLichHocVien`; Admin sửa lịch lớp cũng bị chặn nếu làm trùng lịch học viên.
- Quy tắc thời điểm nhập điểm ở server (`POST /diem`, `PATCH /diem/cong-bo`): chặn lớp `SAP_KHAI_GIANG`/`HUY` (409); Chuyên cần/Giữa kỳ chỉ sau buổi 10 + 3 ngày; Cuối kỳ chỉ khi lớp kết thúc; kết hợp khóa học phí trước khai giảng.
- Quy ước học phí (`src/utils/tuition.js`): lớp đã tới ngày khai giảng mà chưa hoàn tất học phí thì `bi_khoa_hoc_phi = true` — chặn `POST /diem-danh`, `POST /diem`, nộp bài tập (409); ẩn tài liệu/bài tập khỏi `/client/tai-lieu`, `/client/bai-tap`, `/client/lop/:id`, `/client/tong-quan`; vẫn cho xem lịch, thông báo, công nợ; `POST /phieu-thu` thu đủ mở khóa ngay.
- `GET /health` kiểm tra kết nối CSDL.

---

## 3. Cấu trúc repo

```text
QuanLyTrungTamNgoaiNgu/
├─ trung_tam_ngoai_ngu_backend/   # Node/Express API + schema.sql + seed.sql
│  ├─ src/routes/                 # 22 nhóm route (119 endpoint)
│  ├─ src/config/db.js            # PostgreSQL (Supabase) hoặc PGlite demo
│  ├─ scripts/                    # migrate, check-seed, check-schedule, bộ test API
│  ├─ schema.sql / seed.sql       # Dùng cho CSDL mới
│  └─ api.md / postman_collection.json
├─ admin-android/                 # Android Admin (Java + XML)
├─ client-flutter/                # Flutter client (HV/phụ huynh)
├─ database/                      # Bộ script CSDL (23 bảng, 10 function, 3 trigger)
├─ docs/                          # Báo cáo, kiểm thử, phân công, ảnh, APK
│  ├─ assets/                     # Ảnh chụp màn hình
│  └─ dist/                       # APK release đã ký
├─ render.yaml                    # Blueprint deploy Render
└─ README.md
```

---

## 4. Chạy backend

```bash
cd trung_tam_ngoai_ngu_backend
npm install
cp .env.example .env      # Windows: copy .env.example .env
```

### Cách A – Supabase/PostgreSQL thật

```env
PORT=3000
DATABASE_URL=postgresql://postgres.<project-ref>:<password>@aws-0-<region>.pooler.supabase.com:5432/postgres
JWT_SECRET=<chuỗi ngẫu nhiên tối thiểu 32 ký tự>
JWT_EXPIRES_IN=8h
DB_SSL=true
```

```bash
npm run migrate     # DB đã có dữ liệu: chỉ chạy migration bổ sung
npm start
```

- CSDL **mới**: chạy lần lượt `schema.sql` rồi `seed.sql` trong Supabase SQL Editor (hoặc PGlite) trước khi `npm start`.
- **Không chạy lại** `schema.sql`/`seed.sql` trên DB Supabase đang có dữ liệu thật.

### Cách B – Demo tự chứa, không cần Supabase

```powershell
$env:USE_PGLITE="true"
npm start
```

Backend tự nạp schema + seed + 4 tài khoản demo, phục vụ luôn Flutter Web trong `public/` và API tại `http://localhost:3000`.

---

## 5. Chạy ứng dụng

### Android Admin

```powershell
cd admin-android
$env:JAVA_HOME="C:\tai ve1\jbr"   # JDK 17/21
.\gradlew.bat assembleDebug
```

- APK debug: `app/build/outputs/apk/debug/app-debug.apk`
- APK release đã ký: `docs/dist/saola-admin-release.apk`
- Đổi địa chỉ API ngay trên màn hình đăng nhập (mặc định `http://10.0.2.2:3000` cho emulator).

### Flutter Client

```bash
cd client-flutter
flutter pub get
flutter run
flutter build apk --release       # build/app/outputs/flutter-apk/app-release.apk
flutter build web --release       # build/web
```

- APK release gọi link Render; bản debug gọi `http://10.0.2.2:3000`. Đổi được ở màn hình đăng nhập.
- Bản web tự dùng `origin` hiện tại nên chạy cùng backend là hoạt động ngay.

---

## 6. Deploy

### Render (khuyến nghị, link cố định)

1. Fork/push repo lên GitHub.
2. Vào Render → **New → Blueprint** → chọn repo. Render đọc `render.yaml`.
3. Blueprint tạo web service `saola-trung-tam-ngoai-ngu`, bật `USE_PGLITE=true` cho bản demo.
4. Sau khi deploy, mở `https://<service>.onrender.com/health`.

Chi tiết + cấu hình Supabase: [`docs/HUONG_DAN_DEPLOY.md`](docs/HUONG_DAN_DEPLOY.md).

### Supabase

1. Tạo project Supabase, lấy connection string (session pooler port `5432`).
2. Với DB mới: chạy `schema.sql`, `seed.sql`.
3. Với DB đã có dữ liệu: chỉ chạy `npm run migrate`.
4. Đặt `DATABASE_URL`, `DB_SSL=true`, `JWT_SECRET` trong Environment Variables của Render.

---

## 7. Kiểm thử

```bash
cd trung_tam_ngoai_ngu_backend
node scripts/test-25-cases.js     # 44 test API, cần backend đang chạy + DB mẫu mới
node scripts/test-admin-content.js # 49 kiểm tra quản trị nội dung lớp (nên chạy trên bản sao PGlite tạm)
node scripts/test-tuition-gate.js  # 38 kiểm tra quy ước học phí trước khai giảng (chạy trên bản sao PGlite tạm)
node scripts/test-grade-rules.js  # 9 kiểm tra quy tắc thời điểm nhập điểm (chạy trên bản sao PGlite tạm)
npm run check-seed
npm run check-schedule
```

Kết quả thật: **44/44 test `test-25-cases.js`**, **49/49 kiểm tra `test-admin-content.js`**, **38/38 kiểm tra `test-tuition-gate.js`**, **9/9 kiểm tra `test-grade-rules.js`** (chạy lại trên seed rebuild 26/12/2026 lần 2), **284/284 kiểm tra API client** và **130/130 kiểm tra API admin** (chạy trên seed 25/12/2026), `check-seed` + `check-schedule` đạt, 44 mục kiểm thử giao diện thủ công trên emulator (UI01–UI44), 10 kiểm tra tính năng mới 26/12 và 11 kiểm tra ràng buộc trùng lịch học viên 26/12 đều đạt — tổng **621/621**. Bộ test bao phủ CRUD, phân quyền, chặn trùng lịch, chặn vượt sĩ số, mã lớp, thu học phí, khóa học khi chưa hoàn tất học phí, quy tắc thời điểm nhập điểm, chia khối ngôn ngữ/tìm kiếm không dấu, hủy đăng ký có duyệt, chống trùng lịch học viên, quản trị thông báo/hỗ trợ/tài liệu/bài tập/tin tức: xem [`docs/KIEM_THU.md`](docs/KIEM_THU.md). Log chạy lại các bộ test ngày 26/12/2026 (44 + 49 + 38 + 9 kiểm tra API, `check-seed`, `check-schedule`) lưu tại [`docs/test-results.txt`](docs/test-results.txt).

---

## 8. Tài liệu

| Tài liệu | Nội dung |
|---|---|
| [`docs/BAO_CAO.md`](docs/BAO_CAO.md) | Báo cáo đầy đủ 9 mục |
| [`docs/KIEM_THU.md`](docs/KIEM_THU.md) | Kết quả kiểm thử API (284 + 130 + 44 + 49 + 38 + 9) và giao diện thủ công (UI01–UI44) |
| [`docs/test-results.txt`](docs/test-results.txt) | Log chạy lại bộ test ngày 26/12/2026 (44 + 49 + 38 + 9, check-seed, check-schedule) |
| [`docs/PHAN_CONG.md`](docs/PHAN_CONG.md) | Phân công, tiến độ, chữ ký |
| [`docs/HUONG_DAN_DEPLOY.md`](docs/HUONG_DAN_DEPLOY.md) | Deploy Render + Supabase |
| [`trung_tam_ngoai_ngu_backend/api.md`](trung_tam_ngoai_ngu_backend/api.md) | Danh sách API |

---

## 9. Ghi chú kỹ thuật

- Tên app Android: **Sào La – Quản lý trung tâm**; TAG log: `NhomSaLa`; package `com.saola.quanly`.
- Flutter applicationId: `com.saola.quanly_client`; tên hiển thị **Sào La – Trung tâm ngoại ngữ**.
- CSDL thật dùng **PascalCase** (bảng/cột) và khóa ngoại thật; backend viết khớp schema.
- Hai cột bổ sung bằng migration additive: `Diem.CongBo`, `HocVien.PhuHuynhNguoiDungId`.
- `LichLop.ThuTrongTuan` lưu 2–8 (2 = thứ Hai), API trả về 1–7.
- Seed neo theo ngày build; bước 9d tự đồng bộ năm trong `MaLop` theo `KhaiGiang` thực tế (nếu buổi đầu rơi sang năm mới).
- Mã lớp: `<MÃ NGÔN NGỮ><BẬC>-<STT>-<NĂM KHAI GIANG>` (ENG Anh, CN Trung, JP Nhật, KR Hàn, FR Pháp, IT Tin học); ví dụ `ENG1-01-2026`. Migration tự chuyển mã cũ (`ANH1-01` → `ENG1-01-2026`).
- Android Admin trên Android 17 cần quyền `ACCESS_LOCAL_NETWORK` khi trỏ máy chủ nội bộ (`10.0.2.2:3000`/LAN); app đã khai báo và tự xin quyền khi cần, server Internet (Render) không cần quyền này.
- Trạng thái: `LopHoc` (`SAP_KHAI_GIANG`, `DANG_HOC`, `DA_KET_THUC`, `HUY`), `GhiDanh` (`DangHoc`, `BaoLuu`, `HoanThanh`, `Huy`), `DiemDanh` (`CoMat`, `DiMuon`, `VangCoPhep`, `VangKhongPhep`).
