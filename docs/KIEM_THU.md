# Kiểm thử hệ thống

**Đồ án INT4211 – Đề tài 20** · Nhóm Sào La

- Ngày chạy: **25–26/12/2026**
- Môi trường: Windows 11, Node.js 20.19.5, backend Express chạy cổng `3000`, CSDL PGlite nạp từ `schema.sql` + `seed.sql`; emulator Pixel 7 (Android 17 / API 37) cho Android Admin và Flutter Client
- Bộ test tự động: `scripts/test-25-cases.js` (44 test case), `scripts/test-admin-content.js` (49 kiểm tra API quản trị nội dung lớp), `scripts/test-tuition-gate.js` (38 kiểm tra quy ước học phí trước khai giảng), `scripts/test-grade-rules.js` (9 kiểm tra quy tắc thời điểm nhập điểm), ngoài ra còn bộ kiểm tra API client (284 kiểm tra), API admin (130 kiểm tra), `npm run check-seed`, `npm run check-schedule`
- Lệnh chạy:

```powershell
cd trung_tam_ngoai_ngu_backend
# Terminal 1
$env:USE_PGLITE="true"; $env:PORT="3000"; npm start
# Terminal 2
node scripts/test-25-cases.js
# Chạy trên bản sao PGlite tạm của dữ liệu mẫu (API_URL trỏ tới server dùng bản sao đó)
$env:API_URL="http://127.0.0.1:3000"; node scripts/test-admin-content.js
$env:API_URL="http://127.0.0.1:3000"; node scripts/test-tuition-gate.js
$env:API_URL="http://127.0.0.1:3000"; node scripts/test-grade-rules.js
npm run check-seed
npm run check-schedule
```

## 1. Kết quả tổng hợp

| Hạng mục | Số case | Pass | Fail |
|---|---:|---:|---:|
| API tự động – client (luồng học viên/phụ huynh) | 284 | **284** | **0** |
| API tự động – admin (lớp, mã lớp, thù lao, học phí, hủy đăng ký) | 130 | **130** | **0** |
| Test case tổng hợp `scripts/test-25-cases.js` | 44 | **44** | **0** |
| Kiểm tra dữ liệu mẫu (`check-seed`, `check-schedule`) | 2 bộ | **2** | **0** |
| Kiểm thử giao diện thủ công trên emulator (19 mục đầu + 5 mục mới) | 24 | **24** | **0** |
| Kiểm tra tính năng mới 26/12 (chuyên cần, lớp còn chỗ, lịch sử thu, công bố điểm + thông báo) | 10 | **10** | **0** |
| Kiểm tra ràng buộc trùng lịch học viên 26/12 (client, admin, sửa lịch lớp, trigger + seed) | 11 | **11** | **0** |
| Kiểm tra API quản trị nội dung lớp 26/12 (`scripts/test-admin-content.js`) | 49 | **49** | **0** |
| Giao diện thủ công đợt bổ sung Admin 26/12 (UI25–UI33) | 9 | **9** | **0** |
| Kiểm tra quy ước học phí trước khai giảng 26/12 (`scripts/test-tuition-gate.js`) | 38 | **38** | **0** |
| Giao diện thủ công đợt bổ sung học phí 26/12 (UI34–UI39) | 6 | **6** | **0** |
| Kiểm tra quy tắc thời điểm nhập điểm 26/12 (`scripts/test-grade-rules.js`) | 9 | **9** | **0** |
| Giao diện thủ công đợt bổ sung nhập điểm & khối lớp 26/12 (UI40–UI44) | 5 | **5** | **0** |
| **Tổng** | **621** | **621** | **0** |

```text
================ KẾT QUẢ ================
Tổng: 44 test  |  PASS: 44  |  FAIL: 0
```

> Log chạy lại đầy đủ ngày 26/12/2026 (trên bản sao tạm của `pglite-data`, seed rebuild lần 2): `test-25-cases.js` **44/44**, `test-admin-content.js` **49/49**, `test-tuition-gate.js` **38/38**, `test-grade-rules.js` **9/9**, `check-seed` và `check-schedule` đạt — xem `docs/test-results.txt`.

## 2. Kiểm thử API – bộ `test-25-cases.js` (44 test case)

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
| TC08 | GV xem học viên lớp mình | `GET /hoc-vien` bằng token GV | `200`, chỉ HV thuộc lớp GV dạy | `200`, đúng phạm vi lớp | ✅ |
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
| TC16 | Danh sách lớp kèm lịch | `GET /lop-hoc` | `200`, 20 lớp, mỗi lớp 2 slot, mã lớp theo quy ước mới | `200`, 20 lớp, `lich` = 2, mã `ENG1-01-2026`… | ✅ |
| TC17 | Trùng phòng | Tạo lớp cùng phòng, cùng thứ, giờ giao nhau (mã hợp lệ) | `409` | `409`, "Lịch bị trùng giáo viên hoặc phòng học" | ✅ |
| TC18 | Trùng giáo viên | Tạo lớp cùng GV, cùng thứ, giờ giao nhau (mã hợp lệ) | `409` | `409`, "Lịch bị trùng giáo viên hoặc phòng học" | ✅ |
| TC19 | Tạo lớp hợp lệ | Lớp mới 2 slot, phòng/GV trống, mã `FR1-xx-2028` | `201` | `201` | ✅ |
| TC20 | Sửa lớp | `PUT /lop-hoc/:id` đổi sĩ số 28 | `200` | `200` | ✅ |
| TC21 | Xóa lớp | `DELETE /lop-hoc/:id` | `200` | `200` | ✅ |

> TC21 từng **FAIL (409)** vì bảng `LichLop` có khóa ngoại chặn xóa lớp. Đã sửa route xóa: chạy trong transaction, xóa `LichLop` trước, nếu còn `GhiDanh`/`BuoiHoc` thì rollback và trả `409`. Chạy lại: **PASS**.

### 2.5. Nhóm 5: Sĩ số, ghi danh, học phí (TC22–TC28)

