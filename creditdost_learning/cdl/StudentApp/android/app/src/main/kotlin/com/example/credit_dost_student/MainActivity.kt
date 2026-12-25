package com.example.credit_dost_student

import io.flutter.embedding.android.FlutterActivity
import android.os.Bundle
import android.view.WindowManager

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Prevent screenshots and screen recording while the student app is visible.
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
    }
}
