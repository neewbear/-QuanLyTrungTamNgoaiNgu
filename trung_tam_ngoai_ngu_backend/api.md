# API Documentation — Hệ thống quản lý trung tâm ngoại ngữ – tin học

**Base URL local:** `http://localhost:3000`  
**Base URL Render:** `https://<ten-service>.onrender.com`  
**Định dạng:** JSON, UTF-8  
**Xác thực:** `Authorization: Bearer <JWT>` cho tất cả API trừ `/health` và `/auth/dang-nhap`.

---

## 1. Quy ước chung

### 1.1 Vai trò

| Vai trò DB | Ý nghĩa | Alias backend chấp nhận |
|---|---|---|
| `ADMIN` | Quản trị viên | `ADMIN`, `STAFF` |
| `GIAO_VIEN` | Giáo viên | `GIAO_VIEN`, `TEACHER` |
| `HOC_VIEN` | Học viên | `HOC_VIEN`, `STUDENT` |
| `PHU_HUYNH` | Phụ huynh | `PHU_HUYNH`, `PARENT` |

### 1.2 Định dạng lỗi

```json
{ "message": "Nội dung lỗi bằng tiếng Việt" }
```

| HTTP | Ý nghĩa |
|---|---|
| 400 | Dữ liệu không hợp lệ |
| 401 | Chưa đăng nhập / token hết hạn |
| 403 | Không có quyền |
| 404 | Không tìm thấy |
| 409 | Trùng dữ liệu / vi phạm nghiệp vụ |
| 500 | Lỗi máy chủ |
| 503 | Không kết nối được DB |

### 1.3 Quy ước thứ trong tuần

- API dùng `1 = Thứ 2 ... 7 = Chủ nhật`.
- DB dùng `2 = Thứ 2 ... 8 = Chủ nhật` (theo schema thật).
- Backend tự chuyển đổi (`±1`), client chỉ dùng 1–7.

---

## 2. Health & Auth

### `GET /health`

Không cần token. Kiểm tra API và kết nối DB.

```json
{ "status": "ok", "service": "trung-tam-ngoai-ngu-backend" }
```

### `POST /auth/dang-nhap`

```json
{
  "ten_dang_nhap": "admin",
  "mat_khau": "Admin@123"
}
```

Có thể gửi `email` thay cho `ten_dang_nhap`.

**200**

```json
{
  "message": "Đăng nhập thành công",
  "token": "eyJhbGciOi...",
  "user": {
    "id": 1,
    "ten_dang_nhap": "admin",
    "ho_ten": "admin",
    "email": "admin@trungtam.local",
    "vai_tro": "ADMIN",
    "giao_vien_id": null,
    "hoc_vien_id": null
  }
}
```

**Ví dụ curl**

```bash
curl -X POST http://localhost:3000/auth/dang-nhap \
  -H "Content-Type: application/json" \
  -d '{"ten_dang_nhap":"admin","mat_khau":"Admin@123"}'
```

Sai mật khẩu hoặc tài khoản bị khóa trả `401`. Sai quá 10 lần trong 15 phút
theo cùng IP + tên đăng nhập sẽ trả `429` kèm header `Retry-After`.

### `GET /auth/me`

Header: `Authorization: Bearer <token>`.

Trả về thông tin tài khoản đang đăng nhập (không có `mat_khau`).

```bash
curl http://localhost:3000/auth/me \
  -H "Authorization: Bearer <token>"
```

### `POST /auth/doi-mat-khau`

Header: `Authorization: Bearer <token>`.

```json
{
  "mat_khau_cu": "Admin@123",
  "mat_khau_moi": "Admin@456"
}
```

Mật khẩu mới tối thiểu 8 ký tự và phải khác mật khẩu cũ.

**200**

```json
{ "message": "Đổi mật khẩu thành công" }
```

```bash
curl -X POST http://localhost:3000/auth/doi-mat-khau \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer <token>" \
  -d '{"mat_khau_cu":"Admin@123","mat_khau_moi":"Admin@456"}'
```

**Mã lỗi thường gặp của nhóm Auth**

| Mã | Ý nghĩa | Cách xử lý |
|---|---|---|
| 400 | Thiếu dữ liệu hoặc mật khẩu mới không hợp lệ | Kiểm tra `mat_khau_cu`, `mat_khau_moi` |
| 401 | Sai thông tin đăng nhập, thiếu token hoặc token hết hạn | Đăng nhập lại để lấy token mới |
| 403 | Tài khoản không có quyền gọi API | Dùng đúng vai trò ADMIN / GIAO_VIEN |
| 429 | Đăng nhập sai quá nhiều lần | Chờ theo header `Retry-After` |

