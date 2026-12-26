package com.saola.quanly.model;

import com.google.gson.annotations.SerializedName;

import java.util.ArrayList;
import java.util.List;

public class ThuLao {
    @SerializedName("giao_vien_id") public int giaoVienId;
    @SerializedName("ho_ten") public String hoTen;
    @SerializedName("so_buoi") public int soBuoi;
    @SerializedName("so_tiet") public int soTiet;
    @SerializedName("thu_lao_moi_tiet") public String thuLaoMoiTiet;
    @SerializedName("tong_thu_lao") public String tongThuLao;
    @SerializedName("chi_tiet_lop") public List<ChiTietLop> chiTietLop = new ArrayList<>();
    @SerializedName("don_gia_theo_trinh_do") public List<DonGiaTheoTrinhDo> donGiaTheoTrinhDo = new ArrayList<>();

    public static class ChiTietLop {
        @SerializedName("lop_id") public int lopId;
        @SerializedName("ma_lop") public String maLop;
        @SerializedName("trang_thai_lop") public String trangThaiLop;
        @SerializedName("khai_giang") public String khaiGiang;
        @SerializedName("ten_khoa_hoc") public String tenKhoaHoc;
        @SerializedName("ten_mon") public String tenMon;
        @SerializedName("trinh_do") public String trinhDo;
        @SerializedName("he_so_kho") public String heSoKho;
        @SerializedName("don_gia_moi_tiet") public String donGiaMoiTiet;
        @SerializedName("so_buoi") public int soBuoi;
        @SerializedName("so_tiet") public int soTiet;
        @SerializedName("tong_thu_lao") public String tongThuLao;
    }

    public static class DonGiaTheoTrinhDo {
        @SerializedName("mon_id") public int monId;
        @SerializedName("ten_mon") public String tenMon;
        @SerializedName("trinh_do") public String trinhDo;
        @SerializedName("don_gia_moi_tiet") public String donGiaMoiTiet;
    }
}
