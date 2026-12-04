# Kịch bản video thuyết minh (5–8 phút)

**Đồ án INT4211 – Đề tài 20** · Nhóm Sào La
**Thời lượng dự kiến:** 7 phút 10 giây
**Công cụ gợi ý:** OBS Studio (quay màn hình + micro), PowerPoint (slide mở đầu), điện thoại/emulator (quay app).

---

## Chuẩn bị trước khi quay

1. Backend chạy: `USE_PGLITE=true npm start` (hoặc link Render).
2. Emulator đã cài APK Admin + APK Client, đã `adb reverse tcp:3000 tcp:3000`.
3. Mở sẵn: trình duyệt link web, Android Studio (mã nguồn), VS Code (`server.js`, `lop.routes.js`).
4. Ảnh trong `docs/assets` mở sẵn để chèn nếu thao tác lỗi.
5. Tắt thông báo Windows, đặt điện thoại chế độ im lặng.
6. Micro cách miệng 15–20 cm, thu thử 10 giây.

---

## Phân cảnh

### Cảnh 1 – Mở đầu (0:00–0:35)

**Hình ảnh:** Slide tiêu đề: “Hệ thống quản lý trung tâm ngoại ngữ – tin học”, logo nhóm, 3 thành viên thực hiện + MSSV, GVHD Lê Ngọc Hiếu.

**Lời thuyết minh:**

> Xin chào thầy/cô và các bạn. Nhóm Sào La có ba thành viên thực hiện: Nguyễn Công Hòa, Tô Thanh Lâm và Thành Huỳnh Tấn (nhóm trưởng). Hôm nay nhóm trình bày đồ án môn INT4211, đề tài 20: xây dựng hệ thống quản lý trung tâm ngoại ngữ – tin học. Hệ thống gồm ba phần: API Node.js, ứng dụng Android cho quản trị viên và ứng dụng Flutter cho học viên, phụ huynh.

**Thao tác:** không thao tác, chuyển slide.

---

### Cảnh 2 – Bài toán và kiến trúc (0:35–1:20)

**Hình ảnh:** Slide sơ đồ kiến trúc: Android Admin / Flutter Client → REST API (Express + JWT) → PostgreSQL (Supabase). Bên cạnh là sơ đồ 15 bảng thu nhỏ.

**Lời thuyết minh:**

> Trung tâm hiện quản lý khóa học, lớp, lịch học, học viên, điểm danh, điểm số và học phí bằng Excel, dễ trùng lịch, sai công nợ và khó tra cứu. Hệ thống giải quyết ba nhóm vấn đề: một là chuẩn hóa dữ liệu trên PostgreSQL với khóa ngoại thật; hai là kiểm tra nghiệp vụ ngay ở server để không thể lách; ba là cung cấp ứng dụng riêng cho quản trị viên và cho học viên.
>
> Kiến trúc gồm ba tầng: ứng dụng khách Android và Flutter gọi REST API; API Express xác thực bằng JWT, phân quyền bốn vai trò; dữ liệu lưu trên PostgreSQL, có thể là Supabase hoặc PGlite khi chạy demo.

---

### Cảnh 3 – Cơ sở dữ liệu (1:20–2:05)

**Hình ảnh:** Mở `docs/assets/erd.svg` hoặc `schema.sql`, cuộn qua các bảng. Zoom vào `LichLop`, `GhiDanh`, `DiemDanh`.

**Lời thuyết minh:**

> Cơ sở dữ liệu có 15 bảng. Trung tâm của mô hình là `LopHoc`, liên kết với `KhoaHoc`, `GiaoVien`, `PhongHoc`. Mỗi lớp có nhiều `LichLop` theo thứ và khung giờ. Học viên ghi danh qua bảng `GhiDanh`; mỗi buổi học sinh ra nhiều dòng `DiemDanh`; điểm được lưu theo `DauDiem` và tính tổng kết bằng function. Học phí nằm ở `PhieuThu`, gắn với từng lượt ghi danh.
>
> Nhóm dùng 9 function cho báo cáo và nghiệp vụ, 2 trigger chặn vượt sĩ số và chặn trùng lịch ngay ở tầng CSDL. Toàn bộ khóa ngoại đều là khóa ngoại thật, không dùng cột text rời.

**Thao tác:** chỉ chuột vào từng bảng khi nói tên.

---

### Cảnh 4 – Điểm nhấn kỹ thuật: chặn trùng lịch (2:05–2:55)

**Hình ảnh:** Mở `src/routes/lop.routes.js`, đoạn kiểm tra trùng; sau đó quay lại app Admin tạo lớp trùng và hiện lỗi 409.

**Lời thuyết minh:**

> Điểm nhấn của đồ án là chống trùng lịch. Khi tạo hoặc sửa lớp, server khóa giao dịch bằng `pg_advisory_xact_lock`, rồi kiểm tra từng slot: cùng thứ, khoảng giờ giao nhau, và trùng phòng hoặc trùng giáo viên. Điều kiện giao nhau là: giờ bắt đầu nhỏ hơn giờ kết thúc của slot kia và ngược lại. Nếu vi phạm, API trả mã 409 kèm thông báo tiếng Việt; transaction rollback nên không tạo dữ liệu rác.
>
> Nhờ kiểm tra ở server, hai quản trị viên thao tác cùng lúc cũng không thể tạo hai lớp trùng phòng. Trigger `TriggerKiemTraTrungLich` là lớp bảo vệ thứ hai ở tầng CSDL.