| Mã | Mục tiêu | Thao tác | Kết quả mong đợi | Thực tế | KQ |
|---|---|---|---|---|---|
| TC22 | Tạo lớp sĩ số tối đa 1 | `POST /lop-hoc` mã `FR1-xx-2028` | `201` | `201` | ✅ |
| TC23 | Ghi danh HV thứ nhất | `POST /hoc-vien/ghi-danh` (chưa tạo phiếu thu) | `201` | `201` | ✅ |
| TC24 | Ghi danh vượt sĩ số | Ghi danh HV thứ hai | `409` | `409`, "Lớp đã đủ sĩ số" | ✅ |
| TC25 | Ghi danh trùng | Ghi danh lại HV thứ nhất | `409` | `409` | ✅ |
| TC26 | ADMIN thu học phí | `POST /phieu-thu` 500.000đ | `201` | `201` | ✅ |
| TC27 | Xóa ghi danh đã thu tiền | `DELETE /hoc-vien/ghi-danh/:id` | `409` | `409` | ✅ |
| TC28 | Công nợ sau thu | `GET /cong-no?lop=:id` | `200`, `da_dong = 500000` | `200`, đúng số tiền | ✅ |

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
| TC37 | Lớp còn chỗ | `GET /client/lop-con-cho` | `200`, có lớp chưa khai giảng | `200`, có lớp | ✅ |
| TC38 | Tự đăng ký lớp | `POST /client/dang-ky` (không tạo phiếu thu) | `201` | `201` | ✅ |
| TC39 | Đăng ký trùng | Gọi lại TC38 | `409` | `409` | ✅ |
| TC40 | Gửi yêu cầu hủy kèm lý do | `POST /client/dang-ky/:id/yeu-cau-huy` | `201`, `ChoDuyet` | `201`, `ChoDuyet` | ✅ |
| TC41 | Trùng tên đăng nhập | `POST /auth/dang-ky` cùng username | `409` | `409` | ✅ |
| TC42 | Hủy trực tiếp | `DELETE /client/dang-ky/:id` | `409` — bắt buộc gửi yêu cầu kèm lý do để trung tâm duyệt | `409`, hướng dẫn vào Đăng ký học phần | ✅ |
| TC43 | Xem công nợ | `GET /client/cong-no` | `200` | `200` | ✅ |
| TC44 | Lịch sử đóng tiền | `GET /client/lich-su-dong-tien` | `200`, có phiếu thu | `200`, đủ phiếu | ✅ |

> Bộ kiểm tra API client (284 kiểm tra) và admin (130 kiểm tra) bổ sung các case: mã lớp sai định dạng/sai ngôn ngữ/sai bậc/sai năm → 400; trùng mã lớp → 409; yêu cầu hủy thiếu lý do → 400; gửi trùng yêu cầu chờ duyệt → 409; duyệt hủy hoàn 100% phiếu thu và xóa ghi danh; từ chối lưu phản hồi; đăng ký mới `da_dong_du = false` cho đến khi ADMIN thu đủ.

## 2A. Kiểm thử API quản trị nội dung lớp – `test-admin-content.js` (49 kiểm tra)

Chạy ngày 26/12/2026 trên bản sao PGlite tạm của seed rebuild 26/12 (cổng 3005), kết quả **49 PASS / 0 FAIL**. Dùng tài khoản `admin`, `giaovien01` (GiaoVienId 1 — dạy lớp L19 `ENG1-04-2026` và L01 `ENG1-01-2026`) và `hocvien001` (học lớp L19).

| Nhóm | Số kiểm tra | Nội dung chính |
|---|---:|---|
| Thông báo lớp `/thong-bao` | 10 | Thiếu dữ liệu/lớp không tồn tại → 400/404; ADMIN đăng lớp 19 → 201; GIÁO VIÊN đăng lớp mình dạy → 201 nhưng lớp 2 (không dạy) → 403; GIÁO VIÊN chỉ thấy thông báo lớp L01 & L19; HỌC VIÊN đăng → 403; học viên lớp 19 thấy thông báo mới ở `/client/thong-bao`; GIÁO VIÊN xóa thông báo lớp mình → 200, xóa lại → 404, ADMIN xóa được |
| Hỗ trợ học viên `/ho-tro` | 8 | Học viên gửi yêu cầu hợp lệ → 201; ADMIN lọc `trang_thai=moi` thấy đúng người gửi/trạng thái; HỌC VIÊN gọi API admin → 403; trạng thái sai → 400; `DaXuLy` thiếu phản hồi → 400; `DangXuLy` kèm phản hồi → 200; `DaXuLy` kèm phản hồi → 200; học viên thấy phản hồi + `DaXuLy` ở `/client/ho-tro`; id không tồn tại → 404 |
| Tài liệu lớp `/tai-lieu` | 7 | Loại sai/tiêu đề trống → 400; GIÁO VIÊN thêm lớp mình dạy → 201; thêm lớp không dạy → 403; ADMIN sửa → 200 (đổi loại, tiêu đề); học viên lớp 19 thấy tài liệu mới ở `/client/tai-lieu`; HỌC VIÊN thêm → 403; xóa → 200, xóa lại → 404 |
| Bài tập & chấm bài `/bai-tap` | 18 | Hạn quá khứ khi đang mở / điểm tối đa 11 / loại sai / hạn sai định dạng → 400; GIÁO VIÊN tạo lớp mình dạy → 201, lớp khác → 403; danh sách có `so_hoc_vien`, `so_bai_nop`, `so_da_cham`; học viên nộp bài → 201; `/bai-tap/:id/bai-lam` có học viên đã nộp; chấm điểm 11 / thiếu điểm / nhận xét 501 ký tự → 400; chấm 8.5 → 200 `DaCham`; học viên thấy 8.5 + nhận xét ở `/client/bai-tap/:id`; giảm điểm tối đa dưới điểm đã chấm → 400; chuyển lớp khi đã có bài nộp → 409; xóa bài đã có bài nộp → 409; điểm 6 > điểm tối đa 5 → 400; chuyển `DaDong` → 200; nộp lại khi đã đóng → 409 (client `trang_thai=DaDong`, `co_the_nop=false`); xóa bài chưa có bài nộp → 200 |
| Tin tức `/tin-tuc` | 6 | Tiêu đề ngắn / nội dung ngắn / danh mục 51 ký tự → 400; ADMIN đăng tin (ghim) → 201; sửa → 200; học viên thấy tin mới ở `/client/tin-tuc`; HỌC VIÊN đăng / GIÁO VIÊN gọi API quản lý tin → 403; xóa → 200, xóa lại → 404 |

