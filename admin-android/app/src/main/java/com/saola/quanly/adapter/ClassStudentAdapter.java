package com.saola.quanly.adapter;

import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.TextView;

import androidx.annotation.NonNull;
import androidx.recyclerview.widget.RecyclerView;

import com.saola.quanly.R;
import com.saola.quanly.model.ClassStudent;
import com.saola.quanly.util.FormatUtils;
import com.saola.quanly.util.NameUtils;

import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

public class ClassStudentAdapter extends RecyclerView.Adapter<ClassStudentAdapter.VH> {
    public interface Listener {
        void onLongClick(ClassStudent item);
    }

    private final List<ClassStudent> items = new ArrayList<>();
    private final Listener listener;

    public ClassStudentAdapter(Listener listener) {
        this.listener = listener;
    }

    public void setData(List<ClassStudent> data) {
        items.clear();
        if (data != null) items.addAll(data);
        Collections.sort(items, (a, b) -> NameUtils.compareVi(
                a == null ? "" : a.hoTen, b == null ? "" : b.hoTen));
        notifyDataSetChanged();
    }

    @NonNull
    @Override
    public VH onCreateViewHolder(@NonNull ViewGroup parent, int viewType) {
        View view = LayoutInflater.from(parent.getContext()).inflate(R.layout.item_class_student, parent, false);
        return new VH(view);
    }

    @Override
    public void onBindViewHolder(@NonNull VH holder, int position) {
        ClassStudent item = items.get(position);
        holder.tvHoTen.setText(item.hoTen);
        holder.tvTenDangNhap.setText("@" + (item.tenDangNhap == null ? "--" : item.tenDangNhap));
        holder.tvSoDienThoai.setText(item.soDienThoai == null ? "Chưa có SĐT" : item.soDienThoai);
        holder.tvTrangThai.setText(FormatUtils.statusLabel(item.trangThai));
        holder.tvTrangThai.setTextColor(FormatUtils.statusColor(holder.itemView.getContext(), item.trangThai));
        holder.itemView.setOnLongClickListener(v -> {
            if (listener != null) listener.onLongClick(item);
            return true;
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
        final TextView tvTrangThai;

        VH(@NonNull View itemView) {
            super(itemView);
            tvHoTen = itemView.findViewById(R.id.tvHoTen);
            tvTenDangNhap = itemView.findViewById(R.id.tvTenDangNhap);
            tvSoDienThoai = itemView.findViewById(R.id.tvSoDienThoai);
            tvTrangThai = itemView.findViewById(R.id.tvTrangThai);
        }
    }
}
