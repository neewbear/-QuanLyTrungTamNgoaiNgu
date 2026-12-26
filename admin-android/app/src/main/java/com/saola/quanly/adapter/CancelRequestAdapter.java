package com.saola.quanly.adapter;

import android.content.Context;
import android.content.res.ColorStateList;
import android.text.TextUtils;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.LinearLayout;
import android.widget.TextView;

import androidx.annotation.NonNull;
import androidx.core.content.ContextCompat;
import androidx.recyclerview.widget.RecyclerView;

import com.saola.quanly.R;
import com.saola.quanly.model.YeuCauHuyDangKy;
import com.saola.quanly.util.FormatUtils;

import java.util.ArrayList;
import java.util.List;

public class CancelRequestAdapter extends RecyclerView.Adapter<CancelRequestAdapter.VH> {
    public interface Listener {
        void onApprove(YeuCauHuyDangKy item);

        void onReject(YeuCauHuyDangKy item);
    }

    private final List<YeuCauHuyDangKy> data = new ArrayList<>();
    private final Listener listener;

    public CancelRequestAdapter(Listener listener) {
        this.listener = listener;
    }

    public void setData(List<YeuCauHuyDangKy> items) {
        data.clear();
        if (items != null) data.addAll(items);
        notifyDataSetChanged();
    }

    @NonNull
    @Override
    public VH onCreateViewHolder(@NonNull ViewGroup parent, int viewType) {
        View view = LayoutInflater.from(parent.getContext())
                .inflate(R.layout.item_cancel_request, parent, false);
        return new VH(view);
    }

    @Override
    public void onBindViewHolder(@NonNull VH holder, int position) {
        YeuCauHuyDangKy item = data.get(position);
        Context ctx = holder.itemView.getContext();

        holder.tvMaLop.setText(TextUtils.isEmpty(item.maLop) ? "--" : item.maLop);
        holder.tvHoTen.setText(TextUtils.isEmpty(item.hoTen) ? "--" : item.hoTen);
        holder.tvTrangThai.setText(statusLabel(item.trangThai));
        applyStatusStyle(holder.tvTrangThai, item.trangThai, ctx);

        holder.tvKhoaHoc.setText(item.tenKhoaHoc == null ? "--" : item.tenKhoaHoc);
        String lopInfo = "Khai giảng: " + FormatUtils.date(item.khaiGiang)
                + " • Lớp: " + FormatUtils.statusLabel(item.trangThaiLop);
        if (!TextUtils.isEmpty(item.beGiang)) {
            lopInfo += " • Kết thúc dự kiến: " + FormatUtils.date(item.beGiang);
        }
        holder.tvThongTinLop.setText(lopInfo);
        holder.tvHocPhi.setText("Học phí: " + FormatUtils.money(item.hocPhi)
                + " • Đã thu: " + FormatUtils.money(item.daDong));
        holder.tvLyDo.setText(TextUtils.isEmpty(item.lyDo) ? "--" : item.lyDo);
        holder.tvNgayTao.setText("Gửi lúc: " + FormatUtils.dateTime(item.ngayTao));

        if (TextUtils.isEmpty(item.ngayXuLy)) {
            holder.tvXuLy.setVisibility(View.GONE);
        } else {
            String xuLy = "Xử lý lúc: " + FormatUtils.dateTime(item.ngayXuLy);
            if (!TextUtils.isEmpty(item.nguoiXuLy)) xuLy += " • " + item.nguoiXuLy;
            holder.tvXuLy.setText(xuLy);
            holder.tvXuLy.setVisibility(View.VISIBLE);
        }

        if (TextUtils.isEmpty(item.phanHoi)) {
            holder.tvPhanHoi.setVisibility(View.GONE);
        } else {
            holder.tvPhanHoi.setText("Phản hồi: " + item.phanHoi);
            holder.tvPhanHoi.setVisibility(View.VISIBLE);
        }

        double hoanPhi = FormatUtils.parseDouble(item.hoanHocPhi);
        if (item.isApproved()) {
            holder.tvHoanPhi.setText(hoanPhi > 0
                    ? "Đã hoàn học phí: " + FormatUtils.money(hoanPhi) + " (đã xóa đăng ký)"
                    : "Chưa thu học phí nên không phát sinh hoàn tiền (đã xóa đăng ký)");
            holder.tvHoanPhi.setVisibility(View.VISIBLE);
        } else {
            holder.tvHoanPhi.setVisibility(View.GONE);
        }

        boolean pending = item.isPending();
        holder.actions.setVisibility(pending ? View.VISIBLE : View.GONE);
        if (pending) {
            holder.btnApprove.setOnClickListener(v -> listener.onApprove(item));
            holder.btnReject.setOnClickListener(v -> listener.onReject(item));
        }
    }

    private void applyStatusStyle(TextView view, String status, Context ctx) {
        int bgRes;
        int colorRes;
        if ("DaDuyet".equals(status)) {
            bgRes = R.drawable.bg_stat_green;
            colorRes = R.color.success;
        } else if ("TuChoi".equals(status)) {
            bgRes = R.drawable.bg_stat_purple;
            colorRes = R.color.stat_purple_text;
        } else {
            bgRes = R.drawable.bg_stat_amber;
            colorRes = R.color.warning;
        }
        view.setBackgroundResource(bgRes);
        view.setTextColor(ColorStateList.valueOf(ContextCompat.getColor(ctx, colorRes)));
    }

    private String statusLabel(String status) {
        if ("DaDuyet".equals(status)) return "Đã duyệt";
        if ("TuChoi".equals(status)) return "Từ chối";
        return "Chờ duyệt";
    }

    @Override
    public int getItemCount() {
        return data.size();
    }

    static class VH extends RecyclerView.ViewHolder {
        final TextView tvMaLop;
        final TextView tvHoTen;
        final TextView tvTrangThai;
        final TextView tvKhoaHoc;
        final TextView tvThongTinLop;
        final TextView tvHocPhi;
        final TextView tvLyDo;
        final TextView tvNgayTao;
        final TextView tvXuLy;
        final TextView tvPhanHoi;
        final TextView tvHoanPhi;
        final LinearLayout actions;
        final View btnApprove;
        final View btnReject;

        VH(@NonNull View itemView) {
            super(itemView);
            tvMaLop = itemView.findViewById(R.id.tvMaLop);
            tvHoTen = itemView.findViewById(R.id.tvHoTen);
            tvTrangThai = itemView.findViewById(R.id.tvTrangThai);
            tvKhoaHoc = itemView.findViewById(R.id.tvKhoaHoc);
            tvThongTinLop = itemView.findViewById(R.id.tvThongTinLop);
            tvHocPhi = itemView.findViewById(R.id.tvHocPhi);
            tvLyDo = itemView.findViewById(R.id.tvLyDo);
            tvNgayTao = itemView.findViewById(R.id.tvNgayTao);
            tvXuLy = itemView.findViewById(R.id.tvXuLy);
            tvPhanHoi = itemView.findViewById(R.id.tvPhanHoi);
            tvHoanPhi = itemView.findViewById(R.id.tvHoanPhi);
            actions = itemView.findViewById(R.id.actions);
            btnApprove = itemView.findViewById(R.id.btnApprove);
            btnReject = itemView.findViewById(R.id.btnReject);
        }
    }
}
