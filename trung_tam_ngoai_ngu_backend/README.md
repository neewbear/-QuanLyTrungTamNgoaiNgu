# Backend — Hệ thống quản lý trung tâm ngoại ngữ – tin học

Backend Node.js + Express + PostgreSQL/Supabase cho đồ án INT4211 (đề tài 20).

## 1. Công nghệ

- Node.js 20+
- Express 4
- PostgreSQL 17 / Supabase
- JWT (`jsonwebtoken`), bcrypt
- Kiến trúc: `src/server.js` → `src/routes/*` → `src/config/db.js`

## 2. Cài đặt

```bash
cd trung_tam_ngoai_ngu_backend
npm install
```

Tạo file `.env` từ `.env.example`:

```env
PORT=3000
DATABASE_URL=postgresql://postgres.<project-ref>:<password>@aws-0-<region>.pooler.supabase.com:6543/postgres
JWT_SECRET=<chuỗi ngẫu nhiên ít nhất 32 ký tự>
JWT_EXPIRES_IN=8h
DB_SSL=true
```

> Nếu dùng transaction pooler cổng `6543` gặp lỗi prepared statement, đổi sang session pooler `5432` hoặc host trực tiếp `db.<project-ref>.supabase.co:5432`.

## 3. Cơ sở dữ liệu

### 3.1 DB thật đang có dữ liệu (Supabase)

**Không chạy `schema.sql` / `seed.sql`** trên DB này. Chỉ chạy migration bổ sung 2 cột:

```bash
npm run migrate
```

Migration thêm:
- `"Diem"."CongBo"` (boolean, mặc định `false`; dữ liệu điểm cũ được đánh dấu `TRUE`)
- `"HocVien"."PhuHuynhNguoiDungId"` (integer, FK tới `"NguoiDung"`)

Kiểm tra dữ liệu:

```bash
npm run check-db           # kết nối + đếm bảng
npm run check-seed         # đối chiếu số lượng dữ liệu mẫu tối thiểu
npm run check-constraints  # phát hiện bản ghi mồ côi (khóa ngoại)
npm run check-schedule     # trùng phòng/GV, vượt sĩ số, buổi ngoài khoảng
```

Kiểm thử tự động (cần API đang chạy):

```bash
npm run test-auth    # đăng nhập, token, phân quyền 401/403
npm run test-health  # /health, 404, CORS
```

Tạo/cập nhật tài khoản demo (chỉ chạy khi cần):

```bash
npm run create-demo-users
```

### 3.2 CSDL mới từ đầu

Trong Supabase SQL Editor, chạy lần lượt:

1. `schema.sql` — 15 bảng PascalCase + khóa + function + trigger + RLS + 2 cột bổ sung
2. `seed.sql` — 6 khóa học, 20 lớp, 10 giáo viên, 8 phòng, 250 học viên, 400 buổi học, điểm cho 10 lớp

`seed.sql` chỉ dành cho CSDL mới, không chạy trên DB đang có dữ liệu.

## 4. Chạy

```bash
npm run dev     # nodemon
# hoặc
npm start
```

Kiểm tra:

```bash
curl http://localhost:3000/health
```

Kết quả:

```json
{ "status": "ok", "service": "trung-tam-ngoai-ngu-backend" }
```

## 5. Tài khoản demo

| Vai trò | Tên đăng nhập | Mật khẩu |
|---|---|---|
| ADMIN | `admin` | `Admin@123` |
| GIAO_VIEN | `giaovien01` | `GiaoVien@123` |
| HOC_VIEN | `hocvien001` | `HocVien@123` |
| PHU_HUYNH | `phuhuynh1` | `PhuHuynh@123` |

## 6. API

- Tài liệu đầy đủ: [`api.md`](./api.md)
- Postman: [`postman_collection.json`](./postman_collection.json) + [`postman_environment.json`](./postman_environment.json)

### 6.1. Chạy Postman

1. Mở Postman → **Import** → chọn `postman_collection.json` và `postman_environment.json`.
2. Chọn environment **INT4211 - Local** ở góc trên bên phải.
3. Chạy request **01 - Auth → Dang nhap admin**; script tự lưu token vào biến `token` của collection.
4. Các request còn lại dùng `Authorization: Bearer {{token}}` tự động.

Khi test trên Render, sửa `baseUrl` trong environment thành
`https://<ten-service>.onrender.com` (không cần tạo environment mới).

Các nhóm chính:

| Nhóm | Tiền tố |
|---|---|
| Xác thực | `/auth` |
| Dashboard | `/dashboard` |
| Danh mục | `/mon-hoc`, `/khoa-hoc`, `/phong-hoc`, `/dau-diem` |
| Giáo viên | `/giao-vien` |
| Học viên | `/hoc-vien` |
| Lớp & lịch | `/lop-hoc` |
| Buổi học | `/buoi-hoc` |
| Điểm danh | `/diem-danh` |
| Điểm | `/diem` |
| Học phí | `/phieu-thu`, `/cong-no` — học phí phải hoàn tất trước ngày khai giảng; lớp đã bắt đầu mà còn nợ thì học viên bị khóa học (`bi_khoa_hoc_phi`) cho tới khi thu đủ (`src/utils/tuition.js`) |
| Yêu cầu hủy đăng ký | `/yeu-cau-huy` |
| Thông báo lớp | `/thong-bao` (ADMIN, GIAO_VIEN — lớp mình dạy) |
| Hỗ trợ học viên | `/ho-tro` (ADMIN) |
| Tài liệu lớp | `/tai-lieu` (ADMIN, GIAO_VIEN — lớp mình dạy) |
| Bài tập & chấm bài | `/bai-tap` (ADMIN, GIAO_VIEN — lớp mình dạy) |
| Tin tức | `/tin-tuc` (ADMIN) |
| Báo cáo | `/bao-cao` |
| Client | `/client` |

## 7. Phân quyền

Backend kiểm tra JWT và vai trò ở server, không tin client:

- `ADMIN`: toàn quyền
- `GIAO_VIEN`: xem lớp/học viên, điểm danh, nhập điểm, báo cáo chuyên cần; quản lý thông báo / tài liệu / bài tập & chấm bài **chỉ với lớp mình được phân công** (`LopHoc.GiaoVienId`), lớp khác trả 403
- `HOC_VIEN` / `PHU_HUYNH`: chỉ xem dữ liệu của mình qua `/client/*`; không xem điểm chưa công bố

Alias `STAFF/TEACHER/STUDENT/PARENT` được map về vai trò DB tương ứng.

## 8. Quy ước thời gian

- API: `1 = Thứ 2 ... 7 = Chủ nhật`
- DB: `2 = Thứ 2 ... 8 = Chủ nhật`
- Backend tự `±1` khi đọc/ghi `"LichLop"."ThuTrongTuan"`.

## 9. Triển khai Render

1. Push code lên GitHub.
2. Render → **New Web Service** → chọn repo.
3. Root Directory: `trung_tam_ngoai_ngu_backend`
4. Build Command: `npm install`
5. Start Command: `npm start`
6. Environment Variables:
   - `DATABASE_URL`
   - `JWT_SECRET`
   - `JWT_EXPIRES_IN=8h`
   - `DB_SSL=true`
   - `NODE_ENV=production`
7. Health Check Path: `/health`

Sau khi deploy, cập nhật `baseUrl` trong Postman và kiểm tra:

```bash
curl https://<ten-service>.onrender.com/health
```

## 10. Cấu trúc thư mục

```
trung_tam_ngoai_ngu_backend/
├── api.md
├── postman_collection.json
├── postman_environment.json
├── schema.sql
├── seed.sql
├── scripts/
│   ├── check-db.js
│   ├── check-seed.js
│   ├── check-constraints.js
│   ├── check-schedule.js
│   ├── test-auth.js
│   ├── test-health.js
│   ├── create-admin.js
│   ├── create-demo-users.js
│   └── migrate-db.js
└── src/
    ├── config/db.js
    ├── config/env.js
    ├── middleware/auth.js
    ├── middleware/loginRateLimit.js
    ├── middleware/requestLogger.js
    ├── routes/
    │   ├── auth.routes.js
    │   ├── dashboard.routes.js
    │   ├── monhoc.routes.js
    │   ├── khoahoc.routes.js
    │   ├── phonghoc.routes.js
    │   ├── giaovien.routes.js
    │   ├── hocvien.routes.js
    │   ├── lop.routes.js
    │   ├── buoihoc.routes.js
    │   ├── diemdanh.routes.js
    │   ├── diem.routes.js
    │   ├── daudiem.routes.js
    │   ├── hocphi.routes.js
    │   ├── thongbao.routes.js
    │   ├── baocao.routes.js
    │   └── client.routes.js
    ├── server.js
    └── utils/asyncHandler.js
```
