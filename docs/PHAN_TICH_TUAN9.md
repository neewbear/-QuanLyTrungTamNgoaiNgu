# CHỐT PHÂN TÍCH YÊU CẦU – TUẦN 9

**Đồ án INT4211 – Đề tài 20**
**Hệ thống quản lý trung tâm ngoại ngữ – tin học**

| Mục | Nội dung |
|---|---|
| Nhóm | **Sào La** – lớp VHU-261 |
| Giảng viên hướng dẫn | Lê Ngọc Hiếu |
| Ngày chốt | 10/12/2026 (đầu tuần 9) |
| Phiên bản | 1.0 |
| Trạng thái | **Chốt** – dùng làm cơ sở thiết kế CSDL, API và giao diện |
| Phạm vi tài liệu | Tác nhân, yêu cầu chức năng, yêu cầu phi chức năng, use case và quy tắc nghiệp vụ |

> **Cập nhật sau tuần 9 (25–26/12/2026):** tài liệu này được giữ nguyên làm mốc phân tích tuần 9. Các điều chỉnh nghiệp vụ đã triển khai trong bản cuối được mô tả tại `BAO_CAO.md` (chương 2): mã lớp theo quy ước `ENG1-01-2026`…; đăng ký lớp không tự tạo phiếu thu — ADMIN bấm thu thì học phí mới hoàn tất; hủy đăng ký phải gửi yêu cầu kèm lý do trong **Đăng ký học phần** và chờ ADMIN duyệt/từ chối (thay cho hủy trực tiếp + hoàn tác); chặn trùng lịch học viên khi đăng ký/ghi danh và khi ADMIN sửa lịch lớp. Bổ sung 26/12: Admin Android quản lý đủ **thông báo lớp, hỗ trợ học viên, tài liệu lớp, bài tập + chấm bài, tin tức** (6 màn hình mới, 5 nhóm API mới/siết chặt, phân quyền theo lớp cho GIÁO VIÊN). Quy ước học phí: **hoàn tất học phí trước ngày khai giảng mới đủ điều kiện học** — lớp đã bắt đầu mà còn nợ thì học viên bị khóa học (không điểm danh, không nhập điểm, tài liệu/bài tập tạm ẩn, không nộp bài); ADMIN thu đủ là mở khóa ngay; trước khai giảng vẫn giữ chỗ dù chưa đóng đủ.

## Thành viên thực hiện

| Thành viên | MSSV | Vai trò | Tỷ lệ |
|---|---|---|---:|
| Thành Huỳnh Tấn | 211A290021 | **Nhóm trưởng** – Android Admin, kiểm thử, ảnh minh họa | 30% |
| Nguyễn Công Hòa | 231A290086 | CSDL/ERD, backend nghiệp vụ, Flutter, báo cáo, deploy | 40% |
| Tô Thanh Lâm | 231A290080 | Khởi tạo repo, backend lõi, auth/JWT, seed, Postman | 30% |
| Nguyễn Hoàng Bửu | 231A010034 | Không tham gia | 0% |

> Nhóm đăng ký 4 thành viên; 3 thành viên thực hiện. Nguyễn Hoàng Bửu không tham gia (0%).

## Lịch sử tài liệu

| Phiên bản | Ngày | Nội dung | Người lập |
|---|---|---|---|
| 1.0 | 10/12/2026 | Rà soát, thống nhất và chốt toàn bộ yêu cầu, use case, quy tắc nghiệp vụ | Nhóm Sào La |

---

# 1. Bối cảnh và vấn đề

Các trung tâm ngoại ngữ – tin học quy mô vừa thường quản lý khóa học, lớp, lịch học, học viên, điểm danh, điểm số và học phí bằng nhiều tệp Excel rời nhau. Cách làm này bộc lộ bốn vấn đề chính:

- **Trùng lịch:** một phòng hoặc một giáo viên bị xếp hai lớp cùng thời điểm nhưng không có kiểm tra chéo.
- **Sai sĩ số:** học viên được ghi danh vượt quá sức chứa của lớp.
- **Sai công nợ:** phiếu thu và lượt ghi danh không liên kết, khó xác định ai còn nợ.
- **Khó tra cứu:** học viên, phụ huynh phải gọi điện hỏi lịch, điểm, học phí.