## 2B. Kiểm thử quy ước “đóng học phí trước khai giảng mới đủ điều kiện học” – `test-tuition-gate.js` (38 kiểm tra)

Chạy ngày 26/12/2026 trên bản sao PGlite tạm của seed rebuild 26/12 (lần 2 — công nợ mẫu chỉ nằm ở lớp `SAP_KHAI_GIANG`, mọi ghi danh lớp đã/đang học đều đã đóng đủ), kết quả **38 PASS / 0 FAIL**. Kịch bản: đăng ký tài khoản học viên mới → ADMIN ghi danh vào lớp đang học (chưa đóng học phí) → kiểm tra bị khóa học trên mọi API → ADMIN thu một phần (vẫn khóa) → thu đủ (mở khóa ngay) → kiểm tra mọi thao tác hoạt động lại.

| Nhóm | Số kiểm tra | Nội dung chính |
|---|---:|---|
| Dữ liệu mẫu & học viên đã đóng đủ | 8 | `/cong-no` mẫu chỉ có khoản nợ lớp chưa khai giảng, nhất quán `bi_khoa_hoc_phi`/`du_dieu_kien_hoc`; hocvien001: ENG1-04-2026 đã đóng đủ → không khóa, vẫn xem tài liệu/bài tập; CN1-01-2026 còn nợ chỉ bị khóa khi đã tới ngày khai giảng (kiểm tra động theo ngày chạy); tồn tại lớp đang học còn chỗ + buổi đã kết thúc để test |
| Ghi danh lớp đang học chưa đóng phí → bị khóa | 6 | Tạo học viên mới + tài liệu/bài tập test; ADMIN ghi danh vào lớp đang học → `/lop-hoc/:id/hoc-vien`, `/cong-no?lop=` gắn `bi_khoa_hoc_phi=true`, `du_dieu_kien_hoc=false`, `qua_han=true`, `con_no = học phí`; học viên khác đã đóng đủ không bị khóa |
| Phía học viên khi bị khóa | 8 | `/client/lop-cua-toi` báo khóa; `/client/tong-quan` có `so_lop_cho_hoc_phi=1`, `bai_tap_mo=0`; `/client/tai-lieu` và `/client/bai-tap` trả rỗng; `/client/bai-tap/:id` và `/nop` trả 409 kèm `bi_khoa_hoc_phi=true` + hướng dẫn hoàn tất học phí; `/client/lop/:id` ẩn tài liệu & bài tập nhưng vẫn trả lịch học; `/client/chuyen-can` gắn cờ khóa; `/client/lich-tuan` vẫn xem lịch |
| Chặn điểm danh & nhập điểm | 5 | `POST /diem-danh` học viên bị khóa → 409 kèm thông báo “chưa hoàn tất học phí”; `GET /diem/lop/:id/bang-diem` gắn cờ khóa đúng học viên (không gắn cho người đã đóng đủ); `POST /diem` học viên bị khóa → 409 |
| Thu một phần (vẫn khóa) → thu đủ (mở khóa ngay) | 11 | Phiếu thu một phần: `da_dong_du=false`, `bi_khoa_hoc_phi=true`, `con_no` giảm đúng, tài liệu vẫn ẩn & bài tập vẫn 409; phiếu thu phần còn lại: `da_dong_du=true`, `bi_khoa_hoc_phi=false`, `du_dieu_kien_hoc=true`, thông báo “mở khóa học”; sau đó `/lop-hoc/:id/hoc-vien`, `/client/lop-cua-toi`, `/client/tai-lieu`, `/client/bai-tap`, `/client/bai-tap/:id`, `/client/lop/:id`, `/client/tong-quan`, `/client/chuyen-can` đều mở khóa; học viên nộp bài 201; ADMIN điểm danh 200; ADMIN nhập điểm 201 |

## 2C. Kiểm thử quy tắc thời điểm nhập điểm – `test-grade-rules.js` (9 kiểm tra)

Chạy ngày 26/12/2026 trên bản sao PGlite tạm của seed rebuild 26/12 (lần 2), kết quả **9 PASS / 0 FAIL** — log đầy đủ trong `docs/test-results.txt`. Bộ test tự chọn lớp mẫu theo ngày chạy Việt Nam: lớp `SAP_KHAI_GIANG`, lớp `DANG_HOC` chưa qua buổi 10 + 3 ngày, lớp `DANG_HOC` đã qua mốc này, lớp `DA_KET_THUC`.

| # | Nội dung kiểm thử | Kỳ vọng | Kết quả thực tế | KQ |
|---|---|---|---|---|
| 1 | Tìm đủ lớp mẫu: sắp khai giảng, đang học chưa mở điểm, đang học đã mở, đã kết thúc | Đủ 4 lớp | `IT1-02-2027` (sắp khai giảng), `IT1-04-2026` (chưa mở), `CN1-02-2026` (đã mở), `ENG1-01-2026` (đã kết thúc) | ✅ |
| 2 | Lớp sắp khai giảng: `POST /diem` Chuyên cần | 409 kèm “chưa khai giảng” | 409 | ✅ |
| 3 | Lớp sắp khai giảng: `PATCH /diem/cong-bo` | 409 kèm “chưa khai giảng” | 409 | ✅ |
| 4 | Lớp đang học chưa qua buổi 10 + 3 ngày: `POST /diem` Chuyên cần | 409 | 409 | ✅ |
| 5 | Lớp đang học chưa qua buổi 10 + 3 ngày: `POST /diem` Giữa kỳ | 409 | 409 | ✅ |
| 6 | Lớp đang học chưa qua buổi 10 + 3 ngày: `POST /diem` Cuối kỳ | 409 | 409 | ✅ |
| 7 | Lớp đang học đã qua buổi 10 + 3 ngày: `POST /diem` Chuyên cần | 201 | 201 | ✅ |
| 8 | Lớp đang học chưa kết thúc: `POST /diem` Cuối kỳ | 409 kèm “chưa kết thúc” | 409 | ✅ |
| 9 | Lớp đã kết thúc: `POST /diem` Cuối kỳ | 201 | 201 | ✅ |

