package com.trungtam.quanly.adapter;

import android.graphics.drawable.GradientDrawable;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.TextView;

import androidx.annotation.NonNull;
import androidx.recyclerview.widget.RecyclerView;

import com.trungtam.quanly.R;
import com.trungtam.quanly.model.LopHoc;
import com.trungtam.quanly.util.FormatUtils;

import java.util.ArrayList;
import java.util.List;
import java.util.Locale;

public class ClassAdapter extends RecyclerView.Adapter<ClassAdapter.VH> {
    public interface OnItemClick {
        void onClick(LopHoc item);
    }

    private final List<LopHoc> all = new ArrayList<>();
    private final List<LopHoc> items = new ArrayList<>();
    private final OnItemClick listener;
    private String query = "";

    public ClassAdapter(OnItemClick listener) {
        this.listener = listener;
    }

    public void setData(List<LopHoc> data) {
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
        for (LopHoc item : all) {
            String haystack = safe(item.maLop) + " " + safe(item.tenKhoaHoc) + " "
                    + safe(item.tenGiaoVien) + " " + safe(item.tenPhong);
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
        View view = LayoutInflater.from(parent.getContext()).inflate(R.layout.item_class, parent, false);
        return new VH(view);
    }

    @Override
    public void onBindViewHolder(@NonNull VH holder, int position) {
        LopHoc item = items.get(position);
        holder.tvMaLop.setText(item.maLop);
        holder.tvKhoaHoc.setText(item.tenKhoaHoc);
        holder.tvGiaoVien.setText("GV: " + (item.tenGiaoVien == null ? "--" : item.tenGiaoVien));
        holder.tvPhong.setText("Phòng: " + (item.tenPhong == null ? "--" : item.tenPhong));
        holder.tvLich.setText(formatSchedule(item.lich));
        holder.tvSiSo.setText(item.soHocVien + "/" + item.siSoToiDa + " học viên");
        holder.tvTrangThai.setText(FormatUtils.statusLabel(item.trangThai));

        GradientDrawable bg = new GradientDrawable();
        bg.setCornerRadius(20 * holder.itemView.getResources().getDisplayMetrics().density);
        bg.setColor(FormatUtils.statusBackground(holder.itemView.getContext(), item.trangThai));
        holder.tvTrangThai.setBackground(bg);
        holder.tvTrangThai.setTextColor(FormatUtils.statusColor(holder.itemView.getContext(), item.trangThai));

        holder.itemView.setOnClickListener(v -> {
            if (listener != null) listener.onClick(item);
        });
    }

    private String formatSchedule(List<LopHoc.Lich> lich) {
        if (lich == null || lich.isEmpty()) return "Chưa xếp lịch";
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < lich.size(); i++) {
            LopHoc.Lich row = lich.get(i);
            if (i > 0) sb.append(" • ");
            sb.append(FormatUtils.dayName(row.thuTrongTuan)).append(" ")
                    .append(FormatUtils.time(row.gioBatDau)).append("-")
                    .append(FormatUtils.time(row.gioKetThuc));
        }
        return sb.toString();
    }

    @Override
    public int getItemCount() {
        return items.size();
    }

    static class VH extends RecyclerView.ViewHolder {
        final TextView tvMaLop;
        final TextView tvKhoaHoc;
        final TextView tvGiaoVien;
        final TextView tvPhong;
        final TextView tvLich;
        final TextView tvSiSo;
        final TextView tvTrangThai;

        VH(@NonNull View itemView) {
            super(itemView);
            tvMaLop = itemView.findViewById(R.id.tvMaLop);
            tvKhoaHoc = itemView.findViewById(R.id.tvKhoaHoc);
            tvGiaoVien = itemView.findViewById(R.id.tvGiaoVien);
            tvPhong = itemView.findViewById(R.id.tvPhong);
            tvLich = itemView.findViewById(R.id.tvLich);
            tvSiSo = itemView.findViewById(R.id.tvSiSo);
            tvTrangThai = itemView.findViewById(R.id.tvTrangThai);
        }
    }
}