Nhóm xác định giải pháp là một hệ thống gồm ba phần: API trung tâm (Node.js + Express + PostgreSQL), ứng dụng Android cho quản trị viên/giáo viên và ứng dụng Flutter cho học viên/phụ huynh. Các kiểm tra nghiệp vụ quan trọng phải được thực hiện ở server và tầng CSDL để không thể lách qua giao diện.

# 2. Mục tiêu

1. Số hóa toàn bộ nghiệp vụ quản lý lớp học, lịch học, ghi danh, điểm danh, điểm số, học phí.
2. Chặn dữ liệu sai ngay từ tầng API và tầng CSDL: trùng phòng, trùng giáo viên, vượt sĩ số, xóa dữ liệu đang được tham chiếu.
3. Cung cấp báo cáo chuyên cần, điểm trung bình, doanh thu và thù lao giáo viên cho quản trị viên.
4. Cho học viên và phụ huynh tra cứu lớp, lịch, chuyên cần, điểm, công nợ, thông báo và tự đăng ký lớp còn chỗ.
5. Triển khai được lên Internet, có link truy cập, health check và APK release để cài đặt.

# 3. Phạm vi

## 3.1. Trong phạm vi

- Quản lý 6 môn học, 6 khóa học, 20 lớp, 10 giáo viên, 8 phòng và 250 học viên.
- Xếp lịch 2 buổi/tuần, sinh 400 buổi học và 5.000 lượt điểm danh mẫu.
- Nhập điểm theo đầu điểm và hệ số, tính tổng kết, công bố điểm.
- Thu học phí, theo dõi công nợ và lịch sử đóng tiền.
- Báo cáo chuyên cần, điểm trung bình, doanh thu, thù lao giáo viên.
- Đăng nhập 4 vai trò: `ADMIN`, `GIAO_VIEN`, `HOC_VIEN`, `PHU_HUYNH`.
- Ứng dụng Android Admin và ứng dụng Flutter Client (Android/Web).

## 3.2. Ngoài phạm vi

- Thanh toán trực tuyến qua cổng ngân hàng.
- Chấm công bằng vân tay/khuôn mặt.
- Ứng dụng iOS và web quản trị riêng.
- Gửi email/SMS thật; thông báo được lưu trong CSDL và hiển thị trên ứng dụng.
- Quản lý nhiều chi nhánh trong cùng một triển khai.

## 3.3. Giả định và ràng buộc

- Mỗi lớp có một giáo viên chính và tối đa hai slot lịch mỗi tuần.
- Học phí được xác định theo khóa học; thu tiền theo từng lượt ghi danh.
- Mỗi học viên có tối đa một hồ sơ học viên gắn với một tài khoản.
- Phụ huynh chỉ xem dữ liệu của học viên được liên kết qua `PhuHuynhNguoiDungId`.
- Dữ liệu demo dùng PostgreSQL tương thích (PGlite) khi chạy cục bộ; CSDL thiết kế cho Supabase PostgreSQL.

# 4. Tác nhân và phân quyền

## 4.1. Tác nhân

| Tác nhân | Mô tả | Quyền chính |
|---|---|---|
| Quản trị viên (`ADMIN`) | Nhân viên trung tâm | Toàn quyền quản lý, báo cáo, thu phí |
| Giáo viên (`GIAO_VIEN`) | Người dạy lớp | Xem lớp mình dạy, điểm danh, nhập điểm, xem báo cáo lớp mình |
| Học viên (`HOC_VIEN`) | Người học | Xem dữ liệu của mình, đăng ký/hủy lớp còn chỗ |
| Phụ huynh (`PHU_HUYNH`) | Người giám hộ | Xem dữ liệu của học viên liên kết |

## 4.2. Ma trận phân quyền

