package com.saola.quanly.model;

import com.google.gson.annotations.SerializedName;

public class ThuLao {
    @SerializedName("giao_vien_id") public int giaoVienId;
    @SerializedName("ho_ten") public String hoTen;
    @SerializedName("so_buoi") public int soBuoi;
    @SerializedName("so_tiet") public int soTiet;
    @SerializedName("thu_lao_moi_tiet") public String thuLaoMoiTiet;
    @SerializedName("tong_thu_lao") public String tongThuLao;
}
