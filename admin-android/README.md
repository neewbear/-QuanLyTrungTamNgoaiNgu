# Ứng dụng Android Admin

Ứng dụng quản trị trung tâm ngoại ngữ viết bằng Java + XML, dùng chung API với
Flutter Client.

## 1. Công nghệ

- Java 17, minSdk 24, targetSdk 37
- Retrofit 2 + Gson, Material Components 3
- RecyclerView (9 adapter), `SimpleBarChart` tự vẽ cho biểu đồ doanh thu
- SharedPreferences lưu token và địa chỉ API

## 2. Cấu trúc

```text
admin-android/app/src/main/java/com/saola/quanly/
├── adapter/     # 9 RecyclerView adapter
├── api/         # ApiClient, ApiService, ApiUtils
├── model/       # DTO ánh xạ JSON PascalCase/snake_case
├── ui/          # 14 activity
├── util/        # FormatUtils, SessionManager
└── view/        # SimpleBarChart
```

## 3. Build

```powershell
cd admin-android
.\gradlew assembleDebug          # bản debug
.\gradlew assembleRelease        # bản ký release
```

- Cấu hình SDK trong `local.properties` (không commit).
- Keystore `saola-release.jks` và mật khẩu do nhóm giữ riêng, không đưa lên Git.
- APK release đã ký nằm trong `docs/dist/admin-release.apk`.

## 4. Cài và chạy

```powershell
adb install -r docs\dist\admin-release.apk
adb reverse tcp:3000 tcp:3000
```

Trên emulator, mở app và chạm dòng "Máy chủ" ở màn hình đăng nhập để đổi API:

- `http://127.0.0.1:3000/` khi đã `adb reverse`
- `http://10.0.2.2:3000/` khi backend chạy trên máy host
- Link Render khi chấm online

Tài khoản demo: `admin / Admin@123` (quản trị) và `giaovien01 / GiaoVien@123`.

## 5. Kiểm thử

Xem checklist chi tiết trong [`TESTING.md`](./TESTING.md).

## 6. Lỗi thường gặp

| Lỗi | Nguyên nhân | Cách xử lý |
|---|---|---|
| "Không kết nối được máy chủ" | Sai URL hoặc backend chưa chạy | Kiểm tra `GET /health`, đổi URL ở màn hình đăng nhập |
| 401 sau khi mở lại app | Token hết hạn | Đăng nhập lại |
| APK báo "App not installed" | Khác chữ ký với bản đang cài | Gỡ bản cũ rồi cài lại |
| Gradle lỗi SDK | Sai `local.properties` | Trỏ `sdk.dir` tới SDK đã cài |