| Chức năng | ADMIN | GIAO_VIEN | HOC_VIEN | PHU_HUYNH |
|---|:---:|:---:|:---:|:---:|
| Đăng nhập, đổi mật khẩu | ✓ | ✓ | ✓ | ✓ |
| Quản lý khóa học, môn học | ✓ | — | — | — |
| Quản lý lớp, xếp lịch | ✓ | — | — | — |
| Quản lý giáo viên, phòng học | ✓ | — | — | — |
| Xem hồ sơ học viên | ✓ | ✓ lớp mình | ✓ bản thân | ✓ con |
| Ghi danh, hủy ghi danh | ✓ | — | ✓ bản thân | ✓ con |
| Điểm danh | ✓ | ✓ lớp mình | — | — |
| Nhập điểm thành phần | ✓ | ✓ lớp mình | — | — |
| Công bố điểm | ✓ | — | — | — |
| Quản lý học phí, công nợ | ✓ | — | — | — |
| Xem học phí, công nợ | ✓ | — | ✓ bản thân | ✓ con |
| Báo cáo, thống kê | ✓ | ✓ lớp mình | — | — |
| Đăng thông báo | ✓ | — | — | — |
| Nhận thông báo | ✓ | ✓ | ✓ | ✓ |
| Đăng ký lớp còn chỗ | ✓ hỗ trợ | — | ✓ bản thân | ✓ con |

> Đăng ký tài khoản học viên mới là chức năng công khai ở màn hình đăng nhập; các chức năng còn lại đều yêu cầu JWT hợp lệ và được kiểm tra quyền ở server.

# 5. Yêu cầu chức năng

| Mã | Nhóm chức năng | Yêu cầu | Tác nhân | Ưu tiên |
|---|---|---|---|---|
| FR01 | Tài khoản | Đăng nhập bằng tên đăng nhập/email và mật khẩu; đăng ký học viên mới; đổi mật khẩu; trả JWT và vai trò | Tất cả | Cao |
| FR02 | Khóa học | Thêm, sửa, xóa, tìm khóa học; gán môn, trình độ, số buổi, học phí | ADMIN | Cao |
| FR03 | Lớp và lịch | Thêm, sửa, xóa lớp; gán khóa, giáo viên, phòng, sĩ số, ngày khai giảng; xếp 2 slot/tuần | ADMIN | Cao |
| FR04 | Học viên | CRUD học viên, tìm kiếm, xem chi tiết, chuyên cần, bảng điểm | ADMIN, GIAO_VIEN | Cao |
| FR05 | Ghi danh | Ghi danh vào lớp; chặn vượt sĩ số, chặn trùng; hủy khi chưa thu tiền | ADMIN, HỌC VIÊN, PHỤ HUYNH | Cao |
| FR06 | Điểm danh | Điểm danh 4 trạng thái: Có mặt, Đi muộn, Vắng có phép, Vắng không phép | ADMIN, GIAO_VIEN | Cao |
| FR07 | Điểm số | Nhập điểm theo đầu điểm, hệ số; tính tổng kết; công bố điểm | ADMIN, GIAO_VIEN | Cao |
| FR08 | Học phí | Tạo phiếu thu, xem công nợ, lịch sử đóng tiền | ADMIN, HỌC VIÊN, PHỤ HUYNH | Cao |
| FR09 | Giáo viên, phòng | CRUD giáo viên, phòng học; thù lao mỗi tiết; sức chứa phòng | ADMIN | Cao |
| FR10 | Báo cáo | Chuyên cần, điểm trung bình, doanh thu, công nợ, thù lao giáo viên | ADMIN, GIAO_VIEN | Cao |
| FR11 | Tra cứu client | Xem lớp đang học, lịch tuần, chuyên cần, điểm đã công bố, công nợ | HỌC VIÊN, PHỤ HUYNH | Cao |
| FR12 | Đăng ký client | Xem lớp còn chỗ, đăng ký lớp mới, hủy đăng ký và hoàn tác | HỌC VIÊN, PHỤ HUYNH | Cao |
| FR13 | Thông báo | Đăng thông báo theo lớp; client nhận thông báo | ADMIN, HỌC VIÊN, PHỤ HUYNH | Trung bình |
| FR14 | Dashboard | Thống kê nhanh số học viên, giáo viên, khóa học, lớp, doanh thu, chuyên cần | ADMIN, GIAO_VIEN | Trung bình |

# 6. Yêu cầu phi chức năng

