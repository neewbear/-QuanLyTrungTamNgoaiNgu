package com.saola.quanly.model;

import com.google.gson.annotations.SerializedName;

public class PaymentHistory {
    @SerializedName("id") public int id;
    @SerializedName("ghi_danh_id") public int ghiDanhId;
    @SerializedName("so_tien") public String soTien;
    @SerializedName("hinh_thuc") public String hinhThuc;
    @SerializedName("thoi_diem") public String thoiDiem;
    @SerializedName("ma_lop") public String maLop;
    @SerializedName("ten_khoa_hoc") public String tenKhoaHoc;
    @SerializedName("khai_giang") public String khaiGiang;
    @SerializedName("ho_ten") public String hoTen;
    @SerializedName("nguoi_thu") public String nguoiThu;
}
