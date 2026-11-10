import '../core/formatters.dart';

class AppUser {
  final int id;
  final String tenDangNhap;
  final String hoTen;
  final String? email;
  final String vaiTro;
  final int? hocVienId;

  const AppUser({
    required this.id,
    required this.tenDangNhap,
    required this.hoTen,
    this.email,
    required this.vaiTro,
    this.hocVienId,
  });

  bool get isParent => vaiTro == 'PHU_HUYNH';

  String get roleLabel {
    switch (vaiTro) {
      case 'HOC_VIEN':
        return 'Học viên';
      case 'PHU_HUYNH':
        return 'Phụ huynh';
      default:
        return vaiTro;
    }
  }

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: toInt(json['id']),
      tenDangNhap: json['ten_dang_nhap']?.toString() ?? '',
      hoTen: json['ho_ten']?.toString() ?? '',
      email: json['email']?.toString(),
      vaiTro: json['vai_tro']?.toString() ?? '',
      hocVienId: json['hoc_vien_id'] == null
          ? null
          : toInt(json['hoc_vien_id']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'ten_dang_nhap': tenDangNhap,
        'ho_ten': hoTen,
        'email': email,
        'vai_tro': vaiTro,
        'hoc_vien_id': hocVienId,
      };
}

class StudentProfile {
  final int id;
  final String hoTen;
  final String? ngaySinh;
  final String? soDienThoai;
  final String tenDangNhap;
  final String? email;

  const StudentProfile({
    required this.id,
    required this.hoTen,
    this.ngaySinh,
    this.soDienThoai,
    required this.tenDangNhap,
    this.email,
  });

  factory StudentProfile.fromJson(Map<String, dynamic> json) {
    return StudentProfile(
      id: toInt(json['id']),
      hoTen: json['ho_ten']?.toString() ?? '',
      ngaySinh: json['ngay_sinh']?.toString(),
      soDienThoai: json['so_dien_thoai']?.toString(),
      tenDangNhap: json['ten_dang_nhap']?.toString() ?? '',
      email: json['email']?.toString(),
    );
  }
}

class MyClass {
  final int ghiDanhId;
  final String trangThai;
  final String? ngayGhiDanh;
  final int lopId;
  final String maLop;
  final String? khaiGiang;
  final String? beGiang;
  final String tenKhoaHoc;
  final double hocPhi;
  final int soBuoi;
  final String tenMon;
  final String tenGiaoVien;
  final String tenPhong;
  final int tongBuoi;
  final int coMat;

  const MyClass({
    required this.ghiDanhId,
    required this.trangThai,
    this.ngayGhiDanh,
    required this.lopId,
    required this.maLop,
    this.khaiGiang,
    this.beGiang,
    required this.tenKhoaHoc,
    required this.hocPhi,
    required this.soBuoi,
    required this.tenMon,
    required this.tenGiaoVien,
    required this.tenPhong,
    required this.tongBuoi,
    required this.coMat,
  });

  double get progress =>
      tongBuoi == 0 ? 0 : (coMat / tongBuoi).clamp(0, 1).toDouble();

  factory MyClass.fromJson(Map<String, dynamic> json) {
    return MyClass(
      ghiDanhId: toInt(json['ghi_danh_id']),
      trangThai: json['trang_thai']?.toString() ?? '',
      ngayGhiDanh: json['ngay_ghi_danh']?.toString(),
      lopId: toInt(json['lop_id']),
      maLop: json['ma_lop']?.toString() ?? '',
      khaiGiang: json['khai_giang']?.toString(),
      beGiang: json['be_giang']?.toString(),
      tenKhoaHoc: json['ten_khoa_hoc']?.toString() ?? '',
      hocPhi: toDouble(json['hoc_phi']) ?? 0,
      soBuoi: toInt(json['so_buoi']),
      tenMon: json['ten_mon']?.toString() ?? '',
      tenGiaoVien: json['ten_giao_vien']?.toString() ?? '',
      tenPhong: json['ten_phong']?.toString() ?? '',
      tongBuoi: toInt(json['tong_buoi']),
      coMat: toInt(json['co_mat']),
    );
  }
}

class FixedSchedule {
  final int lopId;
  final String maLop;
  final String tenKhoaHoc;
  final int thuTrongTuan;
  final String gioBatDau;
  final String gioKetThuc;
  final String tenPhong;
  final String tenGiaoVien;

  const FixedSchedule({
    required this.lopId,
    required this.maLop,
    required this.tenKhoaHoc,
    required this.thuTrongTuan,
    required this.gioBatDau,
    required this.gioKetThuc,
    required this.tenPhong,
    required this.tenGiaoVien,
  });