| Mã | Yêu cầu | Tiêu chí nghiệm thu |
|---|---|---|
| NFR01 | Bảo mật | JWT có hạn 8 giờ; mật khẩu băm bcrypt; phân quyền kiểm tra ở server; không trả hash mật khẩu |
| NFR02 | Toàn vẹn dữ liệu | Khóa ngoại thật; unique index cho ghi danh, điểm danh, điểm; transaction khi ghi danh và xóa lớp |
| NFR03 | Hiệu năng | Danh sách có phân trang; query tổng hợp dùng index; bộ dữ liệu 250 học viên/400 buổi tải được trên môi trường demo |
| NFR04 | Khả dụng | Mọi màn hình có 3 trạng thái: đang tải, có dữ liệu, lỗi/rỗng; lỗi mạng cho phép thử lại |
| NFR05 | Đa nền tảng | Android Admin (Java, minSdk 24) và Flutter Client (Android/Web) dùng chung API |
| NFR06 | Dễ triển khai | Cấu hình qua biến môi trường; có `render.yaml`, script migrate và endpoint `GET /health` |
| NFR07 | Dễ bảo trì | Route tách theo nghiệp vụ; đặt tên bảng/cột nhất quán; tài liệu API và Postman kèm theo |
| NFR08 | Tiếng Việt | Thông báo lỗi, nhãn giao diện và dữ liệu mẫu dùng tiếng Việt có dấu |
| NFR09 | Kiểm thử | Bộ test API tự động chạy trên CSDL thật; kết quả được ghi lại trong `KIEM_THU.md` |
| NFR10 | Khả năng truy vết | Mỗi yêu cầu ánh xạ tới use case, màn hình và nhóm API tương ứng |

# 7. Sơ đồ use case và danh sách use case

![Sơ đồ use case tổng quát](assets/usecase.svg)

## 7.1. Danh sách use case

| Mã | Use case | Tác nhân chính | Kết quả |
|---|---|---|---|
| UC01 | Quản lý khóa học | ADMIN | Khóa học được tạo/cập nhật/xóa |
| UC02 | Quản lý lớp và lịch | ADMIN | Lớp và các slot lịch hợp lệ được lưu |
| UC03 | Quản lý học viên | ADMIN, GIAO_VIEN | Hồ sơ học viên được xem/cập nhật |
| UC04 | Ghi danh và sức chứa | ADMIN, HỌC VIÊN, PHỤ HUYNH | Học viên vào lớp nếu còn chỗ |
| UC05 | Điểm danh 4 trạng thái | ADMIN, GIAO_VIEN | Trạng thái từng học viên/buổi được lưu |
| UC06 | Nhập điểm và tổng kết | ADMIN, GIAO_VIEN | Điểm thành phần và điểm tổng kết được tính |
| UC07 | Học phí và công nợ | ADMIN, HỌC VIÊN, PHỤ HUYNH | Phiếu thu được tạo; công nợ được cập nhật |
| UC08 | Quản lý giáo viên | ADMIN | Hồ sơ giáo viên và thù lao được quản lý |
| UC09 | Báo cáo thống kê | ADMIN, GIAO_VIEN | Báo cáo chuyên cần/điểm/doanh thu được hiển thị |
| UC10 | Đăng nhập, đăng ký | Tất cả | Phiên đăng nhập và tài khoản mới |
| UC11 | Xem lớp đang học | HỌC VIÊN, PHỤ HUYNH | Danh sách lớp của học viên |
| UC12 | Xem lịch tuần | HỌC VIÊN, PHỤ HUYNH | Lịch các buổi trong tuần |
| UC13 | Xem chuyên cần | HỌC VIÊN, PHỤ HUYNH | Tỷ lệ chuyên cần và cảnh báo vắng |
| UC14 | Xem điểm đã công bố | HỌC VIÊN, PHỤ HUYNH | Bảng điểm của học viên |
| UC15 | Xem công nợ, lịch sử | HỌC VIÊN, PHỤ HUYNH | Số còn nợ và các phiếu thu |
| UC16 | Đăng ký lớp còn chỗ | HỌC VIÊN, PHỤ HUYNH | Lượt ghi danh mới |
| UC17 | Hủy đăng ký, hoàn tác | HỌC VIÊN, PHỤ HUYNH | Lượt ghi danh được hủy/khôi phục |
| UC18 | Nhận thông báo | HỌC VIÊN, PHỤ HUYNH | Danh sách thông báo theo lớp |

## 7.2. Quan hệ giữa các use case

