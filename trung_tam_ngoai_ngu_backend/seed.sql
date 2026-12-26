-- ============================================================
-- INT4211 - DE TAI 20: QUAN LY TRUNG TAM NGOAI NGU - TIN HOC
-- SEED DATA DAY DU (PascalCase) - CHAY SAU schema.sql
-- ============================================================
-- CHI chay tren CSDL MOI. KHONG chay tren Supabase dang co du lieu.
-- Du lieu tao ra (neo theo ngay/gio Viet Nam tai thoi diem seed):
--   - 6 mon hoc, 6 khoa hoc (co mo ta), 20 lop hoc (co HeSoKho), 40 lich hoc
--   - 10 giao vien (co ho so TrinhDo/BangCap/CvUrl/LichLamViec/HopDong),
--     8 phong hoc, 250 hoc vien ten nguoi Viet
--   - 12 don gia thu lao theo (mon hoc, trinh do giao vien)
--   - 20 lop trai deu 8 dot khai giang: da ket thuc / dang hoc / sap khai giang
--     Ma lop de nhan biet theo ngon ngu + bac + nam khai giang:
--     <MA NGON NGU><BAC>-<STT>-<NAM>. Vd: ENG1-01-2026, IT1-01-2026, JP1-01-2026,
--     KR1-01-2026, CN1-01-2026, FR1-01-2027 ... (ENG Anh, CN Trung, JP Nhat,
--     KR Han, FR Phap, IT Tin hoc)
--   - 400 buoi hoc, khoang 2100 luot diem danh (chi buoi da hoc xong)
--   - dau diem (18) + diem theo tien do (Chuyen can/Giua ky sau buoi 10 + 3 ngay,
--     Cuoi ky chi khi lop da ket thuc)
--   - phieu thu mot so ghi danh (khong o tuong lai): hoc phi chi duoc xem la da
--     hoan tat khi admin thu; hocvien001: ENG1-04-2026 (L19) + JP1-02-2026 (L09) da thu du,
--     CN1-01-2026 (L05 sap khai giang) chua thanh toan
--   - thong bao lop, tai lieu, bai tap, bai lam (chi nop cho bai da het han),
--     tin tuc su kien, yeu cau ho tro, 2 yeu cau huy dang ky mau (1 cho duyet, 1 tu choi)
--   - 252 ghi danh: 250 hoc vien xoay vong + hocvien001 hoc them CN1-01-2026 (L05),
--     JP1-02-2026 (L09) (ma lop cu L05/L09/L19 tuong duong CN1-01-2026/JP1-02-2026/ENG1-04-2026)
-- Tai khoan demo:
--   admin       / Admin@123      (Nguyễn Quốc Việt)
--   giaovien01  / GiaoVien@123   (Nguyễn Thị Thu Hà)
--   hocvien001  / HocVien@123    (Nguyễn Minh Anh)
--   phuhuynh1   / PhuHuynh@123   (Nguyễn Thị Hồng Nhung)
-- ============================================================

SET client_encoding = 'UTF8';

BEGIN;

-- Bang tam nap danh sach giao vien / hoc vien trong pham vi transaction.
CREATE TEMP TABLE _seed_gv (
  stt integer PRIMARY KEY,
  ho_ten text NOT NULL,
  chuyen_mon text NOT NULL,
  thu_lao numeric(18,2) NOT NULL,
  email text NOT NULL,
  trinh_do text NOT NULL,
  bang_cap text NOT NULL,
  cv_url text NOT NULL,
  lich_lam_viec text NOT NULL,
  hop_dong text NOT NULL
) ON COMMIT DROP;

CREATE TEMP TABLE _seed_hv (
  stt integer PRIMARY KEY,
  ho_ten text NOT NULL,
  email text NOT NULL,
  so_dien_thoai text NOT NULL,
  ngay_sinh date NOT NULL
) ON COMMIT DROP;

INSERT INTO _seed_gv (stt, ho_ten, chuyen_mon, thu_lao, email, trinh_do, bang_cap, cv_url, lich_lam_viec, hop_dong) VALUES
  (1, 'Nguyễn Thị Thu Hà', 'Tiếng Anh', 180000, 'thuha.nguyen@saola.edu.vn', 'Thạc sĩ', 'Thạc sĩ Lý luận và phương pháp giảng dạy tiếng Anh', '/tai-lieu/ho-so-giao-vien/giaovien01.html', 'Tối Thứ 2 - Thứ 7, sáng Chủ nhật', 'Hợp đồng lao động toàn thời gian'),
  (2, 'Trần Quốc Bảo', 'Tiếng Anh', 190000, 'quocbao.tran@saola.edu.vn', 'Cử nhân', 'Cử nhân Sư phạm tiếng Anh', '/tai-lieu/ho-so-giao-vien/giaovien02.html', 'Tối Thứ 3 - Chủ nhật', 'Hợp đồng xác định thời hạn 12 tháng'),
  (3, 'Lê Thị Ngọc Hân', 'Tiếng Anh', 175000, 'ngochan.le@saola.edu.vn', 'Cử nhân', 'Cử nhân Ngôn ngữ Anh', '/tai-lieu/ho-so-giao-vien/giaovien03.html', 'Tối Thứ 2 - Thứ 6', 'Hợp đồng thỉnh giảng theo học kỳ'),
  (4, 'Phạm Minh Tuấn', 'Tin học', 200000, 'minhtuan.pham@saola.edu.vn', 'Thạc sĩ', 'Thạc sĩ Khoa học máy tính', '/tai-lieu/ho-so-giao-vien/giaovien04.html', 'Tối Thứ 2 - Thứ 7', 'Hợp đồng lao động toàn thời gian'),
  (5, 'Vũ Thị Thanh Trúc', 'Tin học', 185000, 'thanhtruc.vu@saola.edu.vn', 'Cử nhân', 'Cử nhân Công nghệ thông tin', '/tai-lieu/ho-so-giao-vien/giaovien05.html', 'Tối Thứ 3 - Chủ nhật', 'Hợp đồng xác định thời hạn 12 tháng'),
  (6, 'Hoàng Đức Thịnh', 'Tiếng Nhật', 210000, 'ducthinh.hoang@saola.edu.vn', 'Thạc sĩ', 'Thạc sĩ Ngôn ngữ Nhật', '/tai-lieu/ho-so-giao-vien/giaovien06.html', 'Tối Thứ 2 - Thứ 7', 'Hợp đồng lao động toàn thời gian'),
  (7, 'Đặng Thị Mai Linh', 'Tiếng Nhật', 195000, 'mailinh.dang@saola.edu.vn', 'Cử nhân', 'Cử nhân Sư phạm tiếng Nhật', '/tai-lieu/ho-so-giao-vien/giaovien07.html', 'Tối Thứ 3 - Chủ nhật', 'Hợp đồng thỉnh giảng theo học kỳ'),
  (8, 'Bùi Văn Khánh', 'Tiếng Hàn', 220000, 'vankhanh.bui@saola.edu.vn', 'Thạc sĩ', 'Thạc sĩ Ngôn ngữ Hàn Quốc', '/tai-lieu/ho-so-giao-vien/giaovien08.html', 'Tối Thứ 2 - Thứ 7, sáng Chủ nhật', 'Hợp đồng lao động toàn thời gian'),
  (9, 'Đỗ Thị Thùy Dương', 'Tiếng Trung', 205000, 'thuyduong.do@saola.edu.vn', 'Thạc sĩ', 'Thạc sĩ Ngôn ngữ Trung Quốc', '/tai-lieu/ho-so-giao-vien/giaovien09.html', 'Tối Thứ 2 - Thứ 6', 'Hợp đồng xác định thời hạn 12 tháng'),
  (10, 'Ngô Quang Huy', 'Tiếng Pháp', 200000, 'quanghuy.ngo@saola.edu.vn', 'Cử nhân', 'Cử nhân Sư phạm tiếng Pháp', '/tai-lieu/ho-so-giao-vien/giaovien10.html', 'Tối Thứ 3 - Chủ nhật', 'Hợp đồng thỉnh giảng theo học kỳ');

