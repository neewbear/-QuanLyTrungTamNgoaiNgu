package com.saola.quanly.ui;

import android.content.Intent;
import android.os.Bundle;
import android.text.TextUtils;
import android.util.Log;
import android.view.LayoutInflater;
import android.view.View;
import android.widget.ArrayAdapter;
import android.widget.ProgressBar;
import android.widget.TextView;
import android.widget.Toast;

import androidx.appcompat.app.AlertDialog;
import androidx.appcompat.app.AppCompatActivity;
import androidx.recyclerview.widget.LinearLayoutManager;
import androidx.recyclerview.widget.RecyclerView;
import androidx.swiperefreshlayout.widget.SwipeRefreshLayout;

import com.google.android.material.appbar.MaterialToolbar;
import com.google.android.material.chip.ChipGroup;
import com.google.android.material.floatingactionbutton.ExtendedFloatingActionButton;
import com.google.android.material.textfield.MaterialAutoCompleteTextView;
import com.google.android.material.textfield.TextInputEditText;
import com.google.android.material.textfield.TextInputLayout;
import com.saola.quanly.R;
import com.saola.quanly.adapter.DebtAdapter;
import com.saola.quanly.api.ApiClient;
import com.saola.quanly.api.ApiUtils;
import com.saola.quanly.model.CongNo;
import com.saola.quanly.model.PaymentHistory;
import com.saola.quanly.model.User;
import com.saola.quanly.util.FormatUtils;
import com.saola.quanly.util.SessionManager;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import retrofit2.Call;
import retrofit2.Callback;
import retrofit2.Response;

public class TuitionActivity extends AppCompatActivity {
    private static final String TAG = "NhomSaLa";

    private SessionManager session;
    private DebtAdapter adapter;
    private SwipeRefreshLayout swipeRefresh;
    private ProgressBar progressBar;
    private TextView tvEmpty, tvSubtitle;
    private final List<CongNo> allDebts = new ArrayList<>();
    private int filterMode = 0; // 0 = tất cả, 1 = quá hạn, 2 = chưa quá hạn

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        session = new SessionManager(this);
        if (!session.isLoggedIn()) {
            goLogin();
            return;
        }
        User user = session.getUser();
        if (user == null || !"ADMIN".equals(user.vaiTro)) {
            Toast.makeText(this, "Chỉ ADMIN được quản lý học phí", Toast.LENGTH_LONG).show();
            finish();
            return;
        }

        setContentView(R.layout.activity_tuition);
        Log.d(TAG, "Mở màn hình học phí và công nợ");

        MaterialToolbar toolbar = findViewById(R.id.toolbar);
        toolbar.setTitle("Học phí & công nợ");
        toolbar.setNavigationOnClickListener(v -> finish());
        tvSubtitle = findViewById(R.id.tvSubtitle);
        tvSubtitle.setText("Chạm vào một dòng để thu học phí • Thu một phần hoặc đủ 100%");

        swipeRefresh = findViewById(R.id.swipeRefresh);
        RecyclerView recyclerView = findViewById(R.id.recyclerView);
        progressBar = findViewById(R.id.progressBar);
        tvEmpty = findViewById(R.id.tvEmpty);
        ExtendedFloatingActionButton fabAdd = findViewById(R.id.fabAdd);
        fabAdd.setVisibility(View.GONE);

        ChipGroup chipGroup = findViewById(R.id.chipGroup);
        chipGroup.setOnCheckedStateChangeListener((group, checkedIds) -> {
            if (checkedIds == null || checkedIds.isEmpty()) return;
            int id = checkedIds.get(0);
            if (id == R.id.chipOverdue) {
                filterMode = 1;
            } else if (id == R.id.chipNotOverdue) {
                filterMode = 2;
            } else {
                filterMode = 0;
            }
            applyFilter();
        });