- UC04 **include** UC02: ghi danh cần lớp và sức chứa hợp lệ.
- UC05, UC06 **extend** UC02: điểm danh và nhập điểm chỉ thực hiện trên lớp đã có lịch/buổi học.
- UC13, UC14, UC15 **include** UC11: dữ liệu client được lấy theo lớp/học viên đang học.
- UC17 **extend** UC16: chỉ hủy được lượt đăng ký chưa phát sinh phiếu thu.

# 8. Đặc tả use case tiêu biểu

## 8.1. UC02 – Quản lý lớp và lịch

| Mục | Nội dung |
|---|---|
| Tác nhân | Quản trị viên |
| Tiền điều kiện | Đã đăng nhập, có quyền ADMIN; khóa học, giáo viên, phòng tồn tại |
| Dữ liệu vào | Khóa học, mã lớp, giáo viên, phòng, sĩ số tối đa, ngày khai giảng/kết thúc, 2 slot lịch |
| Luồng chính | 1. Mở danh sách lớp → 2. Chọn thêm/sửa → 3. Nhập thông tin lớp → 4. Thêm 2 slot lịch → 5. Lưu |
| Luồng thay thế | 4a. Thiếu slot hoặc giờ sai → báo lỗi tại form. 5a. Trùng phòng/giáo viên → API trả 409, hiện dialog lỗi |
| Hậu điều kiện | Lớp và `LichLop` được lưu trong transaction; danh sách tải lại |
| Quy tắc | Thứ gửi lên 1–7, DB lưu 2–8; giờ bắt đầu < giờ kết thúc; hai slot cùng thứ không được giao nhau |

## 8.2. UC05 – Điểm danh

| Mục | Nội dung |
|---|---|
| Tác nhân | ADMIN, GIAO_VIEN |
| Tiền điều kiện | Buổi học tồn tại; giáo viên được phân công đúng lớp |
| Luồng chính | 1. Chọn lớp → 2. Chọn buổi → 3. Hệ thống tải danh sách học viên → 4. Chọn trạng thái từng học viên → 5. Lưu |
| Luồng thay thế | 5a. Mất mạng → hiện trạng thái lỗi, cho thử lại; dữ liệu đã chọn còn trên màn hình |
| Hậu điều kiện | Mỗi học viên có tối đa một bản ghi `DiemDanh`/buổi; bản ghi cũ được cập nhật |
| Quy tắc | 4 trạng thái cố định; chỉ giáo viên của lớp hoặc ADMIN được ghi |

## 8.3. UC06 – Nhập điểm và tổng kết

| Mục | Nội dung |
|---|---|
| Tác nhân | ADMIN, GIAO_VIEN |
| Tiền điều kiện | Học viên đã ghi danh lớp; khóa học đã cấu hình đầu điểm và hệ số |
| Luồng chính | 1. Chọn lớp → 2. Chọn học viên → 3. Nhập điểm từng đầu điểm → 4. Lưu → 5. Hệ thống tính điểm tổng kết |
| Luồng thay thế | 3a. Điểm ngoài 0–10 → báo lỗi. 5a. Thiếu đầu điểm hoặc tổng hệ số khác 1 → API trả lỗi nghiệp vụ |
| Hậu điều kiện | Điểm được lưu; điểm tổng kết tính theo trọng số; ADMIN có thể công bố |
| Quy tắc | Điểm từng thành phần 0–10; tổng hệ số của khóa = 1; phải nhập đủ đầu điểm trước khi tính |

## 8.4. UC07 – Học phí và công nợ

| Mục | Nội dung |
|---|---|
| Tác nhân | ADMIN, HỌC VIÊN, PHỤ HUYNH |
| Tiền điều kiện | Có lượt ghi danh hợp lệ |
| Luồng chính | 1. Chọn lớp/học viên → 2. Xem học phí và đã thu → 3. Tạo phiếu thu → 4. Hệ thống cập nhật công nợ |
| Luồng thay thế | 3a. Số tiền ≤ 0 → báo lỗi. 3b. Sai hình thức thu → báo lỗi |
| Hậu điều kiện | Phiếu thu gắn với `GhiDanh`; công nợ = học phí − tổng đã thu |
| Quy tắc | Không xóa phiếu thu đã phát sinh; học viên/phụ huynh chỉ xem dữ liệu của mình |

## 8.5. UC16 – Đăng ký lớp còn chỗ

