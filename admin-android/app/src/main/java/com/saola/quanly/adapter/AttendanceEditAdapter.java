package com.saola.quanly.adapter;

import android.content.Context;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.AdapterView;
import android.widget.ArrayAdapter;
import android.widget.Spinner;
import android.widget.TextView;

import androidx.annotation.NonNull;
import androidx.recyclerview.widget.RecyclerView;

import com.saola.quanly.R;
import com.saola.quanly.model.DiemDanhItem;
import com.saola.quanly.util.NameUtils;

import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

public class AttendanceEditAdapter extends RecyclerView.Adapter<AttendanceEditAdapter.VH> {
    public static final String[] STATUS_API = {"CoMat", "DiMuon", "VangCoPhep", "VangKhongPhep"};
    public static final String[] STATUS_LABEL = {
            "Chưa điểm danh", "Có mặt", "Đi muộn", "Vắng có phép", "Vắng không phép"
    };

    private final List<DiemDanhItem> data = new ArrayList<>();
    private boolean locked;

    public void setData(List<DiemDanhItem> items) {
        data.clear();
        if (items != null) data.addAll(items);
        Collections.sort(data, (a, b) -> NameUtils.compareVi(
                a == null ? "" : a.hoTen, b == null ? "" : b.hoTen));
        notifyDataSetChanged();
    }

    public void setLocked(boolean locked) {
        if (this.locked == locked) return;
        this.locked = locked;
        notifyDataSetChanged();
    }

    public boolean isLocked() {
        return locked;
    }

    public List<DiemDanhItem> getData() {
        return data;
    }

    public void setAllStatus(String status) {
        if (locked) return;
        for (DiemDanhItem item : data) {
            if (item.biKhoaHocPhi) continue;
            item.trangThai = status;
        }
        notifyDataSetChanged();
    }

    /** Số học viên đủ điều kiện điểm danh (không bị khóa học phí). */
    public int eligibleCount() {
        int count = 0;
        for (DiemDanhItem item : data) {
            if (!item.biKhoaHocPhi) count++;
        }
        return count;
    }

    @NonNull
    @Override
    public VH onCreateViewHolder(@NonNull ViewGroup parent, int viewType) {
        View view = LayoutInflater.from(parent.getContext())
                .inflate(R.layout.item_attendance_edit, parent, false);
        return new VH(view);
    }

    @Override
    public void onBindViewHolder(@NonNull VH holder, int position) {
        DiemDanhItem item = data.get(position);
        holder.tvTen.setText(item.hoTen);
        boolean khoaHocPhi = item.biKhoaHocPhi;
        boolean rowLocked = locked || khoaHocPhi;
        holder.tvKhoaHocPhi.setVisibility(khoaHocPhi ? View.VISIBLE : View.GONE);
        holder.tvTen.setTextColor(androidx.core.content.ContextCompat.getColor(
                holder.itemView.getContext(),
                khoaHocPhi ? R.color.danger : R.color.text_primary));

        Context context = holder.itemView.getContext();
        ArrayAdapter<String> adapter = new ArrayAdapter<>(context,
                android.R.layout.simple_spinner_item, STATUS_LABEL);
        adapter.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item);
        holder.spTrangThai.setAdapter(adapter);
        holder.spTrangThai.setOnItemSelectedListener(null);
        holder.spTrangThai.setSelection(indexOf(item.trangThai), false);
        holder.spTrangThai.setEnabled(!rowLocked);
        holder.spTrangThai.setAlpha(rowLocked ? 0.6f : 1f);
        holder.spTrangThai.setOnItemSelectedListener(new AdapterView.OnItemSelectedListener() {
            @Override
            public void onItemSelected(AdapterView<?> parent, View view, int pos, long id) {
                if (rowLocked) return;
                if (pos <= 0) {
                    item.trangThai = null;
                } else {
                    item.trangThai = STATUS_API[pos - 1];
                }
            }

            @Override
            public void onNothingSelected(AdapterView<?> parent) {
            }
        });
    }

    private int indexOf(String status) {
        if (status == null) return 0;
        for (int i = 0; i < STATUS_API.length; i++) {
            if (STATUS_API[i].equals(status)) return i + 1;
        }
        return 0;
    }

    @Override
    public int getItemCount() {
        return data.size();
    }

    static class VH extends RecyclerView.ViewHolder {
        final TextView tvTen;
        final TextView tvKhoaHocPhi;
        final Spinner spTrangThai;

        VH(@NonNull View itemView) {
            super(itemView);
            tvTen = itemView.findViewById(R.id.tvTen);
            tvKhoaHocPhi = itemView.findViewById(R.id.tvKhoaHocPhi);
            spTrangThai = itemView.findViewById(R.id.spTrangThai);
        }
    }
}
