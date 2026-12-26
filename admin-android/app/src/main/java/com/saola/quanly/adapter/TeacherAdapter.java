package com.saola.quanly.adapter;

import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.TextView;

import androidx.annotation.NonNull;
import androidx.recyclerview.widget.RecyclerView;

import com.saola.quanly.R;
import com.saola.quanly.model.GiaoVien;
import com.saola.quanly.util.FormatUtils;

import java.util.ArrayList;
import java.util.List;

public class TeacherAdapter extends RecyclerView.Adapter<TeacherAdapter.VH> {
    public interface Listener {
        void onClick(GiaoVien item);

        void onLongClick(GiaoVien item);
    }

    private final List<GiaoVien> data = new ArrayList<>();
    private final Listener listener;

    public TeacherAdapter(Listener listener) {
        this.listener = listener;
    }

    public void setData(List<GiaoVien> items) {
        data.clear();
        if (items != null) data.addAll(items);
        notifyDataSetChanged();
    }

    @NonNull
    @Override
    public VH onCreateViewHolder(@NonNull ViewGroup parent, int viewType) {
        View view = LayoutInflater.from(parent.getContext())
                .inflate(R.layout.item_teacher, parent, false);
        return new VH(view);
    }

    @Override
    public void onBindViewHolder(@NonNull VH holder, int position) {
        GiaoVien item = data.get(position);
        holder.tvTen.setText(item.hoTen);
        holder.tvChuyenMon.setText(item.chuyenMon == null || item.chuyenMon.isEmpty()
                ? "Chưa cập nhật chuyên môn" : item.chuyenMon);
        holder.tvSoLop.setText(item.soLop + " lớp");
        holder.tvTaiKhoan.setText("Tài khoản: " + item.tenDangNhap
                + (item.email == null || item.email.isEmpty() ? "" : " • " + item.email)
                + (item.trinhDo == null || item.trinhDo.isEmpty() ? "" : "\nTrình độ: " + item.trinhDo));
        holder.tvThuLao.setText("Thù lao cơ bản: " + FormatUtils.money(item.thuLaoMoiTiet) + "/tiết");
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
        final TextView tvChuyenMon;
        final TextView tvSoLop;
        final TextView tvTaiKhoan;
        final TextView tvThuLao;

        VH(@NonNull View itemView) {
            super(itemView);
            tvTen = itemView.findViewById(R.id.tvTen);
            tvChuyenMon = itemView.findViewById(R.id.tvChuyenMon);
            tvSoLop = itemView.findViewById(R.id.tvSoLop);
            tvTaiKhoan = itemView.findViewById(R.id.tvTaiKhoan);
            tvThuLao = itemView.findViewById(R.id.tvThuLao);
        }
    }
}
