package com.saola.quanly.adapter;

import android.text.Editable;
import android.text.InputFilter;
import android.text.Spanned;
import android.text.TextUtils;
import android.text.TextWatcher;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.TextView;

import androidx.annotation.NonNull;
import androidx.recyclerview.widget.RecyclerView;

import com.google.android.material.textfield.TextInputEditText;
import com.google.android.material.textfield.TextInputLayout;
import com.saola.quanly.R;
import com.saola.quanly.model.DiemRow;
import com.saola.quanly.util.NameUtils;

import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

/**
 * Danh sách học viên nhập điểm: sắp theo tên (alphabetic tiếng Việt) và lọc theo tên.
 * `all` giữ toàn bộ học viên (kể cả đang bị ẩn bởi bộ lọc) để lưu điểm không bị sót;
 * `items` chỉ chứa các dòng đang hiển thị.
 */
public class GradeEditAdapter extends RecyclerView.Adapter<GradeEditAdapter.VH> {
    private final List<DiemRow> all = new ArrayList<>();
    private final List<DiemRow> items = new ArrayList<>();
    private String query = "";

    public void setData(List<DiemRow> rows) {
        all.clear();
        if (rows != null) all.addAll(rows);
        Collections.sort(all, (a, b) -> NameUtils.compareVi(a == null ? "" : a.hoTen,
                b == null ? "" : b.hoTen));
        applyFilter();
    }

    public void filter(String text) {
        query = NameUtils.searchKey(text);
        applyFilter();
    }

    private void applyFilter() {
        items.clear();
        for (DiemRow row : all) {
            if (query.isEmpty() || NameUtils.searchKey(row.hoTen).contains(query)) {
                items.add(row);
            }
        }
        notifyDataSetChanged();
    }

    /** Toàn bộ học viên (kể cả dòng tạm ẩn khi đang lọc) — dùng khi lưu/công bố điểm. */
    public List<DiemRow> getData() {
        return all;
    }

    public int getVisibleCount() {
        return items.size();
    }

    public int getTotalCount() {
        return all.size();
    }

    @NonNull
    @Override
    public VH onCreateViewHolder(@NonNull ViewGroup parent, int viewType) {
        View view = LayoutInflater.from(parent.getContext())
                .inflate(R.layout.item_grade_edit, parent, false);
        return new VH(view);
    }

    @Override
    public void onBindViewHolder(@NonNull VH holder, int position) {
        DiemRow item = items.get(position);
        holder.tvTen.setText(item.biKhoaHocPhi
                ? item.hoTen + " (chưa hoàn tất học phí)"
                : item.hoTen);

        if (holder.watcher != null) {
            holder.edtDiem.removeTextChangedListener(holder.watcher);
        }
        String initial = item.input != null ? item.input
                : (item.diemSo == null ? "" : item.diemSo);
        holder.edtDiem.setText(initial);
        holder.edtDiem.setSelection(holder.edtDiem.getText() == null ? 0 : holder.edtDiem.getText().length());

        boolean chuaNhap = item.diemSo == null || TextUtils.isEmpty(item.diemSo.trim());
        if (item.biKhoaHocPhi) {
            holder.tilDiem.setHint("Chưa ĐK");
        } else if (item.chiDoc) {
            holder.tilDiem.setHint(chuaNhap ? "Chưa nhập" : "Đã công bố");
        } else {
            holder.tilDiem.setHint(chuaNhap ? "Chưa nhập" : "Điểm");
        }
        holder.edtDiem.setEnabled(!item.chiDoc);
        holder.edtDiem.setFocusable(!item.chiDoc);
        holder.edtDiem.setAlpha(item.chiDoc ? 0.65f : 1f);

        holder.watcher = new TextWatcher() {
            @Override
            public void beforeTextChanged(CharSequence s, int start, int count, int after) {
            }

            @Override
            public void onTextChanged(CharSequence s, int start, int before, int count) {
                if (item.chiDoc) return;
                item.input = s == null ? "" : s.toString().trim();
            }

            @Override
            public void afterTextChanged(Editable s) {
            }
        };
        holder.edtDiem.addTextChangedListener(holder.watcher);
    }

    @Override
    public int getItemCount() {
        return items.size();
    }

    static class VH extends RecyclerView.ViewHolder {
        final TextView tvTen;
        final TextInputLayout tilDiem;
        final TextInputEditText edtDiem;
        TextWatcher watcher;

        VH(@NonNull View itemView) {
            super(itemView);
            tvTen = itemView.findViewById(R.id.tvTen);
            tilDiem = itemView.findViewById(R.id.tilDiem);
            edtDiem = itemView.findViewById(R.id.edtDiem);
            edtDiem.setFilters(new InputFilter[]{new ScoreFilter()});
        }
    }

    /** Chi cho phep nhap so tu 0 den 10, toi da 2 chu so thap phan. */
    static class ScoreFilter implements InputFilter {
        @Override
        public CharSequence filter(CharSequence source, int start, int end,
                                   Spanned dest, int dstart, int dend) {
            String candidate = dest.subSequence(0, dstart).toString()
                    + source.subSequence(start, end).toString()
                    + dest.subSequence(dend, dest.length()).toString();
            if (candidate.isEmpty()) return null;
            if (candidate.length() > 5) return "";
            if (!candidate.matches("\\d{0,2}([.,]\\d{0,2})?")) return "";
            try {
                double value = Double.parseDouble(candidate.replace(',', '.'));
                if (!Double.isFinite(value) || value < 0 || value > 10) return "";
            } catch (NumberFormatException e) {
                return "";
            }
            return null;
        }
    }
}