**Thao tác:** mở app, nhập lớp trùng, bấm Lưu, chỉ vào dialog lỗi.

---

### Cảnh 5 – Demo Android Admin (2:55–4:45)

**Hình ảnh:** Emulator, lần lượt: đăng nhập → dashboard → lớp học → chi tiết lớp → điểm danh → nhập điểm → học phí → báo cáo.

**Lời thuyết minh:**

> Đây là ứng dụng Android dành cho quản trị viên, viết bằng Java và XML, minimum SDK 24. Màn hình đăng nhập gọi API, lưu JWT và phân quyền ADMIN hoặc GIÁO VIÊN.
>
> Dashboard hiển thị 250 học viên, 10 giáo viên, 6 khóa học, 20 lớp, doanh thu 518 triệu và tỷ lệ chuyên cần 79,2%, kèm biểu đồ cột doanh thu theo khóa.
>
> Danh sách lớp hiển thị lịch ngay trên từng thẻ, ví dụ thứ Tư 18:00–19:30 và thứ Bảy 08:00–09:30. Màn chi tiết có sĩ số, giáo viên, phòng và lịch.
>
> Điểm danh có bốn trạng thái: có mặt, đi muộn, vắng có phép, vắng không phép. Nhóm bấm lưu và dữ liệu được ghi theo transaction.
>
> Nhập điểm theo từng đầu điểm, hệ số hiển thị rõ; điểm tổng kết do function trong CSDL tính. Màn học phí hiển thị công nợ từng học viên và cho phép thu tiền. Màn báo cáo tổng hợp doanh thu, chuyên cần và điểm trung bình theo giáo viên.
>
> Toàn bộ màn hình đều có ba trạng thái: đang tải, có dữ liệu, lỗi; dữ liệu được giữ khi xoay màn hình.

**Thao tác:** thao tác chậm, dừng 2–3 giây ở mỗi màn hình để người xem kịp đọc.

---

### Cảnh 6 – Demo Flutter Client (4:45–6:20)

**Hình ảnh:** Emulator, đăng nhập `hocvien001` → trang chủ → lịch tuần → chuyên cần → điểm → công nợ → thông báo → đăng ký lớp → hủy + Hoàn tác.

**Lời thuyết minh:**

> Ứng dụng Flutter dành cho học viên và phụ huynh. Màn đăng nhập có liên kết đăng ký tài khoản mới; phiên được lưu bằng `shared_preferences` nên mở lại không phải đăng nhập.
>
> Trang chủ tổng hợp lớp đang học, chuyên cần, công nợ và thông báo. Tab lịch hiển thị lịch theo tuần. Tab chuyên cần có cảnh báo khi vắng quá 20%. Tab điểm chỉ hiện các đầu điểm đã công bố. Tab công nợ có lịch sử đóng tiền.
>
> Màn đăng ký lớp chỉ liệt kê lớp còn chỗ; học viên chọn lớp và đăng ký. Khi hủy, ứng dụng hiện dialog xác nhận, sau đó SnackBar có nút “Hoàn tác” để đăng ký lại.
>
> Giao diện dùng `NavigationBar`, `ListView.builder`, `Form` và validator; banner ảnh tải từ URL có `loadingBuilder` và `errorBuilder`; mọi thao tác bất đồng bộ đều kiểm tra `mounted`.

**Thao tác:** bấm hủy một lớp, hiện SnackBar, bấm Hoàn tác.

---

### Cảnh 7 – Kiểm thử và triển khai (6:20–7:00)

**Hình ảnh:** Terminal chạy `node scripts/test-25-cases.js`, kết quả 44/44. Sau đó mở link Render `/health` và trang web.

**Lời thuyết minh:**

> Nhóm kiểm thử 44 test case API và 8 test giao diện, tất cả đều đạt. Các case quan trọng gồm phân quyền bốn vai trò, chặn trùng phòng và giáo viên, chặn vượt sĩ số, chặn xóa lớp còn dữ liệu, chặn hủy lớp đã thu tiền.
>
> Hệ thống đã được triển khai công khai. API có endpoint `/health` để kiểm tra; Flutter Web được phục vụ cùng origin nên có thể đăng nhập trực tiếp trên trình duyệt. Mã nguồn, APK release và báo cáo nằm trong repository GitHub của nhóm.

**Thao tác:** chạy test, cuộn kết quả; mở link, đăng nhập nhanh.

---

### Cảnh 8 – Kết thúc (7:00–7:10)

**Hình ảnh:** Slide “Cảm ơn”, thông tin liên hệ, link repo.

**Lời thuyết minh:**

> Nhóm đã hoàn thành đầy đủ các yêu cầu của đề tài. Hạn chế là chưa có kiểm thử tải và một số tính năng nâng cao như thanh toán trực tuyến. Nhóm xin cảm ơn thầy/cô và các bạn đã theo dõi.

---

## Mẹo quay

- Quay từng cảnh riêng, đọc sai thì quay lại cảnh đó, ghép bằng CapCut.
- Tăng tốc đoạn chờ API 1,5×–2×, giữ nguyên đoạn thuyết minh.
- Dùng `Win + G` hoặc OBS; xuất MP4 1080p, 30 fps.
- Kiểm tra âm lượng: giọng nói khoảng −12 dB, nhạc nền −28 dB.
- Đặt tên file: `INT4211_De20_SaoLa_Video.mp4`.
- Nếu thao tác trên emulator bị lag, quay bằng điện thoại thật và đổi địa chỉ API trong app.
