package com.trungtam.quanly.adapter;

import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.TextView;

import androidx.annotation.NonNull;
import androidx.recyclerview.widget.RecyclerView;

import com.trungtam.quanly.R;
import com.trungtam.quanly.model.HocVien;

import java.util.ArrayList;
import java.util.List;
import java.util.Locale;

public class StudentAdapter extends RecyclerView.Adapter<StudentAdapter.VH> {
    public interface OnItemClick {
        void onClick(HocVien item);
    }

    private final List<HocVien> all = new ArrayList<>();
    private final List<HocVien> items = new ArrayList<>();
    private final OnItemClick listener;
    private String query = "";

    public StudentAdapter(OnItemClick listener) {
        this.listener = listener;
    }

    public void setData(List<HocVien> data) {
        all.clear();
        if (data != null) all.addAll(data);
        applyFilter();
    }

    public void filter(String text) {
        query = text == null ? "" : text.trim().toLowerCase(Locale.ROOT);
        applyFilter();
    }

    private void applyFilter() {
        items.clear();
        for (HocVien item : all) {
            String haystack = safe(item.hoTen) + " " + safe(item.tenDangNhap) + " " + safe(item.soDienThoai);
            if (query.isEmpty() || haystack.toLowerCase(Locale.ROOT).contains(query)) {
                items.add(item);
            }
        }
        notifyDataSetChanged();
    }

    private String safe(String value) {
        return value == null ? "" : value;
    }

    @NonNull
    @Override
    public VH onCreateViewHolder(@NonNull ViewGroup parent, int viewType) {
        View view = LayoutInflater.from(parent.getContext()).inflate(R.layout.item_student, parent, false);
        return new VH(view);
    }

    @Override
    public void onBindViewHolder(@NonNull VH holder, int position) {
        HocVien item = items.get(position);
        holder.tvHoTen.setText(item.hoTen);
        holder.tvTenDangNhap.setText("@" + (item.tenDangNhap == null ? "--" : item.tenDangNhap));
        holder.tvSoDienThoai.setText(item.soDienThoai == null ? "Chưa có SĐT" : item.soDienThoai);
        holder.tvSoLop.setText(item.soLop + " lớp");
        boolean active = item.trangThai == null || item.trangThai;
        holder.tvTrangThai.setText(active ? "Hoạt động" : "Đã khóa");
        holder.tvTrangThai.setTextColor(holder.itemView.getContext().getColor(
                active ? R.color.success : R.color.danger));
        holder.itemView.setOnClickListener(v -> {
            if (listener != null) listener.onClick(item);
        });
    }

    @Override
    public int getItemCount() {
        return items.size();
    }

    static class VH extends RecyclerView.ViewHolder {
        final TextView tvHoTen;
        final TextView tvTenDangNhap;
        final TextView tvSoDienThoai;
        final TextView tvSoLop;
        final TextView tvTrangThai;

        VH(@NonNull View itemView) {
            super(itemView);
            tvHoTen = itemView.findViewById(R.id.tvHoTen);
            tvTenDangNhap = itemView.findViewById(R.id.tvTenDangNhap);
            tvSoDienThoai = itemView.findViewById(R.id.tvSoDienThoai);
            tvSoLop = itemView.findViewById(R.id.tvSoLop);
            tvTrangThai = itemView.findViewById(R.id.tvTrangThai);
        }
    }
}
