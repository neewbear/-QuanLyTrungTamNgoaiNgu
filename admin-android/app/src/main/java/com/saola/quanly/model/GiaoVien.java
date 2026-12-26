package com.saola.quanly.model;

import com.google.gson.annotations.SerializedName;

public class GiaoVien {
    @SerializedName("id") public int id;
    @SerializedName("nguoi_dung_id") public int nguoiDungId;
    @SerializedName("ho_ten") public String hoTen;
    @SerializedName("chuyen_mon") public String chuyenMon;
    @SerializedName("thu_lao_moi_tiet") public String thuLaoMoiTiet;
    @SerializedName("trinh_do") public String trinhDo;
    @SerializedName("bang_cap") public String bangCap;
    @SerializedName("cv_url") public String cvUrl;
    @SerializedName("lich_lam_viec") public String lichLamViec;
    @SerializedName("hop_dong") public String hopDong;
    @SerializedName("ten_dang_nhap") public String tenDangNhap;
    @SerializedName("email") public String email;
    @SerializedName("trang_thai") public Boolean trangThai;
    @SerializedName("so_lop") public int soLop;
}