---

## 3. Dashboard

### `GET /dashboard` — ADMIN

```json
{
  "tong_hoc_vien": 250,
  "tong_giao_vien": 10,
  "tong_khoa_hoc": 6,
  "lop_dang_mo": 20,
  "doanh_thu_thang": 125000000,
  "ty_le_chuyen_can": 92.5,
  "lop_gan_day": [],
  "buoi_sap_toi": []
}
```

---

## 4. Danh mục

### 4.1 Môn học — `/mon-hoc`

| Method | Path | Quyền | Mô tả |
|---|---|---|---|
| GET | `/mon-hoc` | Đã đăng nhập | Danh sách môn + số khóa học |
| POST | `/mon-hoc` | ADMIN | `{ "ten": "Tiếng Anh" }` |
| PUT | `/mon-hoc/:id` | ADMIN | `{ "ten": "..." }` |
| DELETE | `/mon-hoc/:id` | ADMIN | Xóa nếu không bị tham chiếu |

### 4.2 Khóa học — `/khoa-hoc`

| Method | Path | Quyền | Mô tả |
|---|---|---|---|
| GET | `/khoa-hoc` | Đã đăng nhập | Danh sách khóa học |
| GET | `/khoa-hoc/:id` | Đã đăng nhập | Chi tiết |
| POST | `/khoa-hoc` | ADMIN | Tạo khóa học |
| PUT | `/khoa-hoc/:id` | ADMIN | Cập nhật |
| DELETE | `/khoa-hoc/:id` | ADMIN | Xóa nếu chưa có lớp |

Body tạo/cập nhật:

```json
{
  "mon_id": 1,
  "ten": "Tiếng Anh giao tiếp A1",
  "trinh_do": "A1",
  "so_buoi": 20,
  "hoc_phi": 3000000
}
```

### 4.3 Phòng học — `/phong-hoc`

| Method | Path | Quyền | Mô tả |
|---|---|---|---|
| GET | `/phong-hoc` | Đã đăng nhập | Danh sách phòng + số lớp |
| POST | `/phong-hoc` | ADMIN | `{ "ten_phong": "P101", "suc_chua": 30 }` |
| PUT | `/phong-hoc/:id` | ADMIN | Cập nhật |
| DELETE | `/phong-hoc/:id` | ADMIN | Xóa nếu chưa có lớp |

### 4.4 Đầu điểm — `/dau-diem`

| Method | Path | Quyền | Mô tả |
|---|---|---|---|
| GET | `/dau-diem?khoaHoc=1` | Đã đăng nhập | Danh sách đầu điểm |
| POST | `/dau-diem` | ADMIN | `{ "khoa_hoc_id": 1, "ten": "Giữa kỳ", "he_so": 0.3 }` |
| PUT | `/dau-diem/:id` | ADMIN | Cập nhật |
| DELETE | `/dau-diem/:id` | ADMIN | Xóa nếu chưa có điểm |

---

## 5. Giáo viên — `/giao-vien`

| Method | Path | Quyền | Mô tả |
|---|---|---|---|
| GET | `/giao-vien` | ADMIN, GIAO_VIEN | Danh sách + số lớp |
| POST | `/giao-vien` | ADMIN | Tạo tài khoản + hồ sơ giáo viên |
| PUT | `/giao-vien/:id` | ADMIN | Cập nhật hồ sơ |
| PATCH | `/giao-vien/:id/mat-khau` | ADMIN | `{ "mat_khau": "..." }` |
| GET | `/giao-vien/:id/lich-day` | ADMIN, GIAO_VIEN | Lịch dạy |
| GET | `/giao-vien/:id/thu-lao` | ADMIN, GIAO_VIEN | Thù lao dự kiến |
| DELETE | `/giao-vien/:id` | ADMIN | Xóa nếu chưa dạy lớp |

Body tạo:

```json
{
  "ho_ten": "Nguyễn Văn A",
  "chuyen_mon": "Tiếng Anh",
  "thu_lao_moi_tiet": 180000,
  "ten_dang_nhap": "giaovien02",
  "mat_khau": "GiaoVien@123",
  "email": "giaovien02@trungtam.local"
}
```

---

## 6. Học viên & ghi danh — `/hoc-vien`

