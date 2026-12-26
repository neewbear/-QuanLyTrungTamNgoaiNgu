package com.saola.quanly.adapter;

import android.text.TextUtils;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.TextView;

import androidx.annotation.NonNull;
import androidx.recyclerview.widget.RecyclerView;

import com.saola.quanly.R;
import com.saola.quanly.model.KhoaHoc;
import com.saola.quanly.util.FormatUtils;

import java.util.ArrayList;
import java.util.List;

public class CourseAdapter extends RecyclerView.Adapter<CourseAdapter.VH> {
    public interface Listener {
        void onClick(KhoaHoc item);

        void onLongClick(KhoaHoc item);
    }

    private final List<KhoaHoc> data = new ArrayList<>();
    private final Listener listener;

    public CourseAdapter(Listener listener) {
        this.listener = listener;
    }

    public void setData(List<KhoaHoc> items) {
        data.clear();
        if (items != null) data.addAll(items);
        notifyDataSetChanged();
    }

    public KhoaHoc getItem(int position) {
        return data.get(position);
    }

    public int size() {
        return data.size();
    }

    @NonNull
    @Override
    public VH onCreateViewHolder(@NonNull ViewGroup parent, int viewType) {
        View view = LayoutInflater.from(parent.getContext())
                .inflate(R.layout.item_course, parent, false);
        return new VH(view);
    }

    @Override
    public void onBindViewHolder(@NonNull VH holder, int position) {
        KhoaHoc item = data.get(position);
        holder.tvTen.setText(item.ten);
        holder.tvMon.setText(item.tenMon + (item.trinhDo == null || item.trinhDo.isEmpty()
                ? "" : " • " + item.trinhDo));
        holder.tvSoLop.setText(item.soLop + " lớp");
        holder.tvThongTin.setText(item.soBuoi + " buổi • Học phí " + FormatUtils.money(item.hocPhi));
        if (TextUtils.isEmpty(item.moTa)) {
            holder.tvMoTa.setVisibility(View.GONE);
        } else {
            holder.tvMoTa.setText(item.moTa);
            holder.tvMoTa.setVisibility(View.VISIBLE);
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
        final TextView tvMon;
        final TextView tvMoTa;
        final TextView tvSoLop;
        final TextView tvThongTin;

        VH(@NonNull View itemView) {
            super(itemView);
            tvTen = itemView.findViewById(R.id.tvTen);
            tvMon = itemView.findViewById(R.id.tvMon);
            tvMoTa = itemView.findViewById(R.id.tvMoTa);
            tvSoLop = itemView.findViewById(R.id.tvSoLop);
            tvThongTin = itemView.findViewById(R.id.tvThongTin);
        }
    }
}
