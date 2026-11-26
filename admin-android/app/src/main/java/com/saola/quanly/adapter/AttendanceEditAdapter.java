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

import java.util.ArrayList;
import java.util.List;

public class AttendanceEditAdapter extends RecyclerView.Adapter<AttendanceEditAdapter.VH> {
    public static final String[] STATUS_API = {"CoMat", "DiMuon", "VangCoPhep", "VangKhongPhep"};
    public static final String[] STATUS_LABEL = {"Có mặt", "Đi muộn", "Vắng có phép", "Vắng không phép"};

    private final List<DiemDanhItem> data = new ArrayList<>();

    public void setData(List<DiemDanhItem> items) {
        data.clear();
        if (items != null) data.addAll(items);
        notifyDataSetChanged();
    }

    public List<DiemDanhItem> getData() {
        return data;
    }

    public void setAllStatus(String status) {
        for (DiemDanhItem item : data) {
            item.trangThai = status;
        }
        notifyDataSetChanged();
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

        Context context = holder.itemView.getContext();
        ArrayAdapter<String> adapter = new ArrayAdapter<>(context,
                android.R.layout.simple_spinner_item, STATUS_LABEL);
        adapter.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item);
        holder.spTrangThai.setAdapter(adapter);
        holder.spTrangThai.setOnItemSelectedListener(null);
        holder.spTrangThai.setSelection(indexOf(item.trangThai));
        holder.spTrangThai.setOnItemSelectedListener(new AdapterView.OnItemSelectedListener() {
            @Override
            public void onItemSelected(AdapterView<?> parent, View view, int pos, long id) {
                item.trangThai = STATUS_API[pos];
            }

            @Override
            public void onNothingSelected(AdapterView<?> parent) {
            }
        });
    }

    private int indexOf(String status) {
        for (int i = 0; i < STATUS_API.length; i++) {
            if (STATUS_API[i].equals(status)) return i;
        }
        return 0;
    }

    @Override
    public int getItemCount() {
        return data.size();
    }

    static class VH extends RecyclerView.ViewHolder {
        final TextView tvTen;
        final Spinner spTrangThai;

        VH(@NonNull View itemView) {
            super(itemView);
            tvTen = itemView.findViewById(R.id.tvTen);
            spTrangThai = itemView.findViewById(R.id.spTrangThai);
        }
    }
}
