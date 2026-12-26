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

- Quản lý 6 môn học, khóa học, 20 lớp (mã theo quy ước `ENG1-01-2026`…), 10 giáo viên, 8 phòng, 250 học viên.
- Xếp lịch 2 buổi/tuần, sinh 400 buổi học, điểm danh 2.110 lượt; chặn trùng phòng/giáo viên và vượt sĩ số ở API + CSDL.
- Nhập điểm theo đầu điểm, tính tổng kết, công bố điểm; điểm Cuối kỳ chỉ nhập khi lớp kết thúc.
- ADMIN thu học phí một phần hoặc đủ 100%, theo dõi công nợ, lịch sử thu; học viên chỉ thấy hoàn tất học phí sau khi ADMIN đã thu.
- Học viên gửi yêu cầu hủy đăng ký kèm lý do trong **Đăng ký học phần**; ADMIN duyệt mới hủy (hoàn 100% trước khai giảng) hoặc từ chối kèm phản hồi.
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
| CSDL demo | PGlite | 0.6.x |
| Android Admin | Java, XML, Retrofit, OkHttp, Material 3 | minSdk 24, compile/target 37 |
| Flutter Client | Flutter, Dart | Flutter 3.47.5, Dart 3.9 |
| Flutter packages | `http`, `shared_preferences`, `intl` | bản mới nhất |
| Triển khai | Render (PGlite) | - |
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

> Bản chốt độc lập cho mốc tuần 9: [`PHAN_TICH_TUAN9.md`](PHAN_TICH_TUAN9.md). Chương này tóm tắt cùng nội dung trong báo cáo đầy đủ.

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
| Lớp học | Thêm, sửa, xóa lớp; gán khóa, giáo viên, phòng, sĩ số, ngày khai giảng; mã lớp theo quy ước `<MÃ NGÔN NGỮ><BẬC>-<STT>-<NĂM KHAI GIẢNG>` (vd `ENG1-01-2026`), tự gợi ý mã kế tiếp và chặn sai môn/bậc/năm | ADMIN |
| Lịch học | Xếp 2 slot/tuần; chặn trùng phòng và trùng giáo viên theo khoảng giao nhau | ADMIN |
| Học viên | CRUD học viên, tìm kiếm, xem chi tiết, chuyên cần, bảng điểm | ADMIN, GIAO_VIEN |
| Ghi danh | Học viên tự đăng ký lớp chưa khai giảng còn chỗ; chặn vượt sĩ số, chặn trùng, chặn quá giờ bắt đầu, chặn khi còn nợ học phí lớp cũ và **chặn trùng thứ + giờ + khoảng ngày với lớp đang học/bảo lưu**; đăng ký chỉ ghi nhận học phí cần thanh toán (chưa tạo phiếu thu) | ADMIN, HỌC VIÊN, PHỤ HUYNH |
| Hủy đăng ký | Học viên gửi yêu cầu hủy kèm lý do (bắt buộc) trong mục **Đăng ký học phần**; ADMIN duyệt mới thực sự hủy (hoàn 100% học phí đã thu nếu trước khai giảng) hoặc từ chối kèm phản hồi | ADMIN, HỌC VIÊN, PHỤ HUYNH |
| Điểm danh | 4 trạng thái: Có mặt, Đi muộn, Vắng có phép, Vắng không phép; chỉ điểm danh buổi đã kết thúc; **chỉ điểm danh học viên đã hoàn tất học phí** (lớp đã khai giảng mà còn nợ thì chưa đủ điều kiện học) | ADMIN, GIAO_VIEN |
| Điểm số | Nhập theo đầu điểm, hệ số; tính tổng kết; công bố điểm; **lớp sắp khai giảng/đã hủy chưa thể nhập điểm**; Chuyên cần/Giữa kỳ chỉ nhập sau buổi 10 + 3 ngày; điểm Cuối kỳ chỉ nhập khi lớp kết thúc; **chỉ nhập điểm cho học viên đã hoàn tất học phí** | ADMIN, GIAO_VIEN |
| Học phí | Học phí phải hoàn tất **trước ngày khai giảng**: trước khai giảng chưa đóng đủ vẫn giữ chỗ (chỉ nhắc đóng); từ ngày khai giảng nếu còn nợ thì **chưa đủ điều kiện học** (không điểm danh, không nhập điểm, ẩn tài liệu/bài tập, không nộp bài). ADMIN lập phiếu thu một phần hoặc đủ 100% (chặn vượt học phí), thu đủ là mở khóa ngay; xem công nợ, lịch sử thu; học viên chỉ thấy “Đã hoàn tất học phí” sau khi ADMIN đã thu | ADMIN, HỌC VIÊN, PHỤ HUYNH |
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
| Luồng chính | 1. Mở danh sách lớp → 2. Chọn thêm/sửa → 3. Chọn khóa, GV, phòng, sĩ số, ngày (mã lớp tự gợi ý) → 4. Thêm 2 slot lịch → 5. Lưu |
| Luồng thay thế | 4a. Thiếu slot hoặc giờ sai → báo lỗi tại form. 5a. Trùng phòng/GV → API trả 409. 5b. Mã lớp sai định dạng/sai môn/sai bậc/sai năm khai giảng → API trả 400 kèm ví dụ đúng |
| Hậu điều kiện | Lớp và `LichLop` được lưu trong transaction; danh sách tải lại |
| Quy tắc | Thứ gửi lên 1–7, DB lưu 2–8; giờ bắt đầu < giờ kết thúc; hai slot cùng thứ không được giao nhau; mã lớp khớp môn học (ENG/CN/JP/KR/FR/IT), bậc khóa học và năm khai giảng (CHECK `CK_LopHoc_MaLop`) |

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
| Luồng chính | 1. Mở **Đăng ký học phần** → tab “Đăng ký lớp mới” → 2. Xem lớp còn chỗ, chưa qua giờ bắt đầu → 3. Chọn lớp → 4. Xác nhận → 5. API kiểm tra sĩ số, trùng, nợ học phí lớp cũ → 6. Tạo `GhiDanh` và ghi nhận học phí cần thanh toán (chưa tạo phiếu thu) |
| Luồng thay thế | 5a. Hết chỗ → 409 “Lớp đã đủ sĩ số”; 5b. Đã đăng ký → 409; 5c. Lớp đã qua giờ bắt đầu → 409; 5d. Còn nợ học phí lớp cũ → 409; 5e. Lỗi mạng → SnackBar |
| Hậu điều kiện | Lớp xuất hiện ở tab “Lớp đã đăng ký” với nhãn **Chưa thanh toán học phí**; ADMIN thu tiền xong mới đổi sang **Đã hoàn tất học phí** |
| Quy tắc | Không đăng ký trùng thứ + giờ + khoảng ngày với lớp đang học/bảo lưu (API + trigger `TriggerKiemTraTrungLichHocVien`); muốn hủy: gửi yêu cầu kèm lý do tại tab “Lớp đã đăng ký”; đăng ký chỉ bị hủy sau khi ADMIN duyệt (hoàn 100% học phí đã thu nếu trước khai giảng) |

### UC17 – Gửi yêu cầu hủy đăng ký và ADMIN duyệt/từ chối

| Mục | Nội dung |
|---|---|
| Tác nhân | Học viên gửi yêu cầu; ADMIN duyệt hoặc từ chối |
| Tiền điều kiện | Có ghi danh `DangHoc`; học viên còn quyền gửi yêu cầu (lớp chưa khai giảng, chưa điểm danh) và không có yêu cầu nào đang chờ duyệt |
| Luồng chính | 1. Học viên mở **Đăng ký học phần → Lớp đã đăng ký** → 2. Bấm “Yêu cầu hủy đăng ký” → 3. Nhập lý do (bắt buộc) → 4. Gửi yêu cầu `ChoDuyet` → 5. ADMIN mở “Yêu cầu hủy đăng ký” → 6. Xem lý do, số tiền đã thu → 7. Duyệt (kèm phản hồi không bắt buộc) → 8. Hệ thống hoàn 100% phiếu thu, xóa ghi danh, lưu `DaDuyet` + `HoanHocPhi` |
| Luồng thay thế | 3a. Lý do trống → báo lỗi “Vui lòng nhập lý do hủy đăng ký”. 4a. Đã có yêu cầu chờ duyệt → 409. 7a. ADMIN từ chối → `TuChoi` + phản hồi, giữ nguyên ghi danh. 7b. Lớp đã khai giảng/đã điểm danh → 409 khi duyệt |
| Hậu điều kiện | Client thấy lịch sử “Đã duyệt hủy” hoặc “Yêu cầu hủy bị từ chối kèm phản hồi”; thử lại được sau khi bị từ chối |
| Quy tắc | Bắt buộc lý do (1–500 ký tự); tối đa 1 yêu cầu `ChoDuyet`/ghi danh (partial unique index); hủy trực tiếp `DELETE /client/dang-ky/:id` luôn trả 409 để buộc đi qua quy trình duyệt |

## 2.6. Quy trình nghiệp vụ chính

**Luồng 1 – Mở lớp:** Tạo khóa học → chọn giáo viên, phòng → xếp 2 slot → server kiểm tra mã lớp, trùng lịch → sinh danh sách buổi học theo ngày khai giảng/kết thúc.

**Luồng 2 – Ghi danh và thu phí:** Học viên chọn lớp còn chỗ (chưa qua giờ bắt đầu, không còn nợ lớp cũ, **không trùng thứ/giờ/khoảng ngày với lớp đang học/bảo lưu**) → tạo `GhiDanh` (transaction khóa lớp, đếm sĩ số) → **chưa tạo phiếu thu**, học phí hiển thị “Chưa thanh toán học phí”. Khi ADMIN bấm thu (một phần hoặc đủ 100%), tạo `PhieuThu` → công nợ = học phí − tổng đã thu; đủ 100% thì app học viên chuyển “Đã hoàn tất học phí”. Khi ADMIN sửa lịch lớp đã có học viên, hệ thống cũng chặn nếu làm trùng lịch với lớp khác của học viên đó.

