# Hướng dẫn triển khai

Tài liệu này hướng dẫn đưa hệ thống lên Internet theo 2 cách:

- **Cách A – Render + PGlite (nhanh, không cần Supabase):** có link cố định, dữ liệu mẫu tự nạp, phù hợp demo/nộp bài.
- **Cách B – Render + Supabase PostgreSQL (đúng kiến trúc đồ án):** dữ liệu bền vững, dùng khi đã có project Supabase.

---

## 1. Chuẩn bị

| Thành phần | Yêu cầu |
|---|---|
| Node.js | >= 20 |
| Git | đã cài |
| Tài khoản Render | đăng ký bằng GitHub |
| Tài khoản Supabase | chỉ cần cho Cách B |
| Repo GitHub | chứa thư mục `trung_tam_ngoai_ngu_backend` |

Repo đã có sẵn `render.yaml` (Blueprint) ở thư mục gốc.

---

## 2. Cách A – Deploy Render với PGlite

### 2.1. Push code lên GitHub

```bash
git add .
git commit -m "docs: bo sung huong dan deploy"
git push origin main
```

### 2.2. Tạo Blueprint trên Render

1. Đăng nhập <https://dashboard.render.com>.
2. Chọn **New → Blueprint**.
3. Chọn repo `-QuanLyTrungTamNgoaiNgu`.
4. Render đọc `render.yaml` và hiện service:
   - Name: `saola-trung-tam-ngoai-ngu`
   - Runtime: Node
   - Plan: Free
   - Region: Singapore
   - Root Directory: `trung_tam_ngoai_ngu_backend`
   - Health Check Path: `/health`
5. Bấm **Apply**. Lần deploy đầu mất 2–5 phút.

### 2.3. Kiểm tra

```text
https://saola-trung-tam-ngoai-ngu.onrender.com/health
→ {"status":"ok","service":"trung-tam-ngoai-ngu-backend"}

https://saola-trung-tam-ngoai-ngu.onrender.com/
→ giao diện Flutter Web (trang đăng nhập)
```

> Gói Free của Render sẽ "ngủ" sau ~15 phút không truy cập. Lần mở đầu tiên có thể chậm 30–60 giây, sau đó bình thường.

### 2.4. PGlite hoạt động thế nào?

Khi `USE_PGLITE=true`:

1. Backend khởi động PGlite (PostgreSQL biên dịch sang WebAssembly, chạy trong tiến trình Node).
2. Khi chạy local: tự chạy `schema.sql` + `seed.sql` + tạo 4 tài khoản demo.
3. Khi chạy trên Render: repo có sẵn `pglite-data.tar.gz` (tạo bằng `npm run build:pglite-data`). Build giải nén thành `pglite-data/`, runtime mở lại với `PGLITE_DATA_DIR=./pglite-data` và `PGLITE_SKIP_INIT=true`. Cách này giữ RAM dưới 512 MB của gói Free.
4. Dữ liệu nằm trong instance; Render restart thì mở lại bản đóng gói ban đầu.

Đây là chế độ **demo**, không thay thế Supabase thật. Báo cáo và phần "Triển khai" ghi rõ điều này.

---

## 3. Cách B – Supabase PostgreSQL

### 3.1. Tạo project

1. Vào <https://supabase.com/dashboard> → **New project**.
2. Chọn region gần Việt Nam (Singapore).
3. Lưu **database password**.

### 3.2. Lấy connection string

Vào **Project Settings → Database → Connection string → Session pooler**:

```text
postgresql://postgres.<project-ref>:<password>@aws-0-ap-southeast-1.pooler.supabase.com:5432/postgres
```

Dùng cổng `5432` (session pooler) để chạy được transaction và `pg_advisory_xact_lock`.

### 3.3. Nạp CSDL

**Với project mới, chưa có dữ liệu:**

1. Mở **SQL Editor**.
2. Dán toàn bộ `trung_tam_ngoai_ngu_backend/schema.sql` → Run.
3. Dán toàn bộ `trung_tam_ngoai_ngu_backend/seed.sql` → Run.