  factory FixedSchedule.fromJson(Map<String, dynamic> json) {
    return FixedSchedule(
      lopId: toInt(json['lop_id']),
      maLop: json['ma_lop']?.toString() ?? '',
      tenKhoaHoc: json['ten_khoa_hoc']?.toString() ?? '',
      thuTrongTuan: toInt(json['thu_trong_tuan']),
      gioBatDau: json['gio_bat_dau']?.toString() ?? '',
      gioKetThuc: json['gio_ket_thuc']?.toString() ?? '',
      tenPhong: json['ten_phong']?.toString() ?? '',
      tenGiaoVien: json['ten_giao_vien']?.toString() ?? '',
    );
  }
}

class SessionItem {
  final int id;
  final String? ngay;
  final int soThuTu;
  final String trangThai;
  final String maLop;
  final String tenKhoaHoc;
  final String tenPhong;
  final String tenGiaoVien;

  const SessionItem({
    required this.id,
    this.ngay,
    required this.soThuTu,
    required this.trangThai,
    required this.maLop,
    required this.tenKhoaHoc,
    required this.tenPhong,
    required this.tenGiaoVien,
  });

  factory SessionItem.fromJson(Map<String, dynamic> json) {
    return SessionItem(
      id: toInt(json['id']),
      ngay: json['ngay']?.toString(),
      soThuTu: toInt(json['so_thu_tu']),
      trangThai: json['trang_thai']?.toString() ?? '',
      maLop: json['ma_lop']?.toString() ?? '',
      tenKhoaHoc: json['ten_khoa_hoc']?.toString() ?? '',
      tenPhong: json['ten_phong']?.toString() ?? '',
      tenGiaoVien: json['ten_giao_vien']?.toString() ?? '',
    );
  }
}

class ScheduleData {
  final List<FixedSchedule> lichTuan;
  final List<SessionItem> buoiSapToi;

  const ScheduleData({required this.lichTuan, required this.buoiSapToi});