| Mục | Nội dung |
|---|---|
| Tác nhân | Học viên, phụ huynh |
| Tiền điều kiện | Đã đăng nhập, có hồ sơ học viên |
| Luồng chính | 1. Mở tab đăng ký → 2. Xem lớp còn chỗ → 3. Chọn lớp → 4. Xác nhận → 5. API kiểm tra sĩ số và trùng → 6. Tạo `GhiDanh` |
| Luồng thay thế | 5a. Hết chỗ → 409 "Lớp đã đủ sĩ số"; 5b. Đã đăng ký → 409; 5c. Lỗi mạng → SnackBar |
| Hậu điều kiện | Danh sách lớp của tôi và số chỗ trống cập nhật |
| Quy tắc | Không thể hủy nếu đã có phiếu thu; hủy xong có thể hoàn tác khi chưa thu tiền |

# 9. Quy tắc nghiệp vụ chốt

| Mã | Quy tắc | Xử lý vi phạm | Nơi thực thi |
|---|---|---|---|
| BR01 | Thứ trong tuần gửi lên là 1–7; DB lưu 2–8; giờ bắt đầu phải nhỏ hơn giờ kết thúc | API trả 400; CSDL có CHECK tương ứng | API + CHECK |
| BR02 | Hai slot của cùng lớp không giao nhau; phòng và giáo viên không bị trùng lịch với lớp khác trong cùng thứ | API trả 409 kèm mô tả xung đột; trigger chặn ở CSDL | API + trigger |
| BR03 | Không ghi danh vượt `SiSoToiDa`; kiểm tra trong transaction để tránh đua | API trả 409 "Lớp đã đủ sĩ số"; trigger kiểm tra lại | API + trigger |
| BR04 | Mỗi học viên chỉ có một lượt ghi danh cho một lớp | API kiểm tra trước; unique index chặn bản ghi trùng | API + UNIQUE |
| BR05 | Mỗi học viên có tối đa một bản ghi điểm danh cho một buổi; trạng thái thuộc 4 giá trị cố định | Ghi mới thì tạo, đã có thì cập nhật; sai trạng thái trả 400 | API + CHECK + UNIQUE |
| BR06 | Điểm thành phần từ 0 đến 10; tổng hệ số đầu điểm của khóa phải bằng 1; phải nhập đủ đầu điểm mới tính tổng kết | API trả 400/422; function `TinhDiemTongKet` ném lỗi nghiệp vụ | API + function |
| BR07 | Học viên chỉ thấy điểm khi `Diem.CongBo = true`; chỉ ADMIN được công bố | Client lọc theo cờ công bố; API kiểm tra vai trò | API + UI |
| BR08 | Công nợ = học phí của khóa − tổng các phiếu thu của lượt ghi danh; số tiền thu phải > 0 | API trả 400 nếu số tiền không hợp lệ; báo cáo tính từ CSDL | API + function báo cáo |
| BR09 | Không hủy lượt ghi danh đã có phiếu thu | API trả 409; giao diện hiển thị dialog giải thích | API |
| BR10 | Xóa lớp: xóa `LichLop` trước trong transaction; nếu còn dữ liệu con thì rollback | API trả 409; không để lại dữ liệu mồ côi | API + FK |
| BR11 | Phân quyền theo phạm vi: giáo viên chỉ thao tác lớp mình; học viên chỉ dữ liệu của mình; phụ huynh chỉ dữ liệu con liên kết | API trả 401/403; mọi route (trừ đăng nhập/đăng ký) yêu cầu JWT | API |
| BR12 | Mật khẩu lưu bằng bcrypt; JWT có hạn 8 giờ; không trả hash hoặc thông tin nhạy cảm trong JSON | Đăng nhập sai trả 401; token hết hạn trả 401 | API |

# 10. Quy trình nghiệp vụ chính

**Luồng 1 – Mở lớp:** Tạo khóa học → chọn giáo viên, phòng → xếp 2 slot → server kiểm tra trùng → sinh danh sách buổi học theo ngày khai giảng/kết thúc.

**Luồng 2 – Ghi danh và thu phí:** Chọn lớp còn chỗ → tạo `GhiDanh` (transaction khóa lớp, đếm sĩ số) → tạo phiếu thu gắn `GhiDanh` → công nợ = học phí − tổng đã thu.

