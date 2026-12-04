package com.saola.quanly.ui;

import android.content.Intent;
import android.os.Bundle;
import android.widget.TextView;

import androidx.appcompat.app.AlertDialog;
import androidx.appcompat.app.AppCompatActivity;

import com.google.android.material.appbar.MaterialToolbar;
import com.google.android.material.button.MaterialButton;
import com.saola.quanly.R;
import com.saola.quanly.model.User;
import com.saola.quanly.util.SessionManager;

public class ProfileActivity extends AppCompatActivity {
    private SessionManager session;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        session = new SessionManager(this);
        if (!session.isLoggedIn()) {
            goLogin();
            return;
        }
        setContentView(R.layout.activity_profile);

        MaterialToolbar toolbar = findViewById(R.id.toolbar);
        toolbar.setTitle("Tài khoản");
        toolbar.setNavigationOnClickListener(v -> finish());

        TextView tvHoTen = findViewById(R.id.tvHoTen);
        TextView tvTenDangNhap = findViewById(R.id.tvTenDangNhap);
        TextView tvVaiTro = findViewById(R.id.tvVaiTro);
        TextView tvEmail = findViewById(R.id.tvEmail);
        TextView tvTrangThai = findViewById(R.id.tvTrangThai);

        User user = session.getUser();
        if (user != null) {
            tvHoTen.setText(user.hoTen == null ? "--" : user.hoTen);
            tvTenDangNhap.setText("@" + (user.tenDangNhap == null ? "--" : user.tenDangNhap));
            tvVaiTro.setText(roleLabel(user.vaiTro));
            tvEmail.setText(user.email == null ? "--" : user.email);
            boolean active = user.trangThai == null || user.trangThai;
            tvTrangThai.setText(active ? "Đang hoạt động" : "Đã khóa");
        }

        MaterialButton btnLogout = findViewById(R.id.btnLogout);
        btnLogout.setOnClickListener(v -> new AlertDialog.Builder(this)
                .setTitle("Đăng xuất")
                .setMessage("Bạn có chắc muốn đăng xuất khỏi ứng dụng?")
                .setPositiveButton("Đăng xuất", (dialog, which) -> {
                    session.logout();
                    goLogin();
                })
                .setNegativeButton("Hủy", null)
                .show());
    }

    private String roleLabel(String role) {
        if ("ADMIN".equals(role)) return "Quản trị viên";
        if ("GIAO_VIEN".equals(role)) return "Giáo viên";
        if ("HOC_VIEN".equals(role)) return "Học viên";
        if ("PHU_HUYNH".equals(role)) return "Phụ huynh";
        return role == null ? "--" : role;
    }

    private void goLogin() {
        Intent intent = new Intent(this, LoginActivity.class);
        intent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
        startActivity(intent);
        finish();
    }
}
