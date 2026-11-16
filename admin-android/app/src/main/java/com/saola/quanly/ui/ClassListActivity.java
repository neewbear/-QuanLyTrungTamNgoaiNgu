package com.saola.quanly.ui;

import android.content.Intent;
import android.os.Bundle;
import android.text.Editable;
import android.text.TextWatcher;
import android.util.Log;
import android.view.View;
import android.widget.ProgressBar;
import android.widget.TextView;
import android.widget.Toast;

import androidx.appcompat.app.AppCompatActivity;
import androidx.recyclerview.widget.LinearLayoutManager;
import androidx.recyclerview.widget.RecyclerView;
import androidx.swiperefreshlayout.widget.SwipeRefreshLayout;

import com.google.android.material.appbar.MaterialToolbar;
import com.google.android.material.button.MaterialButton;
import com.google.android.material.textfield.TextInputEditText;
import com.saola.quanly.R;
import com.saola.quanly.adapter.ClassAdapter;
import com.saola.quanly.api.ApiClient;
import com.saola.quanly.api.ApiUtils;
import com.saola.quanly.model.LopHoc;
import com.saola.quanly.model.User;
import com.saola.quanly.util.SessionManager;

import java.util.ArrayList;
import java.util.List;

import retrofit2.Call;
import retrofit2.Callback;
import retrofit2.Response;

public class ClassListActivity extends AppCompatActivity {
    private static final String TAG = "NhomSaLa";
    private static final int REQUEST_CLASS_FORM = 101;

    private SessionManager session;
    private ClassAdapter adapter;
    private boolean admin;
    private SwipeRefreshLayout swipeRefresh;
    private RecyclerView recyclerView;
    private ProgressBar progressBar;
    private TextView tvEmpty;
    private TextInputEditText edtSearch;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        session = new SessionManager(this);
        if (!session.isLoggedIn()) {
            goLogin();
            return;
        }
        setContentView(R.layout.activity_class_list);
        Log.d(TAG, "Mở danh sách lớp học");

        User user = session.getUser();
        admin = user != null && "ADMIN".equals(user.vaiTro);

        MaterialToolbar toolbar = findViewById(R.id.toolbar);
        toolbar.setTitle(admin ? "Danh sách lớp học" : "Lớp tôi phụ trách");
        toolbar.setNavigationOnClickListener(v -> finish());

        MaterialButton btnAddClass = findViewById(R.id.btnAddClass);
        btnAddClass.setVisibility(admin ? View.VISIBLE : View.GONE);
        btnAddClass.setOnClickListener(v -> startActivityForResult(
                new Intent(this, ClassFormActivity.class), REQUEST_CLASS_FORM));

        edtSearch = findViewById(R.id.edtSearch);
        swipeRefresh = findViewById(R.id.swipeRefresh);
        recyclerView = findViewById(R.id.recyclerView);
        progressBar = findViewById(R.id.progressBar);
        tvEmpty = findViewById(R.id.tvEmpty);

        adapter = new ClassAdapter(this::openDetail);
        recyclerView.setLayoutManager(new LinearLayoutManager(this));
        recyclerView.setAdapter(adapter);

        swipeRefresh.setOnRefreshListener(this::load);
        edtSearch.addTextChangedListener(new TextWatcher() {
            @Override public void beforeTextChanged(CharSequence s, int start, int count, int after) {}
            @Override public void onTextChanged(CharSequence s, int start, int before, int count) {
                adapter.filter(s == null ? "" : s.toString());
                updateEmpty();
            }
            @Override public void afterTextChanged(Editable s) {}
        });

        load();
    }

    private void load() {
        progressBar.setVisibility(View.VISIBLE);
        tvEmpty.setVisibility(View.GONE);
        ApiClient.getService().getClasses(null).enqueue(new Callback<List<LopHoc>>() {
            @Override
            public void onResponse(Call<List<LopHoc>> call, Response<List<LopHoc>> response) {
                progressBar.setVisibility(View.GONE);
                swipeRefresh.setRefreshing(false);
                if (response.isSuccessful() && response.body() != null) {
                    User user = session.getUser();
                    List<LopHoc> rows = new ArrayList<>();
                    for (LopHoc lop : response.body()) {
                        if (!admin && user != null && user.giaoVienId != null
                                && lop.giaoVienId != user.giaoVienId) {
                            continue;
                        }
                        rows.add(lop);
                    }
                    adapter.setData(rows);
                    updateEmpty();
                    Log.d(TAG, "Tải " + rows.size() + " lớp học");
                } else if (response.code() == 401) {
                    session.logout();
                    goLogin();
                } else {
                    Toast.makeText(ClassListActivity.this, ApiUtils.errorMessage(response), Toast.LENGTH_LONG).show();
                }
            }

            @Override
            public void onFailure(Call<List<LopHoc>> call, Throwable t) {
                progressBar.setVisibility(View.GONE);
                swipeRefresh.setRefreshing(false);
                Toast.makeText(ClassListActivity.this, ApiUtils.networkMessage(t), Toast.LENGTH_LONG).show();
            }
        });
    }

    private void updateEmpty() {
        tvEmpty.setVisibility(adapter.getItemCount() == 0 ? View.VISIBLE : View.GONE);
    }

    private void openDetail(LopHoc item) {
        Intent intent = new Intent(this, ClassDetailActivity.class);
        intent.putExtra(ClassDetailActivity.EXTRA_ID, item.id);
        startActivity(intent);
    }

    @Override
    protected void onActivityResult(int requestCode, int resultCode, Intent data) {
        super.onActivityResult(requestCode, resultCode, data);
        if (requestCode == REQUEST_CLASS_FORM && resultCode == RESULT_OK) {
            load();
        }
    }

    @Override
    protected void onResume() {
        super.onResume();
        if (session != null && !session.isLoggedIn()) {
            goLogin();
        }
    }

    private void goLogin() {
        Intent intent = new Intent(this, LoginActivity.class);
        intent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
        startActivity(intent);
        finish();
    }
}