**Luồng 3 – Dạy và đánh giá:** Giáo viên điểm danh từng buổi đã kết thúc → nhập điểm theo đầu điểm (Cuối kỳ chỉ khi lớp kết thúc) → function `TinhDiemTongKet` tính điểm có hệ số → ADMIN bật `CongBo` → học viên thấy điểm.

**Luồng 4 – Báo cáo:** Function SQL tổng hợp chuyên cần, điểm trung bình, doanh thu, công nợ, thù lao; API trả JSON; Android vẽ biểu đồ.

**Luồng 5 – Hủy đăng ký có duyệt:** Học viên gửi yêu cầu kèm lý do trong **Đăng ký học phần → Lớp đã đăng ký** → yêu cầu `ChoDuyet` → ADMIN xem lý do/số đã thu và Duyệt hoặc Từ chối. Duyệt: hoàn toàn bộ phiếu thu đã đóng, xóa ghi danh, lưu vết `DaDuyet`/`HoanHocPhi`. Từ chối: lưu `PhanHoi`, giữ nguyên ghi danh.

---

# 3. Thiết kế cơ sở dữ liệu và ERD

## 3.1. Sơ đồ ERD

Sơ đồ dưới đây trình bày 15 bảng lõi và các quan hệ chính. Nhóm chia thành bốn cụm:

- **Danh mục:** `NguoiDung`, `MonHoc`, `PhongHoc`.
- **Tổ chức đào tạo:** `KhoaHoc`, `LopHoc`, `LichLop`, `BuoiHoc`.
- **Người học:** `HocVien`, `GhiDanh`, `DiemDanh`, `Diem`, `DauDiem`.
- **Tài chính và thông tin:** `PhieuThu`, `ThongBaoLop`.

Ngoài 15 bảng lõi, hệ thống có 8 bảng mở rộng được bổ sung qua migration additive: `YeuCauHuyDangKy`, `TaiLieu`, `BaiTap`, `BaiLam`, `TinTuc`, `YeuCauHoTro`, `ThongBaoDaDoc`, `DonGiaThuLao` (tổng 23 bảng).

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
| 16 | `YeuCauHuyDangKy` | YeuCauHuyId | HocVienId, LopHocId, NguoiXuLyId | Yêu cầu hủy đăng ký kèm lý do, trạng thái duyệt, hoàn phí |
| 17 | `TaiLieu` | TaiLieuId | LopHocId | Tài liệu học tập theo lớp (PDF, bài đọc, video) |
| 18 | `BaiTap` | BaiTapId | LopHocId | Bài tập, bài kiểm tra, hạn nộp, điểm tối đa |
| 19 | `BaiLam` | BaiLamId | BaiTapId, HocVienId | Bài nộp của học viên, điểm, nhận xét |
| 20 | `TinTuc` | TinTucId | — | Tin tức, sự kiện trung tâm (ghim, danh mục) |
| 21 | `YeuCauHoTro` | YeuCauId | NguoiDungId | Yêu cầu hỗ trợ/góp ý/báo lỗi và phản hồi |
| 22 | `ThongBaoDaDoc` | (ThongBaoId, NguoiDungId) | ThongBaoId, NguoiDungId | Đánh dấu thông báo đã đọc |
| 23 | `DonGiaThuLao` | DonGiaId | MonHocId | Đơn giá thù lao theo (môn, trình độ giáo viên) |

## 3.3. Quan hệ và ràng buộc

- `KhoaHoc 1—n LopHoc`; `GiaoVien 1—n LopHoc`; `PhongHoc 1—n LopHoc`.
- `LopHoc 1—n LichLop`, `1—n BuoiHoc`, `1—n GhiDanh`, `1—n ThongBaoLop`.
- `HocVien n—n LopHoc` qua `GhiDanh`; mỗi cặp `(HocVienId, LopHocId)` là duy nhất.
- `BuoiHoc 1—n DiemDanh`; mỗi cặp `(BuoiHocId, HocVienId)` là duy nhất.
- `Diem` duy nhất theo `(HocVienId, LopHocId, DauDiemId)`.
- `PhieuThu` thuộc về một `GhiDanh`; xóa ghi danh trực tiếp bị chặn nếu đã có phiếu thu (409). Khi ADMIN duyệt yêu cầu hủy trước khai giảng, hệ thống xóa phiếu thu (hoàn 100%) rồi xóa ghi danh trong cùng transaction và lưu `HoanHocPhi` trên yêu cầu.
- `HocVien.PhuHuynhNguoiDungId` tham chiếu `NguoiDung` để phụ huynh xem dữ liệu con.
- `YeuCauHuyDangKy` tham chiếu `HocVien`, `LopHoc`, `NguoiDung` (người xử lý); có partial unique index `UX_YeuCauHuyDangKy_ChoDuyet` bảo đảm mỗi ghi danh tối đa một yêu cầu đang chờ duyệt.

Các ràng buộc `CHECK`:

| Bảng | Ràng buộc |
|---|---|
| `LichLop` | `GioBatDau < GioKetThuc`; `ThuTrongTuan` 2–8 |
| `LopHoc` | `SiSoToiDa > 0`; `BeGiang >= KhaiGiang`; `HeSoKho` trong (0; 3]; `CK_LopHoc_MaLop` đúng quy ước `^(ENG\|CN\|JP\|KR\|FR\|IT)([1-9][0-9]?)-(0[1-9]\|[1-9][0-9])-([0-9]{4})$` |
| `YeuCauHuyDangKy` | `TrangThai` ∈ `ChoDuyet/DaDuyet/TuChoi`; `LyDo` không rỗng; `HoanHocPhi >= 0` |
| `BaiTap` / `BaiLam` | `DiemToiDa > 0`; `Diem` trong 0–10; `TrangThai` thuộc tập hợp cho phép |
| `DonGiaThuLao` | `DonGiaMoiTiet >= 0`; `TrinhDo` không rỗng; duy nhất `(MonHocId, TrinhDo)` |
| `Diem` | `DiemSo` 0–10 |
| `PhieuThu` | `SoTien > 0` |
| `NguoiDung` | `VaiTro` thuộc 4 giá trị; `TenDangNhap` duy nhất |

## 3.4. Function và trigger

| Tên | Loại | Chức năng |
|---|---|---|
| `DiemDanhNhieuHocVien(jsonb)` | Function | Lưu điểm danh hàng loạt trong một lần gọi |
| `TinhDiemTongKet(hocvien, lop)` | Function | Tính điểm tổng kết theo hệ số đầu điểm |
| `KiemTraSiSoGhiDanh()` | Trigger fn | Chặn ghi danh vượt `SiSoToiDa` |
| `KiemTraTrungLichHocVien()` | Trigger fn | Chặn học viên đang học/bảo lưu 2 lớp trùng thứ + giờ + khoảng ngày (trigger `TriggerKiemTraTrungLichHocVien` trên `GhiDanh`) |
| `KiemTraTrungLich()` | Trigger fn | Chặn trùng phòng/GV khi thêm/sửa `LichLop` |
| `BaoCaoChuyenCan(tu, den)` | Function | Tỷ lệ chuyên cần theo lớp |
| `BaoCaoCongNo(lop)` | Function | Học phí, đã thu, còn nợ |
| `BaoCaoDoanhThu()` | Function | Doanh thu theo khóa |
| `BaoCaoThuLaoGiaoVien()` | Function | Số buổi, số tiết, thù lao dự kiến |
| `CanhBaoVangQua20(lop)` | Function | Danh sách vắng trên 20% |

Ba trigger là "hàng rào cuối" ở tầng CSDL, bảo vệ cả khi có thao tác trực tiếp bằng SQL hoặc hai request đồng thời.

## 3.5. Từ điển dữ liệu tiêu biểu

### Bảng `LopHoc`

| Cột | Kiểu | Ràng buộc | Mô tả |
|---|---|---|---|
| LopHocId | serial | PK | Khóa chính |
| KhoaHocId | int | FK → KhoaHoc | Khóa học |
| MaLop | text | UNIQUE + CHECK | Mã lớp theo quy ước `<MÃ NGÔN NGỮ><BẬC>-<STT>-<NĂM KHAI GIANG>`, ví dụ `ENG1-01-2026` (ENG Anh, CN Trung, JP Nhật, KR Hàn, FR Pháp, IT Tin học) |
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

### Bảng `YeuCauHuyDangKy`

| Cột | Kiểu | Ràng buộc | Mô tả |
|---|---|---|---|
| YeuCauHuyId | serial | PK | Khóa chính |
| GhiDanhId | int | NOT NULL | Mã ghi danh tại thời điểm gửi (snapshot) |
| HocVienId | int | FK → HocVien | Học viên gửi yêu cầu |
| LopHocId | int | FK → LopHoc | Lớp muốn hủy |
| LyDo | varchar(500) | NOT NULL, CHECK trim > 0 | Lý do hủy (bắt buộc) |
| TrangThai | varchar(30) | CHECK | `ChoDuyet`, `DaDuyet`, `TuChoi` |
| PhanHoi | varchar(500) | — | Phản hồi của ADMIN cho học viên |
| NguoiXuLyId | int | FK → NguoiDung | ADMIN xử lý |
| NgayTao / NgayXuLy | timestamp | — | Thời điểm gửi / xử lý (giờ Việt Nam) |
| HoanHocPhi | numeric(18,2) | DEFAULT 0, CHECK ≥ 0 | Số tiền đã hoàn khi duyệt hủy |

## 3.6. Dữ liệu mẫu

`seed.sql` tạo dữ liệu đúng đề tài (đối chiếu tự động bằng `npm run check-seed`):

