package com.saola.quanly.model;

import com.saola.quanly.util.FormatUtils;

import com.google.gson.annotations.SerializedName;

import java.util.ArrayList;
import java.util.List;

public class LopHoc {
    @SerializedName("id") public int id;
    @SerializedName("khoa_hoc_id") public int khoaHocId;
    @SerializedName("ma_lop") public String maLop;
    @SerializedName("giao_vien_id") public int giaoVienId;
    @SerializedName("phong_id") public int phongId;
    @SerializedName("si_so_toi_da") public int siSoToiDa;
    @SerializedName("khai_giang") public String khaiGiang;
    @SerializedName("be_giang") public String beGiang;
    @SerializedName("trang_thai") public String trangThai;
    @SerializedName("he_so_kho") public double heSoKho = 1;
    @SerializedName("ten_khoa_hoc") public String tenKhoaHoc;
    @SerializedName("hoc_phi") public String hocPhi;
    @SerializedName("so_buoi") public int soBuoi;
    @SerializedName("ten_mon") public String tenMon;
    @SerializedName("ten_giao_vien") public String tenGiaoVien;
    @SerializedName("ten_phong") public String tenPhong;
    @SerializedName("so_hoc_vien") public int soHocVien;
    @SerializedName("con_cho") public int conCho;
    @SerializedName("lich") public List<Lich> lich = new ArrayList<>();

    public double heSoKhoValue() {
        return heSoKho > 0 ? heSoKho : 1;
    }

    public String heSoKhoText() {
        return FormatUtils.heSo(heSoKhoValue());
    }

    public static class Lich {
        @SerializedName("id") public int id;
        @SerializedName("thu_trong_tuan") public int thuTrongTuan;
        @SerializedName("gio_bat_dau") public String gioBatDau;
        @SerializedName("gio_ket_thuc") public String gioKetThuc;
    }
}
