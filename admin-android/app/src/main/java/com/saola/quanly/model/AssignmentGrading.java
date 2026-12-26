package com.saola.quanly.model;

import com.google.gson.annotations.SerializedName;

import java.util.ArrayList;
import java.util.List;

public class AssignmentGrading {
    @SerializedName("bai_tap") public Assignment baiTap;
    @SerializedName("bai_lam") public List<AssignmentSubmission> baiLam = new ArrayList<>();
}