INSERT INTO _seed_hv (stt, ho_ten, email, so_dien_thoai, ngay_sinh) VALUES
  (1, 'Nguyễn Minh Anh', 'minhanh.nguyen@saola.edu.vn', '0935128467', DATE '2006-03-18'),
  (2, 'Trần Gia Đông', 'giadong.tran002@saola.edu.vn', '0911000162', DATE '1997-07-08'),
  (3, 'Lê Diệu Mai', 'dieumai.le003@saola.edu.vn', '0931000199', DATE '1997-11-16'),
  (4, 'Phạm Đăng Nhân', 'dangnhan.pham004@saola.edu.vn', '0941000236', DATE '1998-03-27'),
  (5, 'Hoàng Kiều Yến', 'kieuyen.hoang005@saola.edu.vn', '0961000273', DATE '1998-08-05'),
  (6, 'Huỳnh Hữu Lâm', 'huulam.huynh006@saola.edu.vn', '0971000310', DATE '1998-12-14'),
  (7, 'Vũ Diệu Linh Ngà', 'dieulinhnga.vu007@saola.edu.vn', '0981000347', DATE '1999-04-24'),
  (8, 'Võ Công Uy', 'conguy.vo008@saola.edu.vn', '0321000384', DATE '1999-09-02'),
  (9, 'Đặng Minh An', 'minhan.dang009@saola.edu.vn', '0331000421', DATE '2000-01-11'),
  (10, 'Bùi Ngọc Đăng', 'ngocdang.bui010@saola.edu.vn', '0341000458', DATE '2000-05-21'),
  (11, 'Đỗ Ánh Minh', 'anhminh.do011@saola.edu.vn', '0351000495', DATE '2000-09-29'),
  (12, 'Hồ Thành Nam', 'thanhnam.ho012@saola.edu.vn', '0361000532', DATE '2001-02-07'),
  (13, 'Dương Thị Thu Thư', 'thithuthu.duong013@saola.edu.vn', '0371000569', DATE '2001-06-18'),
  (14, 'Lý Khắc Kiên', 'khackien.ly014@saola.edu.vn', '0381000606', DATE '2001-10-27'),
  (15, 'Đinh Khánh Ly Ngà', 'khanhlynga.dinh015@saola.edu.vn', '0391000643', DATE '2002-03-07'),
  (16, 'Đào Quang Trí', 'quangtri.dao016@saola.edu.vn', '0701000680', DATE '2002-07-16'),
  (17, 'Trịnh Khánh Anh', 'khanhanh.trinh017@saola.edu.vn', '0761000717', DATE '2002-11-24'),
  (18, 'Lương Xuân Duy', 'xuanduy.luong018@saola.edu.vn', '0771000754', DATE '2003-04-04'),
  (19, 'Tô Quỳnh My', 'quynhmy.to019@saola.edu.vn', '0781000791', DATE '2003-08-13'),
  (20, 'Tạ Tiến Minh', 'tienminh.ta020@saola.edu.vn', '0791000828', DATE '2003-12-22'),
  (21, 'Cao Thị Hồng Thư', 'thihongthu.cao021@saola.edu.vn', '0811000865', DATE '2004-05-01'),
  (22, 'Đoàn Tuấn Tuấn', 'tuantuan.doan022@saola.edu.vn', '0821000902', DATE '2004-09-09'),
  (23, 'Lâm Thanh Thương', 'thanhthuong.lam023@saola.edu.vn', '0831000939', DATE '2005-01-18'),
  (24, 'Thái Hải Luân', 'hailuan.thai024@saola.edu.vn', '0841000976', DATE '2005-05-29'),
  (25, 'La Kim Châu', 'kimchau.la025@saola.edu.vn', '0851001013', DATE '2005-10-07'),
  (26, 'Kiều Gia Dũng', 'giadung.kieu026@saola.edu.vn', '0861001050', DATE '2006-02-15'),
  (27, 'Vương Ngân My', 'nganmy.vuong027@saola.edu.vn', '0871001087', DATE '2006-06-26'),
  (28, 'Triệu Đăng Long', 'danglong.trieu028@saola.edu.vn', '0881001124', DATE '2006-11-04'),
  (29, 'Tôn Thanh Trúc Nguyệt', 'thanhtrucnguyet.ton029@saola.edu.vn', '0891001161', DATE '2007-03-15'),
  (30, 'Quách Hữu Trung', 'huutrung.quach030@saola.edu.vn', '0901001198', DATE '2007-07-24'),
  (31, 'Cù Gia Diệu', 'giadieu.cu031@saola.edu.vn', '0911001235', DATE '2007-12-02'),
  (32, 'Hà Công Kỳ', 'congky.ha032@saola.edu.vn', '0931001272', DATE '2008-04-11'),
  (33, 'Trương Hải Châu', 'haichau.truong033@saola.edu.vn', '0941001309', DATE '2008-08-20'),
  (34, 'Nghiêm Ngọc Cường', 'ngoccuong.nghiem034@saola.edu.vn', '0961001346', DATE '2008-12-29'),
  (35, 'Cấn Thị Thanh Nga', 'thithanhnga.can035@saola.edu.vn', '0971001383', DATE '2009-05-09'),
  (36, 'Nguyễn Thành Khoa', 'thanhkhoa.nguyen036@saola.edu.vn', '0981001420', DATE '2009-09-17'),
  (37, 'Lê Thị Hiền', 'thihien.le037@saola.edu.vn', '0321001457', DATE '2010-01-26'),
  (38, 'Phạm Khắc Thịnh', 'khacthinh.pham038@saola.edu.vn', '0331001494', DATE '2010-06-06'),
  (39, 'Hoàng Diệu Diệu', 'dieudieu.hoang039@saola.edu.vn', '0341001531', DATE '2010-10-15'),
  (40, 'Huỳnh Quang Bảo', 'quangbao.huynh040@saola.edu.vn', '0351001568', DATE '2011-02-23'),
  (41, 'Phan Kiều Chi', 'kieuchi.phan041@saola.edu.vn', '0361001605', DATE '2011-07-04'),
  (42, 'Vũ Xuân An', 'xuanan.vu042@saola.edu.vn', '0371001642', DATE '2011-11-12'),
  (43, 'Đặng Diệu Linh Ngân', 'dieulinhngan.dang043@saola.edu.vn', '0381001679', DATE '2012-03-22'),
  (44, 'Bùi Tiến Khang', 'tienkhang.bui044@saola.edu.vn', '0391001716', DATE '2012-07-31'),
  (45, 'Đỗ Minh Hiền', 'minhhien.do045@saola.edu.vn', '0701001753', DATE '2012-12-09'),
  (46, 'Hồ Tuấn Thắng', 'tuanthang.ho046@saola.edu.vn', '0761001790', DATE '2013-04-19'),
  (47, 'Ngô Ánh Tiên', 'anhtien.ngo047@saola.edu.vn', '0771001827', DATE '2013-08-28'),
  (48, 'Dương Hải Thành', 'haithanh.duong048@saola.edu.vn', '0781001864', DATE '2014-01-06'),
  (49, 'Đinh Thị Thu Dung', 'thithudung.dinh049@saola.edu.vn', '0791001901', DATE '2014-05-17'),
  (50, 'Đào Gia Lợi', 'gialoi.dao050@saola.edu.vn', '0811001938', DATE '2014-09-25'),
  (51, 'Trịnh Khánh Ly Ngân', 'khanhlyngan.trinh051@saola.edu.vn', '0821001975', DATE '1997-02-07'),
  (52, 'Lương Đăng Huy', 'danghuy.luong052@saola.edu.vn', '0831002012', DATE '1997-06-18'),
  (53, 'Mai Khánh Thủy', 'khanhthuy.mai053@saola.edu.vn', '0841002049', DATE '1997-10-27'),
  (54, 'Tô Hữu Tâm', 'huutam.to054@saola.edu.vn', '0851002086', DATE '1998-03-07'),
  (55, 'Cao Quỳnh Nữ', 'quynhnu.cao055@saola.edu.vn', '0861002123', DATE '1998-07-16'),
  (56, 'Đoàn Công Toàn', 'congtoan.doan056@saola.edu.vn', '0871002160', DATE '1998-11-24'),
  (57, 'Lâm Thị Hồng Dung', 'thihongdung.lam057@saola.edu.vn', '0881002197', DATE '1999-04-04'),
  (58, 'Thái Ngọc Hiệp', 'ngochiep.thai058@saola.edu.vn', '0891002234', DATE '1999-08-13'),
  (59, 'Mã Thanh Ngọc', 'thanhngoc.ma059@saola.edu.vn', '0901002271', DATE '1999-12-22'),
  (60, 'La Thành Hòa', 'thanhhoa.la060@saola.edu.vn', '0911002308', DATE '2000-05-01'),
  (61, 'Vương Kim Trâm', 'kimtram.vuong061@saola.edu.vn', '0931002345', DATE '2000-09-09'),
  (62, 'Triệu Khắc Sơn', 'khacson.trieu062@saola.edu.vn', '0941002382', DATE '2001-01-18'),
  (63, 'Tôn Ngân Nữ', 'ngannu.ton063@saola.edu.vn', '0961002419', DATE '2001-05-29'),
  (64, 'Quách Quang Tài', 'quangtai.quach064@saola.edu.vn', '0971002456', DATE '2001-10-07'),
  (65, 'Âu Thanh Trúc Giang', 'thanhtrucgiang.au065@saola.edu.vn', '0981002493', DATE '2002-02-15'),
  (66, 'Cù Xuân Thuận', 'xuanthuan.cu066@saola.edu.vn', '0321002530', DATE '2002-06-26'),
  (67, 'Trương Gia Nhi', 'gianhi.truong067@saola.edu.vn', '0331002567', DATE '2002-11-04'),
  (68, 'Nghiêm Tiến Hiếu', 'tienhieu.nghiem068@saola.edu.vn', '0341002604', DATE '2003-03-15'),
  (69, 'Cấn Hải Trâm', 'haitram.can069@saola.edu.vn', '0351002641', DATE '2003-07-24'),
  (70, 'Nguyễn Tuấn Quân', 'tuanquan.nguyen070@saola.edu.vn', '0361002678', DATE '2003-12-02'),
  (71, 'Trần Thị Thanh Sa', 'thithanhsa.tran071@saola.edu.vn', '0371002715', DATE '2004-04-11'),
  (72, 'Lê Hải Hưng', 'haihung.le072@saola.edu.vn', '0381002752', DATE '2004-08-20'),
  (73, 'Hoàng Thị Hà', 'thiha.hoang073@saola.edu.vn', '0391002789', DATE '2004-12-29'),
  (74, 'Huỳnh Gia Tấn', 'giatan.huynh074@saola.edu.vn', '0701002826', DATE '2005-05-09'),
  (75, 'Phan Diệu Nhi', 'dieunhi.phan075@saola.edu.vn', '0761002863', DATE '2005-09-17'),
  (76, 'Vũ Đăng Hào', 'danghao.vu076@saola.edu.vn', '0771002900', DATE '2006-01-26'),
  (77, 'Võ Kiều Diệp', 'kieudiep.vo077@saola.edu.vn', '0781002937', DATE '2006-06-06'),
  (78, 'Đặng Hữu Phong', 'huuphong.dang078@saola.edu.vn', '0791002974', DATE '2006-10-15'),
  (79, 'Đỗ Diệu Linh Hương Giang', 'dieulinhhuonggiang.do079@saola.edu.vn', '0811003011', DATE '2007-02-23'),
  (80, 'Hồ Công Đức', 'congduc.ho080@saola.edu.vn', '0821003048', DATE '2007-07-04'),
  (81, 'Ngô Minh Hà', 'minhha.ngo081@saola.edu.vn', '0831003085', DATE '2007-11-12'),
  (82, 'Dương Ngọc Kiệt', 'ngockiet.duong082@saola.edu.vn', '0841003122', DATE '2008-03-22'),
  (83, 'Lý Ánh Nhung', 'anhnhung.ly083@saola.edu.vn', '0851003159', DATE '2008-07-31'),
  (84, 'Đinh Thành Giang', 'thanhgiang.dinh084@saola.edu.vn', '0861003196', DATE '2008-12-09'),
  (85, 'Trịnh Thị Thu Thơ', 'thithutho.trinh085@saola.edu.vn', '0871003233', DATE '2009-04-19'),
  (86, 'Lương Khắc Phát', 'khacphat.luong086@saola.edu.vn', '0881003270', DATE '2009-08-28'),
  (87, 'Mai Khánh Ly Hương Giang', 'khanhlyhuonggiang.mai087@saola.edu.vn', '0891003307', DATE '2010-01-06'),
  (88, 'Tô Quang Việt', 'quangviet.to088@saola.edu.vn', '0901003344', DATE '2010-05-17'),
  (89, 'Tạ Khánh Hạnh', 'khanhhanh.ta089@saola.edu.vn', '0911003381', DATE '2010-09-25'),
  (90, 'Cao Xuân Khánh', 'xuankhanh.cao090@saola.edu.vn', '0931003418', DATE '2011-02-03'),
  (91, 'Lâm Quỳnh Oanh', 'quynhoanh.lam091@saola.edu.vn', '0941003455', DATE '2011-06-14'),
  (92, 'Thái Tiến Đông', 'tiendong.thai092@saola.edu.vn', '0961003492', DATE '2011-10-23'),
  (93, 'Mã Thị Hồng Thơ', 'thihongtho.ma093@saola.edu.vn', '0971003529', DATE '2012-03-02'),
  (94, 'La Tuấn Nhân', 'tuannhan.la094@saola.edu.vn', '0981003566', DATE '2012-07-11'),
  (95, 'Kiều Thanh Minh Châu', 'thanhminhchau.kieu095@saola.edu.vn', '0321003603', DATE '2012-11-19'),
  (96, 'Vương Hải Lâm', 'hailam.vuong096@saola.edu.vn', '0331003640', DATE '2013-03-30'),
  (97, 'Tôn Kim Hằng', 'kimhang.ton097@saola.edu.vn', '0341003677', DATE '2013-08-08'),
  (98, 'Quách Gia Uy', 'giauy.quach098@saola.edu.vn', '0351003714', DATE '2013-12-17'),
  (99, 'Âu Ngân Oanh', 'nganoanh.au099@saola.edu.vn', '0361003751', DATE '2014-04-27'),
  (100, 'Cù Đăng Đăng', 'dangdang.cu100@saola.edu.vn', '0371003788', DATE '2014-09-05'),
  (101, 'Hà Thanh Trúc Hân', 'thanhtruchan.ha101@saola.edu.vn', '0381003825', DATE '1997-01-18'),
  (102, 'Trương Hữu Nam', 'huunam.truong102@saola.edu.vn', '0391003862', DATE '1997-05-29'),
  (103, 'Cấn Gia Thanh Hà', 'giathanhha.can103@saola.edu.vn', '0701003899', DATE '1997-10-07'),
  (104, 'Nguyễn Công Kiên', 'congkien.nguyen104@saola.edu.vn', '0761003936', DATE '1998-02-15'),
  (105, 'Trần Hải Hằng', 'haihang.tran105@saola.edu.vn', '0771003973', DATE '1998-06-26'),
  (106, 'Lê Ngọc Trí', 'ngoctri.le106@saola.edu.vn', '0781004010', DATE '1998-11-04'),
  (107, 'Phạm Thị Thanh Phương', 'thithanhphuong.pham107@saola.edu.vn', '0791004047', DATE '1999-03-15'),
  (108, 'Hoàng Thành Duy', 'thanhduy.hoang108@saola.edu.vn', '0811004084', DATE '1999-07-24'),
  (109, 'Phan Thị Bích', 'thibich.phan109@saola.edu.vn', '0821004121', DATE '1999-12-02'),
  (110, 'Vũ Khắc Minh', 'khacminh.vu110@saola.edu.vn', '0831004158', DATE '2000-04-11'),
  (111, 'Võ Diệu Thanh Hà', 'dieuthanhha.vo111@saola.edu.vn', '0841004195', DATE '2000-08-20'),
  (112, 'Đặng Quang Tuấn', 'quangtuan.dang112@saola.edu.vn', '0851004232', DATE '2000-12-29'),
  (113, 'Bùi Kiều Hồng', 'kieuhong.bui113@saola.edu.vn', '0861004269', DATE '2001-05-09'),
  (114, 'Đỗ Xuân Luân', 'xuanluan.do114@saola.edu.vn', '0871004306', DATE '2001-09-17'),
  (115, 'Ngô Diệu Linh Quỳnh', 'dieulinhquynh.ngo115@saola.edu.vn', '0881004343', DATE '2002-01-26'),
  (116, 'Dương Tiến Dũng', 'tiendung.duong116@saola.edu.vn', '0891004380', DATE '2002-06-06'),
  (117, 'Lý Minh Bích', 'minhbich.ly117@saola.edu.vn', '0901004417', DATE '2002-10-15'),
  (118, 'Đinh Tuấn Long', 'tuanlong.dinh118@saola.edu.vn', '0911004454', DATE '2003-02-23'),
  (119, 'Đào Ánh Khánh An', 'anhkhanhan.dao119@saola.edu.vn', '0931004491', DATE '2003-07-04'),
  (120, 'Trịnh Hải Trung', 'haitrung.trinh120@saola.edu.vn', '0941004528', DATE '2003-11-12'),
  (121, 'Mai Thị Thu Hương', 'thithuhuong.mai121@saola.edu.vn', '0961004565', DATE '2004-03-22'),
  (122, 'Tô Gia Kỳ', 'giaky.to122@saola.edu.vn', '0971004602', DATE '2004-07-31'),
  (123, 'Tạ Khánh Ly Quỳnh', 'khanhlyquynh.ta123@saola.edu.vn', '0981004639', DATE '2004-12-09'),
  (124, 'Cao Đăng Cường', 'dangcuong.cao124@saola.edu.vn', '0321004676', DATE '2005-04-19'),
  (125, 'Đoàn Khánh Loan', 'khanhloan.doan125@saola.edu.vn', '0331004713', DATE '2005-08-28'),
  (126, 'Lâm Hữu Khoa', 'huukhoa.lam126@saola.edu.vn', '0341004750', DATE '2006-01-06'),
  (127, 'Mã Quỳnh Bảo Trâm', 'quynhbaotram.ma127@saola.edu.vn', '0351004787', DATE '2006-05-17'),
  (128, 'La Công Thịnh', 'congthinh.la128@saola.edu.vn', '0361004824', DATE '2006-09-25'),
  (129, 'Kiều Thị Hồng Hương', 'thihonghuong.kieu129@saola.edu.vn', '0371004861', DATE '2007-02-03'),
  (130, 'Vương Ngọc Bảo', 'ngocbao.vuong130@saola.edu.vn', '0381004898', DATE '2007-06-14'),
  (131, 'Triệu Thanh Thảo', 'thanhthao.trieu131@saola.edu.vn', '0391004935', DATE '2007-10-23'),
  (132, 'Tôn Thành An', 'thanhan.ton132@saola.edu.vn', '0701004972', DATE '2008-03-02'),
  (133, 'Âu Kim Thu', 'kimthu.au133@saola.edu.vn', '0761005009', DATE '2008-07-11'),
  (134, 'Cù Khắc Khang', 'khackhang.cu134@saola.edu.vn', '0771005046', DATE '2008-11-19'),
  (135, 'Hà Ngân Bảo Trâm', 'nganbaotram.ha135@saola.edu.vn', '0781005083', DATE '2009-03-30'),
  (136, 'Trương Quang Thắng', 'quangthang.truong136@saola.edu.vn', '0791005120', DATE '2009-08-08'),
  (137, 'Nghiêm Thanh Trúc Lan', 'thanhtruclan.nghiem137@saola.edu.vn', '0811005157', DATE '2009-12-17'),
  (138, 'Cấn Xuân Thành', 'xuanthanh.can138@saola.edu.vn', '0821005194', DATE '2010-04-27'),
  (139, 'Trần Gia Trang', 'giatrang.tran139@saola.edu.vn', '0831005231', DATE '2010-09-05'),
  (140, 'Lê Tiến Lợi', 'tienloi.le140@saola.edu.vn', '0841005268', DATE '2011-01-14'),
  (141, 'Phạm Hải Thu', 'haithu.pham141@saola.edu.vn', '0851005305', DATE '2011-05-25'),
  (142, 'Hoàng Tuấn Huy', 'tuanhuy.hoang142@saola.edu.vn', '0861005342', DATE '2011-10-03'),
  (143, 'Huỳnh Thị Thanh Thùy Dung', 'thithanhthuydung.huynh143@saola.edu.vn', '0871005379', DATE '2012-02-11'),
  (144, 'Phan Hải Tâm', 'haitam.phan144@saola.edu.vn', '0881005416', DATE '2012-06-21'),
  (145, 'Võ Thị Linh', 'thilinh.vo145@saola.edu.vn', '0891005453', DATE '2012-10-30'),
  (146, 'Đặng Gia Toàn', 'giatoan.dang146@saola.edu.vn', '0901005490', DATE '2013-03-10'),
  (147, 'Bùi Diệu Trang', 'dieutrang.bui147@saola.edu.vn', '0911005527', DATE '2013-07-19'),
  (148, 'Đỗ Đăng Hiệp', 'danghiep.do148@saola.edu.vn', '0931005564', DATE '2013-11-27'),
  (149, 'Hồ Kiều Xuân', 'kieuxuan.ho149@saola.edu.vn', '0941005601', DATE '2014-04-07'),
  (150, 'Ngô Hữu Hòa', 'huuhoa.ngo150@saola.edu.vn', '0961005638', DATE '2014-08-16'),
  (151, 'Lý Diệu Linh Ngọc Hân', 'dieulinhngochan.ly151@saola.edu.vn', '0971005675', DATE '2014-12-25'),
  (152, 'Đinh Công Sơn', 'congson.dinh152@saola.edu.vn', '0981005712', DATE '1997-05-09'),
  (153, 'Đào Minh Linh', 'minhlinh.dao153@saola.edu.vn', '0321005749', DATE '1997-09-17'),
  (154, 'Trịnh Ngọc Tài', 'ngoctai.trinh154@saola.edu.vn', '0331005786', DATE '1998-01-26'),
  (155, 'Lương Ánh Uyên', 'anhuyen.luong155@saola.edu.vn', '0341005823', DATE '1998-06-06'),
  (156, 'Mai Thành Thuận', 'thanhthuan.mai156@saola.edu.vn', '0351005860', DATE '1998-10-15'),
  (157, 'Tạ Thị Thu Ý', 'thithuy.ta157@saola.edu.vn', '0361005897', DATE '1999-02-23'),
  (158, 'Cao Khắc Hiếu', 'khachieu.cao158@saola.edu.vn', '0371005934', DATE '1999-07-04'),
  (159, 'Đoàn Khánh Ly Ngọc Hân', 'khanhlyngochan.doan159@saola.edu.vn', '0381005971', DATE '1999-11-12'),
  (160, 'Lâm Quang Quân', 'quangquan.lam160@saola.edu.vn', '0391006008', DATE '2000-03-22'),
  (161, 'Thái Khánh Ly', 'khanhly.thai161@saola.edu.vn', '0701006045', DATE '2000-07-31'),
  (162, 'Mã Xuân Hưng', 'xuanhung.ma162@saola.edu.vn', '0761006082', DATE '2000-12-09'),
  (163, 'Kiều Quỳnh Vy', 'quynhvy.kieu163@saola.edu.vn', '0771006119', DATE '2001-04-19'),
  (164, 'Vương Tiến Tấn', 'tientan.vuong164@saola.edu.vn', '0781006156', DATE '2001-08-28'),
  (165, 'Triệu Thị Hồng Ý', 'thihongy.trieu165@saola.edu.vn', '0791006193', DATE '2002-01-06'),
  (166, 'Tôn Tuấn Hào', 'tuanhao.ton166@saola.edu.vn', '0811006230', DATE '2002-05-17'),
  (167, 'Quách Thanh Phương Thảo', 'thanhphuongthao.quach167@saola.edu.vn', '0821006267', DATE '2002-09-25'),
  (168, 'Âu Hải Phong', 'haiphong.au168@saola.edu.vn', '0831006304', DATE '2003-02-03'),
  (169, 'Hà Kim Mai', 'kimmai.ha169@saola.edu.vn', '0841006341', DATE '2003-06-14'),
  (170, 'Trương Gia Đức', 'giaduc.truong170@saola.edu.vn', '0851006378', DATE '2003-10-23'),
  (171, 'Nghiêm Ngân Vy', 'nganvy.nghiem171@saola.edu.vn', '0861006415', DATE '2004-03-02'),
  (172, 'Cấn Đăng Kiệt', 'dangkiet.can172@saola.edu.vn', '0871006452', DATE '2004-07-11'),
  (173, 'Nguyễn Thanh Trúc Tuyết', 'thanhtructuyet.nguyen173@saola.edu.vn', '0881006489', DATE '2004-11-19'),
  (174, 'Trần Hữu Giang', 'huugiang.tran174@saola.edu.vn', '0891006526', DATE '2005-03-30'),
  (175, 'Phạm Gia An', 'giaan.pham175@saola.edu.vn', '0901006563', DATE '2005-08-08'),
  (176, 'Hoàng Công Phát', 'congphat.hoang176@saola.edu.vn', '0911006600', DATE '2005-12-17'),
  (177, 'Huỳnh Hải Mai', 'haimai.huynh177@saola.edu.vn', '0931006637', DATE '2006-04-27'),
  (178, 'Phan Ngọc Việt', 'ngocviet.phan178@saola.edu.vn', '0941006674', DATE '2006-09-05'),
  (179, 'Vũ Thị Thanh Yến', 'thithanhyen.vu179@saola.edu.vn', '0961006711', DATE '2007-01-14'),
  (180, 'Võ Thành Khánh', 'thanhkhanh.vo180@saola.edu.vn', '0971006748', DATE '2007-05-25'),
  (181, 'Bùi Thị Ngà', 'thinga.bui181@saola.edu.vn', '0981006785', DATE '2007-10-03'),
  (182, 'Đỗ Khắc Đông', 'khacdong.do182@saola.edu.vn', '0321006822', DATE '2008-02-11'),
  (183, 'Hồ Diệu An', 'dieuan.ho183@saola.edu.vn', '0331006859', DATE '2008-06-21'),
  (184, 'Ngô Quang Nhân', 'quangnhan.ngo184@saola.edu.vn', '0341006896', DATE '2008-10-30'),
  (185, 'Dương Kiều Minh', 'kieuminh.duong185@saola.edu.vn', '0351006933', DATE '2009-03-10'),
  (186, 'Lý Xuân Lâm', 'xuanlam.ly186@saola.edu.vn', '0361006970', DATE '2009-07-19'),
  (187, 'Đào Diệu Linh Thư', 'dieulinhthu.dao187@saola.edu.vn', '0371007007', DATE '2009-11-27'),
  (188, 'Trịnh Tiến Uy', 'tienuy.trinh188@saola.edu.vn', '0381007044', DATE '2010-04-07'),
  (189, 'Lương Minh Ngà', 'minhnga.luong189@saola.edu.vn', '0391007081', DATE '2010-08-16'),
  (190, 'Mai Tuấn Đăng', 'tuandang.mai190@saola.edu.vn', '0701007118', DATE '2010-12-25'),
  (191, 'Tô Ánh Anh', 'anhanh.to191@saola.edu.vn', '0761007155', DATE '2011-05-05'),
  (192, 'Tạ Hải Nam', 'hainam.ta192@saola.edu.vn', '0771007192', DATE '2011-09-13'),
  (193, 'Đoàn Thị Thu My', 'thithumy.doan193@saola.edu.vn', '0781007229', DATE '2012-01-22'),
  (194, 'Lâm Gia Kiên', 'giakien.lam194@saola.edu.vn', '0791007266', DATE '2012-06-01'),
  (195, 'Thái Khánh Ly Thư', 'khanhlythu.thai195@saola.edu.vn', '0811007303', DATE '2012-10-10'),
  (196, 'Mã Đăng Trí', 'dangtri.ma196@saola.edu.vn', '0821007340', DATE '2013-02-18'),
  (197, 'La Khánh Thương', 'khanhthuong.la197@saola.edu.vn', '0831007377', DATE '2013-06-29'),
  (198, 'Kiều Hữu Duy', 'huuduy.kieu198@saola.edu.vn', '0841007414', DATE '2013-11-07'),
  (199, 'Triệu Quỳnh Châu', 'quynhchau.trieu199@saola.edu.vn', '0851007451', DATE '2014-03-18'),
  (200, 'Tôn Công Minh', 'congminh.ton200@saola.edu.vn', '0861007488', DATE '2014-07-27'),
  (201, 'Quách Thị Hồng My', 'thihongmy.quach201@saola.edu.vn', '0871007525', DATE '2014-12-05'),
  (202, 'Âu Ngọc Tuấn', 'ngoctuan.au202@saola.edu.vn', '0881007562', DATE '1997-04-19'),
  (203, 'Cù Thanh Nguyệt', 'thanhnguyet.cu203@saola.edu.vn', '0891007599', DATE '1997-08-28'),
  (204, 'Hà Thành Luân', 'thanhluan.ha204@saola.edu.vn', '0901007636', DATE '1998-01-06'),
  (205, 'Nghiêm Kim Diệu', 'kimdieu.nghiem205@saola.edu.vn', '0911007673', DATE '1998-05-17'),
  (206, 'Cấn Khắc Dũng', 'khacdung.can206@saola.edu.vn', '0931007710', DATE '1998-09-25'),
  (207, 'Nguyễn Ngân Châu', 'nganchau.nguyen207@saola.edu.vn', '0941007747', DATE '1999-02-03'),
  (208, 'Trần Quang Long', 'quanglong.tran208@saola.edu.vn', '0961007784', DATE '1999-06-14'),
  (209, 'Lê Thanh Trúc Nga', 'thanhtrucnga.le209@saola.edu.vn', '0971007821', DATE '1999-10-23'),
  (210, 'Phạm Xuân Trung', 'xuantrung.pham210@saola.edu.vn', '0981007858', DATE '2000-03-02'),
  (211, 'Huỳnh Gia Hiền', 'giahien.huynh211@saola.edu.vn', '0321007895', DATE '2000-07-11'),
  (212, 'Phan Tiến Kỳ', 'tienky.phan212@saola.edu.vn', '0331007932', DATE '2000-11-19'),
  (213, 'Vũ Hải Diệu', 'haidieu.vu213@saola.edu.vn', '0341007969', DATE '2001-03-30'),
  (214, 'Võ Tuấn Cường', 'tuancuong.vo214@saola.edu.vn', '0351008006', DATE '2001-08-08'),
  (215, 'Đặng Thị Thanh Chi', 'thithanhchi.dang215@saola.edu.vn', '0361008043', DATE '2001-12-17'),
  (216, 'Bùi Hải Khoa', 'haikhoa.bui216@saola.edu.vn', '0371008080', DATE '2002-04-27'),
  (217, 'Hồ Thị Ngân', 'thingan.ho217@saola.edu.vn', '0381008117', DATE '2002-09-05'),
  (218, 'Ngô Gia Thịnh', 'giathinh.ngo218@saola.edu.vn', '0391008154', DATE '2003-01-14'),
  (219, 'Dương Diệu Hiền', 'dieuhien.duong219@saola.edu.vn', '0701008191', DATE '2003-05-25'),
  (220, 'Lý Đăng Bảo', 'dangbao.ly220@saola.edu.vn', '0761008228', DATE '2003-10-03'),
  (221, 'Đinh Kiều Tiên', 'kieutien.dinh221@saola.edu.vn', '0771008265', DATE '2004-02-11'),
  (222, 'Đào Hữu An', 'huuan.dao222@saola.edu.vn', '0781008302', DATE '2004-06-21'),
  (223, 'Lương Diệu Linh Dung', 'dieulinhdung.luong223@saola.edu.vn', '0791008339', DATE '2004-10-30'),
  (224, 'Mai Công Khang', 'congkhang.mai224@saola.edu.vn', '0811008376', DATE '2005-03-10'),
  (225, 'Tô Minh Ngân', 'minhngan.to225@saola.edu.vn', '0821008413', DATE '2005-07-19'),
  (226, 'Tạ Ngọc Thắng', 'ngocthang.ta226@saola.edu.vn', '0831008450', DATE '2005-11-27'),
  (227, 'Cao Ánh Thủy', 'anhthuy.cao227@saola.edu.vn', '0841008487', DATE '2006-04-07'),
  (228, 'Đoàn Thành Thành', 'thanhthanh.doan228@saola.edu.vn', '0851008524', DATE '2006-08-16'),
  (229, 'Thái Thị Thu Nữ', 'thithunu.thai229@saola.edu.vn', '0861008561', DATE '2006-12-25'),
  (230, 'Mã Khắc Lợi', 'khacloi.ma230@saola.edu.vn', '0871008598', DATE '2007-05-05'),
  (231, 'La Khánh Ly Dung', 'khanhlydung.la231@saola.edu.vn', '0881008635', DATE '2007-09-13'),
  (232, 'Kiều Quang Huy', 'quanghuy.kieu232@saola.edu.vn', '0891008672', DATE '2008-01-22'),
  (233, 'Vương Khánh Ngọc', 'khanhngoc.vuong233@saola.edu.vn', '0901008709', DATE '2008-06-01'),
  (234, 'Triệu Xuân Tâm', 'xuantam.trieu234@saola.edu.vn', '0911008746', DATE '2008-10-10'),
  (235, 'Quách Quỳnh Trâm', 'quynhtram.quach235@saola.edu.vn', '0931008783', DATE '2009-02-18'),
  (236, 'Âu Tiến Toàn', 'tientoan.au236@saola.edu.vn', '0941008820', DATE '2009-06-29'),
  (237, 'Cù Thị Hồng Nữ', 'thihongnu.cu237@saola.edu.vn', '0961008857', DATE '2009-11-07'),
  (238, 'Hà Tuấn Hiệp', 'tuanhiep.ha238@saola.edu.vn', '0971008894', DATE '2010-03-18'),
  (239, 'Trương Thanh Giang', 'thanhgiang.truong239@saola.edu.vn', '0981008931', DATE '2010-07-27'),
  (240, 'Nghiêm Hải Hòa', 'haihoa.nghiem240@saola.edu.vn', '0321008968', DATE '2010-12-05'),
  (241, 'Nguyễn Kim Nhi', 'kimnhi.nguyen241@saola.edu.vn', '0331009005', DATE '2011-04-15'),
  (242, 'Trần Gia Sơn', 'giason.tran242@saola.edu.vn', '0341009042', DATE '2011-08-24'),
  (243, 'Lê Ngân Trâm', 'ngantram.le243@saola.edu.vn', '0351009079', DATE '2012-01-02'),
  (244, 'Phạm Đăng Tài', 'dangtai.pham244@saola.edu.vn', '0361009116', DATE '2012-05-12'),
  (245, 'Hoàng Thanh Trúc Sa', 'thanhtrucsa.hoang245@saola.edu.vn', '0371009153', DATE '2012-09-20'),
  (246, 'Huỳnh Hữu Thuận', 'huuthuan.huynh246@saola.edu.vn', '0381009190', DATE '2013-01-29'),
  (247, 'Vũ Gia Hà', 'giaha.vu247@saola.edu.vn', '0391009227', DATE '2013-06-09'),
  (248, 'Võ Công Hiếu', 'conghieu.vo248@saola.edu.vn', '0701009264', DATE '2013-10-18'),
  (249, 'Đặng Hải Nhi', 'hainhi.dang249@saola.edu.vn', '0761009301', DATE '2014-02-26'),
  (250, 'Bùi Ngọc Quân', 'ngocquan.bui250@saola.edu.vn', '0771009338', DATE '2014-07-07');

