package com.saola.quanly.adapter;

import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.TextView;

import androidx.annotation.NonNull;
import androidx.core.content.ContextCompat;
import androidx.recyclerview.widget.RecyclerView;

import com.saola.quanly.R;
import com.saola.quanly.model.CongNo;
import com.saola.quanly.util.FormatUtils;

import java.util.ArrayList;
import java.util.List;

public class DebtAdapter extends RecyclerView.Adapter<DebtAdapter.VH> {
    public interface Listener {
        void onClick(CongNo item);

        void onLongClick(CongNo item);
    }

    private final List<CongNo> data = new ArrayList<>();
    private final Listener listener;

    public DebtAdapter(Listener listener) {
        this.listener = listener;
    }

    public void setData(List<CongNo> items) {
        data.clear();
        if (items != null) data.addAll(items);
        notifyDataSetChanged();
    }

    @NonNull
    @Override
    public VH onCreateViewHolder(@NonNull ViewGroup parent, int viewType) {
        View view = LayoutInflater.from(parent.getContext())
                .inflate(R.layout.item_debt, parent, false);
        return new VH(view);
    }

    @Override
    public void onBindViewHolder(@NonNull VH holder, int position) {
        CongNo item = data.get(position);
        holder.tvTen.setText(item.hoTen);
        holder.tvLop.setText(item.maLop + " • " + item.tenKhoaHoc);
        holder.tvSoTien.setText("Còn nợ: " + FormatUtils.money(item.conNo)
                + " / " + FormatUtils.money(item.hocPhi));
        holder.tvHan.setText("Đã thu: " + FormatUtils.money(item.daDong)
                + " • Hạn (khai giảng): " + FormatUtils.date(item.hanThanhToan)
                + (item.biKhoaHocPhi ? " • Lớp đã bắt đầu" : ""));
        if (item.biKhoaHocPhi) {
            holder.tvQuaHan.setText("Chưa đủ điều kiện học");
            holder.tvQuaHan.setBackgroundResource(R.drawable.bg_stat_red);
            holder.tvQuaHan.setTextColor(ContextCompat.getColor(
                    holder.itemView.getContext(), R.color.danger));
            holder.tvQuaHan.setVisibility(View.VISIBLE);
        } else if (item.quaHan) {
            holder.tvQuaHan.setText("Quá hạn");
            holder.tvQuaHan.setBackgroundResource(R.drawable.bg_stat_amber);
            holder.tvQuaHan.setTextColor(ContextCompat.getColor(
                    holder.itemView.getContext(), R.color.warning));
            holder.tvQuaHan.setVisibility(View.VISIBLE);
        } else {
            holder.tvQuaHan.setVisibility(View.GONE);
        }
        holder.itemView.setOnClickListener(v -> listener.onClick(item));
        holder.itemView.setOnLongClickListener(v -> {
            listener.onLongClick(item);
            return true;
        });
    }

    @Override
    public int getItemCount() {
        return data.size();
    }

    static class VH extends RecyclerView.ViewHolder {
        final TextView tvTen;
        final TextView tvLop;
        final TextView tvSoTien;
        final TextView tvHan;
        final TextView tvQuaHan;

        VH(@NonNull View itemView) {
            super(itemView);
            tvTen = itemView.findViewById(R.id.tvTen);
            tvLop = itemView.findViewById(R.id.tvLop);
            tvSoTien = itemView.findViewById(R.id.tvSoTien);
            tvHan = itemView.findViewById(R.id.tvHan);
            tvQuaHan = itemView.findViewById(R.id.tvQuaHan);
        }
    }
}
