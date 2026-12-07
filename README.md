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
| **Web client (Flutter Web)** | **https://huge-kent-after-bluetooth.trycloudflare.com** |
| **API + Health check** | **https://huge-kent-after-bluetooth.trycloudflare.com/health** |
| APK Admin (release, đã ký) | [`docs/dist/saola-admin-release.apk`](docs/dist/saola-admin-release.apk) |
| APK Client (release, đã ký) | [`docs/dist/saola-client-release.apk`](docs/dist/saola-client-release.apk) |
| Báo cáo | [`docs/BAO_CAO.md`](docs/BAO_CAO.md) · [`docs/BAO_CAO.pdf`](docs/BAO_CAO.pdf) |
| Chốt phân tích tuần 9 | [`docs/PHAN_TICH_TUAN9.pdf`](docs/PHAN_TICH_TUAN9.pdf) · [`docs/PHAN_TICH_TUAN9.md`](docs/PHAN_TICH_TUAN9.md) |

Link web ở trên phục vụ **cùng origin** cho Flutter Web và API, nên có thể đăng nhập và thao tác trực tiếp trên trình duyệt. Đây là bản demo dựng bằng **Cloudflare Quick Tunnel + PGlite** (PostgreSQL chạy trong Node, tự nạp `schema.sql` + `seed.sql`) để nhóm có link nộp trước khi cấu hình Supabase/Render. Khi chạy chính thức, backend dùng **Supabase PostgreSQL** qua `DATABASE_URL` như mô tả ở mục 6.

> Link Quick Tunnel chỉ sống trong lúc máy đang chạy tiến trình demo. Muốn link cố định, làm theo [`docs/HUONG_DAN_DEPLOY.md`](docs/HUONG_DAN_DEPLOY.md) để deploy Render bằng `render.yaml` có sẵn.

### Tài khoản demo

| Vai trò | Tên đăng nhập | Mật khẩu | Ghi chú |
|---|---|---|---|
| Quản trị viên | `admin` | `Admin@123` | Toàn quyền |
| Giáo viên | `giaovien01` | `GiaoVien@123` | GiaoVienId = 1, có lớp dạy |
| Học viên | `hocvien001` | `HocVien@123` | HocVienId = 83 |
| Phụ huynh | `phuhuynh1` | `PhuHuynh@123` | Xem dữ liệu của học viên liên kết |

---

## 2. Chức năng

### 2.1 Admin (Android Java + XML)

- Đăng nhập JWT, phân quyền `ADMIN` / `GIAO_VIEN`.
- Dashboard thống kê + biểu đồ doanh thu, tỷ lệ chuyên cần.
- Quản lý khóa học, lớp học, giáo viên, học viên (thêm/sửa/xóa, tìm kiếm).
- Xếp lịch lớp 2 slot/tuần; **server chặn trùng phòng và trùng giáo viên** theo khoảng thời gian giao nhau.
- Ghi danh học viên, **chặn vượt sĩ số**.
- Điểm danh 4 trạng thái: Có mặt / Đi muộn / Vắng có phép / Vắng không phép.
- Nhập điểm theo đầu điểm, tự tính tổng kết, công bố điểm.
- Học phí, công nợ, thu tiền, lịch sử đóng tiền.
- Báo cáo chuyên cần, điểm trung bình theo lớp/giáo viên, doanh thu.
- 14 màn hình, 9 adapter RecyclerView, xử lý loading/empty/error, giữ trạng thái khi xoay màn hình.

### 2.2 Client (Flutter)

- Đăng nhập, **đăng ký tài khoản mới**, lưu phiên bằng `shared_preferences`.
- Tổng quan: lớp đang học, chuyên cần, công nợ, thông báo.
- Lịch học theo tuần.
- Chuyên cần + cảnh báo vắng.
- Điểm khi được công bố.
- Công nợ + lịch sử đóng tiền.
- Đăng ký lớp còn chỗ, **hủy đăng ký có dialog xác nhận + SnackBar Hoàn tác**.
- 9 màn hình, `ListView.builder`, `Form` + validator, `Drawer`/`NavigationBar`, ảnh URL có `loadingBuilder`/`errorBuilder`, kiểm tra `mounted`, `flutter analyze` sạch.

