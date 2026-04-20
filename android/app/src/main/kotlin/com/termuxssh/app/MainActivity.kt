package com.termuxssh.app

import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {

    private val CHANNEL = "com.termuxssh.app/termux"
    private val TERMUX_PKG = "com.termux"
    private val TERMUX_BIN = "/data/data/com.termux/files/usr/bin"
    private val TERMUX_HOME = "/data/data/com.termux/files/home"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "launchSsh" -> {
                    val host = call.argument<String>("host") ?: ""
                    val port = call.argument<Int>("port") ?: 22
                    val username = call.argument<String>("username") ?: ""
                    val password = call.argument<String>("password") ?: ""
                    result.success(launchSsh(host, port, username, password))
                }
                else -> result.notImplemented()
            }
        }
    }

    /**
     * Launches an SSH session in Termux.
     *
     * Strategy:
     *  1. Copy password to clipboard (always, as fallback).
     *  2. If sshpass is installed, use it via RUN_COMMAND intent → returns "launched".
     *  3. Otherwise run plain ssh via RUN_COMMAND intent → returns "clipboard".
     *  4. If RUN_COMMAND fails (allow-external-apps not set), open Termux → "opened".
     *  5. If Termux not installed → "not_installed".
     */
    private fun launchSsh(
        host: String,
        port: Int,
        username: String,
        password: String
    ): String {
        // Always copy password to clipboard as fallback
        if (password.isNotEmpty()) {
            copyToClipboard(password)
        }

        val sshpassBin = "$TERMUX_BIN/sshpass"
        val sshBin = "$TERMUX_BIN/ssh"
        val hasSshpass = password.isNotEmpty() && File(sshpassBin).exists()

        return try {
            val intent = buildTermuxIntent(host, port, username, password, hasSshpass, sshpassBin, sshBin)
            startService(intent)
            if (hasSshpass) "launched" else "clipboard"
        } catch (e: Exception) {
            // RUN_COMMAND failed — fall back to just opening Termux app
            openTermux()
        }
    }

    private fun buildTermuxIntent(
        host: String,
        port: Int,
        username: String,
        password: String,
        hasSshpass: Boolean,
        sshpassBin: String,
        sshBin: String
    ): Intent {
        val intent = Intent().apply {
            setClassName(TERMUX_PKG, "com.termux.app.RunCommandService")
            action = "com.termux.RUN_COMMAND"
            putExtra("com.termux.RUN_COMMAND_WORKDIR", TERMUX_HOME)
            putExtra("com.termux.RUN_COMMAND_TERMINAL", true)
            // SESSION_ACTION 0 = switch to new session in foreground
            putExtra("com.termux.RUN_COMMAND_SESSION_ACTION", "0")
        }

        if (hasSshpass) {
            intent.putExtra("com.termux.RUN_COMMAND_PATH", sshpassBin)
            intent.putExtra(
                "com.termux.RUN_COMMAND_ARGUMENTS",
                arrayOf(
                    "-p", password,
                    "ssh",
                    "-p", port.toString(),
                    "-o", "StrictHostKeyChecking=no",
                    "$username@$host"
                )
            )
        } else {
            intent.putExtra("com.termux.RUN_COMMAND_PATH", sshBin)
            intent.putExtra(
                "com.termux.RUN_COMMAND_ARGUMENTS",
                arrayOf(
                    "-p", port.toString(),
                    "-o", "StrictHostKeyChecking=no",
                    "$username@$host"
                )
            )
        }
        return intent
    }

    private fun openTermux(): String {
        return try {
            val launchIntent = packageManager.getLaunchIntentForPackage(TERMUX_PKG)
            if (launchIntent != null) {
                startActivity(launchIntent)
                "opened"
            } else {
                "not_installed"
            }
        } catch (e: Exception) {
            "not_installed"
        }
    }

    private fun copyToClipboard(text: String) {
        val clipboard = getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
        clipboard.setPrimaryClip(ClipData.newPlainText("SSH Password", text))
    }
}