| Method | Path | Quyền | Mô tả |
|---|---|---|---|
| GET | `/hoc-vien?q=...` | ADMIN, GIAO_VIEN | Tìm theo tên / username / SĐT |
| GET | `/hoc-vien/:id` | ADMIN, GIAO_VIEN | Chi tiết + lớp đã ghi danh |
| POST | `/hoc-vien` | ADMIN | Tạo tài khoản + hồ sơ học viên |
| PUT | `/hoc-vien/:id` | ADMIN | Cập nhật |
| PATCH | `/hoc-vien/:id/mat-khau` | ADMIN | Đổi mật khẩu |
| POST | `/hoc-vien/ghi-danh` | ADMIN | `{ "hoc_vien_id": 1, "lop_id": 1 }` |
| PATCH | `/hoc-vien/ghi-danh/:id/trang-thai` | ADMIN | `DangHoc/BaoLuu/HoanThanh/Huy` |
| DELETE | `/hoc-vien/ghi-danh/:id` | ADMIN | Xóa ghi danh nếu chưa có phiếu thu |

Body tạo:

```json
{
  "ho_ten": "Trần Thị B",
  "ngay_sinh": "2005-05-15",
  "so_dien_thoai": "0901234567",
  "ten_dang_nhap": "hocvien251",
  "mat_khau": "HocVien@123",
  "email": "hocvien251@trungtam.local",
  "phu_huynh_nguoi_dung_id": null
}
```

---

## 7. Lớp học & lịch — `/lop-hoc`

| Method | Path | Quyền | Mô tả |
|---|---|---|---|
| GET | `/lop-hoc?khoaHoc=&giaoVien=&conCho=true` | Đã đăng nhập | Danh sách lớp + sĩ số |
| GET | `/lop-hoc/:id` | Đã đăng nhập | Chi tiết + lịch |
| GET | `/lop-hoc/:id/hoc-vien` | ADMIN, GIAO_VIEN | Học viên của lớp |
| POST | `/lop-hoc` | ADMIN | Tạo lớp + lịch |
| PUT | `/lop-hoc/:id` | ADMIN | Cập nhật lớp + lịch |
| DELETE | `/lop-hoc/:id` | ADMIN | Xóa nếu chưa có dữ liệu |

Body tạo/cập nhật:

