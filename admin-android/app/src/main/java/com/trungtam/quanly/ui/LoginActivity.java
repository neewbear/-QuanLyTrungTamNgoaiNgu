package com.trungtam.quanly.ui;

import android.content.Intent;
import android.os.Bundle;
import android.text.InputType;
import android.text.TextUtils;
import android.view.View;
import android.widget.EditText;
import android.widget.ProgressBar;
import android.widget.TextView;
import android.widget.Toast;

import androidx.appcompat.app.AlertDialog;
import androidx.appcompat.app.AppCompatActivity;

import com.google.android.material.button.MaterialButton;
import com.google.android.material.textfield.TextInputEditText;
import com.google.android.material.textfield.TextInputLayout;
import com.trungtam.quanly.R;
import com.trungtam.quanly.api.ApiClient;
import com.trungtam.quanly.api.ApiUtils;
import com.trungtam.quanly.model.LoginRequest;
import com.trungtam.quanly.model.LoginResponse;
import com.trungtam.quanly.util.SessionManager;

import retrofit2.Call;
import retrofit2.Callback;
import retrofit2.Response;

public class LoginActivity extends AppCompatActivity {
    private TextInputLayout tilUsername;
    private TextInputLayout tilPassword;
    private TextInputEditText edtUsername;
    private TextInputEditText edtPassword;
    private MaterialButton btnLogin;
    private ProgressBar progressBar;
    private TextView tvError;
    private TextView tvServer;
    private SessionManager session;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        session = new SessionManager(this);
        if (session.isLoggedIn()) {
            startActivity(new Intent(this, DashboardActivity.class));
            finish();
            return;
        }

        setContentView(R.layout.activity_login);
        tilUsername = findViewById(R.id.tilUsername);
        tilPassword = findViewById(R.id.tilPassword);
        edtUsername = findViewById(R.id.edtUsername);
        edtPassword = findViewById(R.id.edtPassword);
        btnLogin = findViewById(R.id.btnLogin);
        progressBar = findViewById(R.id.progressBar);
        tvError = findViewById(R.id.tvError);
        tvServer = findViewById(R.id.tvServer);

        edtUsername.setText("admin");
        edtPassword.setText("Admin@123");
        btnLogin.setOnClickListener(v -> doLogin());
        tvServer.setOnClickListener(v -> showServerDialog());
        updateServerLabel();
    }

    private void updateServerLabel() {
        tvServer.setText("Máy chủ: " + ApiClient.getBaseUrl() + "\nChạm để đổi địa chỉ API");
    }

    private void showServerDialog() {
        EditText input = new EditText(this);
        input.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_VARIATION_URI);
        input.setText(ApiClient.getBaseUrl());
        input.setSelection(input.getText().length());
        int pad = (int) (20 * getResources().getDisplayMetrics().density);
        input.setPadding(pad, pad / 2, pad, pad / 2);

        new AlertDialog.Builder(this)
                .setTitle("Địa chỉ máy chủ API")
                .setMessage("Emulator: http://10.0.2.2:3000/\nMáy thật: http://<IP-laptop>:3000/\nRender: https://<ten-service>.onrender.com/")
                .setView(input)
                .setPositiveButton("Lưu", (dialog, which) -> {
                    String url = input.getText().toString().trim();
                    if (!url.startsWith("http://") && !url.startsWith("https://")) {
                        Toast.makeText(this, "URL phải bắt đầu bằng http:// hoặc https://", Toast.LENGTH_LONG).show();
                        return;
                    }
                    session.setBaseUrl(url);
                    updateServerLabel();
                    Toast.makeText(this, "Đã lưu địa chỉ máy chủ", Toast.LENGTH_SHORT).show();
                })
                .setNegativeButton("Hủy", null)
                .show();
    }

    private void doLogin() {
        tilUsername.setError(null);
        tilPassword.setError(null);
        tvError.setVisibility(View.GONE);

        String username = text(edtUsername);
        String password = text(edtPassword);
        boolean valid = true;
        if (TextUtils.isEmpty(username)) {
            tilUsername.setError("Nhập tên đăng nhập");
            valid = false;
        }
        if (TextUtils.isEmpty(password)) {
            tilPassword.setError("Nhập mật khẩu");
            valid = false;
        } else if (password.length() < 6) {
            tilPassword.setError("Mật khẩu tối thiểu 6 ký tự");
            valid = false;
        }
        if (!valid) return;

        setLoading(true);
        ApiClient.getService().login(new LoginRequest(username, password))
                .enqueue(new Callback<LoginResponse>() {
                    @Override
                    public void onResponse(Call<LoginResponse> call, Response<LoginResponse> response) {
                        setLoading(false);
                        if (response.isSuccessful() && response.body() != null) {
                            LoginResponse data = response.body();
                            if (data.user == null || !"ADMIN".equals(data.user.vaiTro)) {
                                showError("Ứng dụng quản trị chỉ dành cho tài khoản ADMIN.");
                                return;
                            }
                            session.save(data.token, data.user);
                            startActivity(new Intent(LoginActivity.this, DashboardActivity.class));
                            finish();
                        } else {
                            showError(ApiUtils.errorMessage(response));
                        }
                    }

                    @Override
                    public void onFailure(Call<LoginResponse> call, Throwable t) {
                        setLoading(false);
                        showError(ApiUtils.networkMessage(t));
                    }
                });
    }

    private String text(TextInputEditText editText) {
        return editText.getText() == null ? "" : editText.getText().toString().trim();
    }

    private void setLoading(boolean loading) {
        progressBar.setVisibility(loading ? View.VISIBLE : View.GONE);
        btnLogin.setEnabled(!loading);
    }

    private void showError(String message) {
        tvError.setText(message);
        tvError.setVisibility(View.VISIBLE);
    }
}