  factory ScheduleData.fromJson(Map<String, dynamic> json) {
    return ScheduleData(
      lichTuan: (json['lich_tuan'] as List<dynamic>? ?? [])
          .map((e) => FixedSchedule.fromJson(e as Map<String, dynamic>))
          .toList(),
      buoiSapToi: (json['buoi_sap_toi'] as List<dynamic>? ?? [])
          .map((e) => SessionItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class GradeItem {
  final String tenDauDiem;
  final double heSo;
  final double? diemSo;

  const GradeItem({
    required this.tenDauDiem,
    required this.heSo,
    this.diemSo,
  });

  factory GradeItem.fromJson(Map<String, dynamic> json) {
    return GradeItem(
      tenDauDiem: json['dau_diem']?.toString() ?? '',
      heSo: toDouble(json['he_so']) ?? 0,
      diemSo: toDouble(json['diem_so']),
    );
  }
}

class GradeClass {
  final int lopId;
  final String maLop;
  final String tenKhoaHoc;
  final List<GradeItem> bangDiem;
  final double? diemTongKet;

  const GradeClass({
    required this.lopId,
    required this.maLop,
    required this.tenKhoaHoc,
    required this.bangDiem,
    this.diemTongKet,
  });

  factory GradeClass.fromJson(Map<String, dynamic> json) {
    return GradeClass(
      lopId: toInt(json['lop_id']),
      maLop: json['ma_lop']?.toString() ?? '',
      tenKhoaHoc: json['ten_khoa_hoc']?.toString() ?? '',
      bangDiem: (json['bang_diem'] as List<dynamic>? ?? [])
          .map((e) => GradeItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      diemTongKet: toDouble(json['diem_tong_ket']),
    );
  }
}

class AttendanceItem {
  final int lopId;
  final String maLop;
  final String tenKhoaHoc;
  final int tongBuoi;
  final int coMat;
  final int vangCoPhep;
  final int vangKhongPhep;
  final double tyLeVang;
  final bool canhBao;

  const AttendanceItem({
    required this.lopId,
    required this.maLop,
    required this.tenKhoaHoc,
    required this.tongBuoi,
    required this.coMat,
    required this.vangCoPhep,
    required this.vangKhongPhep,
    required this.tyLeVang,
    required this.canhBao,
  });

  double get rate => tongBuoi == 0 ? 0 : (coMat / tongBuoi).clamp(0, 1).toDouble();

  factory AttendanceItem.fromJson(Map<String, dynamic> json) {
    return AttendanceItem(
      lopId: toInt(json['lop_id']),
      maLop: json['ma_lop']?.toString() ?? '',
      tenKhoaHoc: json['ten_khoa_hoc']?.toString() ?? '',
      tongBuoi: toInt(json['tong_buoi']),
      coMat: toInt(json['co_mat']),
      vangCoPhep: toInt(json['vang_co_phep']),
      vangKhongPhep: toInt(json['vang_khong_phep']),
      tyLeVang: toDouble(json['ty_le_vang']) ?? 0,
      canhBao: json['canh_bao'] == true,
    );
  }
}

class DebtItem {
  final int ghiDanhId;
  final String maLop;
  final String tenKhoaHoc;
  final double hocPhi;
  final double daDong;
  final double conNo;
  final String? hanThanhToan;
  final bool quaHan;

  const DebtItem({
    required this.ghiDanhId,
    required this.maLop,
    required this.tenKhoaHoc,
    required this.hocPhi,
    required this.daDong,
    required this.conNo,
    this.hanThanhToan,
    required this.quaHan,
  });

  factory DebtItem.fromJson(Map<String, dynamic> json) {
    return DebtItem(
      ghiDanhId: toInt(json['ghi_danh_id']),
      maLop: json['ma_lop']?.toString() ?? '',
      tenKhoaHoc: json['ten_khoa_hoc']?.toString() ?? '',
      hocPhi: toDouble(json['hoc_phi']) ?? 0,
      daDong: toDouble(json['da_dong']) ?? 0,
      conNo: toDouble(json['con_no']) ?? 0,
      hanThanhToan: json['han_thanh_toan']?.toString(),
      quaHan: json['qua_han'] == true,
    );
  }
}

class PaymentItem {
  final int id;
  final double soTien;
  final String hinhThuc;
  final String? thoiDiem;
  final String maLop;
  final String tenKhoaHoc;

  const PaymentItem({
    required this.id,
    required this.soTien,
    required this.hinhThuc,
    this.thoiDiem,
    required this.maLop,
    required this.tenKhoaHoc,
  });

  factory PaymentItem.fromJson(Map<String, dynamic> json) {
    return PaymentItem(
      id: toInt(json['id']),
      soTien: toDouble(json['so_tien']) ?? 0,
      hinhThuc: json['hinh_thuc']?.toString() ?? '',
      thoiDiem: json['thoi_diem']?.toString(),
      maLop: json['ma_lop']?.toString() ?? '',
      tenKhoaHoc: json['ten_khoa_hoc']?.toString() ?? '',
    );
  }
}

class NoticeItem {
  final int id;
  final String tieuDe;
  final String noiDung;
  final String? dangLuc;
  final String maLop;
  final String tenKhoaHoc;

  const NoticeItem({
    required this.id,
    required this.tieuDe,
    required this.noiDung,
    this.dangLuc,
    required this.maLop,
    required this.tenKhoaHoc,
  });

  factory NoticeItem.fromJson(Map<String, dynamic> json) {
    return NoticeItem(
      id: toInt(json['id']),
      tieuDe: json['tieu_de']?.toString() ?? '',
      noiDung: json['noi_dung']?.toString() ?? '',
      dangLuc: json['dang_luc']?.toString(),
      maLop: json['ma_lop']?.toString() ?? '',
      tenKhoaHoc: json['ten_khoa_hoc']?.toString() ?? '',
    );
  }
}

class OpenClass {
  final int lopId;
  final String maLop;
  final String? khaiGiang;
  final String? beGiang;
  final int siSoToiDa;
  final String tenKhoaHoc;
  final double hocPhi;
  final String tenGiaoVien;
  final String tenPhong;
  final int soHocVien;
  final int conCho;

  const OpenClass({
    required this.lopId,
    required this.maLop,
    this.khaiGiang,
    this.beGiang,
    required this.siSoToiDa,
    required this.tenKhoaHoc,
    required this.hocPhi,
    required this.tenGiaoVien,
    required this.tenPhong,
    required this.soHocVien,
    required this.conCho,
  });

  factory OpenClass.fromJson(Map<String, dynamic> json) {
    return OpenClass(
      lopId: toInt(json['lop_id']),
      maLop: json['ma_lop']?.toString() ?? '',
      khaiGiang: json['khai_giang']?.toString(),
      beGiang: json['be_giang']?.toString(),
      siSoToiDa: toInt(json['si_so_toi_da']),
      tenKhoaHoc: json['ten_khoa_hoc']?.toString() ?? '',
      hocPhi: toDouble(json['hoc_phi']) ?? 0,
      tenGiaoVien: json['ten_giao_vien']?.toString() ?? '',
      tenPhong: json['ten_phong']?.toString() ?? '',
      soHocVien: toInt(json['so_hoc_vien']),
      conCho: toInt(json['con_cho']),
    );
  }
}