**Với DB đã có dữ liệu thật:**

```bash
cd trung_tam_ngoai_ngu_backend
set DATABASE_URL=postgresql://...
set DB_SSL=true
npm run migrate
```

> Không chạy lại `schema.sql`/`seed.sql` trên DB đang có dữ liệu.

### 3.4. Cấu hình Render

Trong **Environment** của service, thêm:

| Key | Value |
|---|---|
| `DATABASE_URL` | connection string Supabase |
| `DB_SSL` | `true` |
| `JWT_SECRET` | chuỗi ngẫu nhiên >= 32 ký tự |
| `JWT_EXPIRES_IN` | `8h` |

Xóa `USE_PGLITE` (hoặc đặt `false`) rồi **Manual Deploy → Deploy latest commit**.

### 3.5. Tạo tài khoản demo trên DB thật

```bash
set DATABASE_URL=postgresql://...
set DB_SSL=true
node scripts/create-demo-users.js
```

Script in ra 4 tài khoản: `admin`, `giaovien01`, `hocvien001`, `phuhuynh1`.

---

## 4. Deploy Flutter Web lên cùng backend

Backend phục vụ thư mục `public/` và có SPA fallback, nên chỉ cần build web rồi copy:

```bash
cd client-flutter
flutter build web --release
xcopy /E /I /Y build\web ..\trung_tam_ngoai_ngu_backend\public
```

Sau đó commit `public/` và deploy lại. Flutter Web tự gọi API cùng origin (`Uri.base.origin`), không cần sửa địa chỉ.

> Bản build hiện tại đã bỏ thư mục `canvaskit/` (36 MB) vì Flutter tự tải CanvasKit từ CDN Google; `public/` chỉ còn ~4 MB.

---

## 5. Đổi địa chỉ API trong app Android/Flutter

### Android Admin

- Màn hình đăng nhập → ô **Địa chỉ máy chủ**.
- Emulator: `http://10.0.2.2:3000`.
- Điện thoại thật: `http://<IP-LAN>:3000` hoặc link Render.

### Flutter Client

- Màn hình đăng nhập → biểu tượng **cài đặt máy chủ**.
- Nhập `https://saola-trung-tam-ngoai-ngu.onrender.com` (không có dấu `/` ở cuối).
- Bản web bỏ qua bước này vì dùng cùng origin.

---

## 6. Lỗi thường gặp

| Hiện tượng | Nguyên nhân | Cách xử lý |
|---|---|---|
| `/health` trả 503 | Không kết nối được DB | Kiểm tra `DATABASE_URL`, `DB_SSL`, IP allow-list |
| Deploy lỗi `Cannot find module` | Thiếu dependency trong `package.json` | Chạy `npm install <pkg> --save` rồi push |
| Web trắng sau deploy | Chưa copy `build/web` vào `public/` | Làm lại mục 4 |
| API 401 ngay sau khi đăng nhập | `JWT_SECRET` đổi giữa các lần deploy | Đăng nhập lại |
| Render free chậm lần đầu | Instance đang ngủ | Chờ 30–60 giây rồi tải lại |
| Supabase báo `prepared statement already exists` | Dùng transaction pooler cổng 6543 | Đổi sang session pooler cổng 5432 |

---

## 7. Link demo dự phòng (Cloudflare Quick Tunnel)

Khi cần link tạm để test nhanh hoặc chưa deploy Render:

```powershell
# Terminal 1
cd trung_tam_ngoai_ngu_backend
$env:USE_PGLITE="true"; $env:PORT="3000"; npm start

# Terminal 2
cloudflared tunnel --url http://localhost:3000
```

Cloudflared in ra link dạng `https://<ten-ngau-nhien>.trycloudflare.com`. Link chỉ sống khi cả hai tiến trình còn chạy và máy không tắt. Dùng link này để nộp tạm, sau đó thay bằng link Render.