-- ------------------------------------------------------------
-- 1. NGUOI DUNG
-- ------------------------------------------------------------
INSERT INTO "NguoiDung" ("TenDangNhap", "MatKhau", "Email", "VaiTro", "HoTen", "TrangThai")
VALUES
  ('admin', '$2b$10$p8EFukW1cRrLJksKI4uvFuuY.xtHdHVj.3Fzc0n0vKPpGo7oCxD4S', 'admin@saola.edu.vn', 'ADMIN', 'Nguyễn Quốc Việt', TRUE),
  ('phuhuynh1', '$2b$10$FLrpf/W7t//4/P63nRjWRuAEoXNdz8v0EaNCvtkwBNnt/71JBqVHy', 'hongnhung.nguyen@saola.edu.vn', 'PHU_HUYNH', 'Nguyễn Thị Hồng Nhung', TRUE)
ON CONFLICT ("TenDangNhap") DO NOTHING;

INSERT INTO "NguoiDung" ("TenDangNhap", "MatKhau", "Email", "VaiTro", "HoTen", "TrangThai")
SELECT
  'giaovien' || lpad(g.stt::text, 2, '0'),
  '$2b$10$a06m7hCcW2FxfZHQPnxWG.4geuelw2/J1BR5Sfy6eku2SNqA5UHbG',
  g.email,
  'GIAO_VIEN',
  g.ho_ten,
  TRUE
