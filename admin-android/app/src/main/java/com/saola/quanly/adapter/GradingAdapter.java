package com.saola.quanly.adapter;

import android.content.Context;
import android.content.res.ColorStateList;
import android.text.TextUtils;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.TextView;

import androidx.annotation.NonNull;
import androidx.core.content.ContextCompat;
import androidx.recyclerview.widget.RecyclerView;

import com.google.android.material.button.MaterialButton;
import com.saola.quanly.R;
import com.saola.quanly.model.AssignmentSubmission;
import com.saola.quanly.util.FormatUtils;

import java.util.ArrayList;
import java.util.List;

/** Danh sách học viên của lớp kèm trạng thái bài nộp để chấm điểm bài tập. */
public class GradingAdapter extends RecyclerView.Adapter<GradingAdapter.VH> {
    public interface Listener {
        void onGrade(AssignmentSubmission item);
    }

    private final List<AssignmentSubmission> data = new ArrayList<>();
    private final Listener listener;
    private double diemToiDa = 10;

    public GradingAdapter(Listener listener) {
        this.listener = listener;
    }

    public void setDiemToiDa(double value) {
        diemToiDa = value > 0 ? value : 10;
    }

    public void setData(List<AssignmentSubmission> items) {
        data.clear();
        if (items != null) data.addAll(items);
        notifyDataSetChanged();
    }

    @NonNull
    @Override
    public VH onCreateViewHolder(@NonNull ViewGroup parent, int viewType) {
        View view = LayoutInflater.from(parent.getContext())
                .inflate(R.layout.item_grading, parent, false);
        return new VH(view);
    }

    @Override
    public void onBindViewHolder(@NonNull VH holder, int position) {
        AssignmentSubmission item = data.get(position);
        Context ctx = holder.itemView.getContext();
        holder.tvHoTen.setText(TextUtils.isEmpty(item.hoTen) ? "--" : item.hoTen);

        boolean submitted = item.daNop();
        boolean graded = item.daCham();
        if (graded) {
            holder.tvTrangThai.setText("Đã chấm");
            applyBadge(holder.tvTrangThai, R.drawable.bg_stat_green, R.color.success, ctx);
        } else if (submitted) {
            holder.tvTrangThai.setText("Đã nộp");
            applyBadge(holder.tvTrangThai, R.drawable.bg_stat_blue, R.color.primary_dark, ctx);
        } else {
            holder.tvTrangThai.setText("Chưa nộp");
            applyBadge(holder.tvTrangThai, R.drawable.bg_stat_amber, R.color.warning, ctx);
        }

        if (!submitted) {
            holder.tvMeta.setText("Học viên chưa nộp bài");
            holder.tvNoiDung.setVisibility(View.GONE);
            holder.btnGrade.setVisibility(View.GONE);
            return;
        }

        StringBuilder meta = new StringBuilder("Nộp lúc: ")
                .append(FormatUtils.dateTime(item.ngayNop));
        if (item.diem != null) {
            meta.append(" • Điểm: ").append(FormatUtils.heSo(FormatUtils.parseDouble(item.diem)))
                    .append("/").append(FormatUtils.heSo(diemToiDa));
        }
        if (!TextUtils.isEmpty(item.nhanXet)) {
            meta.append("\nNhận xét: ").append(item.nhanXet);
        }
        holder.tvMeta.setText(meta.toString());

        if (TextUtils.isEmpty(item.noiDung)) {
            holder.tvNoiDung.setText("(Bài làm không có nội dung)");
        } else {
            holder.tvNoiDung.setText(item.noiDung);
        }
        holder.tvNoiDung.setVisibility(View.VISIBLE);
        holder.btnGrade.setVisibility(View.VISIBLE);
        holder.btnGrade.setText(graded ? "Sửa điểm" : "Chấm điểm");
        holder.btnGrade.setOnClickListener(v -> {
            if (listener != null) listener.onGrade(item);
        });
    }

    private void applyBadge(TextView view, int bgRes, int colorRes, Context ctx) {
        view.setBackgroundResource(bgRes);
        view.setTextColor(ColorStateList.valueOf(ContextCompat.getColor(ctx, colorRes)));
    }

    @Override
    public int getItemCount() {
        return data.size();
    }

    static class VH extends RecyclerView.ViewHolder {
        final TextView tvHoTen;
        final TextView tvTrangThai;
        final TextView tvMeta;
        final TextView tvNoiDung;
        final MaterialButton btnGrade;

        VH(@NonNull View itemView) {
            super(itemView);
            tvHoTen = itemView.findViewById(R.id.tvHoTen);
            tvTrangThai = itemView.findViewById(R.id.tvTrangThai);
            tvMeta = itemView.findViewById(R.id.tvMeta);
            tvNoiDung = itemView.findViewById(R.id.tvNoiDung);
            btnGrade = itemView.findViewById(R.id.btnGrade);
        }
    }
}