        adapter = new DebtAdapter(new DebtAdapter.Listener() {
            @Override
            public void onClick(CongNo item) {
                showPaymentDialog(item);
            }

            @Override
            public void onLongClick(CongNo item) {
                showPaymentDialog(item);
            }
        });
        recyclerView.setLayoutManager(new LinearLayoutManager(this));
        recyclerView.setAdapter(adapter);
        swipeRefresh.setOnRefreshListener(this::loadDebts);
        loadDebts();
    }

    private void loadDebts() {
        progressBar.setVisibility(View.VISIBLE);
        tvEmpty.setVisibility(View.GONE);
        ApiClient.getService().getDebts(null).enqueue(new Callback<List<CongNo>>() {
            @Override
            public void onResponse(Call<List<CongNo>> call, Response<List<CongNo>> response) {
                progressBar.setVisibility(View.GONE);
                swipeRefresh.setRefreshing(false);
                if (response.isSuccessful() && response.body() != null) {
                    allDebts.clear();
                    allDebts.addAll(response.body());
                    applyFilter();
                    Log.d(TAG, "Tải " + response.body().size() + " khoản công nợ");
                } else if (response.code() == 401) {
                    session.logout();
                    goLogin();
                } else {
                    showError(ApiUtils.errorMessage(response));
                }
            }

            @Override
            public void onFailure(Call<List<CongNo>> call, Throwable t) {
                progressBar.setVisibility(View.GONE);
                swipeRefresh.setRefreshing(false);
                showError(ApiUtils.networkMessage(t));
            }
        });
    }

    /** Lọc danh sách công nợ theo chip Tất cả / Quá hạn / Chưa quá hạn. */
    private void applyFilter() {
        List<CongNo> filtered = new ArrayList<>();
        for (CongNo item : allDebts) {
            if (filterMode == 1 && !item.quaHan) continue;
            if (filterMode == 2 && item.quaHan) continue;
            filtered.add(item);
        }
        adapter.setData(filtered);
        double total = 0;
        int lockedCount = 0;
        for (CongNo item : filtered) {
            total += FormatUtils.parseDouble(item.conNo);
            if (item.biKhoaHocPhi) lockedCount++;
        }
        String scope = filterMode == 1
                ? " khoản quá hạn"
                : filterMode == 2 ? " khoản chưa quá hạn" : " khoản nợ";
        tvSubtitle.setText(filtered.size() + scope + " • Tổng còn nợ "
                + FormatUtils.money(total) + " • Chạm để thu tiền"
                + (lockedCount > 0 ? " • " + lockedCount + " chưa đủ điều kiện học" : ""));
        if (allDebts.isEmpty()) {
            tvEmpty.setText("Không còn khoản nợ nào");
        } else if (filterMode == 1) {
            tvEmpty.setText("Không có khoản nợ quá hạn");
        } else if (filterMode == 2) {
            tvEmpty.setText("Không có khoản nợ chưa quá hạn");
        } else {
            tvEmpty.setText("Không còn khoản nợ nào");
        }
        tvEmpty.setVisibility(filtered.isEmpty() ? View.VISIBLE : View.GONE);
    }

    private void showError(String message) {
        tvSubtitle.setText("Lỗi tải dữ liệu");
        tvEmpty.setText("Lỗi tải dữ liệu\n" + message);
        tvEmpty.setVisibility(View.VISIBLE);
        Toast.makeText(this, message, Toast.LENGTH_LONG).show();
    }

    private void showPaymentDialog(CongNo item) {
        View view = LayoutInflater.from(this).inflate(R.layout.dialog_payment, null, false);
        TextView tvInfo = view.findViewById(R.id.tvInfo);
        TextView tvHistory = view.findViewById(R.id.tvHistory);
        TextInputLayout tilSoTien = view.findViewById(R.id.tilSoTien);
        TextInputEditText edtSoTien = view.findViewById(R.id.edtSoTien);
        MaterialAutoCompleteTextView actHinhThuc = view.findViewById(R.id.actHinhThuc);

        StringBuilder info = new StringBuilder();
        info.append(item.hoTen).append("\n")
                .append(item.maLop).append(" • ").append(item.tenKhoaHoc).append("\n")
                .append("Học phí: ").append(FormatUtils.money(item.hocPhi))
                .append(" • Đã thu: ").append(FormatUtils.money(item.daDong)).append("\n")
                .append("Còn nợ: ").append(FormatUtils.money(item.conNo)).append("\n")
                .append("Hạn thanh toán (khai giảng): ").append(FormatUtils.date(item.hanThanhToan))
                .append(item.biKhoaHocPhi ? " • CHƯA ĐỦ ĐIỀU KIỆN HỌC" : (item.quaHan ? " • QUÁ HẠN" : ""));
        if (item.biKhoaHocPhi) {
            info.append("\nLớp đã bắt đầu nhưng học phí chưa đủ: học viên chưa được điểm danh, nhập điểm, "
                    + "xem tài liệu và nộp bài tập cho tới khi hoàn tất học phí.");
        }
        tvInfo.setText(info.toString());
        String[] labels = {"Tiền mặt", "Chuyển khoản", "Thẻ"};
        String[] values = {"TIEN_MAT", "CHUYEN_KHOAN", "THE"};
        actHinhThuc.setAdapter(new ArrayAdapter<>(this,
                android.R.layout.simple_dropdown_item_1line, labels));
        actHinhThuc.setText(labels[0], false);
        edtSoTien.setText(FormatUtils.plainMoney(item.conNo));
        final int[] method = {0};
        final boolean[] submitting = {false};
        actHinhThuc.setOnItemClickListener((parent, v, position, id) -> method[0] = position);

        loadPaymentHistory(tvHistory, item.hocVienId);

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Thu học phí")
                .setView(view)
                .setPositiveButton("Thu tiền", null)
                .setNegativeButton("Hủy", null)
                .create();

        dialog.setOnShowListener(d -> dialog.getButton(AlertDialog.BUTTON_POSITIVE)
                .setOnClickListener(v -> {
                    if (submitting[0]) return;
                    tilSoTien.setError(null);
                    String raw = edtSoTien.getText() == null ? "" : edtSoTien.getText().toString().trim();
                    if (raw.isEmpty()) {
                        tilSoTien.setError("Nhập số tiền thu");
                        return;
                    }
                    double amount = FormatUtils.parseMoney(raw);
                    if (!Double.isFinite(amount) || amount <= 0) {
                        tilSoTien.setError("Số tiền không hợp lệ");
                        return;
                    }
                    double conNo = FormatUtils.parseDouble(item.conNo);
                    if (amount > conNo + 0.001) {
                        tilSoTien.setError("Số tiền vượt quá công nợ còn lại (" + FormatUtils.money(conNo) + ")");
                        return;
                    }
                    amount = Math.round(amount * 100) / 100.0;
                    final double finalAmount = amount;
                    submitting[0] = true;
                    dialog.getButton(AlertDialog.BUTTON_POSITIVE).setEnabled(false);
                    Map<String, Object> body = new HashMap<>();
                    body.put("ghi_danh_id", item.ghiDanhId);
                    body.put("so_tien", finalAmount);
                    body.put("hinh_thuc", values[method[0]]);

                    ApiClient.getService().createReceipt(body).enqueue(new Callback<Object>() {
                        @Override
                        public void onResponse(Call<Object> call, Response<Object> response) {
                            submitting[0] = false;
                            dialog.getButton(AlertDialog.BUTTON_POSITIVE).setEnabled(true);
                            if (response.isSuccessful()) {
                                dialog.dismiss();
                                boolean daDu = finalAmount >= conNo - 0.001;
                                String msg = "Đã thu " + FormatUtils.money(finalAmount) + " của " + item.hoTen;
                                if (daDu) {
                                    msg += item.biKhoaHocPhi
                                            ? " • Đã hoàn tất học phí — học viên được mở khóa học"
                                            : " • Đã hoàn tất học phí";
                                } else {
                                    msg += " • Còn nợ " + FormatUtils.money(conNo - finalAmount);
                                }
                                Toast.makeText(TuitionActivity.this, msg, Toast.LENGTH_LONG).show();
                                Log.d(TAG, "Tạo phiếu thu cho ghi danh " + item.ghiDanhId);
                                loadDebts();
                            } else {
                                Toast.makeText(TuitionActivity.this,
                                        ApiUtils.errorMessage(response), Toast.LENGTH_LONG).show();
                            }
                        }

                        @Override
                        public void onFailure(Call<Object> call, Throwable t) {
                            submitting[0] = false;
                            dialog.getButton(AlertDialog.BUTTON_POSITIVE).setEnabled(true);
                            Toast.makeText(TuitionActivity.this,
                                    ApiUtils.networkMessage(t), Toast.LENGTH_LONG).show();
                        }
                    });
                }));
        dialog.show();
    }

    private void loadPaymentHistory(TextView tvHistory, int hocVienId) {
        tvHistory.setText("Lịch sử đóng tiền: đang tải...");
        ApiClient.getService().getStudentPayments(hocVienId).enqueue(new Callback<List<PaymentHistory>>() {
            @Override
            public void onResponse(Call<List<PaymentHistory>> call, Response<List<PaymentHistory>> response) {
                if (isFinishing() || isDestroyed()) return;
                if (response.isSuccessful() && response.body() != null) {
                    tvHistory.setText(buildHistoryText(response.body()));
                } else {
                    tvHistory.setText("Lịch sử đóng tiền: không tải được ("
                            + ApiUtils.errorMessage(response) + ")");
                }
            }

            @Override
            public void onFailure(Call<List<PaymentHistory>> call, Throwable t) {
                if (isFinishing() || isDestroyed()) return;
                tvHistory.setText("Lịch sử đóng tiền: không tải được ("
                        + ApiUtils.networkMessage(t) + ")");
            }
        });
    }

    private String buildHistoryText(List<PaymentHistory> list) {
        if (list == null || list.isEmpty()) return "Lịch sử đóng tiền: chưa có phiếu thu nào.";
        StringBuilder sb = new StringBuilder("Lịch sử đóng tiền (").append(list.size()).append(" phiếu):");
        int limit = Math.min(list.size(), 5);
        for (int i = 0; i < limit; i++) {
            PaymentHistory p = list.get(i);
            sb.append("\n• ").append(FormatUtils.dateTime(p.thoiDiem))
                    .append(" • ").append(FormatUtils.money(p.soTien))
                    .append(" • ").append(FormatUtils.paymentMethodLabel(p.hinhThuc));
            if (!TextUtils.isEmpty(p.maLop)) sb.append(" • ").append(p.maLop);
        }
        if (list.size() > limit) {
            sb.append("\n… và ").append(list.size() - limit).append(" phiếu khác");
        }
        return sb.toString();
    }

    @Override
    protected void onResume() {
        super.onResume();
        if (session != null && !session.isLoggedIn()) goLogin();
    }

    private void goLogin() {
        Intent intent = new Intent(this, LoginActivity.class);
        intent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
        startActivity(intent);
        finish();
    }
}
