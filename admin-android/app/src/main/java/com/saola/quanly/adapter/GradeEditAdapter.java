package com.saola.quanly.adapter;

import android.text.Editable;
import android.text.TextWatcher;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.TextView;

import androidx.annotation.NonNull;
import androidx.recyclerview.widget.RecyclerView;

import com.google.android.material.textfield.TextInputEditText;
import com.saola.quanly.R;
import com.saola.quanly.model.DiemRow;

import java.util.ArrayList;
import java.util.List;

public class GradeEditAdapter extends RecyclerView.Adapter<GradeEditAdapter.VH> {
    private final List<DiemRow> data = new ArrayList<>();

    public void setData(List<DiemRow> items) {
        data.clear();
        if (items != null) data.addAll(items);
        notifyDataSetChanged();
    }

    public List<DiemRow> getData() {
        return data;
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
        DiemRow item = data.get(position);
        holder.tvTen.setText(item.hoTen);

        if (holder.watcher != null) {
            holder.edtDiem.removeTextChangedListener(holder.watcher);
        }
        String initial = item.input != null ? item.input
                : (item.diemSo == null ? "" : item.diemSo);
        holder.edtDiem.setText(initial);
        holder.edtDiem.setSelection(holder.edtDiem.getText() == null ? 0 : holder.edtDiem.getText().length());

        holder.watcher = new TextWatcher() {
            @Override
            public void beforeTextChanged(CharSequence s, int start, int count, int after) {
            }

            @Override
            public void onTextChanged(CharSequence s, int start, int before, int count) {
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
        return data.size();
    }

    static class VH extends RecyclerView.ViewHolder {
        final TextView tvTen;
        final TextInputEditText edtDiem;
        TextWatcher watcher;

        VH(@NonNull View itemView) {
            super(itemView);
            tvTen = itemView.findViewById(R.id.tvTen);
            edtDiem = itemView.findViewById(R.id.edtDiem);
        }
    }
}