**Luồng 3 – Dạy và đánh giá:** Giáo viên điểm danh từng buổi → nhập điểm theo đầu điểm → function `TinhDiemTongKet` tính điểm có hệ số → ADMIN bật `CongBo` → học viên thấy điểm.

**Luồng 4 – Báo cáo:** Function SQL tổng hợp chuyên cần, điểm trung bình, doanh thu, thù lao; API trả JSON; Android vẽ biểu đồ; Flutter hiển thị số liệu của học viên.

# 11. Kết luận chốt phân tích

Bản chốt này khóa các nội dung sau để làm cơ sở cho thiết kế và triển khai:

- **Phạm vi:** 6 khóa học, 20 lớp, 10 giáo viên, 8 phòng, 250 học viên, 400 buổi học.
- **Tác nhân:** 4 vai trò và ma trận phân quyền tại mục 4.2.
- **Yêu cầu chức năng:** 14 nhóm FR01–FR14.
- **Yêu cầu phi chức năng:** 10 tiêu chí NFR01–NFR10.
- **Use case:** 18 use case UC01–UC18, có sơ đồ tổng quát và 5 đặc tả tiêu biểu.
- **Quy tắc nghiệp vụ:** 12 quy tắc BR01–BR12, trong đó các quy tắc chống trùng lịch, chống vượt sĩ số và toàn vẹn công nợ là bắt buộc.
- **Kiến trúc:** API Node.js/Express + PostgreSQL, Android Admin và Flutter Client dùng chung API.

**Kiểm soát thay đổi:** sau ngày chốt, nếu phải bổ sung hoặc sửa yêu cầu, nhóm ghi rõ lý do, người đề xuất và người phê duyệt (nhóm trưởng) vào phần lịch sử tài liệu; không tự ý mở rộng phạm vi làm ảnh hưởng tiến độ.

## Cam kết của nhóm

| Vai trò | Họ và tên | Nội dung xác nhận | Chữ ký |
|---|---|---|---|
| Nhóm trưởng | Thành Huỳnh Tấn | Chốt phạm vi, use case và quy tắc nghiệp vụ | ................................ |
| Thành viên | Nguyễn Công Hòa | Phân tích CSDL, API và báo cáo | ................................ |
| Thành viên | Tô Thanh Lâm | Yêu cầu backend, xác thực và dữ liệu mẫu | ................................ |
| Không tham gia | Nguyễn Hoàng Bửu | Không tham gia – không ký | — |

**Ngày chốt:** 10/12/2026

# Phụ lục A – Ma trận truy vết yêu cầu

| Yêu cầu | Use case | Màn hình Admin | Màn hình Client |
|---|---|---|---|
| FR01 | UC10 | Đăng nhập | Đăng nhập, đăng ký |
| FR02 | UC01 | Danh sách/chi tiết khóa học | — |
| FR03 | UC02 | Danh sách/chi tiết lớp, xếp lịch | — |
| FR04 | UC03 | Danh sách/chi tiết học viên | — |
| FR05 | UC04 | Chi tiết lớp – tab ghi danh | Đăng ký lớp |
| FR06 | UC05 | Điểm danh | — |
| FR07 | UC06 | Nhập điểm | Điểm đã công bố |
| FR08 | UC07 | Học phí, công nợ | Học phí, lịch sử đóng tiền |
| FR09 | UC08 | Danh sách giáo viên, phòng | — |
| FR10 | UC09 | Báo cáo, biểu đồ | — |
| FR11 | UC11–UC15 | — | Lớp, lịch tuần, chuyên cần, điểm, công nợ |
| FR12 | UC16–UC17 | Hỗ trợ ghi danh | Đăng ký lớp, hủy/hoàn tác |
| FR13 | UC18 | Đăng thông báo | Danh sách thông báo |
| FR14 | UC10 | Dashboard | Trang chủ |

# Phụ lục B – Tài liệu tham chiếu

- `docs/BAO_CAO.md` – báo cáo đầy đủ 9 mục của đồ án.
- `trung_tam_ngoai_ngu_backend/api.md` – đặc tả API và ví dụ request/response.
- `trung_tam_ngoai_ngu_backend/schema.sql` – 15 bảng, khóa ngoại, trigger và function nghiệp vụ.
- `docs/PHAN_CONG.md` – phân công và tỷ lệ đóng góp.
- `docs/KIEM_THU.md` – kết quả kiểm thử chức năng.
