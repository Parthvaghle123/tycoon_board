package com.tycoonboard.andriod

import android.app.Activity
import android.content.Intent
import android.os.Bundle

/**
 * Shows the splash screen's picture right after the tap on the icon, and starts
 * Flutter behind it. Android's own splash screen can only show a colour and an
 * icon, and it would stay until Flutter has drawn its first frame.
 */
class LaunchActivity : Activity() {
    private var isStarted = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // The app is already open below, for example when started from the store.
        if (!isTaskRoot) {
            finish()
            return
        }
        setContentView(LaunchView(this, onDrawn = ::startFlutter))
    }

    private fun startFlutter() {
        if (isStarted || isFinishing) return
        isStarted = true
        startActivity(
            Intent(this, MainActivity::class.java)
                // The Flutter tool passes its settings along this way.
                .putExtras(intent)
                .addFlags(Intent.FLAG_ACTIVITY_NO_ANIMATION),
        )
    }

    /** Called once Flutter covers this picture, or when the app is left. */
    override fun onStop() {
        super.onStop()
        finish()
    }
}
