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
| GET | `/lop-hoc/:id/hoc-vien` | ADMIN, GIAO_VIEN | Học viên của lớp kèm học phí: `hoc_phi`, `da_dong`, `con_no`, `da_dong_du`, `bi_khoa_hoc_phi`, `du_dieu_kien_hoc` |
| POST | `/lop-hoc` | ADMIN | Tạo lớp + lịch |
| PUT | `/lop-hoc/:id` | ADMIN | Cập nhật lớp + lịch |
| DELETE | `/lop-hoc/:id` | ADMIN | Xóa nếu chưa có dữ liệu |

Body tạo/cập nhật:

```json
{
  "khoa_hoc_id": 1,
  "ma_lop": "ENG1-05-2026",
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

Quy ước mã lớp: `<MÃ NGÔN NGỮ><BẬC>-<STT>-<NĂM KHAI GIANG>` — `ENG` Tiếng Anh, `CN` Tiếng Trung, `JP` Tiếng Nhật, `KR` Tiếng Hàn, `FR` Tiếng Pháp, `IT` Tin học; `BẬC` là thứ tự khóa học trong cùng môn; `STT` 2 chữ số (`01`–`99`); `NĂM KHAI GIANG` 4 chữ số trùng năm của `khai_giang`. Ví dụ `ENG1-01-2026` là lớp Tiếng Anh giao tiếp A1 thứ 01 khai giảng năm 2026. Backend và CHECK constraint `CK_LopHoc_MaLop` từ chối mã sai định dạng, sai môn học/bậc hoặc sai năm khai giảng (400).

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

`GET /diem-danh?buoi_hoc_id=1` — ADMIN, GIAO_VIEN; mỗi dòng kèm `bi_khoa_hoc_phi`, `con_no`.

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

- **Quy ước học phí:** lớp đã tới ngày khai giảng mà học viên chưa hoàn tất học phí (`bi_khoa_hoc_phi = true`) thì chưa đủ điều kiện học: `POST /diem-danh` trả **409** kèm `bi_khoa_hoc_phi: true` và hướng dẫn thu học phí; Admin Android khóa dòng điểm danh của học viên đó. Học viên đã đóng đủ vẫn điểm danh bình thường.

---

## 9. Điểm — `/diem`

| Method | Path | Quyền | Mô tả |
|---|---|---|---|
| POST | `/diem` | ADMIN, GIAO_VIEN | Nhập/cập nhật điểm (theo quy tắc thời điểm bên dưới) |
| PATCH | `/diem/cong-bo` | ADMIN, GIAO_VIEN | Công bố điểm theo lớp/đầu điểm; tự tạo thông báo lớp khi có điểm mới được công bố (lớp `SAP_KHAI_GIANG`/`HUY` bị chặn 409) |
| GET | `/diem/hoc-vien/:id/bang-diem?lop=1` | Staff hoặc chính học viên/phụ huynh | Bảng điểm + tổng kết |
| GET | `/diem/lop/:id/bang-diem` | ADMIN, GIAO_VIEN | Bảng điểm cả lớp; mỗi dòng kèm `hoc_phi`, `con_no`, `bi_khoa_hoc_phi`, `du_dieu_kien_hoc` |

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
>
> `POST /diem` trả **409** (`bi_khoa_hoc_phi: true`) nếu học viên thuộc lớp đã tới ngày khai giảng nhưng chưa hoàn tất học phí — chưa đủ điều kiện nhập điểm cho tới khi ADMIN thu đủ.
>
> **Quy tắc thời điểm nhập điểm** (khớp `seed.sql` / `check-seed`):
> - Lớp `SAP_KHAI_GIANG` hoặc `HUY`: **chưa thể nhập/công bố điểm** (409).
> - `Chuyên cần`, `Giữa kỳ`: chỉ mở sau **buổi 10 + 3 ngày** (hoặc khi lớp đã kết thúc); trước thời điểm đó trả **409** kèm ngày mở dự kiến.
> - `Cuối kỳ`: chỉ mở khi lớp đã kết thúc (`DA_KET_THUC` hoặc đã qua buổi cuối); trước đó trả **409**.
> - Đầu điểm khác (nếu ADMIN tự cấu hình): mở với lớp `DANG_HOC` / `DA_KET_THUC`.

---

## 10. Học phí — `/phieu-thu`, `/cong-no`

> **Quy ước “đóng học phí rồi mới được học”** (`src/utils/tuition.js`):
> - Học phí phải hoàn tất **trước ngày khai giảng** của lớp. Trước khai giảng: học viên đã ghi danh vẫn giữ chỗ dù chưa đóng đủ (chỉ nhắc đóng).
> - Từ ngày khai giảng (lớp còn `SAP_KHAI_GIANG`/`DANG_HOC`): nếu tổng phiếu thu < học phí thì `bi_khoa_hoc_phi = true`, `du_dieu_kien_hoc = false` — học viên **chưa đủ điều kiện học**: không được điểm danh, không nhập điểm, tài liệu & bài tập của lớp bị ẩn/không nộp được.
> - ADMIN thu đủ học phí (`POST /phieu-thu`) → mở khóa ngay lập tức (mọi thứ hoạt động lại bình thường).
> - Trạng thái suy ra động từ `GhiDanh` + `PhieuThu` + `LopHoc` (`KhaiGiang`, `TrangThai`) + `KhoaHoc.HocPhi`, không thêm cột mới.

| Method | Path | Quyền | Mô tả |
|---|---|---|---|
| POST | `/phieu-thu` | ADMIN | Tạo phiếu thu (thu một phần hoặc đủ, chặn vượt công nợ). Trả kèm `hoc_phi`, `da_dong`, `con_no`, `da_dong_du`, `bi_khoa_hoc_phi`, `du_dieu_kien_hoc`, `message` (báo “mở khóa học” khi vừa đủ) |
| GET | `/phieu-thu?lop=&hoc_vien=` | ADMIN | Danh sách phiếu thu |
| GET | `/cong-no?lop=&quaHan=true` | ADMIN | Công nợ: `hoc_phi`, `da_dong`, `con_no`, `han_thanh_toan` (ngày khai giảng), `qua_han` (từ ngày khai giảng mà còn nợ), `bi_khoa_hoc_phi`, `du_dieu_kien_hoc` |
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

## 11. Thông báo lớp — `/thong-bao`

| Method | Path | Quyền | Mô tả |
|---|---|---|---|
| GET | `/thong-bao?lop=1` | ADMIN, GIAO_VIEN | Danh sách thông báo kèm `ma_lop`, `ten_khoa_hoc`, `so_da_doc`. ADMIN thấy mọi lớp; GIÁO VIÊN chỉ thấy lớp mình dạy (`LopHoc.GiaoVienId`) |
| POST | `/thong-bao` | ADMIN, GIAO_VIEN | `{ "lop_id": 1, "tieu_de": "...", "noi_dung": "..." }` — `tieu_de` 3..200 ký tự, `noi_dung` 5..1000 ký tự; lớp phải tồn tại và chưa bị hủy; GIÁO VIÊN chỉ đăng được cho lớp mình dạy; `DangLuc` do server gán theo giờ VN |
| DELETE | `/thong-bao/:id` | ADMIN, GIAO_VIEN | Xóa thông báo; GIÁO VIÊN chỉ xóa được thông báo lớp mình dạy |

- Lỗi thường gặp: lớp không tồn tại → 404; lớp không thuộc quyền giảng dạy → 403; lớp đã hủy → 409; dữ liệu sai → 400.
- Học viên / phụ huynh đọc thông báo của lớp mình qua `/client/thong-bao`.

---

## 12. Hỗ trợ học viên — `/ho-tro`

Yêu cầu hỗ trợ do học viên / phụ huynh gửi từ ứng dụng Client (`/client/ho-tro`). Trạng thái: `Moi` → `DangXuLy` → `DaXuLy`.

| Method | Path | Quyền | Mô tả |
|---|---|---|---|
| GET | `/ho-tro?trang_thai=moi\|dang_xu_ly\|da_xu_ly\|tat_ca&q=` | ADMIN | Danh sách yêu cầu kèm người gửi (`ho_ten`, `ten_dang_nhap`, `vai_tro`), `loai`, `noi_dung`, `trang_thai`, `phan_hoi`, `ngay_tao`, `ngay_cap_nhat`; sắp xếp mới trước |
| PATCH | `/ho-tro/:id/xu-ly` | ADMIN | `{ "trang_thai": "DangXuLy"\|"DaXuLy", "phan_hoi": "..." }` — `phan_hoi` tối đa 2000 ký tự; `DaXuLy` bắt buộc có phản hồi; `DangXuLy` có thể kèm phản hồi tạm (trống thì giữ phản hồi cũ); `NgayCapNhat` do server gán |

- Lỗi: trạng thái không hợp lệ / thiếu phản hồi khi `DaXuLy` / phản hồi > 2000 ký tự → 400; không tìm thấy → 404; không phải ADMIN → 403.
- Học viên / phụ huynh xem trạng thái và phản hồi tại `/client/ho-tro`.

---

## 13. Tài liệu lớp — `/tai-lieu`

| Method | Path | Quyền | Mô tả |
|---|---|---|---|
| GET | `/tai-lieu?lop=1` | ADMIN, GIAO_VIEN | Danh sách tài liệu kèm `ma_lop`, `ten_khoa_hoc`, `ten_giao_vien`; GIÁO VIÊN chỉ thấy lớp mình dạy |
| POST | `/tai-lieu` | ADMIN, GIAO_VIEN | `{ "lop_id": 1, "tieu_de": "...", "mo_ta": "...", "loai": "PDF", "dung_luong": "1,2 MB", "duong_dan": "/tai-lieu/..." }` |
| PUT | `/tai-lieu/:id` | ADMIN, GIAO_VIEN | Cập nhật tài liệu (giữ nguyên lớp); GIÁO VIÊN chỉ sửa tài liệu lớp mình dạy |
| DELETE | `/tai-lieu/:id` | ADMIN, GIAO_VIEN | Xóa tài liệu; GIÁO VIÊN chỉ xóa tài liệu lớp mình dạy |

- Ràng buộc: `tieu_de` 1..200 ký tự (bắt buộc); `mo_ta` ≤ 500; `loai` ∈ `PDF`, `BAI_DOC`, `VIDEO`, `BAI_TAP`, `KHAC`; `dung_luong` ≤ 30; `duong_dan` ≤ 500 và không chứa khoảng trắng; lớp phải tồn tại và chưa bị hủy khi thêm/sửa; `NgayDang` do server gán.
- Học viên / phụ huynh xem tài liệu của lớp mình tại `/client/tai-lieu`.

---

## 14. Bài tập & chấm bài — `/bai-tap`

| Method | Path | Quyền | Mô tả |
|---|---|---|---|
| GET | `/bai-tap?lop=1` | ADMIN, GIAO_VIEN | Danh sách bài tập kèm `so_hoc_vien`, `so_bai_nop`, `so_da_cham`, cờ `qua_han`; GIÁO VIÊN chỉ thấy lớp mình dạy |
| POST | `/bai-tap` | ADMIN, GIAO_VIEN | `{ "lop_id": 1, "tieu_de": "...", "mo_ta": "...", "loai": "BAI_TAP", "han_nop": "2026-12-30 17:00", "diem_toi_da": 10, "trang_thai": "DangMo" }` |
| PUT | `/bai-tap/:id` | ADMIN, GIAO_VIEN | Cập nhật bài tập; không cho giảm `diem_toi_da` dưới điểm đã chấm cao nhất; không cho chuyển lớp khi đã có bài nộp (409) |
| DELETE | `/bai-tap/:id` | ADMIN, GIAO_VIEN | Xóa bài tập chưa có bài nộp; đã có bài nộp → 409 |
| GET | `/bai-tap/:id/bai-lam` | ADMIN, GIAO_VIEN | `{ bai_tap, bai_lam }` — toàn bộ học viên đang học/hoàn thành của lớp kèm `bai_lam_id`, `noi_dung`, `diem`, `nhan_xet`, `trang_thai` (`ChuaNop`/`DaNop`/`DaCham`), `ngay_nop` |
| PATCH | `/bai-tap/bai-lam/:id/cham` | ADMIN, GIAO_VIEN | `{ "diem": 8.5, "nhan_xet": "..." }` — bắt buộc điểm 0..10 và ≤ `DiemToiDa` của bài tập; `nhan_xet` ≤ 500 ký tự; lưu `DaCham` (cho phép chấm lại để sửa điểm) |

- Ràng buộc bài tập: `tieu_de` 1..200 ký tự (bắt buộc); `mo_ta` ≤ 1000; `loai` ∈ `BAI_TAP`, `BAI_KIEM_TRA`, `TEST_ONLINE`; `trang_thai` ∈ `DangMo`, `DaDong`; `diem_toi_da` ∈ (0; 10]; `han_nop` dạng `YYYY-MM-DD HH:mm[:ss]` hoặc rỗng (không giới hạn); bài tập đang mở có hạn nộp phải ở tương lai; lớp không được ở trạng thái `HUY`.
- GIÁO VIÊN chỉ quản lý và chấm bài của lớp mình dạy (lớp khác → 403). Học viên nộp bài và xem điểm qua `/client/bai-tap`.

---

## 15. Tin tức — `/tin-tuc`

| Method | Path | Quyền | Mô tả |
|---|---|---|---|
| GET | `/tin-tuc?q=&danh_muc=` | ADMIN | Danh sách tin tức (ghim trước, mới trước) |
| POST | `/tin-tuc` | ADMIN | `{ "tieu_de": "...", "tom_tat": "...", "noi_dung": "...", "danh_muc": "Sự kiện", "ghim": true }` |
| PUT | `/tin-tuc/:id` | ADMIN | Cập nhật tin tức |
| DELETE | `/tin-tuc/:id` | ADMIN | Xóa tin tức |

- Ràng buộc: `tieu_de` 3..250 ký tự (bắt buộc); `tom_tat` ≤ 500; `noi_dung` 10..20000 ký tự (bắt buộc); `danh_muc` ≤ 50 (mặc định `Tin tức`); `ghim` boolean; `NgayDang` do server gán khi đăng.
- Chỉ ADMIN quản lý tin tức; học viên / phụ huynh xem tin tại `/client/tin-tuc`.

---

## 16. Báo cáo — `/bao-cao`

| Method | Path | Quyền | Mô tả |
|---|---|---|---|
| GET | `/bao-cao/chuyen-can?tu=2026-09-01&den=2026-12-31` | ADMIN, GIAO_VIEN | Chuyên cần theo lớp |
| GET | `/bao-cao/diem-trung-binh?lop=&giaoVien=` | ADMIN, GIAO_VIEN | Điểm TB theo giáo viên |
| GET | `/bao-cao/doanh-thu` | ADMIN | Doanh thu theo khóa |
| GET | `/bao-cao/thu-lao-giao-vien` | ADMIN | Thù lao dự kiến |

---

## 17. API cho client (học viên / phụ huynh) — `/client`

Tất cả yêu cầu token vai trò `HOC_VIEN`, `PHU_HUYNH` hoặc `ADMIN`.  
`ADMIN` có thể truyền `?hoc_vien_id=` để xem hộ.

| Method | Path | Mô tả |
|---|---|---|
| GET | `/client/ho-so` | Hồ sơ học viên |
| GET | `/client/lop-cua-toi` | Các lớp đang học + sĩ số buổi + học phí: `hoc_phi`, `da_dong`, `con_no`, `da_dong_du`, `bi_khoa_hoc_phi` (lớp đã khai giảng nhưng chưa đủ học phí), `du_dieu_kien_hoc` |
| GET | `/client/tong-quan` | Dữ liệu trang Tổng quan; `thong_ke.so_lop_cho_hoc_phi` = số lớp đang bị khóa học phí; bài tập của lớp bị khóa không tính vào `bai_tap_mo`/`bai_tap_sap_het_han` |
| GET | `/client/lop/:id` | Chi tiết lớp của học viên; `lop.bi_khoa_hoc_phi = true` thì `tai_lieu` và `bai_tap` trả rỗng (vẫn xem lịch học) |
| GET | `/client/lich-tuan` | Lịch cố định + buổi sắp tới 14 ngày (vẫn xem được khi lớp bị khóa học phí) |
| GET | `/client/chuyen-can?lop=` | Chuyên cần theo lớp + cảnh báo vắng >20%; kèm `tong_buoi_ke_hoach`, `so_buoi_da_hoc`, `so_buoi_con_lai`, `chi_tiet_buoi` (ngày, điểm danh, ghi chú), `bi_khoa_hoc_phi`, `du_dieu_kien_hoc` |
| GET | `/client/diem?lop=` | Điểm đã công bố + `tong_dau_diem` + tổng kết (chỉ lớp đã kết thúc & đủ đầu điểm) |
| GET | `/client/cong-no` | Công nợ (kèm `han_thanh_toan`, `qua_han`, `bi_khoa_hoc_phi`, `du_dieu_kien_hoc`) |
| GET | `/client/lich-su-dong-tien` | Lịch sử phiếu thu (kèm `ma_lop`, `ten_khoa_hoc`, `khai_giang`, `nguoi_thu`) |
| GET | `/client/thong-bao` | Thông báo lớp (`?trang_thai=chua_doc|da_doc|tat_ca`); `POST /client/thong-bao/:id/doc`, `DELETE /client/thong-bao/:id/doc`, `POST /client/thong-bao/doc-tat-ca` để đánh dấu đã đọc |
| GET | `/client/lop-con-cho?khoaHoc=` | Lớp chưa khai giảng còn chỗ, kèm `si_so_toi_da`, `con_cho`, `so_buoi`, `mo_ta`, `lich`; `trung_lich`, `trung_lich_voi` (mã lớp trùng lịch với lớp đang học/bảo lưu) |
| POST | `/client/dang-ky` | `{ "lop_id": 1 }` — tự ghi danh; chặn trùng lịch học viên (409 kèm `conflict`), chặn nợ học phí, lớp đã khai giảng/hết chỗ; trả kèm `han_thanh_toan`, nhắc hoàn tất học phí trước ngày khai giảng |
| POST | `/client/dang-ky/:id/yeu-cau-huy` | `{ "ly_do": "..." }` (bắt buộc 1..500 ký tự) — gửi yêu cầu hủy đăng ký chờ ADMIN duyệt; `DELETE /client/dang-ky/:id` trả 409 hướng dẫn dùng yêu cầu hủy |
| GET | `/client/ho-tro` | Yêu cầu hỗ trợ của học viên kèm `trang_thai`, `phan_hoi`, `ngay_cap_nhat` |
| POST | `/client/ho-tro` | `{ "tieu_de": "...", "noi_dung": "...", "loai": "HO_TRO\|GOP_Y\|BAO_LOI" }` — gửi yêu cầu hỗ trợ (trạng thái `Moi`) |
| GET | `/client/tai-lieu?loai=&q=&lop_id=` | Tài liệu của các lớp học viên đang học/hoàn thành; **ẩn tài liệu của lớp đã khai giảng nhưng chưa hoàn tất học phí** (`bi_khoa_hoc_phi`) |
| GET | `/client/bai-tap?trang_thai=&loai=&lop_id=` | Bài tập của lớp học viên; `trang_thai` (`DangMo`/`DaDong`) = `BaiTap.TrangThai` kết hợp hạn nộp theo giờ VN, kèm `co_the_nop`, `tinh_trang`; **ẩn bài tập của lớp bị khóa học phí**; `GET /client/bai-tap/:id` chi tiết (lớp bị khóa → **409** kèm `bi_khoa_hoc_phi: true`); `POST /client/bai-tap/:id/nop` `{ "noi_dung": "..." }` (chỉ khi lớp không bị khóa, bài đang mở, còn hạn & chưa chấm) |
| GET | `/client/tin-tuc?danh_muc=` | Tin tức đã đăng (ghim trước, mới trước); `GET /client/tin-tuc/:id` chi tiết |

---

## 18. Tài khoản demo

| Vai trò | Tên đăng nhập | Mật khẩu |
|---|---|---|
| ADMIN | `admin` | `Admin@123` |
| GIAO_VIEN | `giaovien01` | `GiaoVien@123` |
| HOC_VIEN | `hocvien001` | `HocVien@123` |
| PHU_HUYNH | `phuhuynh1` | `PhuHuynh@123` |

> Nếu DB thật đã có tài khoản cùng tên, chạy `npm run create-demo-users` sẽ đặt lại mật khẩu demo. Chỉ chạy khi cần.

---

## 19. Postman

Import file `postman_collection.json` trong thư mục backend.  
Biến môi trường gợi ý:

| Biến | Giá trị |
|---|---|
| `baseUrl` | `http://localhost:3000` hoặc URL Render |
| `token` | tự lưu sau request đăng nhập |
| `hocVienId` | ID học viên dùng để test |
| `lopId` | ID lớp dùng để test |
| `buoiHocId` | ID buổi học dùng để test |