## 3. Kiểm thử giao diện thủ công

| Mã | Thiết bị | Màn hình | Thao tác | Kết quả | KQ |
|---|---|---|---|---|---|
| UI01 | Pixel emulator API 35 | Admin – Đăng nhập | Nhập `admin/Admin@123` | Vào dashboard, hiện tên admin | ✅ |
| UI02 | Pixel emulator | Admin – Dashboard | Tải dữ liệu | 250 HV, 10 GV, 6 khóa, số lớp đang mở, doanh thu, nút "Yêu cầu hủy đăng ký (N chờ duyệt)" | ✅ |
| UI03 | Pixel emulator | Admin – Danh sách lớp | Mở tab Lớp học | 20 lớp, có "T4 18:00-19:30 • T7 08:00-09:30" | ✅ |
| UI04 | Pixel emulator | Admin – Chi tiết lớp | Chọn lớp FR1-01-2027 | Hiện lịch, sĩ số, GV, phòng | ✅ |
| UI05 | Pixel emulator | Admin – Điểm danh | Mở buổi 01 | 13 HV, 4 trạng thái, lưu thành công | ✅ |
| UI06 | Pixel emulator | Admin – Nhập điểm | Mở đầu điểm Giữa kỳ | Danh sách điểm 7.4–10.0 | ✅ |
| UI07 | Pixel emulator | Admin – Báo cáo | Mở báo cáo | Doanh thu, biểu đồ, chuyên cần 79.2% (ảnh chụp trước khi rebuild seed 26/12; seed rebuild 26/12: doanh thu 752.700.000đ, chuyên cần 90,81%) | ✅ |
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
| UI20 | Pixel emulator | Admin – Form lớp | Chọn khóa Tiếng Anh A1 + ngày khai giảng 2026 | Tự gợi ý mã `ENG1-05-2026`; sửa thành `ANH1-01` bị chặn với ví dụ đúng | ✅ |
| UI21 | Pixel emulator | Flutter – Tổng quan / Lịch học | Xem thẻ lớp, mở Lịch học, chuyển Danh sách / Tuần / Tháng | Mã lớp `CN1-01-2026`, `ENG1-04-2026`… dạng chip màu theo ngôn ngữ; 3 chế độ lịch hiển thị đúng | ✅ |
| UI22 | Pixel emulator | Admin – Học phí → Flutter – Đăng ký học phần | Thu đủ 3.000.000đ cho `CN1-01-2026` rồi làm mới app học viên | Trước khi thu: **Chưa thanh toán học phí**; sau khi thu: **Đã hoàn tất học phí** | ✅ |
| UI23 | Pixel emulator | Flutter – Đăng ký học phần | Gửi yêu cầu hủy thiếu lý do; sau đó nhập lý do và gửi | Báo "Vui lòng nhập lý do hủy đăng ký"; gửi thành công hiện "Chờ duyệt" | ✅ |
| UI24 | Pixel emulator | Admin – Yêu cầu hủy đăng ký | Duyệt `CN1-01-2026` (hoàn 3.000.000đ); từ chối `FR1-01-2027` kèm phản hồi | Học viên thấy lịch sử đã duyệt kèm hoàn phí; lớp bị từ chối vẫn giữ, hiện phản hồi và nút "Gửi yêu cầu hủy lại" | ✅ |
| UI25 | Pixel 7 (Android 17) | Admin – Thông báo lớp | Mở màn (54 thông báo); bấm "Đăng thông báo" rồi Lưu khi để trống; nhập tiêu đề + nội dung và Lưu; lọc lớp bằng chip "Lọc lớp"; mở chi tiết và xóa | Báo lỗi "Tiêu đề phải từ 3 đến 200 ký tự" / "Nội dung phải từ 5 đến 1000 ký tự"; tạo thành công danh sách 55 thông báo, thông báo mới lên đầu kèm mã lớp, thời điểm, 0 học viên đã đọc; lọc đúng lớp (FR1-54-2028 → 0 thông báo), trả về Tất cả 54; xem chi tiết + xóa có xác nhận → còn 54 | ✅ |
| UI26 | Pixel 7 (Android 17) | Admin – Dashboard | Quan sát khối "Nội dung & hỗ trợ" trước và sau khi xử lý xong yêu cầu hỗ trợ mới | Hiện "Hỗ trợ học viên (1 mới)"; sau khi phản hồi hoàn tất, quay lại Dashboard nhãn còn "Hỗ trợ học viên" | ✅ |
| UI27 | Pixel 7 (Android 17) | Admin – Hỗ trợ học viên | Lọc chip Tất cả/Mới/Đang xử lý/Đã xử lý; mở yêu cầu "Mới"; bấm "Hoàn tất & gửi" khi chưa nhập phản hồi; nhập phản hồi và gửi; bàn phím đang mở khi nhập | Thiếu phản hồi báo lỗi ngay dưới ô nhập; gửi thành công chuyển "6 yêu cầu • 0 mới • 2 đang xử lý • 4 đã xử lý"; hộp thoại tự đẩy lên trên bàn phím, các nút vẫn nhìn thấy | ✅ |
| UI28 | Pixel 7 (Android 17) | Admin – Tài liệu lớp | Bấm "Thêm tài liệu", chọn loại "Bài đọc", nhập tiêu đề, Lưu; mở chi tiết chọn Sửa (form điền sẵn, ẩn chọn lớp); Hủy rồi xóa tài liệu | Danh sách 80 → 81 tài liệu, thẻ mới lên đầu có nhãn "Bài đọc", mã lớp, thời điểm đăng; form sửa điền sẵn tiêu đề + loại; xóa có xác nhận → còn 80 | ✅ |
| UI29 | Pixel 7 (Android 17) | Admin – Bài tập & chấm bài | Lọc lớp ENG1-04-2026 (4 bài); mở bài "Luyện nghe và ghi chú – Daily Conversation"; bấm "Sửa điểm", nhập 11 rồi Lưu; sửa thành 7.5 và xác nhận | Màn chấm bài hiện 13 học viên • 13 đã nộp • 13 đã chấm; điểm 11 báo "Điểm bài làm phải từ 0 đến 10"; điểm 7.5 hiện hộp thoại "Cập nhật điểm đã chấm" (7.3 → 7.5); sau xác nhận danh sách cập nhật 7.5/10 | ✅ |
| UI30 | Pixel 7 (Android 17) | Admin – Bài tập (form) | Bấm "Thêm bài tập" (lớp mặc định theo bộ lọc), nhập tiêu đề + hạn nộp quá khứ `2026-12-20 08:00`, Lưu; xóa hạn nộp, Lưu; giữ lâu thẻ bài tập chọn Sửa rồi Hủy; giữ lâu chọn Xóa | Hạn quá khứ: server báo lỗi "Bài tập đang mở phải có hạn nộp ở tương lai (hoặc chọn trạng thái Đã đóng)" ngay trong hộp thoại; bỏ hạn nộp tạo thành công (4 → 5 bài, "Hạn nộp: Không giới hạn"); form sửa điền sẵn "2027-01-31 17:00"; xóa có xác nhận → còn 4 bài | ✅ |
| UI31 | Pixel 7 (Android 17) | Admin – Tin tức | Bấm "Đăng tin", Lưu khi để trống; nhập tiêu đề, tick "Ghim lên đầu", nhập nội dung, Lưu; mở chi tiết rồi Xóa | Báo lỗi "Tiêu đề tin tức phải từ 3 đến 250 ký tự" / "Nội dung tin tức phải từ 10 đến 20000 ký tự"; tạo thành công 8 → 9 tin, 3 đang ghim, tin mới lên đầu nhãn "Đã ghim"; xóa có xác nhận → còn 8 tin | ✅ |
| UI32 | Pixel 7 (Android 17) | Admin – Vai trò GIÁO VIÊN | Đăng xuất ADMIN, đăng nhập `giaovien01`; xem Dashboard; mở Thông báo lớp và hộp thoại đăng thông báo | Dashboard chỉ hiện Lớp học, Học viên, Điểm danh, Nhập điểm, Báo cáo, Thông báo lớp, Tài liệu, Bài tập & chấm bài, Tài khoản (ẩn Tin tức, Hỗ trợ, Học phí, Hủy đăng ký, Khóa học, Giáo viên); danh sách chỉ 7 thông báo của ENG1-04-2026 và ENG1-01-2026; bộ lọc lớp chỉ 2 lớp dạy; hộp thoại mặc định ENG1-04-2026 | ✅ |
| UI33 | Pixel 7 (Android 17) | Android Admin – Thanh công cụ | Mở các màn hình có MaterialToolbar (Thông báo lớp, Tài liệu, Bài tập, Tin tức, Hỗ trợ, Chấm bài…), quan sát thanh trạng thái và bấm nút quay lại | Toolbar kéo dài dưới thanh trạng thái (nền teal, icon trắng); tiêu đề, nút quay lại, chip "Lọc lớp" nằm dưới thanh trạng thái và bấm được; quay lại Dashboard đúng | ✅ |
| UI34 | Pixel 7 (Android 17) | Admin – Học phí (học viên nợ lớp đang học) | Mở Học phí với học viên chưa đóng phí ở lớp ENG1-04-2026 (đã khai giảng); bấm vào dòng công nợ | Tiêu đề "6 khoản nợ • Tổng còn nợ 18.300.000 ₫ • 1 chưa đủ điều kiện học"; dòng công nợ có nhãn đỏ "Chưa đủ điều kiện học", phụ chú "Lớp đã bắt đầu"; hộp thoại thu tiền ghi "CHƯA ĐỦ ĐIỀU KIỆN HỌC" + cảnh báo học viên chưa được điểm danh/nhập điểm/xem tài liệu/nộp bài, helper text quy ước học phí, số tiền mặc định điền đủ 3.000.000 ₫ | ✅ |
| UI35 | Pixel 7 (Android 17) | Admin – Điểm danh lớp ENG1-04-2026 | Mở buổi 12 (đã kết thúc); quan sát dòng học viên chưa đóng phí; bấm "Tất cả có mặt" | Thông tin "14 học viên • 1 học viên chưa hoàn tất học phí — chưa đủ điều kiện điểm danh (thu học phí để mở khóa)"; dòng học viên bị khóa tô đỏ kèm ghi chú "Chưa hoàn tất học phí – chưa đủ điều kiện điểm danh", ô trạng thái mờ không chọn được; học viên khác vẫn điểm danh bình thường | ✅ |
| UI36 | Pixel 7 (Android 17) | Admin – Nhập điểm lớp ENG1-04-2026 | Mở đầu điểm Chuyên cần; quan sát dòng học viên chưa đóng phí | Thông tin "14 học viên • 13 đã công bố ... 1 học viên chưa hoàn tất học phí — chưa đủ điều kiện nhập điểm (thu học phí để mở khóa)"; dòng bị khóa ghi "Học Viên ... (chưa hoàn tất học phí)", ô điểm bị khóa hiện "Chưa ĐK" | ✅ |
| UI37 | Pixel 7 (Android 17) | Flutter – Tổng quan / Học phí / Chuyên cần (học viên nợ phí lớp đang học) | Đăng nhập tài khoản học viên chưa đóng học phí ở lớp ENG1-04-2026; mở Tổng quan, Học phí | Tổng quan: banner đỏ "Có lớp đã bắt đầu nhưng chưa hoàn tất học phí — bạn chưa đủ điều kiện học...", thẻ lớp chip đỏ "Chưa đủ ĐK học"; Học phí: chip "Chưa đủ điều kiện học" + banner đỏ, còn nợ 3.000.000 ₫, hạn 15/11/2026; Chuyên cần hiển thị "--" (chưa có buổi học) | ✅ |
| UI38 | Pixel 7 (Android 17) | Flutter – Tài liệu / Bài tập / Chi tiết lớp | Với học viên đang bị khóa học phí: mở Tài liệu, Bài tập, Chi tiết lớp | Tài liệu/Bài tập: banner đỏ "… đang tạm ẩn. Vui lòng hoàn tất học phí…", danh sách 0 tài liệu/0 bài tập; Chi tiết lớp: hero "Chưa đủ điều kiện học", "Trạng thái học phí: Chưa đủ điều kiện học", banner đỏ, tab Bài tập (0) / Tài liệu (0) báo cần hoàn tất học phí; lịch học & thông báo lớp vẫn xem bình thường | ✅ |
| UI39 | Pixel 7 (Android 17) | Admin – Học phí → Flutter | ADMIN bấm Thu tiền đủ 3.000.000 ₫ cho học viên nợ phí lớp đang học; mở lại app học viên | Toast "Đã thu 3.000.000 ₫ của ... • Đã hoàn tất học phí — học viên được mở khóa học"; danh sách công nợ 6 → 5 khoản, tổng 18.300.000 ₫ → 15.300.000 ₫, mất nhãn "Chưa đủ điều kiện học"; app học viên hết banner đỏ, Còn nợ 0, thẻ lớp "Đang học", Tài liệu hiện lại 4 mục & Bài tập 4 mục của ENG1-04-2026 | ✅ |
| UI40 | Pixel 7 (Android 17) | Admin – Danh sách lớp (khối ngôn ngữ) | Mở Lớp học; quan sát mặc định; chạm khối Tiếng Anh; gõ `fr1` vào ô tìm kiếm rồi xóa | Mặc định 6 khối thu gọn: Tiếng Anh 4 lớp, Tiếng Trung 3, Tiếng Nhật 3, Tiếng Hàn 3, Tiếng Pháp 3, Tin học 4 (chấm màu + mũi tên); chạm Tiếng Anh mở 4 lớp xếp theo mã (`ENG1-01-2026` → `ENG1-04-2026`); tìm `fr1` tự mở khối Tiếng Pháp và chỉ còn 3 lớp FR; xóa từ khóa trở lại danh sách thu gọn | ✅ |
| UI41 | Pixel 7 (Android 17) | Admin – Chi tiết lớp sắp khai giảng | Mở khối Tiếng Anh → lớp `ENG1-03-2026` (Sắp khai giảng); quan sát nút cạnh Điểm danh và bấm thử | Nút hiển thị “Chưa mở”, `enabled=false` (mờ), bấm không mở màn nhập điểm; trạng thái “Sắp khai giảng” hiển thị đúng | ✅ |
| UI42 | Pixel 7 (Android 17) | Admin – Nhập điểm (chọn lớp & thời điểm) | Mở Nhập điểm từ Dashboard; xổ ô Chọn lớp học; chọn `FR1-02-2026` (đang học, chưa qua buổi 10 + 3 ngày); xổ Chọn đầu điểm và chọn Cuối kỳ | Ô lớp chỉ gồm lớp đang học/đã kết thúc, xếp theo khối ngôn ngữ (Anh → Trung → Nhật → Hàn → Pháp → Tin học), không có lớp `SAP_KHAI_GIANG`/`HUY`; lớp FR1-02 báo “Chưa đến thời điểm nhập điểm”, ghi rõ “Chuyên cần, Giữa kỳ: mở sau buổi 10 + 3 ngày (từ 06/01/2027)”, “Cuối kỳ: mở sau khi lớp kết thúc”; chọn Cuối kỳ hiện hộp thoại “Chưa thể nhập điểm Cuối kỳ” | ✅ |
| UI43 | Pixel 7 (Android 17) | Admin – Nhập điểm (sắp xếp & tìm học viên) | Quan sát thứ tự lớp `KR1-02-2026`; gõ `kiet` rồi `nguyen` vào ô tìm học viên | Danh sách xếp alphabetic tiếng Việt (Cấn Đăng Kiệt, Đặng Quang Tuấn, Đinh Công Sơn, Hà Công Kỳ, Hồ Thành Nam…); `kiet` lọc còn “Cấn Đăng Kiệt”; `nguyen` báo “Không tìm thấy học viên phù hợp với từ khóa” | ✅ |
| UI44 | Pixel 7 (Android 17) | Admin – Nhập điểm (sửa điểm đã công bố) | Lọc `kiet`, đổi điểm `5.40` → `5.50`, bấm Lưu điểm, xác nhận “Cập nhật”; sau đó đổi lại `5.40`, Lưu điểm, xác nhận; mở lớp `ENG1-04-2026` và tìm `hoc` | Hiện hộp thoại xác nhận “Cập nhật điểm đã công bố” (13 đã công bố, 12 học viên); lưu thành công đổi 5.50 rồi hoàn tác về 5.40; lớp ENG1-04 báo “1 học viên chưa hoàn tất học phí — chưa đủ điều kiện nhập điểm”, dòng “Học Viên Nợ Học Phí (chưa hoàn tất học phí)” có ô điểm khóa nhãn “Chưa ĐK” | ✅ |