FROM _seed_gv g
ON CONFLICT ("TenDangNhap") DO NOTHING;

INSERT INTO "NguoiDung" ("TenDangNhap", "MatKhau", "Email", "VaiTro", "HoTen", "TrangThai")
SELECT
  'hocvien' || lpad(h.stt::text, 3, '0'),
  '$2b$10$yHregaW05t0jiHtaDSVPeenMov9fgFvliYxda3EBYqb253nLUx7u.',
  h.email,
  'HOC_VIEN',
  h.ho_ten,
  TRUE
FROM _seed_hv h
ON CONFLICT ("TenDangNhap") DO NOTHING;

-- ------------------------------------------------------------
-- 2. GIAO VIEN
-- ------------------------------------------------------------
INSERT INTO "GiaoVien" ("NguoiDungId", "HoTen", "ChuyenMon", "ThuLaoMoiTiet",
  "TrinhDo", "BangCap", "CvUrl", "LichLamViec", "HopDong")
SELECT
  nd."NguoiDungId",
  g.ho_ten,
  g.chuyen_mon,
  g.thu_lao,
  g.trinh_do,
  g.bang_cap,
  g.cv_url,
  g.lich_lam_viec,
  g.hop_dong
FROM _seed_gv g
JOIN "NguoiDung" nd ON nd."TenDangNhap" = 'giaovien' || lpad(g.stt::text, 2, '0')
WHERE NOT EXISTS (
  SELECT 1 FROM "GiaoVien" gv WHERE gv."NguoiDungId" = nd."NguoiDungId"
);

-- ------------------------------------------------------------
-- 3. HOC VIEN
-- ------------------------------------------------------------
INSERT INTO "HocVien" ("NguoiDungId", "HoTen", "NgaySinh", "SoDienThoai")
SELECT
  nd."NguoiDungId",
  h.ho_ten,
  h.ngay_sinh,
  h.so_dien_thoai
FROM _seed_hv h
JOIN "NguoiDung" nd ON nd."TenDangNhap" = 'hocvien' || lpad(h.stt::text, 3, '0')
WHERE NOT EXISTS (
  SELECT 1 FROM "HocVien" hv WHERE hv."NguoiDungId" = nd."NguoiDungId"
);

-- Lien ket tai khoan phu huynh demo voi hoc vien hocvien001 (Nguyen Minh Anh)
UPDATE "HocVien"
SET "PhuHuynhNguoiDungId" = (
  SELECT "NguoiDungId" FROM "NguoiDung" WHERE "TenDangNhap" = 'phuhuynh1'
)
WHERE "HocVienId" = (
  SELECT hv."HocVienId"
  FROM "HocVien" hv
  JOIN "NguoiDung" nd ON nd."NguoiDungId" = hv."NguoiDungId"
  WHERE nd."TenDangNhap" = 'hocvien001'
)
AND "PhuHuynhNguoiDungId" IS NULL;

-- ------------------------------------------------------------
-- 4. PHONG HOC
-- ------------------------------------------------------------
INSERT INTO "PhongHoc" ("TenPhong", "SucChua")
VALUES
  ('P101', 30), ('P102', 30), ('P103', 30), ('P104', 30),
  ('Lab01', 25), ('Lab02', 25), ('P201', 40), ('P202', 40)
ON CONFLICT ("TenPhong") DO NOTHING;

-- ------------------------------------------------------------
-- 5. MON HOC + KHOA HOC
-- ------------------------------------------------------------
INSERT INTO "MonHoc" ("Ten")
VALUES
  ('Tiếng Anh'), ('Tin học'), ('Tiếng Nhật'),
  ('Tiếng Hàn'), ('Tiếng Trung'), ('Tiếng Pháp')
ON CONFLICT ("Ten") DO NOTHING;

INSERT INTO "KhoaHoc" ("MonId", "Ten", "TrinhDo", "MoTa", "SoBuoi", "HocPhi")
SELECT m."MonHocId", v.ten, v.trinh_do, v.mo_ta, 20, v.hoc_phi
FROM (VALUES
  (1, 'Tiếng Anh', 'Tiếng Anh giao tiếp A1', 'A1', 'Khóa học nền tảng dành cho người mới bắt đầu, rèn phản xạ nghe – nói theo các chủ đề quen thuộc hằng ngày.', 3000000),
  (2, 'Tin học', 'Tin học văn phòng MOS', 'Cơ bản', 'Thành thạo Word, Excel và PowerPoint phục vụ học tập, công việc; định hướng luyện thi chứng chỉ MOS.', 2500000),
  (3, 'Tiếng Nhật', 'Tiếng Nhật N5', 'N5', 'Xây dựng nền tảng từ vựng, ngữ pháp và luyện nghe – nói theo chuẩn kỳ thi năng lực tiếng Nhật N5.', 3500000),
  (4, 'Tiếng Hàn', 'Tiếng Hàn sơ cấp 1', 'Sơ cấp 1', 'Làm quen bảng chữ cái Hangul, phát âm chuẩn và các mẫu câu giao tiếp cơ bản trong đời sống.', 3200000),
  (5, 'Tiếng Trung', 'Tiếng Trung HSK 1', 'HSK 1', 'Nắm vững phát âm, thanh điệu và 150 từ vựng HSK 1 để giao tiếp trong các tình huống cơ bản.', 3000000),
  (6, 'Tiếng Pháp', 'Tiếng Pháp A1', 'A1', 'Khóa nhập môn tiếng Pháp: bảng chữ cái, phát âm, mẫu câu chào hỏi và giao tiếp hằng ngày.', 3300000)
) AS v(thu_tu, mon, ten, trinh_do, mo_ta, hoc_phi)
JOIN "MonHoc" m ON m."Ten" = v.mon
WHERE NOT EXISTS (
  SELECT 1 FROM "KhoaHoc" k WHERE k."Ten" = v.ten
)
ORDER BY v.thu_tu;

-- 5b. Don gia thu lao theo (mon hoc, trinh do giao vien) - don vi dong/tiet 45 phut
INSERT INTO "DonGiaThuLao" ("MonHocId", "TrinhDo", "DonGiaMoiTiet", "GhiChu")
SELECT m."MonHocId", v.trinh_do, v.don_gia, v.ghi_chu
FROM (VALUES
  ('Tiếng Anh', 'Cử nhân', 170000, 'Đơn giá dạy tiết 45 phút cho giáo viên trình độ Cử nhân'),
  ('Tiếng Anh', 'Thạc sĩ', 200000, 'Đơn giá dạy tiết 45 phút cho giáo viên trình độ Thạc sĩ'),
  ('Tin học', 'Cử nhân', 175000, 'Đơn giá dạy tiết 45 phút cho giáo viên trình độ Cử nhân'),
  ('Tin học', 'Thạc sĩ', 205000, 'Đơn giá dạy tiết 45 phút cho giáo viên trình độ Thạc sĩ'),
  ('Tiếng Nhật', 'Cử nhân', 180000, 'Đơn giá dạy tiết 45 phút cho giáo viên trình độ Cử nhân'),
  ('Tiếng Nhật', 'Thạc sĩ', 210000, 'Đơn giá dạy tiết 45 phút cho giáo viên trình độ Thạc sĩ'),
  ('Tiếng Hàn', 'Cử nhân', 180000, 'Đơn giá dạy tiết 45 phút cho giáo viên trình độ Cử nhân'),
  ('Tiếng Hàn', 'Thạc sĩ', 210000, 'Đơn giá dạy tiết 45 phút cho giáo viên trình độ Thạc sĩ'),
  ('Tiếng Trung', 'Cử nhân', 175000, 'Đơn giá dạy tiết 45 phút cho giáo viên trình độ Cử nhân'),
  ('Tiếng Trung', 'Thạc sĩ', 205000, 'Đơn giá dạy tiết 45 phút cho giáo viên trình độ Thạc sĩ'),
  ('Tiếng Pháp', 'Cử nhân', 180000, 'Đơn giá dạy tiết 45 phút cho giáo viên trình độ Cử nhân'),
  ('Tiếng Pháp', 'Thạc sĩ', 210000, 'Đơn giá dạy tiết 45 phút cho giáo viên trình độ Thạc sĩ')
) AS v(mon, trinh_do, don_gia, ghi_chu)
JOIN "MonHoc" m ON m."Ten" = v.mon
ON CONFLICT ("MonHocId", "TrinhDo") DO NOTHING;

-- ------------------------------------------------------------
-- 6. LOP HOC (20 lop, 8 dot khai giang cach nhau 21 ngay, neo quanh ngay hom nay)
--    Dot 0: da ket thuc (buoi dau = hom nay - 84 ngay); dot 1..3: dang hoc;
--    dot 4: dang hoc / khai giang hom nay hoac vai ngay toi; dot 5..7: sap khai giang.
--    KhaiGiang, BeGiang va TrangThai duoc chot lai theo buoi hoc dau/cuoi o buoc 9.
-- ------------------------------------------------------------

