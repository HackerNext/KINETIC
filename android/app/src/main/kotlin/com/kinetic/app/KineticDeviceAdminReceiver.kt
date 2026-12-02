package com.kinetic.app

import android.app.admin.DeviceAdminReceiver
import android.content.Context
import android.content.Intent

class KineticDeviceAdminReceiver : DeviceAdminReceiver() {
    override fun onDisableRequested(context: Context, intent: Intent): CharSequence {
        val prefs = KineticPrefs(context)
        val focus = prefs.getFocusSession()
        return if (focus.active) {
            "KINETIC Focus Lockdown is currently active. Wait for your session timer to finish before disabling Uninstall Guard."
        } else {
            "Disabling KINETIC Uninstall Guard will allow Android to uninstall KINETIC."
        }
    }
}
