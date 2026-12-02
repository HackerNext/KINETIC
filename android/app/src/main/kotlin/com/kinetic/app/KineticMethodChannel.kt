package com.kinetic.app

import android.app.Activity
import android.app.AppOpsManager
import android.app.admin.DevicePolicyManager
import android.app.usage.UsageStatsManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.os.Process
import android.os.SystemClock
import android.provider.Settings
import android.text.TextUtils
import android.util.Base64
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.util.Calendar
import java.util.Locale

class KineticMethodChannel(
    private val context: Context,
    private val activity: Activity,
    messenger: BinaryMessenger
) : MethodChannel.MethodCallHandler {

    companion object {
        const val CHANNEL_NAME = "com.kinetic.app/bridge"
    }

    private val channel = MethodChannel(messenger, CHANNEL_NAME)
    private val prefs = KineticPrefs(context)

    fun register() {
        channel.setMethodCallHandler(this)
    }

    fun unregister() {
        channel.setMethodCallHandler(null)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getInstalledApps" -> {
                Thread {
                    val apps = queryLaunchableApps()
                    activity.runOnUiThread { result.success(apps) }
                }.start()
            }

            "syncRules" -> {
                @Suppress("UNCHECKED_CAST")
                val list = call.argument<List<Map<String, Any>>>("rules") ?: emptyList()
                val nativeRules = list.map { map ->
                    AppRuleNative(
                        packageName = map["packageName"] as? String ?: "",
                        mode = map["mode"] as? String ?: "OPEN",
                        dailyOpenCap = (map["dailyOpenCap"] as? Number)?.toInt() ?: 5,
                        sessionMinutes = (map["sessionMinutes"] as? Number)?.toInt() ?: 5,
                        cooldownMinutes = (map["cooldownMinutes"] as? Number)?.toInt() ?: 20
                    )
                }.filter { it.packageName.isNotEmpty() }
                prefs.saveRules(nativeRules)
                result.success(true)
            }

            "syncSurgicalConfig" -> {
                val cfg = SurgicalConfigNative(
                    blockYoutubeShorts = call.argument<Boolean>("blockYoutubeShorts") ?: false,
                    blockInstagramReels = call.argument<Boolean>("blockInstagramReels") ?: false,
                    blockInAppBrowsers = call.argument<Boolean>("blockInAppBrowsers") ?: false
                )
                prefs.saveSurgicalConfig(cfg)
                result.success(true)
            }

            "syncTamperConfig" -> {
                val cfg = TamperConfigNative(
                    blockForceStopUninstall = call.argument<Boolean>("blockForceStopUninstall") ?: false,
                    blockAccessibilityToggle = call.argument<Boolean>("blockAccessibilityToggle") ?: false,
                    blockDateTimeChanges = call.argument<Boolean>("blockDateTimeChanges") ?: false,
                    blockSplitScreen = call.argument<Boolean>("blockSplitScreen") ?: false,
                    blockSettingsDuringLock = call.argument<Boolean>("blockSettingsDuringLock") ?: false
                )
                prefs.saveTamperConfig(cfg)
                result.success(true)
            }

            "syncEmergencyDock" -> {
                val packages = call.argument<List<String>>("packages") ?: emptyList()
                prefs.saveEmergencyDock(packages)
                result.success(true)
            }

            "syncPenaltyBlocks" -> {
                val dateKey = call.argument<String>("dateKey") ?: ""
                val packages = call.argument<List<String>>("packages") ?: emptyList()
                prefs.savePenaltyBlocks(dateKey, packages)
                result.success(true)
            }

            "getPreviousDayTopApps" -> {
                Thread {
                    val top = queryPreviousDayTopApps()
                    activity.runOnUiThread { result.success(top) }
                }.start()
            }

            "startFocusSession" -> {
                val durationMinutes = (call.argument<Number>("durationMinutes") ?: 25).toInt()
                val mode = call.argument<String>("mode") ?: "BLOCKLIST"
                val strictCooldown = call.argument<Boolean>("strictCooldown") ?: false
                val punishmentMinutes = (call.argument<Number>("punishmentMinutes") ?: 0).toInt()
                val allowlist = call.argument<List<String>>("allowlistPackages") ?: emptyList()

                val durationMs = durationMinutes.toLong() * 60L * 1000L
                val now = SystemClock.elapsedRealtime()
                val session = FocusSessionNative(
                    active = true,
                    mode = mode,
                    strictCooldown = strictCooldown,
                    startedAtElapsedMs = now,
                    endElapsedRealtimeMs = now + durationMs,
                    remainingMsBackup = durationMs,
                    durationMinutes = durationMinutes,
                    punishmentMinutesIncluded = punishmentMinutes,
                    allowlistPackages = allowlist.toSet(),
                    cooldownUnlockRequestedAtElapsedMs = 0L
                )
                prefs.saveFocusSession(session)
                result.success(buildFocusStatusMap(session))
            }

            "requestCancelFocusSession" -> {
                val current = prefs.getFocusSession()
                if (!current.active) {
                    result.success(buildFocusStatusMap(current))
                    return
                }
                val now = SystemClock.elapsedRealtime()
                if (!current.strictCooldown) {
                    // Only log actual elapsed full minutes (>= 1 min); ending immediately logs 0!
                    val elapsedMinutes = if (current.startedAtElapsedMs > 0L) {
                        ((now - current.startedAtElapsedMs).coerceAtLeast(0L) / 60000L).toInt()
                            .coerceAtMost(current.durationMinutes)
                    } else {
                        0
                    }
                    if (elapsedMinutes >= 1) {
                        prefs.enqueueCompletedSession(
                            durationMinutes = elapsedMinutes,
                            mode = current.mode,
                            completedFull = false,
                            punishmentIncluded = 0
                        )
                    }
                    val cleared = prefs.inactiveFocus()
                    prefs.saveFocusSession(cleared)
                    result.success(buildFocusStatusMap(cleared))
                } else {
                    val updated = if (current.cooldownUnlockRequestedAtElapsedMs == 0L) {
                        current.copy(cooldownUnlockRequestedAtElapsedMs = now)
                    } else {
                        current
                    }
                    prefs.saveFocusSession(updated)
                    result.success(buildFocusStatusMap(updated))
                }
            }

            "consumeCompletedSessions" -> {
                val list = prefs.consumePendingCompletedSessions()
                result.success(list)
            }

            "getFocusStatus" -> {
                val session = prefs.getFocusSession()
                result.success(buildFocusStatusMap(session))
            }

            "getUsageStats" -> {
                Thread {
                    val stats = queryTodayUsageStats()
                    activity.runOnUiThread { result.success(stats) }
                }.start()
            }

            "getNativeMetrics" -> {
                val opens = prefs.getDailyOpensMap()
                val data = mapOf(
                    "impulsesDeflectedTotal" to prefs.getImpulsesTotal(),
                    "impulsesDeflectedToday" to prefs.getImpulsesToday(),
                    "dailyOpens" to opens,
                    "serviceRunning" to KineticAccessibilityService.isRunning
                )
                result.success(data)
            }

            "checkPermissions" -> {
                val perms = mapOf(
                    "usageStats" to hasUsageStatsPermission(),
                    "accessibility" to isAccessibilityEnabled(),
                    "batteryUnrestricted" to isBatteryOptimizationIgnored(),
                    "deviceAdmin" to isDeviceAdminActive(),
                    "serviceRunning" to KineticAccessibilityService.isRunning
                )
                result.success(perms)
            }

            "openPermissionSettings" -> {
                val target = call.argument<String>("target") ?: ""
                openSystemSettings(target)
                result.success(true)
            }

            "startVaultLock" -> {
                val durationMinutes = (call.argument<Number>("durationMinutes") ?: 720).toInt().coerceIn(30, 10080)
                val durationMs = durationMinutes.toLong() * 60L * 1000L
                val now = SystemClock.elapsedRealtime()
                val current = prefs.getVaultLock()
                val newEnd = now + durationMs
                // One-way ratchet: never shorten an already-active vault lock
                val finalEnd = if (current.active && current.endElapsedRealtimeMs > newEnd) {
                    current.endElapsedRealtimeMs
                } else {
                    newEnd
                }
                val vault = VaultLockNative(
                    active = true,
                    endElapsedRealtimeMs = finalEnd,
                    remainingMsBackup = (finalEnd - now).coerceAtLeast(0L),
                    durationMinutes = durationMinutes,
                    cooldownRequestedAtElapsedMs = 0L
                )
                prefs.saveVaultLock(vault)
                result.success(buildVaultStatusMap(vault))
            }

            "requestVaultCooldownUnlock" -> {
                val current = prefs.getVaultLock()
                if (!current.active) {
                    result.success(buildVaultStatusMap(current))
                    return
                }
                val now = SystemClock.elapsedRealtime()
                val updated = if (current.cooldownRequestedAtElapsedMs == 0L) {
                    current.copy(cooldownRequestedAtElapsedMs = now)
                } else {
                    current
                }
                prefs.saveVaultLock(updated)
                result.success(buildVaultStatusMap(updated))
            }

            "getVaultStatus" -> {
                val vault = prefs.getVaultLock()
                result.success(buildVaultStatusMap(vault))
            }

            "deactivateDeviceAdmin" -> {
                val focus = prefs.getFocusSession()
                val vault = prefs.getVaultLock()
                if (focus.active || vault.active) {
                    result.success(false)
                } else {
                    try {
                        val dpm = context.getSystemService(Context.DEVICE_POLICY_SERVICE) as DevicePolicyManager
                        val comp = ComponentName(context, KineticDeviceAdminReceiver::class.java)
                        if (dpm.isAdminActive(comp)) {
                            dpm.removeActiveAdmin(comp)
                        }
                        result.success(true)
                    } catch (_: Exception) {
                        result.success(false)
                    }
                }
            }

            else -> result.notImplemented()
        }
    }

    private fun buildVaultStatusMap(vault: VaultLockNative): Map<String, Any> {
        val now = SystemClock.elapsedRealtime()
        val remainingSeconds = if (vault.active) {
            ((vault.endElapsedRealtimeMs - now).coerceAtLeast(0L) / 1000L).toInt()
        } else {
            0
        }
        val cooldownRemainingSeconds = if (vault.active && vault.cooldownRequestedAtElapsedMs > 0L) {
            val elapsed = now - vault.cooldownRequestedAtElapsedMs
            ((KineticPrefs.VAULT_COOLDOWN_MS - elapsed).coerceAtLeast(0L) / 1000L).toInt()
        } else {
            0
        }
        return mapOf(
            "active" to vault.active,
            "remainingSeconds" to remainingSeconds,
            "durationMinutes" to vault.durationMinutes,
            "cooldownActive" to (vault.cooldownRequestedAtElapsedMs > 0L),
            "cooldownRemainingSeconds" to cooldownRemainingSeconds
        )
    }

    private fun buildFocusStatusMap(session: FocusSessionNative): Map<String, Any> {
        val now = SystemClock.elapsedRealtime()
        val remainingSeconds = if (session.active) {
            ((session.endElapsedRealtimeMs - now).coerceAtLeast(0L) / 1000L).toInt()
        } else {
            0
        }
        val elapsedSeconds = if (session.active && session.startedAtElapsedMs > 0L) {
            ((now - session.startedAtElapsedMs).coerceAtLeast(0L) / 1000L).toInt()
        } else {
            0
        }
        val cooldownRemainingSeconds = if (session.active && session.cooldownUnlockRequestedAtElapsedMs > 0L) {
            val elapsed = now - session.cooldownUnlockRequestedAtElapsedMs
            ((KineticPrefs.STRICT_COOLDOWN_MS - elapsed).coerceAtLeast(0L) / 1000L).toInt()
        } else {
            0
        }
        return mapOf(
            "active" to session.active,
            "mode" to session.mode,
            "strictCooldown" to session.strictCooldown,
            "remainingSeconds" to remainingSeconds,
            "elapsedSeconds" to elapsedSeconds,
            "durationMinutes" to session.durationMinutes,
            "punishmentMinutesIncluded" to session.punishmentMinutesIncluded,
            "allowlistPackages" to session.allowlistPackages.toList(),
            "cooldownActive" to (session.cooldownUnlockRequestedAtElapsedMs > 0L),
            "cooldownRemainingSeconds" to cooldownRemainingSeconds
        )
    }

    private fun queryLaunchableApps(): List<Map<String, Any>> {
        val pm = context.packageManager
        val intent = Intent(Intent.ACTION_MAIN, null).apply {
            addCategory(Intent.CATEGORY_LAUNCHER)
        }
        val resolveInfos = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            pm.queryIntentActivities(intent, PackageManager.ResolveInfoFlags.of(0))
        } else {
            @Suppress("DEPRECATION")
            pm.queryIntentActivities(intent, 0)
        }

        val seen = HashSet<String>()
        val resultList = mutableListOf<Map<String, Any>>()

        for (ri in resolveInfos) {
            val pkg = ri.activityInfo?.packageName ?: continue
            if (pkg == context.packageName || !seen.add(pkg)) continue
            val label = ri.loadLabel(pm)?.toString() ?: pkg
            val iconBase64 = try {
                val drawable = ri.loadIcon(pm)
                drawableToBase64(drawable)
            } catch (_: Exception) {
                ""
            }
            resultList.add(
                mapOf(
                    "packageName" to pkg,
                    "appName" to label,
                    "iconBase64" to iconBase64
                )
            )
        }
        resultList.sortBy { (it["appName"] as String).lowercase(Locale.US) }
        return resultList
    }

    private fun drawableToBase64(drawable: Drawable): String {
        val size = 72
        val bitmap = if (drawable is BitmapDrawable && drawable.bitmap != null) {
            Bitmap.createScaledBitmap(drawable.bitmap, size, size, true)
        } else {
            val bmp = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bmp)
            drawable.setBounds(0, 0, canvas.width, canvas.height)
            drawable.draw(canvas)
            bmp
        }
        val out = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.PNG, 80, out)
        return Base64.encodeToString(out.toByteArray(), Base64.NO_WRAP)
    }

    private fun queryTodayUsageStats(): List<Map<String, Any>> {
        if (!hasUsageStatsPermission()) return emptyList()
        val usm = context.getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val cal = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        val startTime = cal.timeInMillis
        val endTime = System.currentTimeMillis()
        val stats = usm.queryUsageStats(UsageStatsManager.INTERVAL_DAILY, startTime, endTime)
            ?: return emptyList()

        val pm = context.packageManager
        val aggregated = mutableMapOf<String, Long>()
        for (item in stats) {
            if (item.totalTimeInForeground <= 0L) continue
            if (item.packageName == context.packageName) continue
            aggregated[item.packageName] =
                (aggregated[item.packageName] ?: 0L) + item.totalTimeInForeground
        }

        return aggregated.entries
            .sortedByDescending { it.value }
            .take(15)
            .map { (pkg, ms) ->
                val label = try {
                    val ai = pm.getApplicationInfo(pkg, 0)
                    pm.getApplicationLabel(ai).toString()
                } catch (_: Exception) {
                    pkg
                }
                mapOf(
                    "packageName" to pkg,
                    "appName" to label,
                    "minutes" to (ms / 60000L).toInt(),
                    "seconds" to (ms / 1000L).toInt()
                )
            }
    }

    private fun queryPreviousDayTopApps(): List<String> {
        if (!hasUsageStatsPermission()) return emptyList()
        val usm = context.getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val endCal = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        val endTime = endCal.timeInMillis
        val startTime = endTime - 24L * 60L * 60L * 1000L

        val stats = usm.queryUsageStats(UsageStatsManager.INTERVAL_DAILY, startTime, endTime)
            ?: return emptyList()

        val dock = prefs.getEmergencyDock().toSet()
        val homeIntent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
        val launchers = context.packageManager.queryIntentActivities(homeIntent, 0)
            .mapNotNull { it.activityInfo?.packageName }.toSet()

        val aggregated = mutableMapOf<String, Long>()
        for (item in stats) {
            val pkg = item.packageName ?: continue
            if (item.totalTimeInForeground <= 60_000L) continue
            if (pkg == context.packageName) continue
            if (dock.contains(pkg) || launchers.contains(pkg)) continue
            val low = pkg.lowercase(Locale.US)
            if (low == "com.android.systemui" ||
                low.contains("settings") ||
                low.contains("dialer") ||
                low.contains("phone") ||
                low.contains("telecom") ||
                low.contains("inputmethod") ||
                low.contains("keyboard")
            ) {
                continue
            }
            aggregated[pkg] = (aggregated[pkg] ?: 0L) + item.totalTimeInForeground
        }

        return aggregated.entries
            .sortedByDescending { it.value }
            .take(5)
            .map { it.key }
    }

    private fun hasUsageStatsPermission(): Boolean {
        val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            appOps.unsafeCheckOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                context.packageName
            )
        } else {
            @Suppress("DEPRECATION")
            appOps.checkOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                context.packageName
            )
        }
        return mode == AppOpsManager.MODE_ALLOWED
    }

    private fun isAccessibilityEnabled(): Boolean {
        val expected = ComponentName(context, KineticAccessibilityService::class.java)
            .flattenToString()
        val enabledServices = Settings.Secure.getString(
            context.contentResolver,
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
        ) ?: return false
        val splitter = TextUtils.SimpleStringSplitter(':')
        splitter.setString(enabledServices)
        while (splitter.hasNext()) {
            val component = splitter.next()
            if (component.equals(expected, ignoreCase = true)) {
                return true
            }
        }
        return false
    }

    private fun isBatteryOptimizationIgnored(): Boolean {
        val pm = context.getSystemService(Context.POWER_SERVICE) as PowerManager
        return pm.isIgnoringBatteryOptimizations(context.packageName)
    }

    private fun isDeviceAdminActive(): Boolean {
        val dpm = context.getSystemService(Context.DEVICE_POLICY_SERVICE) as DevicePolicyManager
        val comp = ComponentName(context, KineticDeviceAdminReceiver::class.java)
        return dpm.isAdminActive(comp)
    }

    private fun openSystemSettings(target: String) {
        if (target == "device_admin") {
            val comp = ComponentName(context, KineticDeviceAdminReceiver::class.java)
            val intent = Intent(DevicePolicyManager.ACTION_ADD_DEVICE_ADMIN).apply {
                putExtra(DevicePolicyManager.EXTRA_DEVICE_ADMIN, comp)
                putExtra(
                    DevicePolicyManager.EXTRA_ADD_EXPLANATION,
                    "Activates OS-level Uninstall Protection so KINETIC cannot be uninstalled while Tamper Guard is on."
                )
            }
            try {
                activity.startActivity(intent)
            } catch (_: Exception) {
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                context.startActivity(intent)
            }
            return
        }

        val intent = when (target) {
            "usage" -> Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS)
            "accessibility" -> Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)
            "battery" -> Intent(
                Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                Uri.parse("package:${context.packageName}")
            )
            else -> Intent(Settings.ACTION_SETTINGS)
        }
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        try {
            context.startActivity(intent)
        } catch (_: Exception) {
            val fallback = Intent(Settings.ACTION_SETTINGS).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(fallback)
        }
    }
}