DO $$
DECLARE
  v_khoa INTEGER[];
  v_gv INTEGER[];
  v_phong INTEGER[];
  v_teacher_by_class INTEGER[] := ARRAY[1, 4, 6, 8, 9, 10, 2, 5, 7, 8, 9, 10, 3, 4, 6, 8, 9, 10, 1, 5];
  v_today DATE := (((CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh'))::date);
  i INTEGER;
  v_start DATE;
  v_ma TEXT;
  v_trang_thai TEXT;
BEGIN
  SELECT array_agg("KhoaHocId" ORDER BY "KhoaHocId") INTO v_khoa FROM "KhoaHoc";
  SELECT array_agg("GiaoVienId" ORDER BY "GiaoVienId") INTO v_gv FROM "GiaoVien";
  SELECT array_agg("PhongHocId" ORDER BY "PhongHocId") INTO v_phong FROM "PhongHoc";

  FOR i IN 1..20 LOOP
    v_start := v_today - 84 + ((i - 1) % 8) * 21;
    -- Ma lop de nhan biet: <MA NGON NGU><BAC>-<STT>-<NAM KHAI GIANG>
    -- (ENG Anh / IT Tin hoc / JP Nhat / KR Han / CN Trung / FR Phap xoay vong 6 khoa;
    --  bac 1 = khoa dau tien cua mon, STT = so thu tu lop cung ngon ngu + bac, nam = nam khai giang).
    v_ma := (ARRAY['ENG','IT','JP','KR','CN','FR'])[1 + ((i - 1) % 6)]
            || '1-' || lpad((((i - 1) / 6) + 1)::text, 2, '0')
            || '-' || to_char(v_start, 'YYYY');
    v_trang_thai := CASE WHEN v_start > v_today THEN 'SAP_KHAI_GIANG' ELSE 'DANG_HOC' END;

    INSERT INTO "LopHoc" (
      "KhoaHocId", "MaLop", "GiaoVienId", "PhongId",
      "SiSoToiDa", "KhaiGiang", "BeGiang", "TrangThai", "HeSoKho"
    )
    VALUES (
      v_khoa[1 + ((i - 1) % array_length(v_khoa, 1))],
      v_ma,
      v_gv[v_teacher_by_class[i]],
      v_phong[1 + ((i - 1) % array_length(v_phong, 1))],
      30,
      v_start,
      v_start + 84,
      v_trang_thai,
      CASE ((i - 1) % 6)
        WHEN 0 THEN 1.00  -- Tiếng Anh giao tiếp A1
        WHEN 1 THEN 1.05  -- Tin học văn phòng MOS
        WHEN 2 THEN 1.15  -- Tiếng Nhật N5
        WHEN 3 THEN 1.10  -- Tiếng Hàn sơ cấp 1
        WHEN 4 THEN 1.15  -- Tiếng Trung HSK 1
        ELSE 1.10         -- Tiếng Pháp A1
      END
    )
    ON CONFLICT ("MaLop") DO NOTHING;
  END LOOP;
END $$;


-- ------------------------------------------------------------
-- 7. LICH HOC (2 buoi/tuan: 1 ngay trong tuan + Chu nhat)
--    Cot "ThuTrongTuan" luu 2..8 (2 = Thu Hai ... 7 = Thu Bay, 8 = Chu Nhat),
--    API tra ve 1..7 (tru 1). Bang thu duoc xep de khong trung giao vien / phong hoc.
-- ------------------------------------------------------------

DO $$
DECLARE
  r RECORD;
  i INTEGER := 0;
  v_thu SMALLINT;
  v_gio_bd TIME;
  v_cn TIME;
  v_thu_by_class SMALLINT[] := ARRAY[2, 3, 4, 5, 6, 7, 2, 3, 4, 6, 5, 7, 2, 3, 4, 5, 6, 4, 2, 3];
BEGIN
  FOR r IN SELECT "LopHocId" FROM "LopHoc" ORDER BY "LopHocId" LOOP
    i := i + 1;
    v_thu := v_thu_by_class[i];
    v_gio_bd := CASE WHEN i <= 10 THEN TIME '18:00' ELSE TIME '19:45' END;
    v_cn := CASE (i - 1) / 8
              WHEN 0 THEN TIME '08:00'
              WHEN 1 THEN TIME '09:45'
              ELSE TIME '13:30'
            END;

    INSERT INTO "LichLop" ("LopHocId", "ThuTrongTuan", "GioBatDau", "GioKetThuc")
    SELECT r."LopHocId", v_thu, v_gio_bd, v_gio_bd + INTERVAL '90 minutes'
    WHERE NOT EXISTS (
      SELECT 1 FROM "LichLop" ll
      WHERE ll."LopHocId" = r."LopHocId"
        AND ll."ThuTrongTuan" = v_thu
    );

    INSERT INTO "LichLop" ("LopHocId", "ThuTrongTuan", "GioBatDau", "GioKetThuc")
    SELECT r."LopHocId", 8::SMALLINT, v_cn, v_cn + INTERVAL '90 minutes'
    WHERE NOT EXISTS (
      SELECT 1 FROM "LichLop" ll
      WHERE ll."LopHocId" = r."LopHocId"
        AND ll."ThuTrongTuan" = 8
    );
  END LOOP;
END $$;


-- ------------------------------------------------------------
-- 8. BUOI HOC (20 buoi/lop = 400 buoi, sinh theo dung thu trong LichLop)
-- ------------------------------------------------------------

INSERT INTO "BuoiHoc" ("LopHocId", "Ngay", "SoThuTu", "TrangThai", "GhiChu")
SELECT
  x."LopHocId",
  x.ngay,
  x.so_thu_tu,
  'DaLenLich',
  NULL
FROM (
  SELECT
    ll."LopHocId",
    d::date AS ngay,
    row_number() OVER (PARTITION BY ll."LopHocId" ORDER BY d) AS so_thu_tu
  FROM "LichLop" ll
  JOIN "LopHoc" l ON l."LopHocId" = ll."LopHocId"
  CROSS JOIN LATERAL generate_series(l."KhaiGiang", l."BeGiang", interval '1 day') AS d
  WHERE EXTRACT(ISODOW FROM d)::int + 1 = ll."ThuTrongTuan"
) x
WHERE x.so_thu_tu <= 20
  AND NOT EXISTS (
    SELECT 1 FROM "BuoiHoc" b
    WHERE b."LopHocId" = x."LopHocId" AND b."Ngay" = x.ngay
  );


-- ------------------------------------------------------------
-- 9. CHOT TRANG THAI BUOI HOC / LOP HOC THEO GIO VIET NAM
--    - Buoi hoc chi "DaHoanThanh" khi da qua gio ket thuc thuc te.
--    - KhaiGiang = ngay buoi hoc dau tien; BeGiang = ngay buoi hoc cuoi cung;
--      lop DA_KET_THUC khi buoi cuoi da ket thuc, SAP_KHAI_GIANG khi buoi dau o tuong lai.
-- ------------------------------------------------------------

-- 9a. Huy 2 buoi hoc sap dien ra (uu tien lop cua hoc vien demo CN1-01-2026, ENG1-04-2026) de minh hoa trang thai "Da huy"
WITH ung_vien AS (
  SELECT u."BuoiHocId"
  FROM (
    SELECT DISTINCT ON (b."LopHocId")
      b."BuoiHocId",
      l."MaLop"
    FROM "BuoiHoc" b
    JOIN "LopHoc" l ON l."LopHocId" = b."LopHocId"
    JOIN "LichLop" ll ON ll."LopHocId" = b."LopHocId"
      AND ll."ThuTrongTuan" = EXTRACT(ISODOW FROM b."Ngay")::int + 1
    WHERE b."Ngay" > (((CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh'))::date)
      AND b."SoThuTu" IN (12, 15)
      AND l."KhaiGiang" <= (((CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh'))::date)
      AND (b."Ngay" + ll."GioBatDau") > (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh')
    ORDER BY b."LopHocId", b."SoThuTu"
  ) u
  ORDER BY
    CASE
      WHEN u."MaLop" LIKE 'CN1-01-%' THEN 0
      WHEN u."MaLop" LIKE 'ENG1-04-%' THEN 1
      ELSE 2
    END,
    u."BuoiHocId"
  LIMIT 2
)
UPDATE "BuoiHoc" b
SET "TrangThai" = 'Huy',
    "GhiChu" = 'Nghỉ học do trùng lịch bảo trì phòng học, lịch học bù sẽ được thông báo sau.'
FROM ung_vien u
WHERE u."BuoiHocId" = b."BuoiHocId";

-- 9b. Danh dau da hoan thanh cho cac buoi da qua gio ket thuc
UPDATE "BuoiHoc" b
SET "TrangThai" = CASE
  WHEN (b."Ngay" + ll."GioKetThuc") <= (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh') THEN 'DaHoanThanh'
  ELSE 'DaLenLich'
END
FROM "LichLop" ll
WHERE ll."LopHocId" = b."LopHocId"
  AND ll."ThuTrongTuan" = EXTRACT(ISODOW FROM b."Ngay")::int + 1
  AND b."TrangThai" <> 'Huy';

-- 9c. KhaiGiang = ngay buoi hoc dau tien, BeGiang = ngay buoi cuoi cung;
--     TrangThai lop suy ra tu moc thuc te theo gio Viet Nam:
--     SAP_KHAI_GIANG khi buoi dau (chua huy) chua bat dau, DA_KET_THUC khi buoi cuoi da ket thuc.
UPDATE "LopHoc" l
SET "KhaiGiang" = x.ngay_dau,
    "BeGiang" = x.ngay_cuoi,
    "TrangThai" = CASE
      WHEN x.bat_dau_dau IS NOT NULL AND x.bat_dau_dau > x.bay_gio THEN 'SAP_KHAI_GIANG'
      WHEN x.ket_thuc_cuoi IS NOT NULL AND x.ket_thuc_cuoi <= x.bay_gio THEN 'DA_KET_THUC'
      ELSE 'DANG_HOC'
    END
FROM (
  SELECT
    l2."LopHocId",
    MIN(CASE WHEN b."TrangThai" <> 'Huy' THEN b."Ngay" END) AS ngay_dau,
    MAX(b."Ngay") AS ngay_cuoi,
    MIN(CASE WHEN b."TrangThai" <> 'Huy' THEN (b."Ngay" + ll."GioBatDau") END) AS bat_dau_dau,
    MAX(CASE WHEN b."TrangThai" <> 'Huy' THEN (b."Ngay" + ll."GioKetThuc") END) AS ket_thuc_cuoi,
    (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh') AS bay_gio
  FROM "LopHoc" l2
  JOIN "BuoiHoc" b ON b."LopHocId" = l2."LopHocId"
  JOIN "LichLop" ll ON ll."LopHocId" = b."LopHocId"
    AND ll."ThuTrongTuan" = EXTRACT(ISODOW FROM b."Ngay")::int + 1
  GROUP BY l2."LopHocId"
) x
WHERE x."LopHocId" = l."LopHocId";

-- 9d. Dong bo nam trong ma lop theo nam khai giang thuc te
--     (neu buoi dau tien roi sang nam moi so voi ngay bat dau du kien).
UPDATE "LopHoc"
SET "MaLop" = regexp_replace("MaLop", '-[0-9]{4}$', '-' || to_char("KhaiGiang", 'YYYY'))
WHERE "MaLop" ~ '-[0-9]{4}$'
  AND right("MaLop", 4) <> to_char("KhaiGiang", 'YYYY');


-- ------------------------------------------------------------
-- 10. GHI DANH (250 hoc vien xoay vong du 20 lop + 2 dang ky bo sung cho hoc vien demo)
--     - Ngay ghi danh luon <= hom nay (lop sap khai giang: dang ky som trong 1..7 ngay qua).
--     - Lop da ket thuc -> TrangThai = HoanThanh; con lai -> DangHoc.
--     - hocvien001 (HocVienId = 1): hoc lop dang hoc ENG1-04-2026 (Tieng Anh A1) + CN1-01-2026 (Tieng Trung HSK1,
--       sap khai giang) va co lich su lop da ket thuc JP1-02-2026 (Tieng Nhat N5).
-- ------------------------------------------------------------

INSERT INTO "GhiDanh" ("HocVienId", "LopHocId", "NgayGhiDanh", "TrangThai")
SELECT
  hv."HocVienId",
  l."LopHocId",
  CASE
    WHEN l."KhaiGiang" - 7 <= (((CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh'))::date) THEN l."KhaiGiang" - 7 - (hv.rn % 4)::int
    ELSE (((CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh'))::date) - 1 - (hv.rn % 6)::int
  END,
  CASE WHEN l."TrangThai" = 'DA_KET_THUC' THEN 'HoanThanh' ELSE 'DangHoc' END
FROM (
  SELECT "HocVienId", row_number() OVER (ORDER BY "HocVienId") AS rn
  FROM "HocVien"
) hv
JOIN (
  SELECT "LopHocId", "KhaiGiang", "TrangThai",
         row_number() OVER (ORDER BY "LopHocId") AS rn,
         COUNT(*) OVER () AS n
  FROM "LopHoc"
) l ON l.rn = ((hv.rn - 1 + 18) % l.n) + 1
WHERE NOT EXISTS (
  SELECT 1 FROM "GhiDanh" gd
  WHERE gd."HocVienId" = hv."HocVienId" AND gd."LopHocId" = l."LopHocId"
);

INSERT INTO "GhiDanh" ("HocVienId", "LopHocId", "NgayGhiDanh", "TrangThai")
SELECT
  hv."HocVienId",
  l."LopHocId",
  CASE WHEN l."TrangThai" = 'DA_KET_THUC' THEN l."KhaiGiang" - 10 ELSE (((CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh'))::date) - 3 END,
  CASE WHEN l."TrangThai" = 'DA_KET_THUC' THEN 'HoanThanh' ELSE 'DangHoc' END
FROM "HocVien" hv
JOIN "LopHoc" l ON (l."MaLop" LIKE 'CN1-01-%' OR l."MaLop" LIKE 'JP1-02-%')
WHERE hv."HocVienId" = 1
  AND (l."TrangThai" = 'DA_KET_THUC' OR l."MaLop" LIKE 'CN1-01-%')
  AND NOT EXISTS (
    SELECT 1 FROM "GhiDanh" gd
    WHERE gd."HocVienId" = hv."HocVienId" AND gd."LopHocId" = l."LopHocId"
  );


-- ------------------------------------------------------------
-- 11. DIEM DANH (chi cho buoi da hoc xong theo gio Viet Nam)
--     Da so co mat, mot so di muon / vang co phep / vang khong phep.
-- ------------------------------------------------------------
INSERT INTO "DiemDanh" ("BuoiHocId", "HocVienId", "TrangThai", "GhiChu")
SELECT
  b."BuoiHocId",
  gd."HocVienId",
  CASE
    WHEN (b."BuoiHocId" * 3 + gd."HocVienId") % 29 = 0 THEN 'VangKhongPhep'
    WHEN (b."BuoiHocId" * 3 + gd."HocVienId") % 17 = 0 THEN 'VangCoPhep'
    WHEN (b."BuoiHocId" * 3 + gd."HocVienId") % 7 = 0 THEN 'DiMuon'
    ELSE 'CoMat'
  END,
  NULL
FROM "BuoiHoc" b
JOIN "GhiDanh" gd
  ON gd."LopHocId" = b."LopHocId"
 AND gd."TrangThai" IN ('DangHoc', 'HoanThanh')
WHERE b."TrangThai" = 'DaHoanThanh'
  AND b."Ngay" >= gd."NgayGhiDanh"
  AND NOT EXISTS (
    SELECT 1 FROM "DiemDanh" dd
    WHERE dd."BuoiHocId" = b."BuoiHocId" AND dd."HocVienId" = gd."HocVienId"
  );

-- ------------------------------------------------------------
-- 12. DAU DIEM (3 dau diem/khoa hoc, tong he so = 1)
-- ------------------------------------------------------------
INSERT INTO "DauDiem" ("KhoaHocId", "Ten", "HeSo")
SELECT k."KhoaHocId", v.ten, v.he_so
FROM "KhoaHoc" k
CROSS JOIN (VALUES
  ('Chuyên cần', 0.2),
  ('Giữa kỳ', 0.3),
  ('Cuối kỳ', 0.5)
) AS v(ten, he_so)
WHERE NOT EXISTS (
  SELECT 1 FROM "DauDiem" dd
  WHERE dd."KhoaHocId" = k."KhoaHocId" AND dd."Ten" = v.ten
);

-- ------------------------------------------------------------
-- 13. DIEM (chi nhap dung luc: Chuyen can + Giua ky sau buoi 10 + 3 ngay;
--     Cuoi ky chi khi lop da ket thuc theo gio Viet Nam)
-- ------------------------------------------------------------
INSERT INTO "Diem" ("HocVienId", "LopHocId", "DauDiemId", "DiemSo", "CongBo", "GhiChu")
SELECT
  gd."HocVienId",
  gd."LopHocId",
  dd."DauDiemId",
  ROUND((5.0 + ((gd."HocVienId" * 7 + dd."DauDiemId" * 3) % 51) / 10.0)::numeric, 1),
  TRUE,
  NULL
FROM "GhiDanh" gd
JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
JOIN "DauDiem" dd ON dd."KhoaHocId" = l."KhoaHocId"
JOIN (
  SELECT "LopHocId",
         MAX("Ngay") FILTER (WHERE "SoThuTu" = 10) AS ngay_buoi_10,
         COUNT(*) FILTER (WHERE "TrangThai" = 'DaHoanThanh') AS so_buoi_da_hoc
  FROM "BuoiHoc"
  GROUP BY "LopHocId"
) bh ON bh."LopHocId" = l."LopHocId"
WHERE gd."TrangThai" IN ('DangHoc', 'HoanThanh')
  AND (
    (dd."Ten" IN ('Chuyên cần', 'Giữa kỳ')
       AND bh.ngay_buoi_10 IS NOT NULL
       AND (bh.ngay_buoi_10 + 3) <= (((CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh'))::date))
    OR
    (dd."Ten" = 'Cuối kỳ'
       AND l."TrangThai" = 'DA_KET_THUC')
  )
  AND NOT EXISTS (
    SELECT 1 FROM "Diem" d
    WHERE d."HocVienId" = gd."HocVienId"
      AND d."LopHocId" = gd."LopHocId"
      AND d."DauDiemId" = dd."DauDiemId"
  );

-- ------------------------------------------------------------
-- 14. PHIEU THU (chi mot so ghi danh da thanh toan du 100% hoc phi;
--     dang ky moi chi ghi nhan hoc phi phai dong, admin thu moi hoan tat.
--     hocvien001: ENG1-04-2026 + JP1-02-2026 da thu du, CN1-01-2026 chua thanh toan;
--     cac hoc vien khac: chua thanh toan neu GhiDanhId % 23 = 0.
--     Thoi diem thu khong vuot qua bay gio VN, khong truoc ngay ghi danh)
-- ------------------------------------------------------------
INSERT INTO "PhieuThu" ("GhiDanhId", "SoTien", "HinhThuc", "ThoiDiem", "NguoiThuId")
SELECT
  gd."GhiDanhId",
  ROUND(k."HocPhi", 0),
  (ARRAY['TIEN_MAT', 'CHUYEN_KHOAN', 'THE'])[1 + ((gd."GhiDanhId" + gd."HocVienId") % 3)],
  GREATEST(
    gd."NgayGhiDanh"::timestamp + INTERVAL '1 hour',
    LEAST(
      (gd."NgayGhiDanh" + INTERVAL '1 day' + ((gd."GhiDanhId" % 4) * INTERVAL '1 day') + INTERVAL '9 hours')::timestamp,
      (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh') - INTERVAL '1 hour'
    )
  ),
  (SELECT "NguoiDungId" FROM "NguoiDung" WHERE "TenDangNhap" = 'admin')
FROM "GhiDanh" gd
JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
WHERE gd."TrangThai" IN ('DangHoc', 'HoanThanh')
  AND k."HocPhi" > 0
  AND (
    -- Quy ước: học phí phải hoàn tất trước ngày khai giảng. Mọi ghi danh ở lớp đã/đang học
    -- (DANG_HOC, DA_KET_THUC) đều đã đóng đủ; công nợ mẫu chỉ nằm ở lớp SAP_KHAI_GIANG
    -- (chưa khóa học) để minh họa nhắc đóng học phí trước khai giảng.
    (gd."HocVienId" = 1 AND (l."MaLop" LIKE 'ENG1-04-%' OR l."MaLop" LIKE 'JP1-02-%'))
    OR (gd."HocVienId" <> 1 AND ((gd."GhiDanhId" % 23) <> 0 OR l."TrangThai" <> 'SAP_KHAI_GIANG'))
  )
  AND NOT EXISTS (
    SELECT 1 FROM "PhieuThu" pt WHERE pt."GhiDanhId" = gd."GhiDanhId"
  );

-- ------------------------------------------------------------
-- 15. YEU CAU HUY DANG KY MAU (2 yeu cau o lop sap khai giang FR1-01-2027 (PHAP1-01 cu):
--     1 dang cho admin duyet, 1 da bi tu choi kem phan hoi)
-- ------------------------------------------------------------
INSERT INTO "YeuCauHuyDangKy" (
  "GhiDanhId", "HocVienId", "LopHocId", "LyDo", "TrangThai", "PhanHoi", "NguoiXuLyId", "NgayTao", "NgayXuLy"
)
SELECT
  gd."GhiDanhId",
  gd."HocVienId",
  gd."LopHocId",
  'Lịch học trùng với thời khóa biểu ở trường nên tôi muốn hủy đăng ký lớp này.',
  'ChoDuyet',
  NULL,
  NULL,
  gd."NgayGhiDanh"::timestamp + INTERVAL '1 hour',
  NULL
FROM "GhiDanh" gd
JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
WHERE l."MaLop" LIKE 'FR1-01-%'
  AND gd."TrangThai" = 'DangHoc'
  AND NOT EXISTS (SELECT 1 FROM "YeuCauHuyDangKy" y WHERE y."GhiDanhId" = gd."GhiDanhId")
ORDER BY gd."GhiDanhId"
LIMIT 1;

INSERT INTO "YeuCauHuyDangKy" (
  "GhiDanhId", "HocVienId", "LopHocId", "LyDo", "TrangThai", "PhanHoi", "NguoiXuLyId", "NgayTao", "NgayXuLy"
)
SELECT
  gd."GhiDanhId",
  gd."HocVienId",
  gd."LopHocId",
  'Tôi muốn chuyển sang lớp khác phù hợp hơn với trình độ hiện tại.',
  'TuChoi',
  'Lớp sắp khai giảng và vẫn còn chỗ; trung tâm chưa thể hủy đăng ký theo nguyện vọng này.',
  (SELECT "NguoiDungId" FROM "NguoiDung" WHERE "TenDangNhap" = 'admin'),
  gd."NgayGhiDanh"::timestamp + INTERVAL '2 hours',
  LEAST(gd."NgayGhiDanh"::timestamp + INTERVAL '1 day', (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh') - INTERVAL '1 hour')
FROM "GhiDanh" gd
JOIN "LopHoc" l ON l."LopHocId" = gd."LopHocId"
WHERE l."MaLop" LIKE 'FR1-01-%'
  AND gd."TrangThai" = 'DangHoc'
  AND NOT EXISTS (SELECT 1 FROM "YeuCauHuyDangKy" y WHERE y."GhiDanhId" = gd."GhiDanhId")
ORDER BY gd."GhiDanhId"
LIMIT 1;

-- ------------------------------------------------------------
-- 14. THONG BAO LOP (2-4 thong bao/lop; ngay dang khong vuot qua bay gio VN)
-- ------------------------------------------------------------
INSERT INTO "ThongBaoLop" ("LopHocId", "TieuDe", "NoiDung", "DangLuc")
SELECT
  l."LopHocId",
  'Thông báo khai giảng lớp ' || l."MaLop",
  'Trung tâm trân trọng thông báo lớp ' || l."MaLop" || ' – ' || k."Ten" || ' khai giảng ngày ' ||
    to_char(l."KhaiGiang", 'DD/MM/YYYY') || ' tại phòng ' || p."TenPhong" || ', giảng viên ' || g."HoTen" ||
    '. Học viên có mặt đúng giờ, mang theo giáo trình và thẻ học viên.'
  ,
  LEAST((l."KhaiGiang" - 2)::timestamp + INTERVAL '9 hours', (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh') - INTERVAL '3 hours')
FROM "LopHoc" l
JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId"
JOIN "PhongHoc" p ON p."PhongHocId" = l."PhongId"
JOIN "GiaoVien" g ON g."GiaoVienId" = l."GiaoVienId"
WHERE NOT EXISTS (
  SELECT 1 FROM "ThongBaoLop" t
  WHERE t."LopHocId" = l."LopHocId" AND t."TieuDe" = 'Thông báo khai giảng lớp ' || l."MaLop"
);

INSERT INTO "ThongBaoLop" ("LopHocId", "TieuDe", "NoiDung", "DangLuc")
SELECT
  l."LopHocId",
  'Lịch kiểm tra giữa kỳ lớp ' || l."MaLop",
  'Bài kiểm tra giữa kỳ lớp ' || l."MaLop" || ' được tổ chức vào buổi học thứ 10 tại phòng ' || p."TenPhong" ||
    '. Nội dung gồm phần nghe, đọc và kiến thức trọng tâm đã học. Học viên chuẩn bị bút, giấy nháp và đến trước 15 phút.'
  ,
  LEAST((l."KhaiGiang" + 14)::timestamp + INTERVAL '8 hours', (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh') - INTERVAL '1 hour')
FROM "LopHoc" l
JOIN "PhongHoc" p ON p."PhongHocId" = l."PhongId"
WHERE l."TrangThai" IN ('DANG_HOC', 'DA_KET_THUC')
  AND NOT EXISTS (
  SELECT 1 FROM "ThongBaoLop" t
  WHERE t."LopHocId" = l."LopHocId" AND t."TieuDe" = 'Lịch kiểm tra giữa kỳ lớp ' || l."MaLop"
);

INSERT INTO "ThongBaoLop" ("LopHocId", "TieuDe", "NoiDung", "DangLuc")
SELECT DISTINCT ON (l."LopHocId")
  l."LopHocId",
  'Thông báo nghỉ học và lịch học bù lớp ' || l."MaLop",
  'Lớp ' || l."MaLop" || ' nghỉ buổi học ngày ' || to_char(b."Ngay", 'DD/MM/YYYY') ||
    ' do trùng lịch bảo trì phòng học. Lịch học bù sẽ được giáo viên thông báo cụ thể trên ứng dụng.'
  ,
  LEAST((b."Ngay" - 2)::timestamp + INTERVAL '9 hours', (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh') - INTERVAL '30 minutes')
FROM "LopHoc" l
JOIN "BuoiHoc" b ON b."LopHocId" = l."LopHocId" AND b."TrangThai" = 'Huy'
WHERE NOT EXISTS (
  SELECT 1 FROM "ThongBaoLop" t
  WHERE t."LopHocId" = l."LopHocId" AND t."TieuDe" = 'Thông báo nghỉ học và lịch học bù lớp ' || l."MaLop"
)
ORDER BY l."LopHocId", b."Ngay";

INSERT INTO "ThongBaoLop" ("LopHocId", "TieuDe", "NoiDung", "DangLuc")
SELECT
  l."LopHocId",
  'Quy định học phí đầu kỳ lớp ' || l."MaLop",
  'Học viên lớp ' || l."MaLop" || ' cần hoàn tất 100% học phí trước ngày khai giảng ' ||
    to_char(l."KhaiGiang", 'DD/MM/YYYY') || ' để được xác nhận ghi danh. Trung tâm không áp dụng ghi nợ học phí; ' ||
    'học viên hủy đăng ký trước ngày khai giảng sẽ được hoàn lại toàn bộ học phí đã đóng. Liên hệ văn phòng nếu cần hỗ trợ.'
  ,
  LEAST((l."KhaiGiang" - 5)::timestamp + INTERVAL '9 hours', (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh') - INTERVAL '2 hours')
FROM "LopHoc" l
WHERE NOT EXISTS (
  SELECT 1 FROM "ThongBaoLop" t
  WHERE t."LopHocId" = l."LopHocId" AND t."TieuDe" = 'Quy định học phí đầu kỳ lớp ' || l."MaLop"
);

-- ------------------------------------------------------------
-- 14b. TRANG THAI DOC THONG BAO
--      Moi hoc vien da doc cac thong bao cu va con 2 thong bao moi nhat chua doc;
--      phu huynh da doc cac thong bao cu va con 1 thong bao moi nhat chua doc.
-- ------------------------------------------------------------
INSERT INTO "ThongBaoDaDoc" ("ThongBaoId", "NguoiDungId", "ThoiDiemDoc")
SELECT DISTINCT
  t."ThongBaoId",
  hv."NguoiDungId",
  LEAST(
    t."DangLuc" + INTERVAL '30 minutes' + ((t."ThongBaoId" % 3) * INTERVAL '2 hours'),
    (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh')
  )
FROM "ThongBaoLop" t
JOIN "GhiDanh" gd ON gd."LopHocId" = t."LopHocId" AND gd."TrangThai" IN ('DangHoc', 'HoanThanh')
JOIN "HocVien" hv ON hv."HocVienId" = gd."HocVienId"
WHERE t."DangLuc" <= (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh')
  AND t."ThongBaoId" NOT IN (
    SELECT t2."ThongBaoId"
    FROM "ThongBaoLop" t2
    JOIN "GhiDanh" gd2 ON gd2."LopHocId" = t2."LopHocId" AND gd2."TrangThai" IN ('DangHoc', 'HoanThanh')
    WHERE gd2."HocVienId" = gd."HocVienId"
      AND t2."DangLuc" <= (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh')
    ORDER BY t2."DangLuc" DESC, t2."ThongBaoId" DESC
    LIMIT 2
  )
ON CONFLICT ("ThongBaoId", "NguoiDungId") DO NOTHING;

INSERT INTO "ThongBaoDaDoc" ("ThongBaoId", "NguoiDungId", "ThoiDiemDoc")
SELECT DISTINCT
  t."ThongBaoId",
  hv."PhuHuynhNguoiDungId",
  LEAST(
    t."DangLuc" + INTERVAL '45 minutes',
    (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh')
  )
FROM "ThongBaoLop" t
JOIN "GhiDanh" gd ON gd."LopHocId" = t."LopHocId" AND gd."TrangThai" IN ('DangHoc', 'HoanThanh')
JOIN "HocVien" hv ON hv."HocVienId" = gd."HocVienId" AND hv."PhuHuynhNguoiDungId" IS NOT NULL
WHERE t."DangLuc" <= (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh')
  AND t."ThongBaoId" NOT IN (
    SELECT t2."ThongBaoId"
    FROM "ThongBaoLop" t2
    JOIN "GhiDanh" gd2 ON gd2."LopHocId" = t2."LopHocId" AND gd2."TrangThai" IN ('DangHoc', 'HoanThanh')
    WHERE gd2."HocVienId" = gd."HocVienId"
      AND t2."DangLuc" <= (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh')
    ORDER BY t2."DangLuc" DESC, t2."ThongBaoId" DESC
    LIMIT 1
  )
ON CONFLICT ("ThongBaoId", "NguoiDungId") DO NOTHING;

-- ------------------------------------------------------------
-- 15. TAI LIEU HOC TAP (4 tai lieu/lop = 80)
-- ------------------------------------------------------------
INSERT INTO "TaiLieu" ("LopHocId", "TieuDe", "MoTa", "Loai", "DungLuong", "DuongDan", "NgayDang")
SELECT
  l."LopHocId",
  v.tieu_de,
  v.mo_ta,
  v.loai,
  v.dung_luong,
  v.duong_dan,
  LEAST((l."KhaiGiang" - 2)::timestamp + ((v.thu_tu - 1) * INTERVAL '7 days'), (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh') - ((5 - v.thu_tu) * INTERVAL '1 hour'))
FROM (VALUES
  ('Tiếng Anh giao tiếp A1', 'Giáo trình Tiếng Anh giao tiếp A1 (bản rút gọn)', 'Tóm tắt 10 bài hội thoại thường ngày, từ vựng và mẫu câu trọng tâm.', 'PDF', '2,4 MB', 1, '/tai-lieu/saola-tieng-anh-a1-giao-trinh.pdf'),
  ('Tiếng Anh giao tiếp A1', 'Bài đọc mở rộng: Making Small Talk', 'Đoạn đọc kèm danh sách từ mới giúp luyện kỹ năng đọc hiểu và mở rộng vốn từ.', 'BAI_DOC', '320 KB', 2, '/tai-lieu/saola-tieng-anh-a1-bai-doc.html'),
  ('Tiếng Anh giao tiếp A1', 'Phiếu bài tập Unit 1 – Giới thiệu bản thân', 'Bài tập điền từ, sắp xếp câu và viết đoạn giới thiệu ngắn.', 'BAI_TAP', '180 KB', 3, '/tai-lieu/saola-tieng-anh-a1-bai-tap.html'),
  ('Tiếng Anh giao tiếp A1', 'Nội quy lớp học và hướng dẫn sử dụng cổng học viên', 'Quy định giờ giấc, bảo lưu và cách tra cứu tài liệu, bài tập trực tuyến.', 'KHAC', '150 KB', 4, '/quy-dinh-hoc-vu.html'),
  ('Tin học văn phòng MOS', 'Giáo trình Tin học văn phòng MOS (bản rút gọn)', 'Hướng dẫn nhanh các thao tác trọng tâm trong Word, Excel và PowerPoint.', 'PDF', '2,1 MB', 1, '/tai-lieu/saola-tin-hoc-mos-giao-trinh.pdf'),
  ('Tin học văn phòng MOS', 'Bài đọc: Mẹo soạn thảo văn bản chuyên nghiệp', 'Các kỹ thuật trình bày văn bản, tạo mục lục tự động và đánh số trang.', 'BAI_DOC', '280 KB', 2, '/tai-lieu/saola-tin-hoc-mos-bai-doc.html'),
  ('Tin học văn phòng MOS', 'Phiếu bài tập thực hành Excel cơ bản', 'Bộ bài tập kèm dữ liệu mẫu về hàm SUM, AVERAGE, IF và sắp xếp dữ liệu.', 'BAI_TAP', '240 KB', 3, '/tai-lieu/saola-tin-hoc-mos-bai-tap.html'),
  ('Tin học văn phòng MOS', 'Nội quy lớp học và hướng dẫn sử dụng cổng học viên', 'Quy định giờ giấc, bảo lưu và cách tra cứu tài liệu, bài tập trực tuyến.', 'KHAC', '150 KB', 4, '/quy-dinh-hoc-vu.html'),
  ('Tiếng Nhật N5', 'Giáo trình Tiếng Nhật N5 (bản rút gọn)', 'Hệ thống bảng chữ cái, 800 từ vựng và mẫu câu giao tiếp N5 cơ bản.', 'PDF', '2,6 MB', 1, '/tai-lieu/saola-tieng-nhat-n5-giao-trinh.pdf'),
  ('Tiếng Nhật N5', 'Bài đọc: Văn hóa chào hỏi trong tiếng Nhật', 'Giới thiệu các nghi thức chào hỏi và mẫu câu sử dụng theo tình huống.', 'BAI_DOC', '300 KB', 2, '/tai-lieu/saola-tieng-nhat-n5-bai-doc.html'),
  ('Tiếng Nhật N5', 'Phiếu bài tập Hiragana và Katakana', 'Luyện viết và ghi nhớ hai bảng chữ cái cơ bản của tiếng Nhật.', 'BAI_TAP', '210 KB', 3, '/tai-lieu/saola-tieng-nhat-n5-bai-tap.html'),
  ('Tiếng Nhật N5', 'Nội quy lớp học và hướng dẫn sử dụng cổng học viên', 'Quy định giờ giấc, bảo lưu và cách tra cứu tài liệu, bài tập trực tuyến.', 'KHAC', '150 KB', 4, '/quy-dinh-hoc-vu.html'),
  ('Tiếng Hàn sơ cấp 1', 'Giáo trình Tiếng Hàn sơ cấp 1 (bản rút gọn)', 'Tóm tắt bảng chữ Hangul, quy tắc phát âm và 12 chủ đề giao tiếp cơ bản.', 'PDF', '2,3 MB', 1, '/tai-lieu/saola-tieng-han-so-cap-1-giao-trinh.pdf'),
  ('Tiếng Hàn sơ cấp 1', 'Bài đọc: Ẩm thực và văn hóa Hàn Quốc', 'Đoạn đọc song ngữ giúp học viên làm quen với văn hóa và từ vựng chủ đề.', 'BAI_DOC', '310 KB', 2, '/tai-lieu/saola-tieng-han-so-cap-1-bai-doc.html'),
  ('Tiếng Hàn sơ cấp 1', 'Phiếu bài tập luyện viết Hangul', 'Bài tập viết nguyên âm, phụ âm và ghép âm thành từ cơ bản.', 'BAI_TAP', '190 KB', 3, '/tai-lieu/saola-tieng-han-so-cap-1-bai-tap.html'),
  ('Tiếng Hàn sơ cấp 1', 'Nội quy lớp học và hướng dẫn sử dụng cổng học viên', 'Quy định giờ giấc, bảo lưu và cách tra cứu tài liệu, bài tập trực tuyến.', 'KHAC', '150 KB', 4, '/quy-dinh-hoc-vu.html'),
  ('Tiếng Trung HSK 1', 'Giáo trình Tiếng Trung HSK 1 (bản rút gọn)', 'Hướng dẫn phát âm, thanh điệu, nét chữ và 150 từ vựng HSK 1.', 'PDF', '2,2 MB', 1, '/tai-lieu/saola-tieng-trung-hsk-1-giao-trinh.pdf'),
  ('Tiếng Trung HSK 1', 'Bài đọc: Giới thiệu văn hóa Trung Hoa', 'Đoạn đọc kèm phiên âm và từ vựng về lễ hội truyền thống.', 'BAI_DOC', '290 KB', 2, '/tai-lieu/saola-tieng-trung-hsk-1-bai-doc.html'),
  ('Tiếng Trung HSK 1', 'Phiếu bài tập luyện viết chữ Hán', 'Luyện thứ tự nét và viết các chữ Hán thông dụng trong HSK 1.', 'BAI_TAP', '200 KB', 3, '/tai-lieu/saola-tieng-trung-hsk-1-bai-tap.html'),
  ('Tiếng Trung HSK 1', 'Nội quy lớp học và hướng dẫn sử dụng cổng học viên', 'Quy định giờ giấc, bảo lưu và cách tra cứu tài liệu, bài tập trực tuyến.', 'KHAC', '150 KB', 4, '/quy-dinh-hoc-vu.html'),
  ('Tiếng Pháp A1', 'Giáo trình Tiếng Pháp A1 (bản rút gọn)', 'Tóm tắt ngữ âm, ngữ pháp và các mẫu câu giao tiếp trình độ A1.', 'PDF', '2,0 MB', 1, '/tai-lieu/saola-tieng-phap-a1-giao-trinh.pdf'),
  ('Tiếng Pháp A1', 'Bài đọc: Nước Pháp và tiếng Pháp', 'Đoạn đọc ngắn giới thiệu văn hóa Pháp kèm danh sách từ mới.', 'BAI_DOC', '270 KB', 2, '/tai-lieu/saola-tieng-phap-a1-bai-doc.html'),
  ('Tiếng Pháp A1', 'Phiếu bài tập chia động từ cơ bản', 'Luyện tập động từ être, avoir và các tính từ miêu tả.', 'BAI_TAP', '170 KB', 3, '/tai-lieu/saola-tieng-phap-a1-bai-tap.html'),
  ('Tiếng Pháp A1', 'Nội quy lớp học và hướng dẫn sử dụng cổng học viên', 'Quy định giờ giấc, bảo lưu và cách tra cứu tài liệu, bài tập trực tuyến.', 'KHAC', '150 KB', 4, '/quy-dinh-hoc-vu.html')
) AS v(khoa_hoc, tieu_de, mo_ta, loai, dung_luong, thu_tu, duong_dan)
JOIN "LopHoc" l ON TRUE
JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId" AND k."Ten" = v.khoa_hoc
WHERE NOT EXISTS (
  SELECT 1 FROM "TaiLieu" tl
  WHERE tl."LopHocId" = l."LopHocId" AND tl."TieuDe" = v.tieu_de
);

-- ------------------------------------------------------------
-- 16. BAI TAP / KIEM TRA / TEST ONLINE (4 bai/lop = 80)
-- ------------------------------------------------------------
INSERT INTO "BaiTap" ("LopHocId", "TieuDe", "MoTa", "Loai", "HanNop", "DiemToiDa", "TrangThai", "NgayTao")
SELECT
  l."LopHocId",
  v.tieu_de,
  v.mo_ta,
  v.loai,
  (l."KhaiGiang" + v.offset_ngay)::timestamp + INTERVAL '17 hours',
  10,
  CASE WHEN (l."KhaiGiang" + v.offset_ngay)::timestamp + INTERVAL '17 hours' <= (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh') THEN 'DaDong' ELSE 'DangMo' END,
  LEAST(
    (l."KhaiGiang" - 2 + ((v.thu_tu - 1) * 14))::timestamp + INTERVAL '8 hours',
    (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh') - ((5 - v.thu_tu) * INTERVAL '2 hours')
  )
FROM (VALUES
  ('Tiếng Anh giao tiếp A1', 'Bài tập từ vựng Unit 1 – Greetings', 'Hoàn thành 20 câu trắc nghiệm và viết 5 câu giới thiệu bản thân bằng tiếng Anh.', 'BAI_TAP', 7, 1),
  ('Tiếng Anh giao tiếp A1', 'Luyện nghe và ghi chú – Daily Conversation', 'Nghe đoạn hội thoại ngắn, ghi lại ý chính và nộp bản tóm tắt 100–150 từ.', 'BAI_TAP', 28, 2),
  ('Tiếng Anh giao tiếp A1', 'Kiểm tra giữa kỳ – Kỹ năng Nghe và Đọc', 'Làm bài kiểm tra giữa kỳ gồm 2 phần: nghe hiểu và đọc hiểu, thời gian 60 phút.', 'BAI_KIEM_TRA', 56, 3),
  ('Tiếng Anh giao tiếp A1', 'Bài kiểm tra online – Ngữ pháp thì hiện tại đơn', 'Trả lời 25 câu hỏi trắc nghiệm về thì hiện tại đơn và hiện tại tiếp diễn.', 'TEST_ONLINE', 77, 4),
  ('Tin học văn phòng MOS', 'Thực hành Word – Định dạng văn bản', 'Soạn thảo văn bản 2 trang theo mẫu, sử dụng định dạng đoạn và tạo bảng.', 'BAI_TAP', 7, 1),
  ('Tin học văn phòng MOS', 'Thực hành Excel – Bảng tính và hàm cơ bản', 'Tạo bảng tính quản lý học phí và sử dụng các hàm tính tổng, trung bình, điều kiện.', 'BAI_TAP', 28, 2),
  ('Tin học văn phòng MOS', 'Kiểm tra giữa kỳ – Xử lý văn bản', 'Thực hành tổng hợp các kỹ năng Word trong thời gian 45 phút.', 'BAI_KIEM_TRA', 56, 3),
  ('Tin học văn phòng MOS', 'Trắc nghiệm online – Kiến thức máy tính căn bản', 'Trả lời 20 câu hỏi về hệ điều hành, lưu trữ và an toàn thông tin.', 'TEST_ONLINE', 77, 4),
  ('Tiếng Nhật N5', 'Luyện bảng chữ Hiragana và Katakana', 'Viết lại hai bảng chữ cái và 20 từ vựng mẫu theo phiếu hướng dẫn.', 'BAI_TAP', 7, 1),
  ('Tiếng Nhật N5', 'Bài tập mẫu câu giới thiệu bản thân', 'Đặt 10 câu giới thiệu tên, quốc tịch, nghề nghiệp và sở thích bằng tiếng Nhật.', 'BAI_TAP', 28, 2),
  ('Tiếng Nhật N5', 'Kiểm tra giữa kỳ – Từ vựng và chữ Kanji N5', 'Làm bài kiểm tra từ vựng, chữ Hán và đọc hiểu ngắn theo cấu trúc đề N5.', 'BAI_KIEM_TRA', 56, 3),
  ('Tiếng Nhật N5', 'Trắc nghiệm online – Trợ từ cơ bản', 'Chọn trợ từ đúng trong 20 câu về chủ đề gia đình và trường học.', 'TEST_ONLINE', 77, 4),
  ('Tiếng Hàn sơ cấp 1', 'Luyện viết Hangul – Nguyên âm và phụ âm', 'Hoàn thành phiếu luyện viết và ghép 20 âm tiết cơ bản.', 'BAI_TAP', 7, 1),
  ('Tiếng Hàn sơ cấp 1', 'Hội thoại chào hỏi – Luyện đọc thành tiếng', 'Ghi âm hoặc chép lại đoạn hội thoại chào hỏi và giới thiệu bản thân.', 'BAI_TAP', 28, 2),
  ('Tiếng Hàn sơ cấp 1', 'Kiểm tra giữa kỳ – Nghe và Đọc hiểu', 'Bài kiểm tra giữa kỳ gồm phần nghe tranh và đọc hiểu đoạn hội thoại ngắn.', 'BAI_KIEM_TRA', 56, 3),
  ('Tiếng Hàn sơ cấp 1', 'Trắc nghiệm online – Từ vựng chủ đề gia đình', 'Trả lời 20 câu trắc nghiệm về từ vựng và mẫu câu chủ đề gia đình.', 'TEST_ONLINE', 77, 4),
  ('Tiếng Trung HSK 1', 'Luyện thanh điệu và phiên âm Pinyin', 'Thực hành đọc 4 thanh điệu và viết phiên âm cho 20 từ vựng mới.', 'BAI_TAP', 7, 1),
  ('Tiếng Trung HSK 1', 'Viết đoạn giới thiệu bản thân bằng tiếng Trung', 'Viết 5–7 câu giới thiệu tên, tuổi, quê quán và nghề nghiệp.', 'BAI_TAP', 28, 2),
  ('Tiếng Trung HSK 1', 'Kiểm tra giữa kỳ – Nghe hiểu HSK 1', 'Làm bài kiểm tra nghe hiểu và đọc hiểu theo cấu trúc đề HSK 1.', 'BAI_KIEM_TRA', 56, 3),
  ('Tiếng Trung HSK 1', 'Trắc nghiệm online – 150 từ vựng HSK 1', 'Trả lời 25 câu hỏi trắc nghiệm về nghĩa và cách dùng từ.', 'TEST_ONLINE', 77, 4),
  ('Tiếng Pháp A1', 'Luyện phát âm bảng chữ cái và chào hỏi', 'Ghi lại phần đọc bảng chữ cái và 10 câu chào hỏi cơ bản.', 'BAI_TAP', 7, 1),
  ('Tiếng Pháp A1', 'Bài viết giới thiệu gia đình (60–80 từ)', 'Viết đoạn văn ngắn giới thiệu các thành viên trong gia đình bằng tiếng Pháp.', 'BAI_TAP', 28, 2),
  ('Tiếng Pháp A1', 'Kiểm tra giữa kỳ – Nghe và Đọc hiểu', 'Bài kiểm tra giữa kỳ gồm nghe chọn tranh và đọc hiểu thư ngắn.', 'BAI_KIEM_TRA', 56, 3),
  ('Tiếng Pháp A1', 'Trắc nghiệm online – Động từ être và avoir', 'Trả lời 20 câu trắc nghiệm chia động từ ở thì hiện tại.', 'TEST_ONLINE', 77, 4)
) AS v(khoa_hoc, tieu_de, mo_ta, loai, offset_ngay, thu_tu)
JOIN "LopHoc" l ON TRUE
JOIN "KhoaHoc" k ON k."KhoaHocId" = l."KhoaHocId" AND k."Ten" = v.khoa_hoc
WHERE NOT EXISTS (
  SELECT 1 FROM "BaiTap" bt
  WHERE bt."LopHocId" = l."LopHocId" AND bt."TieuDe" = v.tieu_de
)
ORDER BY l."LopHocId", v.thu_tu;

-- ------------------------------------------------------------
-- 17. BAI LAM (hoc vien da nop bai cho cac bai tap da het han)
-- ------------------------------------------------------------
INSERT INTO "BaiLam" ("BaiTapId", "HocVienId", "NoiDung", "Diem", "NhanXet", "TrangThai", "NgayNop")
SELECT
  bt."BaiTapId",
  gd."HocVienId",
  CASE (gd."HocVienId" + bt."BaiTapId") % 3
    WHEN 0 THEN 'Em đã hoàn thành đầy đủ các câu hỏi trong đề và gửi bài làm chi tiết theo hướng dẫn.'
    WHEN 1 THEN 'Bài làm của em gồm phần trả lời trắc nghiệm và phần tự luận, mong thầy cô góp ý thêm.'
    ELSE 'Em xin nộp bài làm đã soát lại nội dung, chú thích rõ các bước thực hiện.'
  END,
  CASE WHEN (gd."HocVienId" + bt."BaiTapId") % 4 = 0 THEN NULL
       ELSE ROUND((6.0 + ((gd."HocVienId" * 7 + bt."BaiTapId" * 3) % 41) / 10.0)::numeric, 1) END,
  CASE WHEN (gd."HocVienId" + bt."BaiTapId") % 4 = 0 THEN NULL
       ELSE
         CASE (gd."HocVienId" + bt."BaiTapId") % 3
           WHEN 0 THEN 'Bài làm tốt, nắm vững kiến thức trọng tâm và trình bày rõ ràng.'
           WHEN 1 THEN 'Đã hoàn thành yêu cầu; cần chú ý thêm phần ngữ pháp và chính tả.'
           ELSE 'Kết quả khá, cần luyện thêm phần nghe và mở rộng vốn từ vựng.'
         END
  END,
  CASE WHEN (gd."HocVienId" + bt."BaiTapId") % 4 = 0 THEN 'DaNop' ELSE 'DaCham' END,
  bt."HanNop" - (((gd."HocVienId" % 3) + 1) * INTERVAL '1 day')
FROM "BaiTap" bt
JOIN "LopHoc" l ON l."LopHocId" = bt."LopHocId"
JOIN "GhiDanh" gd ON gd."LopHocId" = l."LopHocId" AND gd."TrangThai" IN ('DangHoc', 'HoanThanh')
WHERE bt."HanNop" < (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh')
  AND bt."NgayTao" <= bt."HanNop" - (((gd."HocVienId" % 3) + 1) * INTERVAL '1 day')
  AND ((gd."HocVienId" * 3 + bt."BaiTapId") % 5 <> 0 OR gd."HocVienId" = 1)
  AND NOT EXISTS (
    SELECT 1 FROM "BaiLam" bl
    WHERE bl."BaiTapId" = bt."BaiTapId" AND bl."HocVienId" = gd."HocVienId"
  );

-- ------------------------------------------------------------
-- 18. TIN TUC & SU KIEN
-- ------------------------------------------------------------
INSERT INTO "TinTuc" ("TieuDe", "TomTat", "NoiDung", "DanhMuc", "NgayDang", "Ghim")
VALUES
  ('Thông báo lịch nghỉ Tết Dương lịch 2027', 'Trung tâm nghỉ Tết Dương lịch từ ngày 01/01/2027 đến hết ngày 03/01/2027; các lớp học sẽ trở lại bình thường từ ngày 04/01/2027.', 'Kính gửi Quý phụ huynh và các em học viên,

Trung tâm Ngoại ngữ Sào La thông báo lịch nghỉ Tết Dương lịch năm 2027 như sau:
- Thời gian nghỉ: từ thứ Sáu ngày 01/01/2027 đến hết Chủ nhật ngày 03/01/2027.
- Các lớp học, hoạt động ngoại khóa và văn phòng trung tâm sẽ hoạt động trở lại từ thứ Hai ngày 04/01/2027.
- Các buổi học trùng lịch nghỉ sẽ được giáo viên bố trí học bù và thông báo trực tiếp trên ứng dụng.

Chúc Quý phụ huynh và các em học viên một kỳ nghỉ an toàn, vui vẻ.', 'Thông báo', LEAST(TIMESTAMP '2026-12-15 08:30:00', (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh') - INTERVAL '8 hours'), TRUE),
  ('Khai giảng các lớp tiếng Anh, tiếng Trung, tiếng Nhật dịp cuối năm 2026', 'Nhiều lớp mới khai giảng trong tháng 12/2026 và đầu năm 2027 với ưu đãi học phí cho học viên đăng ký sớm.', 'Trong tháng 12/2026 và đầu năm 2027, Trung tâm Ngoại ngữ Sào La khai giảng thêm các lớp Tiếng Anh giao tiếp A1, Tiếng Nhật N5 và Tiếng Trung HSK 1.

Học viên đăng ký trước ngày khai giảng 7 ngày được giảm 5% học phí. Lớp giới hạn tối đa 30 học viên để đảm bảo chất lượng dạy và học. Phụ huynh và học viên có thể xem lịch khai giảng, phòng học và giáo viên ngay trong mục "Khóa học đề xuất" trên ứng dụng.

Mọi thắc mắc vui lòng gửi yêu cầu hỗ trợ trực tiếp trên cổng thông tin học viên.', 'Tuyển sinh', LEAST(TIMESTAMP '2026-12-08 14:00:00', (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh') - INTERVAL '7 hours'), TRUE),
  ('Tuần lễ văn hóa các nước tại Sào La 2026', 'Chuỗi hoạt động giao lưu văn hóa Nhật – Hàn – Trung – Pháp thu hút đông đảo học viên tham gia.', 'Tuần lễ văn hóa các nước do Trung tâm Ngoại ngữ Sào La tổ chức đã diễn ra sôi nổi với các gian hàng trải nghiệm ẩm thực, trò chơi ngôn ngữ và phần thi thuyết trình ngắn bằng tiếng Anh, tiếng Nhật, tiếng Hàn, tiếng Trung và tiếng Pháp.

Sự kiện giúp học viên rèn luyện sự tự tin khi sử dụng ngoại ngữ và hiểu thêm về văn hóa các quốc gia. Trung tâm xin cảm ơn quý thầy cô, phụ huynh và các em học viên đã nhiệt tình tham gia.', 'Sự kiện', LEAST(TIMESTAMP '2026-12-05 09:00:00', (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh') - INTERVAL '6 hours'), FALSE),
  ('Học bổng "Chắp cánh ngoại ngữ" kỳ Xuân 2027', 'Trung tâm trao 10 suất học bổng dành cho học viên có tinh thần học tập xuất sắc trong học kỳ tới.', 'Nhằm khuyến khích tinh thần học tập, Trung tâm Ngoại ngữ Sào La triển khai chương trình học bổng "Chắp cánh ngoại ngữ" kỳ Xuân 2027.

Mỗi suất học bổng trị giá 50% học phí một khóa học ngoại ngữ. Đối tượng xét chọn là học viên đang theo học tại trung tâm, có tỷ lệ chuyên cần từ 90% trở lên và điểm tổng kết từ 8.0 trở lên.

Học viên gửi nguyện vọng qua mục "Góp ý và yêu cầu hỗ trợ" trước ngày 15/01/2027. Kết quả dự kiến được công bố trên cổng thông tin học viên.', 'Học bổng', LEAST(TIMESTAMP '2026-11-28 10:15:00', (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh') - INTERVAL '5 hours'), FALSE),
  ('Lịch thi thử IELTS miễn phí dành cho học viên', 'Kỳ thi thử được tổ chức hai đợt trong tháng 12 với đầy đủ bốn kỹ năng Nghe – Nói – Đọc – Viết.', 'Trung tâm tổ chức kỳ thi thử IELTS miễn phí dành cho học viên đang học các lớp tiếng Anh. Bài thi gồm bốn kỹ năng: Nghe, Đọc, Viết và Nói, được chấm bởi giáo viên có kinh nghiệm.

Học viên nhận báo cáo kết quả và nhận xét chi tiết sau 5 ngày làm việc. Số lượng chỗ dự kiến 40 học viên mỗi đợt, ưu tiên học viên đăng ký sớm qua cổng thông tin.', 'Sự kiện', LEAST(TIMESTAMP '2026-11-20 16:30:00', (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh') - INTERVAL '4 hours'), FALSE),
  ('Hướng dẫn sử dụng cổng thông tin học viên mới', 'Cập nhật đầy đủ tính năng xem lịch học, tài liệu, bài tập trực tuyến, điểm số và học phí.', 'Cổng thông tin học viên và phụ huynh đã được nâng cấp với giao diện thân thiện hơn trên cả máy tính và điện thoại.

Các tính năng chính gồm: theo dõi lịch học cố định và buổi học sắp tới; tải tài liệu học tập; xem và nộp bài tập, kiểm tra trực tuyến; tra cứu điểm số, tỷ lệ chuyên cần và tình trạng học phí; nhận thông báo từ lớp học và tin tức sự kiện của trung tâm.

Học viên đăng nhập bằng tài khoản được cấp, liên hệ văn phòng trung tâm nếu cần hỗ trợ thêm.', 'Tin tức', LEAST(TIMESTAMP '2026-11-12 11:00:00', (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh') - INTERVAL '3 hours'), FALSE),
  ('Gặp gỡ đội ngũ giáo viên nước ngoài của trung tâm', 'Buổi giao lưu giữa giáo viên và học viên tạo cơ hội luyện nói ngoại ngữ trong môi trường thân thiện.', 'Trong không khí cởi mở của buổi giao lưu, các giáo viên đã chia sẻ kinh nghiệm học ngoại ngữ và phương pháp luyện nghe – nói hiệu quả. Học viên tham gia trực tiếp các trò chơi ngôn ngữ và đặt câu hỏi bằng tiếng Anh, tiếng Pháp.

Trung tâm sẽ tiếp tục tổ chức các buổi sinh hoạt chuyên đề định kỳ hằng tháng để học viên có thêm cơ hội thực hành.', 'Tin tức', LEAST(TIMESTAMP '2026-11-03 15:00:00', (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh') - INTERVAL '2 hours'), FALSE),
  ('Quy định bảo lưu và chuyển lớp học kỳ 2027', 'Học viên có nhu cầu bảo lưu hoặc chuyển lớp vui lòng gửi yêu cầu trước ngày khai giảng 7 ngày.', 'Trung tâm thông báo quy định về bảo lưu và chuyển lớp áp dụng từ học kỳ 2027:
- Học viên được bảo lưu kết quả học tập tối đa 6 tháng kể từ ngày đăng ký.
- Yêu cầu chuyển lớp được giải quyết khi lớp chuyển đến còn chỗ và phù hợp trình độ.
- Học phí đã đóng được bảo lưu theo quy định, không hoàn lại bằng tiền mặt.

Học viên và phụ huynh gửi yêu cầu qua mục "Góp ý và yêu cầu hỗ trợ" trên ứng dụng hoặc liên hệ trực tiếp văn phòng trung tâm.', 'Thông báo', LEAST(TIMESTAMP '2026-10-25 08:00:00', (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh') - INTERVAL '1 hours'), FALSE);

-- ------------------------------------------------------------
-- 19. YEU CAU HO TRO / GOP Y
-- ------------------------------------------------------------
INSERT INTO "YeuCauHoTro" ("NguoiDungId", "TieuDe", "Loai", "NoiDung", "TrangThai", "PhanHoi", "NgayTao", "NgayCapNhat")
SELECT
  nd."NguoiDungId",
  v.tieu_de,
  v.loai,
  v.noi_dung,
  v.trang_thai,
  v.phan_hoi,
  LEAST(v.ngay_tao::timestamp, (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh') - INTERVAL '2 days'),
  LEAST(v.ngay_cap_nhat::timestamp, (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Ho_Chi_Minh') - INTERVAL '1 day')
FROM (VALUES
  ('hocvien001', 'Đề nghị hỗ trợ tài liệu ôn tập giữa kỳ', 'HO_TRO', 'Em muốn xin thêm tài liệu và đề cương ôn tập môn Tiếng Anh để chuẩn bị cho bài kiểm tra giữa kỳ sắp tới.', 'DaXuLy', 'Trung tâm đã bổ sung bộ đề cương ôn tập vào mục Tài liệu học tập của lớp. Em chú ý theo dõi và liên hệ giáo viên nếu cần giải đáp thêm.', '2026-12-01 09:15:00', '2026-12-02 10:30:00'),
  ('hocvien001', 'Đề xuất điều chỉnh lịch học bù lớp Tiếng Anh giao tiếp A1', 'GOP_Y', 'Lớp em có buổi học bù rơi vào tối Chủ nhật, em xin đề xuất chuyển sang tối thứ Bảy để thuận tiện hơn cho việc di chuyển.', 'DangXuLy', NULL, '2026-12-15 20:10:00', '2026-12-16 08:00:00'),
  ('phuhuynh1', 'Hỏi về hạn đóng học phí học kỳ mới', 'HO_TRO', 'Tôi muốn biết hạn đóng học phí và các hình thức thanh toán của trung tâm để sắp xếp đóng cho con đúng hạn.', 'DaXuLy', 'Kính gửi Quý phụ huynh, hạn đóng học phí được ghi rõ trong mục Học phí trên ứng dụng. Trung tâm nhận thanh toán bằng tiền mặt, chuyển khoản hoặc thẻ tại văn phòng.', '2026-11-25 08:40:00', '2026-11-25 14:20:00'),
  ('hocvien002', 'Báo lỗi không xem được tài liệu bài giảng', 'BAO_LOI', 'Khi mở tài liệu bài đọc mở rộng trên điện thoại, trang bị trắng và không hiển thị nội dung. Nhờ trung tâm kiểm tra giúp em.', 'DangXuLy', NULL, '2026-12-17 21:05:00', '2026-12-18 08:30:00'),
  ('hocvien021', 'Đề xuất mở thêm lớp cuối tuần', 'GOP_Y', 'Em đi làm vào giờ hành chính nên mong trung tâm mở thêm lớp buổi sáng cuối tuần cho khóa Tiếng Nhật N5.', 'Moi', NULL, '2026-12-19 09:30:00', '2026-12-19 09:30:00'),
  ('hocvien050', 'Xin xác nhận bảng điểm để nộp hồ sơ', 'HO_TRO', 'Em cần bảng điểm có xác nhận của trung tâm để bổ sung hồ sơ xin học bổng. Em xin hỗ trợ thủ tục và thời gian nhận kết quả.', 'DaXuLy', 'Trung tâm đã chuẩn bị bảng điểm xác nhận cho em. Em vui lòng đến văn phòng nhận trong giờ hành chính, mang theo thẻ học viên.', '2026-12-05 15:45:00', '2026-12-06 09:10:00')
) AS v(username, tieu_de, loai, noi_dung, trang_thai, phan_hoi, ngay_tao, ngay_cap_nhat)
JOIN "NguoiDung" nd ON nd."TenDangNhap" = v.username
WHERE NOT EXISTS (
  SELECT 1 FROM "YeuCauHoTro" y
  WHERE y."NguoiDungId" = nd."NguoiDungId" AND y."TieuDe" = v.tieu_de
);

COMMIT;

-- ------------------------------------------------------------
-- KIEM TRA NHANH SO LUONG
-- ------------------------------------------------------------
SELECT
  (SELECT COUNT(*) FROM "NguoiDung")   AS so_nguoi_dung,
  (SELECT COUNT(*) FROM "MonHoc")     AS so_mon_hoc,
  (SELECT COUNT(*) FROM "KhoaHoc")    AS so_khoa_hoc,
  (SELECT COUNT(*) FROM "LopHoc")     AS so_lop_hoc,
  (SELECT COUNT(*) FROM "LichLop")    AS so_lich_hoc,
  (SELECT COUNT(*) FROM "GiaoVien")   AS so_giao_vien,
  (SELECT COUNT(*) FROM "PhongHoc")   AS so_phong_hoc,
  (SELECT COUNT(*) FROM "HocVien")    AS so_hoc_vien,
  (SELECT COUNT(*) FROM "GhiDanh")    AS so_ghi_danh,
  (SELECT COUNT(*) FROM "BuoiHoc")    AS so_buoi_hoc,
  (SELECT COUNT(*) FROM "DiemDanh")   AS so_diem_danh,
  (SELECT COUNT(*) FROM "Diem")       AS so_diem,
  (SELECT COUNT(*) FROM "TaiLieu")    AS so_tai_lieu,
  (SELECT COUNT(*) FROM "BaiTap")     AS so_bai_tap,
  (SELECT COUNT(*) FROM "BaiLam")     AS so_bai_lam,
  (SELECT COUNT(*) FROM "TinTuc")     AS so_tin_tuc,
  (SELECT COUNT(*) FROM "YeuCauHoTro") AS so_yeu_cau,
  (SELECT COUNT(*) FROM "ThongBaoDaDoc") AS so_thong_bao_da_doc;