Ảnh minh chứng nằm trong `docs/assets/`:

| Ảnh | Nội dung |
|---|---|
| `admin-login.png` | Đăng nhập Admin |
| `admin-dashboard.png` | Dashboard + biểu đồ |
| `admin-class-groups.png` | Danh sách lớp chia 6 khối ngôn ngữ (mặc định thu gọn) |
| `admin-class-list.png` | Mở khối Tiếng Anh – 4 lớp xếp theo mã |
| `admin-class-detail-locked.png` | Chi tiết lớp sắp khai giảng – nút “Chưa mở” bị khóa |
| `admin-class-detail.png` | Chi tiết lớp (ảnh cũ) |
| `admin-attendance.png` | Điểm danh 4 trạng thái |
| `admin-grade-entry.png` | Nhập điểm theo đầu điểm (lớp đang học, danh sách alphabetic) |
| `admin-grade-class-options.png` | Ô chọn lớp Nhập điểm – chỉ lớp đang học/đã kết thúc, xếp theo khối ngôn ngữ |
| `admin-grade-search.png` | Tìm học viên không dấu (`kiet` → Cấn Đăng Kiệt) |
| `admin-grade-timing-locked.png` | Lớp chưa qua buổi 10 + 3 ngày – chưa đến thời điểm nhập điểm |
| `admin-grade-tuition-locked.png` | Học viên chưa hoàn tất học phí – ô điểm khóa “Chưa ĐK” |
| `admin-course-list.png` | Quản lý khóa học |
| `admin-teacher-list.png` | Quản lý giáo viên |
| `admin-tuition.png` | Học phí / công nợ |
| `admin-report.png` | Báo cáo thống kê |
| `admin-notice-manage.png` | Thông báo lớp (chip Lọc lớp, toolbar Android 17) |
| `admin-support.png` | Hỗ trợ học viên (chip trạng thái, nhãn Mới / Đang xử lý / Đã xử lý) |
| `admin-material.png` | Tài liệu lớp (nhãn loại tài liệu, nút thêm) |
| `admin-grading.png` | Chấm bài tập (học viên, bài làm, điểm, nhận xét) |
| `admin-news.png` | Tin tức (ghim lên đầu, danh mục) |
| `admin-tuition-locked.png` | Học phí – khoản nợ lớp đã bắt đầu gắn nhãn “Chưa đủ điều kiện học” |
| `admin-payment-locked.png` | Dialog thu học phí – cảnh báo chưa đủ điều kiện học |
| `admin-attendance-locked.png` | Điểm danh – dòng học viên chưa đóng học phí bị khóa |
| `client-class-detail-locked.png` | Flutter – Chi tiết lớp chưa đủ điều kiện học |
| `client-tuition-locked.png` | Flutter – Học phí chưa đủ điều kiện học |
| `client-materials-locked.png` | Flutter – Tài liệu tạm ẩn khi chưa đủ điều kiện học |
| `client-materials-unlocked.png` | Flutter – Tài liệu mở lại sau khi ADMIN thu đủ |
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
| 10 | Học phí hiện "đã thu" ngay khi đăng ký | Tự tạo phiếu thu 100% khi ghi danh | Bỏ tự tạo phiếu thu; chỉ ADMIN bấm thu mới lập `PhieuThu`; app học viên đổi nhãn khi đủ 100% | Đã sửa, UI22 pass |
| 11 | Mã lớp khó nhận biết, không ràng buộc | Mã cũ `ANH1-01`, `L05` | Quy ước `ENG1-01-2026`…; CHECK + validate backend + gợi ý ở Admin; migration đổi mã cũ | Đã sửa, UI20/UI21 pass |
| 12 | Hủy đăng ký nằm ngoài Đăng ký học phần, không cần duyệt | Thiếu quy trình yêu cầu + duyệt | Chuyển nút hủy vào Đăng ký học phần, bắt buộc lý do, lưu `YeuCauHuyDangKy`; Admin duyệt/từ chối trên màn riêng | Đã sửa, UI23/UI24 pass |
| 13 | Admin Android timeout khi gọi `http://10.0.2.2:3000` trên emulator Android 17 | targetSdk 37 yêu cầu quyền `ACCESS_LOCAL_NETWORK` cho kết nối mạng nội bộ | Thêm quyền vào Manifest + xin quyền runtime khi máy chủ là địa chỉ nội bộ (`LocalNetworkPermission`) | Đã sửa, đăng nhập admin qua 10.0.2.2 thành công |
| 14 | Học viên đăng ký được lớp trùng buổi với lớp đang học | Chưa so khớp `LichLop` khi ghi danh; Admin sửa lịch cũng chưa kiểm tra | `scheduleConflict.js` cho client/admin/sửa lớp, trigger `TriggerKiemTraTrungLichHocVien`, cờ `trung_lich_voi` + chip cảnh báo/khóa nút trên app, rule trong `check-seed` | Đã sửa, 11/11 kiểm tra trùng lịch đạt |
| 15 | Android 15–17 (targetSdk 37) vẽ tràn viền: thanh công cụ (tiêu đề, nút quay lại, menu) nằm dưới thanh trạng thái, chữ đè lên giờ/pin và không bấm được | Chưa xử lý window insets khi hệ điều hành bắt buộc edge-to-edge | `QuanLyApp` (Application) lắng nghe `onActivityPostCreated`, cộng phần thanh trạng thái vào chiều cao + padding trên của `MaterialToolbar` (`@+id/toolbar`) cho mọi màn hình có toolbar; các màn hình header riêng (Tổng quan, Đăng nhập) giữ nguyên | Đã sửa, UI33 pass |
| 16 | Menu "Lọc lớp" đặt trên thanh công tác dễ bị thanh trạng thái che, khó bấm | Đặt lọc trong menu overflow của toolbar | Chuyển thành chip **“Lọc lớp: …”** ngay dưới phần mô tả ở 3 màn hình Thông báo / Tài liệu / Bài tập, chọn lớp bằng hộp thoại một lựa chọn | Đã sửa, UI25/UI28/UI29/UI30 pass |
| 17 | Học viên lớp đã khai giảng nhưng chưa hoàn tất học phí vẫn xem tài liệu, nộp bài, được điểm danh/nhập điểm (trái quy ước “đóng học phí rồi mới được học”); dữ liệu mẫu còn nợ rải rác cả ở lớp đang học | Chưa có ràng buộc điều kiện học theo học phí | Thêm `src/utils/tuition.js` + cờ `bi_khoa_hoc_phi`/`du_dieu_kien_hoc` (suy động từ phiếu thu, không đổi schema): chặn điểm danh/nhập điểm/nộp bài (409), ẩn tài liệu/bài tập của lớp bị khóa, vẫn cho xem lịch/thông báo/công nợ; Admin hiển thị nhãn/banner khóa học ở Học phí, Điểm danh, Nhập điểm; Flutter hiển thị banner/chip khóa và ẩn nội dung; thu đủ là mở khóa ngay; seed chuyển công nợ mẫu về lớp `SAP_KHAI_GIANG`, thêm rule `check-seed` | Đã sửa, 38/38 `test-tuition-gate.js` + UI34–UI39 pass |
| 18 | Nhập điểm vẫn mở cho lớp `SAP_KHAI_GIANG` (mặc định rơi vào lớp tương lai) và lớp đã hủy; Chuyên cần/Giữa kỳ nhập được trước buổi 10 + 3 ngày | Backend chỉ chặn Cuối kỳ khi lớp chưa kết thúc; Admin chưa lọc lớp theo trạng thái/thời điểm | `POST/PATCH /diem` chặn lớp `SAP_KHAI_GIANG`/`HUY` và Chuyên cần/Giữa kỳ trước buổi 10 + 3 ngày (409); Admin chỉ cho chọn lớp đang học/đã kết thúc, khóa nút Nhập điểm ở lớp sắp khai giảng/đã hủy (“Chưa mở”), hiển thị ngày mở từng đầu điểm, chặn chọn đầu điểm chưa tới thời điểm kèm hộp thoại giải thích | Đã sửa, 9/9 `test-grade-rules.js` + UI41–UI42 pass |
| 19 | Danh sách lớp dài một cụm khó nhìn; danh sách học viên nhập điểm chưa xếp alphabetic, chưa có bộ lọc tìm theo tên | Adapter lớp hiển thị phẳng; danh sách điểm giữ thứ tự API, không có ô tìm | Lớp học chia 6 khối ngôn ngữ (Anh, Trung, Nhật, Hàn, Pháp, Tin học) có chấm màu + số lớp, mặc định thu gọn và chạm khối để mở; tìm kiếm không dấu tự mở khối khớp; ô chọn lớp ở Điểm danh/Nhập điểm xếp theo khối; danh sách nhập điểm/điểm danh/chi tiết lớp xếp alphabetic tiếng Việt; Nhập điểm có ô tìm không dấu (lọc không làm mất điểm đang nhập) | Đã sửa, UI40/UI43–UI44 pass |

