package com.saola.quanly.adapter;

import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.TextView;

import androidx.annotation.NonNull;
import androidx.recyclerview.widget.RecyclerView;

import com.saola.quanly.R;

import java.util.ArrayList;
import java.util.List;

/** Adapter dùng chung cho các danh sách quản trị nội dung (thông báo, hỗ trợ, tài liệu, bài tập, tin tức). */
public class ContentAdapter<T> extends RecyclerView.Adapter<ContentAdapter.VH> {
    public interface Binder<T> {
        void bind(VH holder, T item);
    }

    public interface Listener<T> {
        void onClick(T item);

        void onLongClick(T item);
    }

    private final List<T> data = new ArrayList<>();
    private final Binder<T> binder;
    private final Listener<T> listener;

    public ContentAdapter(Binder<T> binder, Listener<T> listener) {
        this.binder = binder;
        this.listener = listener;
    }

    public void setData(List<T> items) {
        data.clear();
        if (items != null) data.addAll(items);
        notifyDataSetChanged();
    }

    public List<T> getData() {
        return new ArrayList<>(data);
    }

    public T getItem(int position) {
        return data.get(position);
    }

    @NonNull
    @Override
    public VH onCreateViewHolder(@NonNull ViewGroup parent, int viewType) {
        View view = LayoutInflater.from(parent.getContext()).inflate(R.layout.item_content, parent, false);
        return new VH(view);
    }

    @Override
    public void onBindViewHolder(@NonNull VH holder, int position) {
        T item = data.get(position);
        binder.bind(holder, item);
        holder.itemView.setOnClickListener(v -> {
            if (listener != null) listener.onClick(item);
        });
        holder.itemView.setOnLongClickListener(v -> {
            if (listener != null) {
                listener.onLongClick(item);
                return true;
            }
            return false;
        });
    }

    @Override
    public int getItemCount() {
        return data.size();
    }

    public static class VH extends RecyclerView.ViewHolder {
        public final TextView tvTitle;
        public final TextView tvBadge;
        public final TextView tvSubtitle;
        public final TextView tvMeta;
        public final TextView tvBody;

        VH(@NonNull View itemView) {
            super(itemView);
            tvTitle = itemView.findViewById(R.id.tvTitle);
            tvBadge = itemView.findViewById(R.id.tvBadge);
            tvSubtitle = itemView.findViewById(R.id.tvSubtitle);
            tvMeta = itemView.findViewById(R.id.tvMeta);
            tvBody = itemView.findViewById(R.id.tvBody);
        }
    }
}
