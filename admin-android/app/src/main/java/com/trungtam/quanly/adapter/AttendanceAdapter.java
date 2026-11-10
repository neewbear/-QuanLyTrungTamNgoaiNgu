package com.trungtam.quanly.adapter;

import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.TextView;

import androidx.annotation.NonNull;
import androidx.recyclerview.widget.RecyclerView;

import com.trungtam.quanly.R;
import com.trungtam.quanly.model.ChuyenCan;

import java.util.ArrayList;
import java.util.List;
import java.util.Locale;

public class AttendanceAdapter extends RecyclerView.Adapter<AttendanceAdapter.VH> {
    private final List<ChuyenCan> items = new ArrayList<>();

    public void setData(List<ChuyenCan> data) {
        items.clear();
        if (data != null) items.addAll(data);
        notifyDataSetChanged();
    }

    @NonNull
    @Override
    public VH onCreateViewHolder(@NonNull ViewGroup parent, int viewType) {
        View view = LayoutInflater.from(parent.getContext()).inflate(R.layout.item_attendance, parent, false);
        return new VH(view);
    }

    @Override
    public void onBindViewHolder(@NonNull VH holder, int position) {
        ChuyenCan item = items.get(position);
        holder.tvMaLop.setText(item.maLop);
        double rate = parse(item.tyLeChuyenCan);
        holder.tvTyLe.setText(String.format(Locale.US, "%.1f%%", rate));
        int color;
        if (rate >= 90) color = R.color.success;
        else if (rate >= 80) color = R.color.warning;
        else color = R.color.danger;
        holder.tvTyLe.setTextColor(holder.itemView.getContext().getColor(color));
        holder.tvChiTiet.setText("Có mặt " + item.coMat + " • Trễ " + item.diMuon
                + " • Vắng " + (item.vangCoPhep + item.vangKhongPhep)
                + " / " + item.tongLuot + " lượt");
    }

    private double parse(String value) {
        if (value == null) return 0;
        try {
            return Double.parseDouble(value);
        } catch (Exception e) {
            return 0;
        }
    }

    @Override
    public int getItemCount() {
        return items.size();
    }

    static class VH extends RecyclerView.ViewHolder {
        final TextView tvMaLop;
        final TextView tvTyLe;
        final TextView tvChiTiet;

        VH(@NonNull View itemView) {
            super(itemView);
            tvMaLop = itemView.findViewById(R.id.tvMaLop);
            tvTyLe = itemView.findViewById(R.id.tvTyLe);
            tvChiTiet = itemView.findViewById(R.id.tvChiTiet);
        }
    }
}