## 5. Kết luận kiểm thử

- Toàn bộ **284/284** kiểm tra API client, **130/130** kiểm tra API admin (chạy 25/12/2026), **44/44** test `test-25-cases.js`, **49/49** kiểm tra `test-admin-content.js`, **38/38** kiểm tra `test-tuition-gate.js`, **9/9** kiểm tra `test-grade-rules.js`, `check-seed` và `check-schedule` (chạy lại 26/12/2026 trên seed rebuild lần 2), 10 kiểm tra tính năng mới 26/12 (chuyên cần, lớp còn chỗ, lịch sử thu, công bố điểm + thông báo), 11 kiểm tra trùng lịch và 44 mục kiểm thử giao diện thủ công (UI01–UI44) đều đạt — tổng **621/621**. Log chạy lại các bộ test API/CSDL ngày 26/12/2026 được lưu tại `docs/test-results.txt`.
- Bổ sung quy tắc **thời điểm nhập điểm** (26/12): lớp sắp khai giảng/đã hủy chưa thể nhập hoặc công bố điểm; Chuyên cần/Giữa kỳ chỉ mở sau buổi 10 + 3 ngày; Cuối kỳ chỉ mở khi lớp kết thúc; Admin chỉ chọn lớp đang học/đã kết thúc, tên học viên xếp alphabetic tiếng Việt, tìm kiếm không dấu; lớp học trên Admin chia 6 khối ngôn ngữ thu gọn, chạm khối để xem lớp.
- Bổ sung quy ước **“đóng học phí trước ngày khai giảng mới đủ điều kiện học”** (26/12): trước khai giảng học viên giữ chỗ dù chưa đóng đủ; từ ngày khai giảng nếu còn nợ thì bị khóa học (`bi_khoa_hoc_phi = true`) — không điểm danh, không nhập điểm, tài liệu & bài tập của lớp bị ẩn/không nộp được; ADMIN thu đủ học phí là mở khóa ngay. Seed rebuild lần 2: công nợ mẫu chỉ còn ở 5 lớp `SAP_KHAI_GIANG`, mọi ghi danh lớp `DANG_HOC`/`DA_KET_THUC` đã đóng đủ (rule mới trong `check-seed`); `pglite-data.tar.gz` đóng gói lại 26/12/2026.
- Bổ sung đợt 26/12 (quản trị nội dung lớp trên Admin Android + backend): 5 nhóm API mới/siết chặt gồm Thông báo lớp (`/thong-bao` validate + phân quyền lớp), Hỗ trợ học viên (`/ho-tro`), Tài liệu lớp (`/tai-lieu`), Bài tập & chấm bài (`/bai-tap`, gồm `/bai-tap/:id/bai-lam` và `PATCH /bai-tap/bai-lam/:id/cham`), Tin tức (`/tin-tuc`); 6 màn hình Admin mới (Thông báo lớp, Hỗ trợ học viên, Tài liệu lớp, Bài tập & chấm bài, Chấm bài, Tin tức), nút/nhãn trên Dashboard (“Nội dung & hỗ trợ”, “Hỗ trợ học viên (N mới)”), ẩn đúng chức năng với GIÁO VIÊN; `QuanLyApp` xử lý toolbar dưới thanh trạng thái trên Android 17. Trạng thái bài tập đã đóng (`DaDong`) được phản ánh đúng ở `/client/bai-tap` (`trang_thai=DaDong`, `co_the_nop=false`).
- Bổ sung sau đợt rà soát giao diện/nghiệp vụ: chuyên cần có kế hoạch/đã học/còn lại và trạng thái “Chưa có buổi học”; thông báo công bố điểm tự động; lọc công nợ quá hạn + lịch sử đóng tiền theo học viên + giao dịch gần đây ở Admin; thẻ đăng ký hiện số buổi/lịch/chỗ trống/mô tả; xác nhận khi ADMIN sửa điểm đã công bố; thông báo lưu điểm rõ ràng; tiền hiển thị không số lẻ; khối “Thông báo mới” trên Tổng quan.
- Bổ sung ràng buộc trùng lịch học viên (26/12): chặn đăng ký lớp trùng thứ + giờ + khoảng ngày với lớp đang học/bảo lưu ở `/client/dang-ky` và `/hoc-vien/ghi-danh`; Admin sửa lịch lớp bị chặn nếu làm trùng lịch học viên; trigger `TriggerKiemTraTrungLichHocVien`; `/client/lop-con-cho` trả `trung_lich_voi`; app hiện chip “Trùng lịch học” và khóa nút đăng ký; `check-seed` kiểm tra không có học viên trùng lịch.
- Các nghiệp vụ quan trọng đều được kiểm chứng: phân quyền 4 vai trò, chặn trùng phòng/GV, chặn vượt sĩ số, ràng buộc mã lớp, học phí chỉ hoàn tất khi ADMIN thu, hủy đăng ký kèm lý do chờ ADMIN duyệt và hoàn 100% trước khai giảng.
- Dữ liệu test chạy trên bản sao PGlite tạm hoặc được dọn sau khi chạy, không ảnh hưởng `pglite-data` / dữ liệu mẫu.
- Hạn chế: chưa có test tự động cho giao diện Android/Flutter (thực hiện thủ công), chưa đo tải đồng thời.
