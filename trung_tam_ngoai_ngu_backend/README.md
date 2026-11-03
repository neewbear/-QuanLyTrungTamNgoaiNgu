# Backend - He thong quan ly trung tam ngoai ngu va tin hoc

Backend nay la bo khung chay duoc cho do an INT4211, su dung Node.js, Express va PostgreSQL.

## 1. Yeu cau
- Node.js 20+
- PostgreSQL/Supabase
- VS Code
- Postman (de kiem tra API)

## 2. Cai dat
```bash
npm install
```

Tao file `.env` tu `.env.example`, sau do dien thong tin ket noi PostgreSQL va JWT_SECRET.

## 3. Tao database
Mo SQL Editor trong Supabase va chay lan luot:
1. `schema.sql`
2. `seed.sql`

Luu y: tai khoan mau trong seed la du lieu minh hoa; hay tao/cap nhat tai khoan demo bang bcrypt truoc khi su dung dang nhap.

## 4. Chay
```bash
npm run dev
```
Mo `http://localhost:3000/health`. Ket qua mong doi:
```json
{"status":"ok","service":"trung-tam-ngoai-ngu-backend"}
```

## 5. API co ban
- `POST /auth/dang-nhap`
- `GET /lop-hoc`
- `POST /lop-hoc`
- `PUT /lop-hoc/:id`
- `GET /hoc-vien`
- `POST /hoc-vien/ghi-danh`
- `POST /diem-danh`
- `POST /diem`
- `GET /diem/hoc-vien/:id/bang-diem`
- `POST /phieu-thu`
- `GET /cong-no`
- `GET /bao-cao/chuyen-can`

Cac API can dang nhap nhan header:
`Authorization: Bearer <token>`

## 6. Vi du tao lop
```json
{
  "khoa_hoc_id": 1,
  "ma_lop": "TA-CB-01",
  "giao_vien_id": 1,
  "phong_id": 1,
  "si_so_toi_da": 20,
  "khai_giang": "2026-11-10",
  "be_giang": "2027-02-10",
  "lich": [
    {"thu_trong_tuan": 2, "gio_bat_dau": "18:00", "gio_ket_thuc": "20:00"},
    {"thu_trong_tuan": 4, "gio_bat_dau": "18:00", "gio_ket_thuc": "20:00"}
  ]
}
```

`thu_trong_tuan`: 1=Thứ Hai, ..., 7=Chủ Nhật.
Backend kiểm tra trùng giáo viên/phòng ở cùng thứ và khoảng giờ giao nhau; trả HTTP 409 nếu xung đột.

## 7. Ghi chú cần hoàn thiện trước khi nộp
- Bổ sung dữ liệu seed đủ số lượng tối thiểu theo đề: 6 khóa học, 20 lớp, 10 giáo viên, 8 phòng, 250 học viên, 400 buổi điểm danh và điểm cho 10 lớp.
- Tạo tài khoản demo với mật khẩu bcrypt hợp lệ.
- Bổ sung API đăng ký/đăng nhập học viên, lịch tuần, thông báo, và giới hạn quyền xem dữ liệu theo đúng chủ tài khoản.
- Hoàn thiện sinh buổi học từ lịch tuần, kiểm tra ngày khai giảng/bế giảng và kiểm thử xung đột lịch khi sửa lớp.
- Bổ sung kiểm thử tự động, kiểm thử bảo mật và tài liệu `api.md`.
- Không đưa `.env` lên GitHub.