| Đối tượng | Số lượng |
|---|---:|
| Người dùng | 262 |
| Môn học | 6 |
| Khóa học | 6 |
| Lớp học | 20 (9 đang học, 8 sắp khai giảng, 3 đã kết thúc) |
| Giáo viên | 10 |
| Phòng học | 8 |
| Học viên | 250 |
| Ghi danh | 252 |
| Buổi học | 400 |
| Điểm danh | 2.110 |
| Đầu điểm | 18 |
| Điểm số | 264 |
| Phiếu thu | 247 |
| Thông báo lớp | 54 |
| Yêu cầu hủy đăng ký | 2 (1 chờ duyệt, 1 bị từ chối) |
| Tài liệu / Bài tập / Bài làm | 80 / 80 / 303 |
| Tin tức / Yêu cầu hỗ trợ | 8 / 6 |
| Đơn giá thù lao | 12 |

Mã lớp mẫu theo quy ước mới: `ENG1-01-2026`…`ENG1-04-2026` (Anh), `IT1-01-2026`…`IT1-04-2026` (Tin), `JP1-01-2026`…`JP1-03-2027` (Nhật), `KR1-01-2026`…`KR1-03-2027` (Hàn), `CN1-01-2026`…`CN1-03-2026` (Trung), `FR1-01-2027`…`FR1-03-2026` (Pháp). Seed neo theo ngày build (bản cuối rebuild ngày 26/12/2026; bước 9d tự đồng bộ năm trong mã lớp theo năm khai giảng thực tế nếu buổi đầu rơi sang năm mới). Học viên demo `hocvien001` đang học `ENG1-04-2026` (đã đóng đủ học phí), có lịch sử `JP1-02-2026` (đã kết thúc, đã đóng đủ) và đăng ký `CN1-01-2026` (sắp khai giảng 27/12/2026, chưa thanh toán học phí — dùng để thử luồng thu phí → hoàn phí trước khai giảng). Dữ liệu được sinh có kiểm soát: mỗi lớp 20 buổi, mỗi buổi điểm danh cho học viên của lớp, điểm số chỉ tạo cho 9 lớp (đủ ngưỡng yêu cầu tối thiểu về số lớp có điểm).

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
| Môn học | `/mon-hoc` | 4 | ADMIN, đọc: mọi vai trò |
| Khóa học | `/khoa-hoc` | 6 | ADMIN, đọc: mọi vai trò |
| Phòng học | `/phong-hoc` | 4 | ADMIN (ghi), đọc: mọi vai trò |
| Giáo viên | `/giao-vien` | 10 | ADMIN (gồm lịch dạy, thù lao, đơn giá thù lao) |
| Học viên | `/hoc-vien` | 10 | ADMIN, GIAO_VIEN |
| Lớp học | `/lop-hoc` | 6 | ADMIN, đọc: mọi vai trò |
| Buổi học | `/buoi-hoc` | 4 | ADMIN, GIAO_VIEN |
| Điểm danh | `/diem-danh` | 2 | ADMIN, GIAO_VIEN |
| Đầu điểm | `/dau-diem` | 4 | ADMIN |
| Điểm | `/diem` | 4 | ADMIN, GIAO_VIEN; client đọc điểm công bố |
| Học phí & công nợ | `/phieu-thu`, `/cong-no`, `/hoc-vien/:id/lich-su-dong-tien` | 4 | ADMIN; client xem công nợ/lịch sử của mình |
| Yêu cầu hủy đăng ký | `/yeu-cau-huy` | 3 | ADMIN (duyệt / từ chối) |
| Báo cáo | `/bao-cao` | 4 | ADMIN, GIAO_VIEN |
| Thông báo lớp | `/thong-bao` | 3 | ADMIN, GIAO_VIEN (lớp mình dạy); client đọc qua `/client/thong-bao` |
| Hỗ trợ học viên | `/ho-tro` | 2 | ADMIN (xem, phản hồi yêu cầu từ `/client/ho-tro`) |
| Tài liệu lớp | `/tai-lieu` | 4 | ADMIN, GIAO_VIEN (lớp mình dạy) |
| Bài tập & chấm bài | `/bai-tap` | 6 | ADMIN, GIAO_VIEN (lớp mình dạy) |
| Tin tức | `/tin-tuc` | 4 | ADMIN |
| Client | `/client` | 29 | HOC_VIEN, PHU_HUYNH (ADMIN xem được khi truyền `hoc_vien_id`) |
| Dashboard | `/dashboard` | 1 | ADMIN, GIAO_VIEN |
| **Tổng** | | **119** | |

> Các route cũ được giữ nguyên đường dẫn; bổ sung route mới cho hủy đăng ký, tài liệu, bài tập, thông báo đã đọc, hỗ trợ, tin tức. Yêu cầu hủy trực tiếp `DELETE /client/dang-ky/:id` vẫn tồn tại nhưng trả 409 để hướng dẫn gửi yêu cầu kèm lý do. Các API quản trị nội dung lớp đều kiểm tra quyền lớp ở server: `GIAO_VIEN` chỉ thao tác trên lớp mình dạy (`LopHoc.GiaoVienId`), lớp khác trả 403; lớp đã hủy trả 409 khi thêm/sửa nội dung; dữ liệu sai trả 400 kèm thông báo tiếng Việt.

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

Lỗi trùng lịch:

```json
{ "message": "Lịch bị trùng giáo viên hoặc phòng học" }
```

### Danh sách lớp trả kèm lịch

