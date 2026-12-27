package com.example.flutter_app

import android.content.Intent
import android.content.pm.PackageManager
import android.content.res.Configuration
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun getDartEntrypointArgs(): List<String>? {
        val mode = resources.configuration.uiMode and Configuration.UI_MODE_TYPE_MASK
        val isTv = mode == Configuration.UI_MODE_TYPE_TELEVISION ||
            packageManager.hasSystemFeature(PackageManager.FEATURE_LEANBACK) ||
            intent.hasCategory(Intent.CATEGORY_LEANBACK_LAUNCHER)
        return if (isTv) listOf("tv") else super.getDartEntrypointArgs()
    }
}
