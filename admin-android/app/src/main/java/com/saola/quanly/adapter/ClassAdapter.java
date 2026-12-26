package com.saola.quanly.adapter;

import android.graphics.drawable.GradientDrawable;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.ImageView;
import android.widget.TextView;

import androidx.annotation.NonNull;
import androidx.recyclerview.widget.RecyclerView;

import com.saola.quanly.R;
import com.saola.quanly.model.LopHoc;
import com.saola.quanly.util.FormatUtils;
import com.saola.quanly.util.NameUtils;
import com.saola.quanly.util.SubjectUtils;

import java.util.ArrayList;
import java.util.Collections;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * Danh sách lớp học trong Admin: gom theo khối ngôn ngữ (Tiếng Anh, Trung, Nhật, Hàn, Pháp, Tin học),
 * mặc định thu gọn; chạm vào tiêu đề khối để mở/thu danh sách lớp.
 * Khi tìm kiếm, các khối có kết quả tự mở và chỉ hiện lớp khớp.
 */
public class ClassAdapter extends RecyclerView.Adapter<RecyclerView.ViewHolder> {
    public interface OnItemClick {
        void onClick(LopHoc item);
    }

    private static final int TYPE_HEADER = 0;
    private static final int TYPE_CLASS = 1;

    private final List<LopHoc> all = new ArrayList<>();
    private final List<Row> rows = new ArrayList<>();
    private final Set<String> expandedSubjects = new HashSet<>();
    private final Set<String> collapsedInSearch = new HashSet<>();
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
        String nextQuery = NameUtils.searchKey(text);
        if (!nextQuery.equals(query)) collapsedInSearch.clear();
        query = nextQuery;
        applyFilter();
    }

    private void applyFilter() {
        rows.clear();
        Map<String, List<LopHoc>> groups = new LinkedHashMap<>();
        for (String subject : SubjectUtils.ORDER) {
            groups.put(subject, new ArrayList<>());
        }
        for (LopHoc item : all) {
            if (item == null) continue;
            String subject = SubjectUtils.subjectOf(item);
            if (!query.isEmpty()) {
                String haystack = NameUtils.searchKey(
                        safe(item.maLop) + " " + safe(item.tenKhoaHoc) + " "
                                + safe(item.tenGiaoVien) + " " + safe(item.tenPhong) + " "
                                + safe(item.tenMon) + " " + subject);
                if (!haystack.contains(query)) continue;
            }
            List<LopHoc> bucket = groups.get(subject);
            if (bucket == null) {
                bucket = new ArrayList<>();
                groups.put(subject, bucket);
            }
            bucket.add(item);
        }

        boolean searching = !query.isEmpty();
        for (Map.Entry<String, List<LopHoc>> entry : groups.entrySet()) {
            List<LopHoc> classes = entry.getValue();
            if (classes == null || classes.isEmpty()) continue;
            Collections.sort(classes, (a, b) -> {
                int byCode = NameUtils.compareVi(a.maLop == null ? "" : a.maLop,
                        b.maLop == null ? "" : b.maLop);
                if (byCode != 0) return byCode;
                return NameUtils.compareVi(a.tenKhoaHoc == null ? "" : a.tenKhoaHoc,
                        b.tenKhoaHoc == null ? "" : b.tenKhoaHoc);
            });
            String subject = entry.getKey();
            boolean expanded = searching
                    ? !collapsedInSearch.contains(subject)
                    : expandedSubjects.contains(subject);
            rows.add(Row.header(subject, classes.size(), expanded));
            if (expanded) {
                for (LopHoc lop : classes) {
                    rows.add(Row.classItem(lop));
                }
            }
        }
        notifyDataSetChanged();
    }

    private void toggle(String subject) {
        if (query.isEmpty()) {
            if (!expandedSubjects.add(subject)) expandedSubjects.remove(subject);
        } else {
            if (!collapsedInSearch.add(subject)) collapsedInSearch.remove(subject);
        }
        applyFilter();
    }

    private String safe(String value) {
        return value == null ? "" : value;
    }

    @Override
    public int getItemViewType(int position) {
        return rows.get(position).type;
    }

    @NonNull
    @Override
    public RecyclerView.ViewHolder onCreateViewHolder(@NonNull ViewGroup parent, int viewType) {
        LayoutInflater inflater = LayoutInflater.from(parent.getContext());
        if (viewType == TYPE_HEADER) {
            View view = inflater.inflate(R.layout.item_class_group, parent, false);
            return new HeaderVH(view);
        }
        View view = inflater.inflate(R.layout.item_class, parent, false);
        return new ClassVH(view);
    }

    @Override
    public void onBindViewHolder(@NonNull RecyclerView.ViewHolder holder, int position) {
        Row row = rows.get(position);
        if (holder instanceof HeaderVH) {
            HeaderVH header = (HeaderVH) holder;
            String subject = row.subject == null ? SubjectUtils.KHAC : row.subject;
            header.tvLanguage.setText(subject);
            header.tvCount.setText(row.count + " lớp");
            header.tvLanguage.setTextColor(SubjectUtils.color(holder.itemView.getContext(), subject));
            GradientDrawable dot = new GradientDrawable();
            dot.setShape(GradientDrawable.OVAL);
            dot.setColor(SubjectUtils.color(holder.itemView.getContext(), subject));
            header.viewDot.setBackground(dot);
            header.ivChevron.setRotation(row.expanded ? 0f : -90f);
            header.itemView.setOnClickListener(v -> toggle(subject));
            return;
        }
        ClassVH classHolder = (ClassVH) holder;
        LopHoc item = row.lop;
        if (item == null) return;
        classHolder.tvMaLop.setText(item.maLop);
        classHolder.tvKhoaHoc.setText(item.tenKhoaHoc);
        classHolder.tvGiaoVien.setText("GV: " + (item.tenGiaoVien == null ? "--" : item.tenGiaoVien));
        classHolder.tvPhong.setText("Phòng: " + (item.tenPhong == null ? "--" : item.tenPhong));
        classHolder.tvLich.setText(formatSchedule(item.lich));
        classHolder.tvSiSo.setText(item.soHocVien + "/" + item.siSoToiDa + " học viên");
        classHolder.tvTrangThai.setText(FormatUtils.statusLabel(item.trangThai));

        GradientDrawable bg = new GradientDrawable();
        bg.setCornerRadius(20 * holder.itemView.getResources().getDisplayMetrics().density);
        bg.setColor(FormatUtils.statusBackground(holder.itemView.getContext(), item.trangThai));
        classHolder.tvTrangThai.setBackground(bg);
        classHolder.tvTrangThai.setTextColor(FormatUtils.statusColor(holder.itemView.getContext(), item.trangThai));

        classHolder.itemView.setOnClickListener(v -> {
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
        return rows.size();
    }

    private static class Row {
        final int type;
        final String subject;
        final int count;
        final boolean expanded;
        final LopHoc lop;

        private Row(int type, String subject, int count, boolean expanded, LopHoc lop) {
            this.type = type;
            this.subject = subject;
            this.count = count;
            this.expanded = expanded;
            this.lop = lop;
        }

        static Row header(String subject, int count, boolean expanded) {
            return new Row(TYPE_HEADER, subject, count, expanded, null);
        }

        static Row classItem(LopHoc lop) {
            return new Row(TYPE_CLASS, null, 0, false, lop);
        }
    }

    static class HeaderVH extends RecyclerView.ViewHolder {
        final View viewDot;
        final TextView tvLanguage;
        final TextView tvCount;
        final ImageView ivChevron;

        HeaderVH(@NonNull View itemView) {
            super(itemView);
            viewDot = itemView.findViewById(R.id.viewDot);
            tvLanguage = itemView.findViewById(R.id.tvLanguage);
            tvCount = itemView.findViewById(R.id.tvCount);
            ivChevron = itemView.findViewById(R.id.ivChevron);
        }
    }

    static class ClassVH extends RecyclerView.ViewHolder {
        final TextView tvMaLop;
        final TextView tvKhoaHoc;
        final TextView tvGiaoVien;
        final TextView tvPhong;
        final TextView tvLich;
        final TextView tvSiSo;
        final TextView tvTrangThai;

        ClassVH(@NonNull View itemView) {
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