```json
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

Backend kiểm tra trùng giáo viên/phòng theo thời gian và ngày khai giảng – bế giảng; DB cũng có trigger `TriggerKiemTraTrungLich`.

---

## 8. Buổi học & điểm danh

### 8.1 Buổi học — `/buoi-hoc`

| Method | Path | Quyền | Mô tả |
|---|---|---|---|
| GET | `/buoi-hoc?lop=1` | Đã đăng nhập | Danh sách buổi học |
| POST | `/buoi-hoc/generate` | ADMIN | Sinh buổi từ lịch: `{ "lop_id": 1 }` |
| PATCH | `/buoi-hoc/:id/trang-thai` | ADMIN, GIAO_VIEN | `DaLenLich/DaHoanThanh/Huy` |
| DELETE | `/buoi-hoc/:id` | ADMIN | Xóa nếu chưa có điểm danh |

### 8.2 Điểm danh — `/diem-danh`

`GET /diem-danh?buoi_hoc_id=1` — ADMIN, GIAO_VIEN.

`POST /diem-danh` — ADMIN, GIAO_VIEN:

```json
{
  "buoi_hoc_id": 1,
  "danh_sach": [
    { "hoc_vien_id": 1, "trang_thai": "CoMat", "ghi_chu": "" },
    { "hoc_vien_id": 2, "trang_thai": "VangCoPhep", "ghi_chu": "Ốm" },
    { "hoc_vien_id": 3, "trang_thai": "DiMuon" }
  ]
}
```

`trang_thai` nhận: `CoMat`, `DiMuon`, `VangCoPhep`, `VangKhongPhep` (hoặc alias `CO_MAT`, `DI_TRE`, `VANG_PHEP`, `VANG_KHONG_PHEP`). Backend kiểm tra học viên có thuộc lớp không.

---

## 9. Điểm — `/diem`

| Method | Path | Quyền | Mô tả |
|---|---|---|---|
| POST | `/diem` | ADMIN, GIAO_VIEN | Nhập/cập nhật điểm |
| PATCH | `/diem/cong-bo` | ADMIN, GIAO_VIEN | Công bố điểm theo lớp/đầu điểm |
| GET | `/diem/hoc-vien/:id/bang-diem?lop=1` | Staff hoặc chính học viên/phụ huynh | Bảng điểm + tổng kết |
| GET | `/diem/lop/:id/bang-diem` | ADMIN, GIAO_VIEN | Bảng điểm cả lớp |

Body nhập điểm:

```json
{
  "hoc_vien_id": 1,
  "lop_id": 1,
  "dau_diem_id": 1,
  "diem_so": 8.5,
  "cong_bo": true
}
```

Công bố:

```json
{ "lop_id": 1, "dau_diem_id": 1 }
```

> Điểm tổng kết = `Σ(Điểm × Hệ số) / Σ(Hệ số)`. DB có function `TinhDiemTongKet` yêu cầu tổng hệ số = 1.

---

## 10. Học phí — `/phieu-thu`, `/cong-no`

| Method | Path | Quyền | Mô tả |
|---|---|---|---|
| POST | `/phieu-thu` | ADMIN | Tạo phiếu thu |
| GET | `/phieu-thu?lop=&hoc_vien=` | ADMIN | Danh sách phiếu thu |
| GET | `/cong-no?lop=&quaHan=true` | ADMIN | Công nợ |
| GET | `/hoc-vien/:id/lich-su-dong-tien` | Staff hoặc chính học viên/phụ huynh | Lịch sử đóng tiền |

Body phiếu thu:

```json
{
  "ghi_danh_id": 1,
  "so_tien": 1500000,
  "hinh_thuc": "TIEN_MAT"
}
```

`hinh_thuc`: `TIEN_MAT`, `CHUYEN_KHOAN`, `THE`.

---

## 11. Thông báo — `/thong-bao`

| Method | Path | Quyền | Mô tả |
|---|---|---|---|
| GET | `/thong-bao?lop=1` | Đã đăng nhập | Danh sách thông báo |
| POST | `/thong-bao` | ADMIN, GIAO_VIEN | `{ "lop_id": 1, "tieu_de": "...", "noi_dung": "..." }` |
| DELETE | `/thong-bao/:id` | ADMIN, GIAO_VIEN | Xóa |

---

## 12. Báo cáo — `/bao-cao`

| Method | Path | Quyền | Mô tả |
|---|---|---|---|
| GET | `/bao-cao/chuyen-can?tu=2026-09-01&den=2026-12-31` | ADMIN, GIAO_VIEN | Chuyên cần theo lớp |
| GET | `/bao-cao/diem-trung-binh?lop=&giaoVien=` | ADMIN, GIAO_VIEN | Điểm TB theo giáo viên |
| GET | `/bao-cao/doanh-thu` | ADMIN | Doanh thu theo khóa |
| GET | `/bao-cao/thu-lao-giao-vien` | ADMIN | Thù lao dự kiến |

---

## 13. API cho client (học viên / phụ huynh) — `/client`

Tất cả yêu cầu token vai trò `HOC_VIEN`, `PHU_HUYNH` hoặc `ADMIN`.  
`ADMIN` có thể truyền `?hoc_vien_id=` để xem hộ.

| Method | Path | Mô tả |
|---|---|---|
| GET | `/client/ho-so` | Hồ sơ học viên |
| GET | `/client/lop-cua-toi` | Các lớp đang học + sĩ số buổi |
| GET | `/client/lich-tuan` | Lịch cố định + buổi sắp tới 14 ngày |
| GET | `/client/chuyen-can?lop=` | Chuyên cần theo lớp + cảnh báo vắng >20% |
| GET | `/client/diem?lop=` | Điểm đã công bố + tổng kết |
| GET | `/client/cong-no` | Công nợ |
| GET | `/client/lich-su-dong-tien` | Lịch sử phiếu thu |
| GET | `/client/thong-bao` | Thông báo lớp |
| GET | `/client/lop-con-cho?khoaHoc=` | Lớp còn chỗ |
| POST | `/client/dang-ky` | `{ "lop_id": 1 }` — tự ghi danh |

---

## 14. Tài khoản demo

| Vai trò | Tên đăng nhập | Mật khẩu |
|---|---|---|
| ADMIN | `admin` | `Admin@123` |
| GIAO_VIEN | `giaovien01` | `GiaoVien@123` |
| HOC_VIEN | `hocvien001` | `HocVien@123` |
| PHU_HUYNH | `phuhuynh1` | `PhuHuynh@123` |

> Nếu DB thật đã có tài khoản cùng tên, chạy `npm run create-demo-users` sẽ đặt lại mật khẩu demo. Chỉ chạy khi cần.

---

## 15. Postman

Import file `postman_collection.json` trong thư mục backend.  
Biến môi trường gợi ý:

| Biến | Giá trị |
|---|---|
| `baseUrl` | `http://localhost:3000` hoặc URL Render |
| `token` | tự lưu sau request đăng nhập |
| `hocVienId` | ID học viên dùng để test |
| `lopId` | ID lớp dùng để test |
| `buoiHocId` | ID buổi học dùng để test |
