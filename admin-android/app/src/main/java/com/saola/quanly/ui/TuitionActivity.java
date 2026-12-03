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
import com.google.android.material.floatingactionbutton.ExtendedFloatingActionButton;
import com.google.android.material.textfield.MaterialAutoCompleteTextView;
import com.google.android.material.textfield.TextInputEditText;
import com.google.android.material.textfield.TextInputLayout;
import com.saola.quanly.R;
import com.saola.quanly.adapter.DebtAdapter;
import com.saola.quanly.api.ApiClient;
import com.saola.quanly.api.ApiUtils;
import com.saola.quanly.model.CongNo;
import com.saola.quanly.model.User;
import com.saola.quanly.util.FormatUtils;
import com.saola.quanly.util.SessionManager;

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

        setContentView(R.layout.activity_manage_list);
        Log.d(TAG, "Mở màn hình học phí và công nợ");

        MaterialToolbar toolbar = findViewById(R.id.toolbar);
        toolbar.setTitle("Học phí & công nợ");
        toolbar.setNavigationOnClickListener(v -> finish());
        tvSubtitle = findViewById(R.id.tvSubtitle);
        tvSubtitle.setText("Chạm vào một dòng để ghi nhận phiếu thu");

        swipeRefresh = findViewById(R.id.swipeRefresh);
        RecyclerView recyclerView = findViewById(R.id.recyclerView);
        progressBar = findViewById(R.id.progressBar);
        tvEmpty = findViewById(R.id.tvEmpty);
        ExtendedFloatingActionButton fabAdd = findViewById(R.id.fabAdd);
        fabAdd.setVisibility(View.GONE);

        adapter = new DebtAdapter(this::showPaymentDialog);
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
                    adapter.setData(response.body());
                    double total = 0;
                    for (CongNo item : response.body()) total += FormatUtils.parseDouble(item.conNo);
                    tvSubtitle.setText(response.body().size() + " khoản nợ • Tổng còn nợ "
                            + FormatUtils.money(total) + " • Chạm để thu tiền");
                    tvEmpty.setText("Không còn khoản nợ nào");
                    tvEmpty.setVisibility(response.body().isEmpty() ? View.VISIBLE : View.GONE);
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

    private void showError(String message) {
        tvSubtitle.setText("Lỗi tải dữ liệu");
        tvEmpty.setText("Lỗi tải dữ liệu\n" + message);
        tvEmpty.setVisibility(View.VISIBLE);
        Toast.makeText(this, message, Toast.LENGTH_LONG).show();
    }

    private void showPaymentDialog(CongNo item) {
        View view = LayoutInflater.from(this).inflate(R.layout.dialog_payment, null, false);
        TextView tvInfo = view.findViewById(R.id.tvInfo);
        TextInputLayout tilSoTien = view.findViewById(R.id.tilSoTien);
        TextInputEditText edtSoTien = view.findViewById(R.id.edtSoTien);
        MaterialAutoCompleteTextView actHinhThuc = view.findViewById(R.id.actHinhThuc);

        tvInfo.setText(item.hoTen + "\n" + item.maLop + " • " + item.tenKhoaHoc
                + "\nCòn nợ: " + FormatUtils.money(item.conNo));
        String[] labels = {"Tiền mặt", "Chuyển khoản", "Thẻ"};
        String[] values = {"TIEN_MAT", "CHUYEN_KHOAN", "THE"};
        actHinhThuc.setAdapter(new ArrayAdapter<>(this,
                android.R.layout.simple_dropdown_item_1line, labels));
        actHinhThuc.setText(labels[0], false);
        edtSoTien.setText(item.conNo);
        final int[] method = {0};
        final boolean[] submitting = {false};
        actHinhThuc.setOnItemClickListener((parent, v, position, id) -> method[0] = position);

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
                    double amount;
                    try {
                        amount = Double.parseDouble(raw);
                    } catch (NumberFormatException e) {
                        tilSoTien.setError("Số tiền không hợp lệ");
                        return;
                    }
                    if (amount <= 0) {
                        tilSoTien.setError("Số tiền phải > 0");
                        return;
                    }
                    if (amount > FormatUtils.parseDouble(item.conNo)) {
                        tilSoTien.setError("Số tiền vượt quá công nợ còn lại");
                        return;
                    }
                    submitting[0] = true;
                    dialog.getButton(AlertDialog.BUTTON_POSITIVE).setEnabled(false);
                    Map<String, Object> body = new HashMap<>();
                    body.put("ghi_danh_id", item.ghiDanhId);
                    body.put("so_tien", amount);
                    body.put("hinh_thuc", values[method[0]]);

                    ApiClient.getService().createReceipt(body).enqueue(new Callback<Object>() {
                        @Override
                        public void onResponse(Call<Object> call, Response<Object> response) {
                            submitting[0] = false;
                            dialog.getButton(AlertDialog.BUTTON_POSITIVE).setEnabled(true);
                            if (response.isSuccessful()) {
                                dialog.dismiss();
                                Toast.makeText(TuitionActivity.this,
                                        "Đã thu " + FormatUtils.money(amount) + " của " + item.hoTen,
                                        Toast.LENGTH_LONG).show();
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
