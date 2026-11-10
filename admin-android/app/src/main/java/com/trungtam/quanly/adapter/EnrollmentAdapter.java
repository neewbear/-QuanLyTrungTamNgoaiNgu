package com.trungtam.quanly.adapter;

import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.TextView;

import androidx.annotation.NonNull;
import androidx.recyclerview.widget.RecyclerView;

import com.trungtam.quanly.R;
import com.trungtam.quanly.model.StudentDetail;
import com.trungtam.quanly.util.FormatUtils;

import java.util.ArrayList;
import java.util.List;

public class EnrollmentAdapter extends RecyclerView.Adapter<EnrollmentAdapter.VH> {
    private final List<StudentDetail.Enrollment> items = new ArrayList<>();

    public void setData(List<StudentDetail.Enrollment> data) {
        items.clear();
        if (data != null) items.addAll(data);
        notifyDataSetChanged();
    }

    @NonNull
    @Override
    public VH onCreateViewHolder(@NonNull ViewGroup parent, int viewType) {
        View view = LayoutInflater.from(parent.getContext()).inflate(R.layout.item_enrollment, parent, false);
        return new VH(view);
    }

    @Override
    public void onBindViewHolder(@NonNull VH holder, int position) {
        StudentDetail.Enrollment item = items.get(position);
        holder.tvMaLop.setText(item.maLop);
        holder.tvKhoaHoc.setText(item.tenKhoaHoc);
        holder.tvGiaoVien.setText("GV: " + (item.tenGiaoVien == null ? "--" : item.tenGiaoVien));
        holder.tvNgayGhiDanh.setText("Ghi danh: " + FormatUtils.date(item.ngayGhiDanh));
        holder.tvTrangThai.setText(FormatUtils.statusLabel(item.trangThai));
        holder.tvTrangThai.setTextColor(FormatUtils.statusColor(holder.itemView.getContext(), item.trangThai));
    }

    @Override
    public int getItemCount() {
        return items.size();
    }

    static class VH extends RecyclerView.ViewHolder {
        final TextView tvMaLop;
        final TextView tvKhoaHoc;
        final TextView tvGiaoVien;
        final TextView tvNgayGhiDanh;
        final TextView tvTrangThai;

        VH(@NonNull View itemView) {
            super(itemView);
            tvMaLop = itemView.findViewById(R.id.tvMaLop);
            tvKhoaHoc = itemView.findViewById(R.id.tvKhoaHoc);
            tvGiaoVien = itemView.findViewById(R.id.tvGiaoVien);
            tvNgayGhiDanh = itemView.findViewById(R.id.tvNgayGhiDanh);
            tvTrangThai = itemView.findViewById(R.id.tvTrangThai);
        }
    }
}