```json
[
  {
    "id": 6,
    "ma_lop": "FR1-01-2027",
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
| `/client/*` | ✅ (xem theo `hoc_vien_id`) | ❌ | ✅ | ✅ |
| `/phieu-thu` | ✅ | ❌ | ❌ | ❌ |
| `/yeu-cau-huy` (duyệt / từ chối) | ✅ | ❌ | ❌ | ❌ |
| `/bao-cao/*` | ✅ | ✅ | ❌ | ❌ |

---

# 5. Thiết kế giao diện

## 5.1. Nguyên tắc thiết kế

- **Nhất quán:** màu chủ đạo teal đậm, thẻ trắng, bo góc 12–16dp.
- **Rõ trạng thái:** mọi màn hình có loading, empty, error; thao tác thành công có Toast/SnackBar.
- **An toàn:** hành động xóa/hủy đều có dialog xác nhận.
- **Tiếng Việt:** nhãn, thông báo lỗi, định dạng tiền `1.000.000 đ`, ngày `dd/MM/yyyy`.
- **Tiếp cận:** chữ tối thiểu 13sp, vùng chạm 48dp, màu có độ tương phản.

## 5.2. Android Admin

Ứng dụng có 21 màn hình, 13 adapter RecyclerView. Ảnh chụp thật từ emulator:

### Đăng nhập

![Đăng nhập Admin](assets/admin-login.png)

Màn hình giới thiệu vai trò ADMIN/GIÁO VIÊN, hiển thị 2 tài khoản demo để thuận tiện chấm bài.

### Dashboard

![Dashboard Admin](assets/admin-dashboard.png)

Hiển thị 4 chỉ số (học viên, giáo viên, khóa học, lớp), doanh thu, biểu đồ cột doanh thu theo khóa, tỷ lệ chuyên cần, **khối “Giao dịch gần đây”** (5 phiếu thu mới nhất kèm học viên, mã lớp, số tiền, hình thức), thao tác nhanh và **nút “Yêu cầu hủy đăng ký (N chờ duyệt)”** tự cập nhật khi quay lại từ màn duyệt/học phí. Dữ liệu lấy từ `/dashboard`, `/bao-cao/doanh-thu`, `/phieu-thu`, `/yeu-cau-huy?trang_thai=cho_duyet`.

Khối **“Nội dung & hỗ trợ”** (bổ sung 26/12): ADMIN thấy đủ 5 nút **Thông báo lớp**, **Tài liệu**, **Bài tập & chấm bài**, **Tin tức**, **Hỗ trợ học viên (N mới)** — số N là các yêu cầu hỗ trợ trạng thái `Moi` lấy từ `/ho-tro?trang_thai=moi`, tự ẩn khi đã xử lý xong; GIÁO VIÊN chỉ thấy Thông báo lớp / Tài liệu / Bài tập & chấm bài (ẩn Tin tức, Hỗ trợ, Học phí, Yêu cầu hủy đăng ký, Khóa học, Giáo viên).

### Danh sách lớp

| Mặc định – 6 khối ngôn ngữ thu gọn | Chạm khối Tiếng Anh – mở 4 lớp xếp theo mã |
|---|---|
| ![Danh sách lớp chia 6 khối ngôn ngữ](assets/admin-class-groups.png) | ![Mở khối Tiếng Anh](assets/admin-class-list.png) |

**Danh sách lớp chia khối ngôn ngữ (bổ sung 26/12):** màn hình Lớp học gom lớp thành 6 khối **Tiếng Anh, Tiếng Trung, Tiếng Nhật, Tiếng Hàn, Tiếng Pháp, Tin học** (mỗi khối có chấm màu nhận diện + số lớp + mũi tên mở/thu gọn), **mặc định thu gọn** để không bị một cụm thẻ dài rối mắt; **chạm vào khối để xem/thu danh sách lớp** bên trong (lớp xếp theo mã lớp). Ô tìm kiếm không dấu (vd gõ `fr1` hay `tieng phap`) tự lọc và mở đúng khối có kết quả; các ô chọn lớp ở Điểm danh/Nhập điểm cũng xếp theo thứ tự khối ngôn ngữ.

Mỗi thẻ lớp hiển thị mã lớp theo quy ước mới (vd `ENG1-04-2026`, `CN1-01-2026`), khóa, giáo viên, phòng, sĩ số và **lịch ngay trên thẻ** (ví dụ "T4 18:00-19:30 • T7 08:00-09:30"), giúp quản trị viên không phải mở chi tiết. Form thêm/sửa lớp gợi ý mã kế tiếp theo khóa học + năm khai giảng (vd `ENG1-05-2026`) và kiểm tra định dạng/tiền tố/năm trước khi lưu.

### Chi tiết lớp

| Chi tiết lớp | Lớp sắp khai giảng – nút Nhập điểm khóa “Chưa mở” |
|---|---|
| ![Chi tiết lớp](assets/admin-class-detail.png) | ![Chi tiết lớp sắp khai giảng](assets/admin-class-detail-locked.png) |

Có nút điểm danh, nhập điểm, xem học viên; hiển thị lịch, sĩ số, trạng thái. Với lớp `SAP_KHAI_GIANG` hoặc `HUY`, nút Nhập điểm bị khóa, đổi nhãn thành **“Chưa mở”** để ngăn mở màn nhập điểm khi lớp chưa thể có điểm.

### Điểm danh

![Điểm danh](assets/admin-attendance.png)

Bốn trạng thái dạng chip: Có mặt, Đi muộn, Vắng có phép, Vắng không phép. Lưu một lần cho cả lớp qua `POST /diem-danh`. Học viên thuộc lớp đã khai giảng nhưng **chưa hoàn tất học phí** bị khóa dòng điểm danh: tên tô đỏ kèm ghi chú “Chưa hoàn tất học phí – chưa đủ điều kiện điểm danh”, ô trạng thái mờ không chọn được; nút “Tất cả có mặt” và “Lưu điểm danh” tự bỏ qua các học viên này, server cũng trả 409 nếu cố lưu. ADMIN thu đủ học phí ở màn Học phí là dòng điểm danh tự mở khóa.

![Điểm danh khóa học viên chưa đóng học phí](assets/admin-attendance-locked.png)

### Nhập điểm

| Danh sách alphabetic + ô tìm học viên | Tìm kiếm không dấu (`kiet` → Cấn Đăng Kiệt) |
|---|---|
| ![Nhập điểm](assets/admin-grade-entry.png) | ![Tìm học viên không dấu](assets/admin-grade-search.png) |

| Chọn lớp – chỉ lớp đang học/đã kết thúc | Chưa qua buổi 10 + 3 ngày – chưa đến thời điểm |
|---|---|
| ![Chọn lớp nhập điểm](assets/admin-grade-class-options.png) | ![Chưa đến thời điểm nhập điểm](assets/admin-grade-timing-locked.png) |

![Học viên chưa hoàn tất học phí – ô điểm bị khóa “Chưa ĐK”](assets/admin-grade-tuition-locked.png)

**Quy tắc thời điểm & tìm học viên (bổ sung 26/12):** ô “Chọn lớp học” **chỉ gồm lớp đang học / đã kết thúc** (lớp sắp khai giảng hoặc đã hủy không thể nhập điểm; nút Nhập điểm ở Chi tiết lớp đổi thành “Chưa mở” và bị khóa), mặc định mở lớp đang học lâu nhất. Lớp đang học chưa qua **buổi 10 + 3 ngày** sẽ thấy thông báo chưa đến thời điểm nhập kèm ngày mở dự kiến; Chuyên cần/Giữa kỳ chỉ mở sau mốc này, **Cuối kỳ chỉ mở khi lớp kết thúc** (server cũng chặn 409). Danh sách học viên xếp **alphabetic tiếng Việt**, có ô **tìm học viên theo tên** (gõ không dấu vẫn tìm được, vd `kiet` → “Cấn Đăng Kiệt”); lọc chỉ ẩn dòng chứ không làm mất điểm đang nhập và vẫn lưu/công bố cho toàn bộ học viên.

Chọn đầu điểm, hiển thị hệ số, nhập điểm 0–10 (để trống = chưa nhập; điểm 0 hợp lệ), lưu và công bố. Điểm Cuối kỳ chỉ nhập sau khi lớp kết thúc; điểm đã công bố giáo viên không sửa được. Khi ADMIN sửa điểm đã công bố có hộp thoại xác nhận “Điểm mới sẽ hiển thị ngay cho học viên”; thông báo lưu rõ ràng (“Đã lưu điểm cho 13 học viên, còn 2 học viên chưa nhập điểm”). Khi công bố điểm mới, hệ thống tự tạo thông báo lớp “Đã công bố điểm …” cho học viên. Học viên chưa hoàn tất học phí ở lớp đã khai giảng hiện tên kèm “(chưa hoàn tất học phí)”, ô điểm bị khóa (nhãn “Chưa ĐK”) và thông tin lớp báo rõ số học viên chưa đủ điều kiện nhập điểm; server trả 409 nếu cố lưu điểm cho họ.

### Học phí

![Học phí](assets/admin-tuition.png)

Danh sách công nợ (chỉ gồm ghi danh chưa thu đủ) có **bộ lọc Tất cả / Quá hạn / Chưa quá hạn**, tổng còn nợ theo bộ lọc; chạm dòng để mở dialog thu tiền: hiển thị học phí, đã thu, còn nợ, lịch sử phiếu thu; cho thu một phần hoặc đủ 100%, chặn vượt công nợ. Sau khi thu, app học viên chuyển “Đã hoàn tất học phí”. Chi tiết học viên có thêm **lịch sử đóng tiền theo từng học viên** (mã lớp, thời điểm, số tiền, hình thức, người thu). Tiền hiển thị dạng đồng, không số lẻ.

**Quy ước “đóng học phí rồi mới được học” (bổ sung 26/12):** khoản nợ của lớp đã tới ngày khai giảng được gắn nhãn đỏ **“Chưa đủ điều kiện học”** (thay cho nhãn “Quá hạn”), dòng phụ ghi “Lớp đã bắt đầu”, tiêu đề màn hình đếm “N chưa đủ điều kiện học”; mở dialog thu tiền hiện cảnh báo học viên chưa được điểm danh, nhập điểm, xem tài liệu, nộp bài cho tới khi hoàn tất. Khi ADMIN thu đủ (mặc định điền sẵn toàn bộ số còn nợ — một chạm “Thu tiền”), ứng dụng báo “Đã hoàn tất học phí — học viên được mở khóa học” và mọi thao tác của học viên được mở lại ngay. Các khoản nợ của lớp **chưa khai giảng** vẫn chỉ hiện bình thường (chưa khóa) để nhắc đóng trước ngày khai giảng.

| Học phí – khoản nợ lớp đã bắt đầu | Thu tiền – cảnh báo chưa đủ điều kiện |
|---|---|
| ![Học phí gắn nhãn chưa đủ điều kiện học](assets/admin-tuition-locked.png) | ![Dialog thu học phí cảnh báo chưa đủ điều kiện học](assets/admin-payment-locked.png) |

### Yêu cầu hủy đăng ký

Màn hình duyệt yêu cầu hủy của học viên: chip lọc Tất cả / Chờ duyệt / Đã duyệt / Từ chối; mỗi thẻ hiển thị học viên, mã lớp, khóa, khai giảng, học phí – đã thu, **lý do hủy**, thời điểm gửi. Nút “Duyệt hủy” mở dialog xác nhận nêu rõ số tiền hoàn (100% phiếu thu nếu trước khai giảng) và cho nhập phản hồi; nút “Từ chối” lưu phản hồi và giữ nguyên ghi danh. Danh sách tự tải lại sau mỗi thao tác.

### Quản trị nội dung lớp (bổ sung 26/12)

Năm nhóm chức năng mới giúp ADMIN (và GIÁO VIÊN với lớp mình dạy) phủ kín các nội dung học viên đang dùng trên ứng dụng Client. Tất cả màn hình dùng chung `ContentAdapter` + layout thẻ `item_content.xml`, có ô tìm kiếm, trạng thái loading/empty/error, kéo để làm mới, nút nổi thêm mới và hộp thoại xác nhận trước khi xóa:

- **Thông báo lớp (`NoticeManageActivity`)**: danh sách thông báo kèm mã lớp, khóa học, thời điểm đăng và số học viên đã đọc; chip **“Lọc lớp: …”** (chọn lớp trong hộp thoại) lọc phía server; chạm để xem chi tiết và xóa (có xác nhận), giữ lâu để xóa nhanh. Hộp thoại đăng thông báo chọn lớp (chỉ lớp chưa hủy, GIÁO VIÊN chỉ lớp mình dạy), tiêu đề 3–200 ký tự, nội dung 5–1000 ký tự (đếm ký tự trực tiếp), lỗi kiểm tra hiện ngay dưới ô nhập, lỗi từ server (vd lớp đã hủy) hiện trong hộp thoại. `POST /thong-bao` gán `DangLuc` theo giờ VN; học viên lớp nhận thông báo ngay trên app.
- **Hỗ trợ học viên (`SupportRequestsActivity` — chỉ ADMIN)**: chip lọc Tất cả / Mới / Đang xử lý / Đã xử lý; thẻ hiển thị người gửi (kèm tên đăng nhập, vai trò), loại yêu cầu, thời điểm gửi/cập nhật, nội dung và màu trạng thái. Chạm thẻ mở hộp thoại phản hồi: xem toàn bộ yêu cầu + phản hồi hiện có, nhập phản hồi (≤ 2000 ký tự) và chọn **“Hoàn tất & gửi”** (`DaXuLy` — bắt buộc phản hồi) hoặc **“Đang xử lý”** (`DangXuLy` — phản hồi tạm). `PATCH /ho-tro/:id/xu-ly` cập nhật `NgayCapNhat`; học viên thấy phản hồi và trạng thái mới ở mục Hỗ trợ trên app Client.
- **Tài liệu lớp (`MaterialManageActivity`)**: chip lọc lớp + tìm kiếm theo tiêu đề/mô tả/mã lớp; nhãn loại tài liệu có màu riêng (PDF, Bài đọc, Video, Bài tập, Khác). Chạm để xem chi tiết (link trong đường dẫn bấm mở được), nút **Sửa** / **Xóa**; hộp thoại thêm/sửa gồm lớp, tiêu đề (≤ 200), loại, dung lượng (≤ 30), đường dẫn (≤ 500, không khoảng trắng), mô tả (≤ 500). Form sửa ẩn chọn lớp để không chuyển tài liệu sang lớp khác.
- **Bài tập & chấm bài (`AssignmentManageActivity`, `AssignmentGradingActivity`)**: danh sách bài tập kèm nhãn trạng thái (Đang mở / Quá hạn / Đã đóng), hạn nộp, điểm tối đa, số học viên/bài nộp/đã chấm. Chạm thẻ mở màn **Chấm bài**: thông tin bài tập + danh sách toàn bộ học viên của lớp (kể cả chưa nộp — nhãn “Chưa nộp”), bài làm, điểm, nhận xét; nút **Chấm điểm / Sửa điểm** mở hộp thoại nhập điểm bắt buộc 0..10 và không vượt điểm tối đa, nhận xét ≤ 500 ký tự; sửa điểm đã chấm có hộp thoại xác nhận thứ hai (“Học viên sẽ thấy điểm và nhận xét mới ngay”). Giữ lâu thẻ bài tập để **Sửa** (form điền sẵn hạn nộp/điểm tối đa/trạng thái, validate hạn nộp `yyyy-MM-dd HH:mm` và điểm tối đa (0; 10]) hoặc **Xóa** (bài đã có bài nộp server trả 409, app báo rõ lý do và tải lại danh sách).
- **Tin tức (`NewsManageActivity` — chỉ ADMIN)**: tìm kiếm theo tiêu đề/tóm tắt/danh mục; thẻ có nhãn “Đã ghim” (màu vàng) hoặc danh mục; chạm để xem toàn bộ nội dung + Sửa/Xóa; hộp thoại đăng tin gồm tiêu đề (3–250), danh mục (≤ 50, mặc định “Tin tức”), checkbox **Ghim lên đầu**, tóm tắt (≤ 500), nội dung (10–20000 ký tự), lỗi kiểm tra hiện ngay dưới ô. `NgayDang` do server gán khi đăng.

Các thao tác ghi đều khóa nút trong lúc gọi API (tránh gửi trùng), xử lý 401 đưa về màn đăng nhập, lỗi mạng hiện thông báo thân thiện. `QuanLyApp` xử lý window insets cho `MaterialToolbar` trên Android 15–17 (targetSdk 37): cộng phần thanh trạng thái vào chiều cao + padding trên của toolbar để tiêu đề, nút quay lại và menu không bị che, vẫn bấm được.

Ảnh chụp thật từ emulator Pixel 7 (Android 17):

| Thông báo lớp | Hỗ trợ học viên |
|---|---|
| ![Thông báo lớp](assets/admin-notice-manage.png) | ![Hỗ trợ học viên](assets/admin-support.png) |

| Tài liệu lớp | Chấm bài tập |
|---|---|
| ![Tài liệu lớp](assets/admin-material.png) | ![Chấm bài tập](assets/admin-grading.png) |

![Tin tức](assets/admin-news.png)

*Hình 5.2 – Các màn hình quản trị nội dung lớp bổ sung ngày 26/12 (toolbar dưới thanh trạng thái, chip “Lọc lớp”, nhãn trạng thái và hộp thoại kiểm tra dữ liệu).*

### Báo cáo

![Báo cáo](assets/admin-report.png)

Doanh thu, biểu đồ theo khóa, chuyên cần, điểm trung bình theo giáo viên (ảnh chụp minh họa trước khi đổi giao diện teal và rebuild seed: 518.300.000đ, chuyên cần 79,2%; trên seed rebuild 26/12: doanh thu 752.700.000đ, chuyên cần 90,81%, 247 phiếu thu).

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
| Trang chủ | Lớp đang học, chuyên cần, công nợ, thông báo; thẻ lớp dùng chip mã lớp có màu theo ngôn ngữ | `ListView.builder`, banner ảnh URL |
| Lịch học | Giao diện mới: hero gradient + thống kê, chuyển chế độ **Danh sách / Tuần / Tháng**, điều hướng kỳ, bộ lọc lớp + thời gian, thẻ buổi học có thanh nhấn trạng thái, chip mã lớp theo ngôn ngữ | `CustomScroll`/`ListView`, `LayoutBuilder`, state theo chế độ |
| Chuyên cần | Tỷ lệ theo từng lớp, cảnh báo vắng > 20%; hiển thị **kế hoạch / đã học / còn lại**, lớp chưa học hiện “Chưa có buổi học” (không hiện 0%), chi tiết từng buổi (ngày, trạng thái, ghi chú lý do) | `ProgressIndicator`, bottom sheet chi tiết buổi |
| Điểm | Điểm đã công bố theo lớp, chip “Đã công bố X/Y đầu điểm”, tổng kết chỉ khi lớp kết thúc; thông báo khi trung tâm công bố điểm | `ListView.builder` |
| Học phí | Công nợ (kèm chip **Quá hạn thanh toán** hoặc **Chưa đủ điều kiện học** + banner giải thích khi lớp đã bắt đầu mà còn nợ), nhãn “Chưa thanh toán học phí” / “Đã thanh toán N%” / “Đã hoàn tất học phí”, lịch sử phiếu thu chi tiết (mã lớp, khóa, thời điểm, số tiền, hình thức, người thu) | `ListView.builder` |
| Thông báo | Chuông badge chưa đọc + **khối “Thông báo mới” trên Tổng quan**, lọc Tất cả/Chưa đọc/Đã đọc, chip Mới/Đã đọc, đánh dấu đã đọc | `ListView.builder` |
| **Đăng ký học phần** | 2 tab: “Đăng ký lớp mới” (lớp chưa khai giảng; hiện chip **Trùng lịch học** + khóa nút nếu trùng lịch với lớp đang học/bảo lưu) và “Lớp đã đăng ký” (trạng thái học phí, trạng thái yêu cầu hủy, lịch sử đã duyệt). Nút hủy chỉ nằm trong đây: bắt buộc nhập lý do, gửi yêu cầu chờ ADMIN duyệt | `POST /client/dang-ky`, `POST /client/dang-ky/:id/yeu-cau-huy`, `GET /client/yeu-cau-huy` |
| Khóa học & lớp của tôi | Danh sách khóa học, lớp đang học kèm panel gửi yêu cầu hủy (cùng quy trình duyệt) | `TabBar`, `CustomScrollView` |
| Tài liệu / Bài tập / Tin tức / Hỗ trợ | LMS theo lớp, nộp bài, tin tức, gửi yêu cầu hỗ trợ; lớp đã khai giảng nhưng chưa hoàn tất học phí bị **tạm ẩn tài liệu & bài tập** kèm banner hướng dẫn hoàn tất học phí | `ListView.builder`, `Form` |

**Kỹ thuật đáp ứng yêu cầu:**

- Mã lớp mới (`ENG1-04-2026`, `CN1-01-2026`…) được hiển thị bằng `ClassCodeChip` có chấm màu theo ngôn ngữ (ENG teal, CN đỏ dịu, JP hồng mận, KR chàm, FR xanh dương, IT nâu vàng); đầu trang Tổng quan/Lịch học và thẻ chức năng được trang trí tiết chế (vòng tròn mờ, mũi tên mở, viền màu nhạt), không lạm dụng gradient.
- Nút hủy đã được bỏ khỏi thẻ lớp ở Tổng quan và Chi tiết lớp; mọi thao tác hủy đi qua **Đăng ký học phần** hoặc tab “Lớp của tôi” của Khóa học, mở dialog nhập lý do (bắt buộc, tối đa 500 ký tự) và hiển thị trạng thái `Chờ duyệt` / `Bị từ chối kèm phản hồi` / lịch sử đã duyệt.
- Học phí chỉ chuyển “Đã hoàn tất học phí” khi API trả `da_dong_du = true` (tức ADMIN đã lập phiếu thu đủ); trước đó luôn là “Chưa thanh toán học phí” hoặc “Đã thanh toán N%”.
- **Quy ước “đóng học phí rồi mới được học” trên app học viên:** khi lớp đã tới ngày khai giảng mà học phí chưa đủ (`bi_khoa_hoc_phi = true`), Tổng quan hiện banner đỏ cảnh báo, thẻ lớp đổi chip “Chưa đủ ĐK học” (màu đỏ), Học phí có chip “Chưa đủ điều kiện học” + banner, Chuyên cần có banner nhắc, Tài liệu/Bài tập hiển thị banner “đang tạm ẩn” và không liệt kê nội dung lớp đó, Chi tiết lớp hiện trạng thái “Chưa đủ điều kiện học” + 2 tab Bài tập/Tài liệu thông báo cần hoàn tất học phí (vẫn xem được lịch học, thông báo lớp và công nợ). Khi trung tâm thu đủ, mở lại app/kéo làm mới là mọi nội dung hiện lại bình thường. Trước ngày khai giảng, lớp chưa bị khóa (chỉ nhắc đóng).

| Chi tiết lớp – chưa đủ điều kiện học | Học phí – chưa đủ điều kiện học | Tài liệu bị tạm ẩn | Sau khi thu đủ |
|---|---|---|---|
| ![Chi tiết lớp chưa đủ điều kiện học](assets/client-class-detail-locked.png) | ![Học phí chưa đủ điều kiện học](assets/client-tuition-locked.png) | ![Tài liệu tạm ẩn](assets/client-materials-locked.png) | ![Tài liệu mở lại sau khi thu đủ](assets/client-materials-unlocked.png) |
- Ảnh banner dùng `Image.network` với `loadingBuilder` và `errorBuilder`.
- Kiểm tra `mounted` trước `setState` sau mỗi `await`.
- `flutter analyze` sạch (0 issue), `flutter test` đạt.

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
                                             │ 23 bảng, FK, trigger│
                                             └─────────────────────┘
```

## 6.2. Cấu trúc thư mục

```text
QuanLyTrungTamNgoaiNgu/
├─ trung_tam_ngoai_ngu_backend/
│  ├─ src/
│  │  ├─ config/db.js          # pg hoặc PGlite
│  │  ├─ middleware/auth.js    # JWT, phân quyền
│  │  ├─ routes/               # 22 nhóm route (119 endpoint)
│  │  └─ server.js             # Express, static web
│  ├─ scripts/                 # migrate, check-seed, check-schedule, bộ test API
│  ├─ schema.sql
│  ├─ seed.sql
│  └─ api.md
├─ admin-android/              # Java + XML
├─ client-flutter/             # Flutter
├─ database/                   # Script CSDL (23 bảng, 10 function, 3 trigger)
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

- Nếu `USE_PGLITE=true`: dùng PGlite (PostgreSQL WASM) chạy trong Node. Khi chạy local, tự nạp `schema.sql` + `seed.sql`, tạo 4 tài khoản demo. Khi chạy trên Render, mở thư mục dữ liệu đóng gói sẵn (`pglite-data`) để tiết kiệm RAM.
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
flutter build apk --release
```

| Sản phẩm | Dung lượng | Chữ ký |
|---|---:|---|
| `saola-admin-release.apk` | 5,52 MB | V2, keystore `saola-release.jks` |
| `saola-client-release.apk` | 55,18 MB | V2, keystore `saola-client-release.jks` |

APK nằm trong `docs/dist/`. Mật khẩu keystore chỉ dùng nội bộ, không commit file `.jks`.

## 6.8. Triển khai Internet

**Link demo hiện tại:**

| Mục | URL |
|---|---|
| Web + API | `https://saola-trung-tam-ngoai-ngu.onrender.com` |
| Health | `https://saola-trung-tam-ngoai-ngu.onrender.com/health` |

Dịch vụ chạy trên **Render** (region Singapore, gói Free) với **PGlite** - PostgreSQL chạy trong Node, mở thư mục dữ liệu đóng gói sẵn (`pglite-data.tar.gz` giải nén lúc build) để giữ RAM dưới 512 MB của gói Free. Link cố định, không phụ thuộc máy cá nhân; gói Free ngủ sau khoảng 15 phút không truy cập nên lần mở đầu có thể chậm 30-60 giây. Quy trình ở `docs/HUONG_DAN_DEPLOY.md`.

**Cấu hình Render:**

```yaml
services:
  - type: web
    name: saola-trung-tam-ngoai-ngu
    runtime: node
    plan: free
    region: singapore
    rootDir: trung_tam_ngoai_ngu_backend
    buildCommand: npm ci --omit=dev && tar -xzf pglite-data.tar.gz && chmod -R u+w pglite-data
    startCommand: npm start
    healthCheckPath: /health
    autoDeploy: true
    envVars:
      - key: NODE_ENV
        value: production
      - key: NODE_VERSION
        value: 20.19.5
      - key: USE_PGLITE
        value: "true"
      - key: PGLITE_DATA_DIR
        value: ./pglite-data
      - key: PGLITE_SKIP_INIT
        value: "true"
      - key: JWT_SECRET
        generateValue: true
      - key: JWT_EXPIRES_IN
        value: 8h
```

---

# 7. Kiểm thử

## 7.1. Phương pháp và môi trường

- **API:** script Node gọi HTTP thật tới backend, không mock. Mỗi case kiểm tra mã HTTP và dữ liệu trả về (bộ client 284 kiểm tra, bộ admin 130 kiểm tra, bộ `scripts/test-25-cases.js` 44 test, bộ `scripts/test-admin-content.js` 49 kiểm tra quản trị nội dung lớp, bộ `scripts/test-tuition-gate.js` 38 kiểm tra quy ước học phí, bộ `scripts/test-grade-rules.js` 9 kiểm tra quy tắc thời điểm nhập điểm).
- **Giao diện:** thao tác thủ công trên emulator Pixel 7 (Android 17 / API 37) cho Android Admin + Flutter Client và Flutter Web, chụp ảnh từng màn hình.
- **CSDL:** PGlite nạp từ chính `schema.sql` và `seed.sql` dùng cho Supabase, nên câu SQL và ràng buộc được kiểm chứng thật; kèm `npm run check-seed` và `npm run check-schedule`.
- **Thời điểm:** 25–26/12/2026.

## 7.2. Kết quả tổng hợp

| Hạng mục | Số case | Pass | Fail |
|---|---:|---:|---:|
| API tự động – client (luồng học viên/phụ huynh) | 284 | 284 | 0 |
| API tự động – admin (lớp, mã lớp, thù lao, học phí, hủy đăng ký) | 130 | 130 | 0 |
| Test case tổng hợp `scripts/test-25-cases.js` | 44 | 44 | 0 |
| Kiểm tra dữ liệu mẫu (`check-seed`, `check-schedule`) | 2 bộ | 2 | 0 |
| Giao diện thủ công trên emulator (19 mục đầu + 5 mục mới) | 24 | 24 | 0 |
| Kiểm tra tính năng mới 26/12 (chuyên cần, lớp còn chỗ, lịch sử thu, công bố điểm + thông báo) | 10 | 10 | 0 |
| Kiểm tra ràng buộc trùng lịch học viên 26/12 (client, admin, sửa lịch lớp, trigger + seed) | 11 | 11 | 0 |
| Kiểm tra API quản trị nội dung lớp 26/12 (`scripts/test-admin-content.js`: thông báo, hỗ trợ, tài liệu, bài tập + chấm bài, tin tức) | 49 | 49 | 0 |
| Giao diện thủ công đợt bổ sung Admin 26/12 (UI25–UI33: thông báo, hỗ trợ, tài liệu, bài tập + chấm bài, tin tức, phân quyền giáo viên, toolbar Android 17) | 9 | 9 | 0 |
| Kiểm tra quy ước học phí trước khai giảng 26/12 (`scripts/test-tuition-gate.js`: ẩn tài liệu/bài tập, chặn điểm danh/nhập điểm/nộp bài, thu đủ mở khóa) | 38 | 38 | 0 |
| Giao diện thủ công đợt bổ sung học phí 26/12 (UI34–UI39: khóa học viên chưa đóng phí trên Admin Học phí/Điểm danh/Nhập điểm và Flutter; thu đủ mở khóa) | 6 | 6 | 0 |
| Kiểm tra quy tắc thời điểm nhập điểm 26/12 (`scripts/test-grade-rules.js`: lớp sắp khai giảng/đã hủy, Chuyên cần/Giữa kỳ sau buổi 10 + 3 ngày, Cuối kỳ khi kết thúc) | 9 | 9 | 0 |
| Giao diện thủ công đợt bổ sung nhập điểm & khối lớp 26/12 (UI40–UI44: chia khối ngôn ngữ, khóa nút nhập điểm, lọc lớp, tìm học viên không dấu, sửa điểm đã công bố) | 5 | 5 | 0 |
| **Tổng** | **621** | **621** | **0** |

> Ghi chú: hai bộ kiểm tra API client (284) và admin (130) được chạy ngày 25/12/2026 trên seed neo ngày 25/12; các bộ còn lại (44 test `test-25-cases.js`, 49 kiểm tra `test-admin-content.js`, 38 kiểm tra `test-tuition-gate.js`, 9 kiểm tra `test-grade-rules.js`, `check-seed`, `check-schedule`, kiểm tra tính năng mới, trùng lịch, kiểm thử giao diện) được chạy lại ngày 26/12/2026 trên seed rebuild ngày 26/12/2026 (các bộ `test-admin-content.js`, `test-tuition-gate.js`, `test-grade-rules.js` chạy trên bản sao PGlite tạm của seed này).

## 7.3. Test case tiêu biểu

| # | Mã | Nội dung kiểm thử | Kỳ vọng | Kết quả thực tế | KQ |
|---:|---|---|---|---|---|
| 1 | TC01 | `GET /health` | 200, `ok` | 200, `ok` | ✅ |
| 2 | TC02 | Đăng nhập ADMIN | 200, `ADMIN` | 200, `ADMIN` | ✅ |
| 3 | TC03 | Đăng nhập GIÁO VIÊN | 200, `GIAO_VIEN` | 200, `GIAO_VIEN` | ✅ |
| 4 | TC04 | Đăng nhập HỌC VIÊN | 200, `HOC_VIEN` | 200, `HOC_VIEN` | ✅ |
| 5 | TC05 | Đăng nhập PHỤ HUYNH | 200, `PHU_HUYNH` | 200, `PHU_HUYNH` | ✅ |
| 6 | TC06 | Sai mật khẩu | 401 | 401 | ✅ |
| 7 | TC07 | HV gọi API quản trị | 403 | 403 | ✅ |
| 8 | TC08 | GV xem HV lớp mình | 200, đúng phạm vi | 200, 13 HV | ✅ |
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
| 25 | TC42 | Hủy trực tiếp trả 409 — bắt buộc gửi yêu cầu kèm lý do | 409 | 409, hướng dẫn vào Đăng ký học phần | ✅ |
| 26 | TC45 | Mã lớp sai định dạng / sai ngôn ngữ / sai bậc / sai năm / ngày sai định dạng | 400 | 400 kèm ví dụ đúng | ✅ |
| 27 | TC46 | Gửi yêu cầu hủy thiếu lý do (400); gửi trùng khi đang chờ duyệt (409) | 400 / 409 | 400 / 409 | ✅ |
| 28 | TC47 | ADMIN duyệt yêu cầu hủy lớp trước khai giảng | 200, hoàn 100% phiếu thu, xóa ghi danh | 200, hoàn 3.000.000đ, xóa ghi danh | ✅ |
| 29 | TC48 | Đăng ký lớp mới không tạo phiếu thu; ADMIN thu đủ mới hoàn tất học phí | `da_dong_du` false → true | Đúng trên API + app | ✅ |

### 7.3.1. Quy tắc thời điểm nhập điểm – `scripts/test-grade-rules.js` (9/9)

Chạy ngày 26/12/2026 trên bản sao PGlite tạm của seed rebuild lần 2, chọn lớp mẫu theo ngày chạy Việt Nam: `IT1-02-2027` (`SAP_KHAI_GIANG`), `IT1-04-2026` (`DANG_HOC` chưa qua buổi 10 + 3 ngày), `CN1-02-2026` (`DANG_HOC` đã qua mốc), `ENG1-01-2026` (`DA_KET_THUC`).

| # | Nội dung kiểm thử | Kỳ vọng | Kết quả thực tế | KQ |
|---:|---|---|---|---|
| 1 | Tìm đủ 4 lớp mẫu theo trạng thái/thời điểm | Đủ 4 lớp | Đủ 4 lớp | ✅ |
| 2 | Lớp sắp khai giảng: `POST /diem` Chuyên cần | 409 kèm “chưa khai giảng” | 409 | ✅ |
| 3 | Lớp sắp khai giảng: `PATCH /diem/cong-bo` | 409 kèm “chưa khai giảng” | 409 | ✅ |
| 4 | Lớp đang học chưa qua buổi 10 + 3 ngày: `POST /diem` Chuyên cần | 409 | 409 | ✅ |
| 5 | Lớp đang học chưa qua buổi 10 + 3 ngày: `POST /diem` Giữa kỳ | 409 | 409 | ✅ |
| 6 | Lớp đang học chưa qua buổi 10 + 3 ngày: `POST /diem` Cuối kỳ | 409 | 409 | ✅ |
| 7 | Lớp đang học đã qua buổi 10 + 3 ngày: `POST /diem` Chuyên cần | 201 | 201 | ✅ |
| 8 | Lớp đang học chưa kết thúc: `POST /diem` Cuối kỳ | 409 kèm “chưa kết thúc” | 409 | ✅ |
| 9 | Lớp đã kết thúc: `POST /diem` Cuối kỳ | 201 | 201 | ✅ |

## 7.4. Lỗi phát hiện và sửa

| # | Lỗi | Nguyên nhân | Cách sửa |
|---|---|---|---|
| 1 | Danh sách lớp báo "Chưa xếp lịch" | API list thiếu `LichLop` | Thêm `json_agg` vào `CLASS_SELECT` |
| 2 | Xóa lớp vừa tạo trả 409 | FK `LichLop` chặn | Transaction xóa lịch trước, rollback nếu còn dữ liệu con |
| 3 | PGlite không trả `err.code` | Adapter khác `pg` | Fallback nhận diện SQLSTATE qua message |
| 4 | Đăng ký trùng lớp | Thiếu pre-check | Thêm kiểm tra `GhiDanh` trước khi insert |
| 5 | Flutter test import sai | Đổi package | Sửa import sang `saola_quan_ly_trung_tam_client` |
| 6 | Học phí hiện “đã thu/đóng đủ” ngay khi vừa đăng ký | `POST /client/dang-ky` tự tạo phiếu thu 100% | Bỏ tự tạo phiếu thu; chỉ `POST /phieu-thu` của ADMIN mới ghi nhận; client hiển thị “Chưa thanh toán học phí” đến khi đủ 100% |
| 7 | Mã lớp khó nhận biết ngôn ngữ/bậc | Mã cũ dạng `ANH1-01`, `L05` | Quy ước `ENG1-01-2026`…; validate backend + CHECK `CK_LopHoc_MaLop`; form Admin tự gợi ý mã kế tiếp; migration chuyển đổi mã cũ |
| 8 | Nút hủy đăng ký nằm ngoài Đăng ký học phần, hủy ngay không cần duyệt | Thiếu quy trình duyệt và lý do | Bỏ nút hủy ở Tổng quan/Chi tiết lớp; đưa vào **Đăng ký học phần** và tab “Lớp của tôi”; bắt buộc lý do; lưu `YeuCauHuyDangKy`; ADMIN duyệt/từ chối, hoàn phí nếu trước khai giảng |
| 9 | Admin không thấy yêu cầu hủy / số liệu cũ sau khi duyệt | Chưa có màn hình và chưa refresh | Thêm `CancelRequestsActivity` + adapter + layout, API Retrofit `yeu-cau-huy`; Dashboard tự tải lại khi quay về |
| 10 | Admin Android không kết nối được máy chủ nội bộ trên Android 17 (10.0.2.2:3000 / IP LAN bị timeout) | targetSdk 37 bị Local Network Protection chặn khi thiếu quyền `ACCESS_LOCAL_NETWORK` | Khai báo quyền trong Manifest + xin quyền runtime khi địa chỉ máy chủ là mạng nội bộ (`LocalNetworkPermission`); server Internet (Render) không bị ảnh hưởng |
| 11 | Chuyên cần lớp chưa học vẫn hiện 0% đỏ, không rõ còn bao nhiêu buổi | Chỉ đếm buổi đã điểm danh, không có tổng kế hoạch | API trả thêm `tong_buoi_ke_hoach`, `so_buoi_da_hoc`, `so_buoi_con_lai`; UI hiện “Chưa có buổi học”, dòng Kế hoạch/Đã học/Còn lại |
| 12 | Công bố điểm không báo cho học viên; dễ nhầm điểm lớp chưa kết thúc | Chưa tạo thông báo lớp, thiếu nhãn trạng thái | `PATCH /diem/cong-bo` tự tạo `ThongBaoLop` “Đã công bố điểm …” (chỉ khi có điểm mới); app hiện chip “Đã công bố X/Y đầu điểm” và ghi chú tổng kết |
| 13 | Học phí hiển thị số lẻ; lịch sử thu thiếu thông tin; Admin chưa lọc quá hạn / xem lịch sử theo học viên | Formatter tiền mặc định, thiếu bộ lọc và màn chi tiết | `formatMoney` 0 chữ số lẻ; lịch sử thu thêm người thu + khai giảng; Admin thêm chip Tất cả/Quá hạn/Chưa quá hạn + lịch sử đóng tiền trong Chi tiết học viên + “Giao dịch gần đây” ở Dashboard |
| 14 | Đăng ký lớp thiếu thông tin lớp (số buổi, lịch, chỗ trống, mô tả); có thể bấm lớp đã bắt đầu | `/client/lop-con-cho` thiếu field, UI chỉ chặn DA_KET_THUC/HUY | Bổ sung `si_so_toi_da`, `con_cho`, `mo_ta`, `lich`; thẻ lớp hiện số buổi, lịch, chỗ trống, mô tả; khóa nút khi lớp đã bắt đầu/hết chỗ |
| 15 | Thông báo mới khó thấy; nhập điểm lưu xong báo “X/Y điểm” mơ hồ; sửa điểm đã công bố không xác nhận | Thiếu khối nổi bật trên Tổng quan, câu thông báo ngắn | Thêm khối “Thông báo mới” trên Tổng quan; thông báo lưu điểm rõ ràng; hộp thoại xác nhận khi ADMIN cập nhật điểm đã công bố; CV giáo viên bấm mở được; lỗi trùng lịch hiện dialog rõ ràng |
| 16 | Seed lệch năm trong mã lớp nếu buổi đầu rơi sang năm mới | Mã lớp tạo theo ngày dự kiến trước khi chốt ngày buổi đầu | Bước 9d đồng bộ năm trong `MaLop` theo `KhaiGiang` thực tế |
| 17 | Học viên đăng ký được lớp trùng buổi với lớp đang học | Chưa so khớp `LichLop` khi ghi danh; Admin sửa lịch cũng chưa kiểm tra | Thêm `findEnrollmentConflict` cho `/client/dang-ky` & `/hoc-vien/ghi-danh`, `findClassUpdateConflict` khi sửa lớp, trigger `TriggerKiemTraTrungLichHocVien`, cờ `trung_lich_voi` ở `/client/lop-con-cho`, chip cảnh báo + khóa nút trên app, rule kiểm tra trong `check-seed` |
| 18 | Toolbar Admin bị thanh trạng thái che trên Android 15–17 (targetSdk 37); menu “Lọc lớp” khó bấm | Chưa xử lý window insets khi hệ điều hành bắt buộc edge-to-edge | `QuanLyApp` cộng phần thanh trạng thái vào chiều cao + padding trên của `MaterialToolbar`; chip “Lọc lớp: …” chuyển xuống dưới phần mô tả ở 3 màn hình Thông báo / Tài liệu / Bài tập |
| 19 | Học viên lớp đã khai giảng nhưng chưa hoàn tất học phí vẫn xem tài liệu, nộp bài, được điểm danh/nhập điểm; dữ liệu mẫu còn nợ rải rác ở lớp đang học | Chưa có ràng buộc điều kiện học theo học phí | Thêm `src/utils/tuition.js` + cờ `bi_khoa_hoc_phi`/`du_dieu_kien_hoc` (suy động từ phiếu thu, không đổi schema): chặn điểm danh/nhập điểm/nộp bài (409), ẩn tài liệu/bài tập của lớp bị khóa, vẫn cho xem lịch/thông báo/công nợ; Admin hiển thị nhãn/banner khóa học ở Học phí, Điểm danh, Nhập điểm; Flutter hiển thị banner/chip khóa và ẩn nội dung; thu đủ là mở khóa ngay; seed chuyển công nợ mẫu về lớp `SAP_KHAI_GIANG`, thêm rule `check-seed` |
| 20 | Nhập điểm vẫn mở cho lớp sắp khai giảng (mặc định rơi vào lớp tương lai), Chuyên cần/Giữa kỳ nhập được trước buổi 10 + 3 ngày; danh sách lớp/học viên dài, khó tìm | Admin chưa lọc lớp theo trạng thái/thời điểm, backend chỉ chặn Cuối kỳ; lớp hiển thị một cụm, tên chưa sắp alphabetic và không lọc | `POST/PATCH /diem` chặn lớp `SAP_KHAI_GIANG`/`HUY`, Chuyên cần/Giữa kỳ trước buổi 10 + 3 ngày (409); Admin chỉ chọn lớp đang học/đã kết thúc, khóa nút Nhập điểm ở lớp sắp khai giảng/đã hủy, hiển thị ngày mở từng đầu điểm; Lớp học chia 6 khối ngôn ngữ thu gọn (chạm để mở); tên học viên xếp alphabetic tiếng Việt + ô tìm kiếm không dấu |

## 7.5. Nhận xét

- Các nghiệp vụ khó đều có test: trùng lịch, vượt sĩ số, phân quyền, công nợ, mã lớp, quy trình hủy đăng ký có duyệt, quản trị nội dung lớp, khóa học khi chưa hoàn tất học phí, quy tắc thời điểm nhập điểm.
- Log chạy lại ngày 26/12/2026 của `test-25-cases.js` (44/44), `test-admin-content.js` (49/49), `test-tuition-gate.js` (38/38), `test-grade-rules.js` (9/9), `check-seed` và `check-schedule` được lưu tại `docs/test-results.txt`.
- Đã kiểm thử end-to-end trên emulator: thu học phí → app học viên chuyển “Đã hoàn tất học phí”; gửi yêu cầu hủy kèm lý do → ADMIN duyệt (hoàn 3.000.000đ, xóa ghi danh) / từ chối (lưu phản hồi, giữ ghi danh).
- Chưa có test tải và test UI tự động; đây là hạn chế được ghi ở chương 9.
- Bộ test chạy trên bản sao PGlite tạm (không sửa `pglite-data` gốc); mã lớp test dùng đúng quy ước mới và được dọn/không ảnh hưởng dữ liệu mẫu.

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
| 2 | Thiết kế CSDL | 23 bảng (15 bảng lõi + 8 bảng mở rộng), ERD 15 bảng lõi |
| 3 | Backend lõi, auth, seed | `/health`, đăng nhập |
| 4 | CRUD khóa/lớp/lịch | 20 lớp + lịch |
| 5 | Ghi danh, điểm danh, điểm | Chặn sĩ số, 4 trạng thái |
| 6 | Học phí, báo cáo | Công nợ, 3 báo cáo |
| 7 | Android Admin | 21 màn hình (bổ sung 26/12: thông báo lớp, hỗ trợ, tài liệu, bài tập + chấm bài, tin tức) |
| 8 | Flutter Client | 19 màn hình |
| 9 | Kiểm thử, sửa lỗi | 621 lượt kiểm tra (API tự động, test-25-cases, test-admin-content, test-tuition-gate, test-grade-rules, giao diện thủ công UI01–UI44); check-seed, check-schedule đạt |
| 10 | Báo cáo, APK, deploy, video | PDF, APK, link; bổ sung 25–26/12: quản trị nội dung lớp, khóa học phí, quy tắc thời điểm nhập điểm, chia khối ngôn ngữ/tìm kiếm, 621/621 (video đã có kịch bản, chưa quay) |

## 8.3. GitHub

- Repo: `https://github.com/neewbear/-QuanLyTrungTamNgoaiNgu`
- Nhánh chính: `main`; các nhánh làm việc: `client-flutter`, `database-advanced`.
- Commit được chia theo cụm: CSDL, backend, Android, Flutter, tài liệu.
- Ba thành viên đóng góp (trên `main`, tính đến 26/12/2026 trước đợt bổ sung nhập điểm/khối lớp và cập nhật tài liệu này): Hòa (`hoanguyencong15-ops`) – 40 commit, Tấn (`Huynhtanthanh03`) – 28 commit, Lâm (`neewbear`) – 23 commit; cả 3 đều đạt ≥ 15 commit.
- Ảnh chụp mục Contributors: `docs/assets/github-contributors.png` (chụp ngày 26/12/2026, hiển thị 40 / 28 / 23 commit).

![GitHub Contributors](assets/github-contributors.png)

*Hình 8.1 – Trang Contributors của repo (chụp ngày 26/12/2026; 40 commit Hòa, 28 commit Tấn, 23 commit Lâm).*

## 8.4. Đánh giá tiến độ

- Hoàn thành trước bảo vệ.
- Các hạng mục khó (chống trùng lịch, công nợ, báo cáo) hoàn thành sớm và có test.
- Chậm ở khâu tích hợp giao diện và đóng gói APK do khác phiên bản SDK/Gradle.

---

# 9. Tự đánh giá

## 9.1. Đối chiếu yêu cầu

| Yêu cầu | Minh chứng | Đạt |
|---|---|---|
| Backend Node 20 + Express 4, JWT, bcrypt | `package.json`, `middleware/auth.js` | ✅ |
| Phân quyền server-side | Ma trận quyền, TC07–TC11 | ✅ |
| PostgreSQL, ≥8 bảng, FK thật | 23 bảng (15 bảng lõi + 8 bảng mở rộng), ERD 15 bảng lõi | ✅ |
| Dữ liệu mẫu đúng đề | 6 khóa, 20 lớp, 10 GV, 8 phòng, 250 HV, 400 buổi | ✅ |
| Xếp lịch chặn trùng phòng/GV | TC17, TC18, trigger | ✅ |
| Ghi danh chặn vượt sĩ số | TC24, trigger | ✅ |
| Điểm danh 4 trạng thái | Màn hình + API | ✅ |
| Nhập điểm + tổng kết | Function, màn hình; chặn lớp sắp khai giảng/đã hủy, Chuyên cần/Giữa kỳ sau buổi 10 + 3 ngày, Cuối kỳ khi kết thúc; tìm kiếm + sắp xếp alphabetic | ✅ |
| Học phí/công nợ | 247 phiếu thu mẫu, công nợ, báo cáo; chỉ hoàn tất khi ADMIN thu | ✅ |
| Đóng học phí trước khai giảng mới đủ điều kiện học | `src/utils/tuition.js`; ẩn tài liệu/bài tập, chặn điểm danh/nhập điểm/nộp bài khi lớp đã bắt đầu mà chưa đủ phí; thu đủ mở khóa ngay; 38 kiểm tra `test-tuition-gate.js` + UI34–UI39 | ✅ |
| Mã lớp theo quy ước + ràng buộc | `ENG1-01-2026`…, CHECK + validate môn/bậc/năm, gợi ý mã ở Admin | ✅ |
| Hủy đăng ký có duyệt | Yêu cầu kèm lý do trong Đăng ký học phần; ADMIN duyệt/từ chối; hoàn 100% trước khai giảng | ✅ |
| Chặn trùng lịch học viên | API + trigger + cảnh báo/khóa nút trên app; chặn cả khi Admin sửa lịch lớp | ✅ |
| Báo cáo chuyên cần/điểm/doanh thu | Function + màn hình | ✅ |
| Quản trị nội dung lớp trên Admin (thông báo, hỗ trợ, tài liệu, bài tập + chấm bài, tin tức) | 6 màn hình mới, 5 nhóm API, 49 kiểm tra API + UI25–UI33 | ✅ |
| Giao diện không bị thanh trạng thái che trên Android 15–17 | `QuanLyApp` xử lý window insets cho toolbar, UI33 | ✅ |
| Android ≥6 màn hình, ≥2 RecyclerView | 21 màn hình, 13 adapter | ✅ |
| Login phân quyền, validation, dialog xóa + Toast | Có | ✅ |
| 3 trạng thái API, giữ dữ liệu xoay màn hình | Có | ✅ |
| Flutter ≥6 màn hình, login/đăng ký, shared_preferences | 19 màn hình | ✅ |
| Navigator trả kết quả, 2 `ListView.builder`, Form/validator | Có | ✅ |
| Scaffold + Drawer/NavigationBar | `home_shell.dart` | ✅ |
| Trang trí giao diện tiết chế + chip mã lớp theo ngôn ngữ | `class_code.dart`, header Tổng quan/Lịch học, `FeatureTile` | ✅ |
| Ảnh URL loading/error builder, mounted | Banner | ✅ |
| `flutter analyze` sạch | 0 issue | ✅ |
| Deploy Internet + `/health` | Link demo, `/health` | ✅ |
| APK release 2 app | `docs/dist` | ✅ |
| PDF 20–35 trang, 9 mục | Báo cáo này | ✅ |
| Video 5–8 phút | Chưa quay; đã có kịch bản demo 3 phần (Admin, Flutter, API) | ⏳ |
| Bộ test kết quả thật | 621/621: 284 API client + 130 API admin + 44 test-25-cases + 49 test-admin-content + 38 test-tuition-gate + 9 test-grade-rules + 10 tính năng mới + 11 trùng lịch + 44 UI (UI01–UI44) + check-seed/check-schedule; log `docs/test-results.txt` | ✅ |
| ≥15 commit/người | Cả 3 thành viên đều ≥ 15 commit (Hòa 40, Tấn 28, Lâm 23 tính đến 26/12/2026 trước đợt tài liệu) | ✅ |

## 9.2. Điểm mạnh

1. **Nghiệp vụ chính:** chặn trùng lịch và vượt sĩ số ở cả API lẫn CSDL, có transaction và khóa; mã lớp theo quy ước dễ nhận biết và được ràng buộc chặt ở cả form, API và CHECK.
2. **Dữ liệu mẫu:** 23 bảng chuẩn hóa, 2.110 điểm danh, 264 điểm, 247 phiếu thu, báo cáo tính bằng SQL.
3. **Đa nền tảng và đồng bộ:** cùng một API phục vụ Android Java, Flutter Android và Flutter Web; thu học phí và duyệt/từ chối hủy đăng ký bên Admin cập nhật ngay trạng thái bên app học viên.
4. **Dễ chạy:** chế độ PGlite cho phép chấm bài không cần Supabase; có `render.yaml` để deploy.
5. **Có minh chứng:** báo cáo kèm ảnh chụp, link demo và kết quả kiểm thử.

## 9.3. Hạn chế

1. Gói Free của Render ngủ sau khoảng 15 phút không truy cập; lần mở đầu chậm 30–60 giây.
2. Một số tuần commit còn ít, chủ yếu tập trung ở giai đoạn hoàn thiện.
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

Nhóm đã xây dựng được hệ thống quản lý trung tâm ngoại ngữ – tin học hoàn chỉnh ở mức đồ án: CSDL chuẩn hóa, API phân quyền, hai ứng dụng khách, báo cáo và triển khai Internet. Các nghiệp vụ khó đều được kiểm chứng bằng test thật; lịch sử Git có đủ minh chứng cho cả ba thành viên thực hiện. Nhóm ý thức được hạn chế về thời gian khởi động của gói Free Render và mật độ commit chưa đều, đã ghi rõ để giảng viên đánh giá khách quan.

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

# Kiểm thử (chạy trên bản sao PGlite tạm; xem docs/KIEM_THU.md)
node scripts/test-25-cases.js
node scripts/test-admin-content.js
node scripts/test-tuition-gate.js
npm run check-seed
npm run check-schedule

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