### 2.3 Backend

- Node.js 20 + Express 4, JWT, bcrypt, `pg` SQL thuần.
- 16 nhóm route, 72 endpoint; phân quyền server-side.
- Transaction cho ghi danh/điểm danh/xếp lịch; `pg_advisory_xact_lock` chống xếp lịch đồng thời.
- `GET /health` kiểm tra kết nối CSDL.

---

## 3. Cấu trúc repo

```text
QuanLyTrungTamNgoaiNgu/
├─ trung_tam_ngoai_ngu_backend/   # Node/Express API + schema.sql + seed.sql
│  ├─ src/routes/                 # 16 nhóm route
│  ├─ src/config/db.js            # PostgreSQL (Supabase) hoặc PGlite demo
│  ├─ scripts/                    # migrate, check-db, tạo tài khoản demo
│  ├─ schema.sql / seed.sql       # Dùng cho CSDL mới
│  └─ api.md / postman_collection.json
├─ admin-android/                 # Android Admin (Java + XML)
├─ client-flutter/                # Flutter client (HV/phụ huynh)
├─ database/                      # Bộ script CSDL chia theo chức năng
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

- App Android mặc định gọi `http://10.0.2.2:3000`; đổi được ở màn hình đăng nhập.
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
node scripts/test-25-cases.js     # 44 test API, cần backend đang chạy
```

Kết quả thật: **44/44 test API PASS**, cộng 8 test UI (tổng 52). Bộ test bao phủ CRUD, phân quyền, chặn trùng lịch, chặn vượt sĩ số, đăng ký/hủy đăng ký, công nợ: xem [`docs/KIEM_THU.md`](docs/KIEM_THU.md).

---

## 8. Tài liệu

| Tài liệu | Nội dung |
|---|---|
| [`docs/YEU_CAU_DO_AN_SAO_LA.xlsx`](docs/YEU_CAU_DO_AN_SAO_LA.xlsx) | Danh mục 129 yêu cầu, phân công, tiến độ, minh chứng, kiểm thử |
| [`docs/BAO_CAO.md`](docs/BAO_CAO.md) | Báo cáo đầy đủ 9 mục |
| [`docs/BAO_CAO.pdf`](docs/BAO_CAO.pdf) | Bản PDF để nộp |
| [`docs/KIEM_THU.md`](docs/KIEM_THU.md) | 44 test API + 8 test UI, kết quả thật |
| [`docs/PHAN_CONG.md`](docs/PHAN_CONG.md) | Phân công, tiến độ, chữ ký |
| [`docs/HUONG_DAN_DEPLOY.md`](docs/HUONG_DAN_DEPLOY.md) | Deploy Render + Supabase |
| [`docs/KICH_BAN_VIDEO.md`](docs/KICH_BAN_VIDEO.md) | Kịch bản video 5–8 phút |
| [`trung_tam_ngoai_ngu_backend/api.md`](trung_tam_ngoai_ngu_backend/api.md) | Danh sách API |

---

## 9. Ghi chú kỹ thuật

- Tên app Android: **Sào La – Quản lý trung tâm**; TAG log: `NhomSaLa`; package `com.saola.quanly`.
- Flutter applicationId: `com.saola.quanly_client`; tên hiển thị **Sào La – Trung tâm ngoại ngữ**.
- CSDL thật dùng **PascalCase** (bảng/cột) và khóa ngoại thật; backend viết khớp schema.
- Hai cột bổ sung bằng migration additive: `Diem.CongBo`, `HocVien.PhuHuynhNguoiDungId`.
- `LichLop.ThuTrongTuan` lưu 2–8 (2 = thứ Hai), API trả về 1–7.
- Trạng thái: `LopHoc` (`SAP_KHAI_GIANG`, `DANG_HOC`, `DA_KET_THUC`, `HUY`), `GhiDanh` (`DangHoc`, `BaoLuu`, `HoanThanh`, `Huy`), `DiemDanh` (`CoMat`, `DiMuon`, `VangCoPhep`, `VangKhongPhep`).
