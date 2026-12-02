package com.kinetic.app

import android.content.Context
import android.content.SharedPreferences
import android.os.SystemClock
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

data class AppRuleNative(
    val packageName: String,
    val mode: String, // "OPEN", "LIMIT", "SEAL"
    val dailyOpenCap: Int,
    val sessionMinutes: Int,
    val cooldownMinutes: Int
)

data class SurgicalConfigNative(
    val blockYoutubeShorts: Boolean,
    val blockInstagramReels: Boolean,
    val blockInAppBrowsers: Boolean
)

data class TamperConfigNative(
    val blockForceStopUninstall: Boolean,
    val blockAccessibilityToggle: Boolean,
    val blockDateTimeChanges: Boolean,
    val blockSplitScreen: Boolean,
    val blockSettingsDuringLock: Boolean
)

data class FocusSessionNative(
    val active: Boolean,
    val mode: String, // "BLOCKLIST" or "ALLOWLIST"
    val strictCooldown: Boolean,
    val startedAtElapsedMs: Long,
    val endElapsedRealtimeMs: Long,
    val remainingMsBackup: Long,
    val durationMinutes: Int,
    val punishmentMinutesIncluded: Int,
    val allowlistPackages: Set<String>,
    val cooldownUnlockRequestedAtElapsedMs: Long // 0 if not requested
)

data class VaultLockNative(
    val active: Boolean,
    val endElapsedRealtimeMs: Long,
    val remainingMsBackup: Long,
    val durationMinutes: Int,
    val cooldownRequestedAtElapsedMs: Long // 0 if not requested
)

class KineticPrefs(context: Context) {
    private val prefs: SharedPreferences =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    companion object {
        private const val PREFS_NAME = "kinetic_engine_prefs"
        private const val KEY_RULES = "app_rules_json"
        private const val KEY_SURGICAL = "surgical_config_json"
        private const val KEY_TAMPER = "tamper_config_json"
        private const val KEY_EMERGENCY_DOCK = "emergency_dock_json"
        private const val KEY_FOCUS = "focus_session_json"
        private const val KEY_VAULT = "vault_lock_json"
        private const val KEY_PENDING_COMPLETED = "pending_completed_focus_json"
        private const val KEY_PENALTY_PACKAGES = "penalty_blocked_packages_json"
        private const val KEY_PENALTY_DATE = "penalty_blocked_date"
        private const val KEY_DAILY_OPENS = "daily_opens_json"
        private const val KEY_DAILY_OPENS_DATE = "daily_opens_date"
        private const val KEY_IMPULSES_DEFLECTED = "impulses_deflected_total"
        private const val KEY_IMPULSES_TODAY = "impulses_deflected_today"
        private const val KEY_IMPULSES_DATE = "impulses_date"
        private const val KEY_COOLDOWNS = "app_cooldowns_elapsed_json"
        private const val KEY_GRANTED_SESSIONS = "app_granted_sessions_elapsed_json"
        const val STRICT_COOLDOWN_MS = 15L * 60L * 1000L
        const val VAULT_COOLDOWN_MS = 30L * 60L * 1000L
    }

    fun todayKey(): String =
        SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())

    // --- APP RULES ---
    fun saveRules(rules: List<AppRuleNative>) {
        val arr = JSONArray()
        for (rule in rules) {
            val obj = JSONObject()
            obj.put("packageName", rule.packageName)
            obj.put("mode", rule.mode)
            obj.put("dailyOpenCap", rule.dailyOpenCap)
            obj.put("sessionMinutes", rule.sessionMinutes)
            obj.put("cooldownMinutes", rule.cooldownMinutes)
            arr.put(obj)
            if (rule.mode == "OPEN") {
                clearAppSessionExpiry(rule.packageName)
                clearAppCooldownExpiry(rule.packageName)
            }
        }
        prefs.edit().putString(KEY_RULES, arr.toString()).apply()
    }

    fun getRulesMap(): Map<String, AppRuleNative> {
        val raw = prefs.getString(KEY_RULES, "[]") ?: "[]"
        val map = mutableMapOf<String, AppRuleNative>()
        try {
            val arr = JSONArray(raw)
            for (i in 0 until arr.length()) {
                val obj = arr.getJSONObject(i)
                val pkg = obj.getString("packageName")
                map[pkg] = AppRuleNative(
                    packageName = pkg,
                    mode = obj.optString("mode", "OPEN"),
                    dailyOpenCap = obj.optInt("dailyOpenCap", 5),
                    sessionMinutes = obj.optInt("sessionMinutes", 5),
                    cooldownMinutes = obj.optInt("cooldownMinutes", 20)
                )
            }
        } catch (_: Exception) {
        }
        return map
    }

    // --- SURGICAL BLOCKERS ---
    fun saveSurgicalConfig(config: SurgicalConfigNative) {
        val obj = JSONObject()
        obj.put("blockYoutubeShorts", config.blockYoutubeShorts)
        obj.put("blockInstagramReels", config.blockInstagramReels)
        obj.put("blockInAppBrowsers", config.blockInAppBrowsers)
        prefs.edit().putString(KEY_SURGICAL, obj.toString()).apply()
    }

    fun getSurgicalConfig(): SurgicalConfigNative {
        val raw = prefs.getString(KEY_SURGICAL, null) ?: return SurgicalConfigNative(
            blockYoutubeShorts = false,
            blockInstagramReels = false,
            blockInAppBrowsers = false
        )
        return try {
            val obj = JSONObject(raw)
            SurgicalConfigNative(
                blockYoutubeShorts = obj.optBoolean("blockYoutubeShorts", false),
                blockInstagramReels = obj.optBoolean("blockInstagramReels", false),
                blockInAppBrowsers = obj.optBoolean("blockInAppBrowsers", false)
            )
        } catch (_: Exception) {
            SurgicalConfigNative(false, false, false)
        }
    }

    // --- TAMPER GUARD ---
    fun saveTamperConfig(config: TamperConfigNative) {
        val obj = JSONObject()
        obj.put("blockForceStopUninstall", config.blockForceStopUninstall)
        obj.put("blockAccessibilityToggle", config.blockAccessibilityToggle)
        obj.put("blockDateTimeChanges", config.blockDateTimeChanges)
        obj.put("blockSplitScreen", config.blockSplitScreen)
        obj.put("blockSettingsDuringLock", config.blockSettingsDuringLock)
        prefs.edit().putString(KEY_TAMPER, obj.toString()).apply()
    }

    fun getTamperConfig(): TamperConfigNative {
        val raw = prefs.getString(KEY_TAMPER, null) ?: return TamperConfigNative(
            blockForceStopUninstall = false,
            blockAccessibilityToggle = false,
            blockDateTimeChanges = false,
            blockSplitScreen = false,
            blockSettingsDuringLock = false
        )
        return try {
            val obj = JSONObject(raw)
            TamperConfigNative(
                blockForceStopUninstall = obj.optBoolean("blockForceStopUninstall", false),
                blockAccessibilityToggle = obj.optBoolean("blockAccessibilityToggle", false),
                blockDateTimeChanges = obj.optBoolean("blockDateTimeChanges", false),
                blockSplitScreen = obj.optBoolean("blockSplitScreen", false),
                blockSettingsDuringLock = obj.optBoolean("blockSettingsDuringLock", false)
            )
        } catch (_: Exception) {
            TamperConfigNative(false, false, false, false, false)
        }
    }

    // --- EMERGENCY UTILITY DOCK ---
    fun saveEmergencyDock(packages: List<String>) {
        val arr = JSONArray()
        packages.take(5).forEach { arr.put(it) }
        prefs.edit().putString(KEY_EMERGENCY_DOCK, arr.toString()).apply()
    }

    fun getEmergencyDock(): List<String> {
        val raw = prefs.getString(KEY_EMERGENCY_DOCK, "[]") ?: "[]"
        val list = mutableListOf<String>()
        try {
            val arr = JSONArray(raw)
            for (i in 0 until arr.length()) {
                list.add(arr.getString(i))
            }
        } catch (_: Exception) {
        }
        return list
    }

    // --- FULL-DAY CAT NEGLECT PENALTY BLOCKS ---
    fun savePenaltyBlocks(dateKey: String, packages: List<String>) {
        val arr = JSONArray()
        packages.forEach { arr.put(it) }
        prefs.edit()
            .putString(KEY_PENALTY_DATE, dateKey)
            .putString(KEY_PENALTY_PACKAGES, arr.toString())
            .apply()
    }

    fun getActivePenaltyPackagesForToday(): Set<String> {
        val storedDate = prefs.getString(KEY_PENALTY_DATE, "") ?: ""
        if (storedDate != todayKey()) return emptySet()
        val raw = prefs.getString(KEY_PENALTY_PACKAGES, "[]") ?: "[]"
        val set = mutableSetOf<String>()
        try {
            val arr = JSONArray(raw)
            for (i in 0 until arr.length()) {
                set.add(arr.getString(i))
            }
        } catch (_: Exception) {
        }
        return set
    }

    // --- PENDING COMPLETED FOCUS SESSIONS (FOR ACCURATE TELEMETRY & COINS) ---
    fun enqueueCompletedSession(
        durationMinutes: Int,
        mode: String,
        completedFull: Boolean,
        punishmentIncluded: Int
    ) {
        if (durationMinutes <= 0) return
        val raw = prefs.getString(KEY_PENDING_COMPLETED, "[]") ?: "[]"
        val arr = try {
            JSONArray(raw)
        } catch (_: Exception) {
            JSONArray()
        }
        val obj = JSONObject()
        obj.put("durationMinutes", durationMinutes)
        obj.put("mode", mode)
        obj.put("completedFull", completedFull)
        obj.put("punishmentIncluded", punishmentIncluded)
        obj.put("timestampMs", System.currentTimeMillis())
        arr.put(obj)
        prefs.edit().putString(KEY_PENDING_COMPLETED, arr.toString()).apply()
    }

    fun consumePendingCompletedSessions(): List<Map<String, Any>> {
        // First trigger getFocusSession() so any naturally expired session gets enqueued
        getFocusSession()
        val raw = prefs.getString(KEY_PENDING_COMPLETED, "[]") ?: "[]"
        val list = mutableListOf<Map<String, Any>>()
        try {
            val arr = JSONArray(raw)
            for (i in 0 until arr.length()) {
                val obj = arr.getJSONObject(i)
                list.add(
                    mapOf(
                        "durationMinutes" to obj.optInt("durationMinutes", 0),
                        "mode" to obj.optString("mode", "BLOCKLIST"),
                        "completedFull" to obj.optBoolean("completedFull", true),
                        "punishmentIncluded" to obj.optInt("punishmentIncluded", 0),
                        "timestampMs" to obj.optLong("timestampMs", System.currentTimeMillis())
                    )
                )
            }
        } catch (_: Exception) {
        }
        if (list.isNotEmpty()) {
            prefs.edit().putString(KEY_PENDING_COMPLETED, "[]").apply()
        }
        return list
    }

    // --- FOCUS SESSION (MONOTONIC CLOCK) ---
    fun saveFocusSession(session: FocusSessionNative) {
        val obj = JSONObject()
        obj.put("active", session.active)
        obj.put("mode", session.mode)
        obj.put("strictCooldown", session.strictCooldown)
        obj.put("startedAtElapsedMs", session.startedAtElapsedMs)
        obj.put("endElapsedRealtimeMs", session.endElapsedRealtimeMs)
        obj.put("remainingMsBackup", session.remainingMsBackup)
        obj.put("durationMinutes", session.durationMinutes)
        obj.put("punishmentMinutesIncluded", session.punishmentMinutesIncluded)
        obj.put("cooldownUnlockRequestedAtElapsedMs", session.cooldownUnlockRequestedAtElapsedMs)
        val arr = JSONArray()
        session.allowlistPackages.forEach { arr.put(it) }
        obj.put("allowlistPackages", arr)
        prefs.edit().putString(KEY_FOCUS, obj.toString()).apply()
    }

    fun getFocusSession(): FocusSessionNative {
        val raw = prefs.getString(KEY_FOCUS, null) ?: return inactiveFocus()
        return try {
            val obj = JSONObject(raw)
            val allowSet = mutableSetOf<String>()
            val arr = obj.optJSONArray("allowlistPackages")
            if (arr != null) {
                for (i in 0 until arr.length()) {
                    allowSet.add(arr.getString(i))
                }
            }
            val active = obj.optBoolean("active", false)
            val startedElapsed = obj.optLong("startedAtElapsedMs", 0L)
            val endElapsed = obj.optLong("endElapsedRealtimeMs", 0L)
            val durationMin = obj.optInt("durationMinutes", 25)
            val mode = obj.optString("mode", "BLOCKLIST")
            val punishmentMin = obj.optInt("punishmentMinutesIncluded", 0)
            val now = SystemClock.elapsedRealtime()

            // Natural completion reached!
            if (active && endElapsed <= now) {
                enqueueCompletedSession(
                    durationMinutes = durationMin,
                    mode = mode,
                    completedFull = true,
                    punishmentIncluded = punishmentMin
                )
                val cleared = inactiveFocus()
                saveFocusSession(cleared)
                return cleared
            }

            // Cooldown early-cancel matured! Log only actual elapsed full minutes, NOT full planned duration
            val cooldownReq = obj.optLong("cooldownUnlockRequestedAtElapsedMs", 0L)
            if (active && cooldownReq > 0L && (now - cooldownReq) >= STRICT_COOLDOWN_MS) {
                val elapsedMin = if (startedElapsed > 0L) {
                    ((now - startedElapsed).coerceAtLeast(0L) / 60000L).toInt()
                        .coerceAtMost(durationMin)
                } else {
                    0
                }
                if (elapsedMin >= 1) {
                    enqueueCompletedSession(
                        durationMinutes = elapsedMin,
                        mode = mode,
                        completedFull = false,
                        punishmentIncluded = 0
                    )
                }
                val cleared = inactiveFocus()
                saveFocusSession(cleared)
                return cleared
            }

            FocusSessionNative(
                active = active,
                mode = mode,
                strictCooldown = obj.optBoolean("strictCooldown", false),
                startedAtElapsedMs = startedElapsed,
                endElapsedRealtimeMs = endElapsed,
                remainingMsBackup = if (active) (endElapsed - now).coerceAtLeast(0L) else 0L,
                durationMinutes = durationMin,
                punishmentMinutesIncluded = punishmentMin,
                allowlistPackages = allowSet,
                cooldownUnlockRequestedAtElapsedMs = cooldownReq
            )
        } catch (_: Exception) {
            inactiveFocus()
        }
    }

    fun updateFocusHeartbeat() {
        val session = getFocusSession()
        if (session.active) {
            val remaining = (session.endElapsedRealtimeMs - SystemClock.elapsedRealtime()).coerceAtLeast(0L)
            saveFocusSession(session.copy(remainingMsBackup = remaining))
        }
        updateVaultHeartbeat()
    }
    // --- MONOTONIC VAULT LOCK (FREEZES RULES & GUARD TOGGLES) ---
    fun saveVaultLock(vault: VaultLockNative) {
        val obj = JSONObject()
        obj.put("active", vault.active)
        obj.put("endElapsedRealtimeMs", vault.endElapsedRealtimeMs)
        obj.put("remainingMsBackup", vault.remainingMsBackup)
        obj.put("durationMinutes", vault.durationMinutes)
        obj.put("cooldownRequestedAtElapsedMs", vault.cooldownRequestedAtElapsedMs)
        prefs.edit().putString(KEY_VAULT, obj.toString()).apply()
    }

    fun getVaultLock(): VaultLockNative {
        val raw = prefs.getString(KEY_VAULT, null) ?: return inactiveVault()
        return try {
            val obj = JSONObject(raw)
            val active = obj.optBoolean("active", false)
            val endElapsed = obj.optLong("endElapsedRealtimeMs", 0L)
            val durationMin = obj.optInt("durationMinutes", 720)
            val cooldownReq = obj.optLong("cooldownRequestedAtElapsedMs", 0L)
            val now = SystemClock.elapsedRealtime()

            if (active && endElapsed <= now) {
                val cleared = inactiveVault()
                saveVaultLock(cleared)
                return cleared
            }
            if (active && cooldownReq > 0L && (now - cooldownReq) >= VAULT_COOLDOWN_MS) {
                val cleared = inactiveVault()
                saveVaultLock(cleared)
                return cleared
            }

            VaultLockNative(
                active = active,
                endElapsedRealtimeMs = endElapsed,
                remainingMsBackup = if (active) (endElapsed - now).coerceAtLeast(0L) else 0L,
                durationMinutes = durationMin,
                cooldownRequestedAtElapsedMs = cooldownReq
            )
        } catch (_: Exception) {
            inactiveVault()
        }
    }

    fun inactiveVault(): VaultLockNative = VaultLockNative(
        active = false,
        endElapsedRealtimeMs = 0L,
        remainingMsBackup = 0L,
        durationMinutes = 720,
        cooldownRequestedAtElapsedMs = 0L
    )

    fun updateVaultHeartbeat() {
        val vault = getVaultLock()
        if (vault.active) {
            val rem = (vault.endElapsedRealtimeMs - SystemClock.elapsedRealtime()).coerceAtLeast(0L)
            saveVaultLock(vault.copy(remainingMsBackup = rem))
        }
    }

    fun restoreVaultAfterReboot() {
        val raw = prefs.getString(KEY_VAULT, null) ?: return
        try {
            val obj = JSONObject(raw)
            val active = obj.optBoolean("active", false)
            val remBackup = obj.optLong("remainingMsBackup", 0L)
            if (!active || remBackup <= 0L) {
                saveVaultLock(inactiveVault())
                return
            }
            val now = SystemClock.elapsedRealtime()
            saveVaultLock(
                VaultLockNative(
                    active = true,
                    endElapsedRealtimeMs = now + remBackup,
                    remainingMsBackup = remBackup,
                    durationMinutes = obj.optInt("durationMinutes", 720),
                    cooldownRequestedAtElapsedMs = 0L
                )
            )
        } catch (_: Exception) {
        }
    }


    fun restoreFocusAfterReboot() {
        val raw = prefs.getString(KEY_FOCUS, null) ?: return
        try {
            val obj = JSONObject(raw)
            val active = obj.optBoolean("active", false)
            val remainingBackup = obj.optLong("remainingMsBackup", 0L)
            if (!active || remainingBackup <= 0L) {
                saveFocusSession(inactiveFocus())
                return
            }
            val now = SystemClock.elapsedRealtime()
            val durationMin = obj.optInt("durationMinutes", 25)
            val totalDurationMs = durationMin.toLong() * 60L * 1000L
            val elapsedAlready = (totalDurationMs - remainingBackup).coerceAtLeast(0L)
            val allowSet = mutableSetOf<String>()
            val arr = obj.optJSONArray("allowlistPackages")
            if (arr != null) {
                for (i in 0 until arr.length()) {
                    allowSet.add(arr.getString(i))
                }
            }
            saveFocusSession(
                FocusSessionNative(
                    active = true,
                    mode = obj.optString("mode", "BLOCKLIST"),
                    strictCooldown = obj.optBoolean("strictCooldown", false),
                    startedAtElapsedMs = (now - elapsedAlready).coerceAtLeast(0L),
                    endElapsedRealtimeMs = now + remainingBackup,
                    remainingMsBackup = remainingBackup,
                    durationMinutes = durationMin,
                    punishmentMinutesIncluded = obj.optInt("punishmentMinutesIncluded", 0),
                    allowlistPackages = allowSet,
                    cooldownUnlockRequestedAtElapsedMs = 0L
                )
            )
            prefs.edit()
                .remove(KEY_GRANTED_SESSIONS)
                .remove(KEY_COOLDOWNS)
                .apply()
        } catch (_: Exception) {
        }
        restoreVaultAfterReboot()
    }

    fun inactiveFocus(): FocusSessionNative = FocusSessionNative(
        active = false,
        mode = "BLOCKLIST",
        strictCooldown = false,
        startedAtElapsedMs = 0L,
        endElapsedRealtimeMs = 0L,
        remainingMsBackup = 0L,
        durationMinutes = 25,
        punishmentMinutesIncluded = 0,
        allowlistPackages = emptySet(),
        cooldownUnlockRequestedAtElapsedMs = 0L
    )

    // --- DAILY OPENS COUNTER ---
    private fun ensureOpensDateCurrent() {
        val today = todayKey()
        if (prefs.getString(KEY_DAILY_OPENS_DATE, "") != today) {
            prefs.edit()
                .putString(KEY_DAILY_OPENS_DATE, today)
                .putString(KEY_DAILY_OPENS, "{}")
                .apply()
        }
    }

    fun getDailyOpensMap(): MutableMap<String, Int> {
        ensureOpensDateCurrent()
        val raw = prefs.getString(KEY_DAILY_OPENS, "{}") ?: "{}"
        val map = mutableMapOf<String, Int>()
        try {
            val obj = JSONObject(raw)
            val keys = obj.keys()
            while (keys.hasNext()) {
                val k = keys.next()
                map[k] = obj.optInt(k, 0)
            }
        } catch (_: Exception) {
        }
        return map
    }

    fun incrementDailyOpen(packageName: String): Int {
        val map = getDailyOpensMap()
        val updated = (map[packageName] ?: 0) + 1
        map[packageName] = updated
        val obj = JSONObject()
        map.forEach { (k, v) -> obj.put(k, v) }
        prefs.edit().putString(KEY_DAILY_OPENS, obj.toString()).apply()
        return updated
    }

    // --- PER-APP MONOTONIC SESSION GRANTS & COOLDOWNS ---
    fun setAppSessionExpiry(packageName: String, expiryElapsedMs: Long) {
        val obj = JSONObject(prefs.getString(KEY_GRANTED_SESSIONS, "{}") ?: "{}")
        obj.put(packageName, expiryElapsedMs)
        prefs.edit().putString(KEY_GRANTED_SESSIONS, obj.toString()).apply()
    }

    fun getAppSessionExpiry(packageName: String): Long {
        val obj = JSONObject(prefs.getString(KEY_GRANTED_SESSIONS, "{}") ?: "{}")
        return obj.optLong(packageName, 0L)
    }

    fun clearAppSessionExpiry(packageName: String) {
        val obj = JSONObject(prefs.getString(KEY_GRANTED_SESSIONS, "{}") ?: "{}")
        obj.remove(packageName)
        prefs.edit().putString(KEY_GRANTED_SESSIONS, obj.toString()).apply()
    }

    fun setAppCooldownExpiry(packageName: String, expiryElapsedMs: Long) {
        val obj = JSONObject(prefs.getString(KEY_COOLDOWNS, "{}") ?: "{}")
        obj.put(packageName, expiryElapsedMs)
        prefs.edit().putString(KEY_COOLDOWNS, obj.toString()).apply()
    }

    fun getAppCooldownExpiry(packageName: String): Long {
        val obj = JSONObject(prefs.getString(KEY_COOLDOWNS, "{}") ?: "{}")
        return obj.optLong(packageName, 0L)
    }

    fun clearAppCooldownExpiry(packageName: String) {
        val obj = JSONObject(prefs.getString(KEY_COOLDOWNS, "{}") ?: "{}")
        obj.remove(packageName)
        prefs.edit().putString(KEY_COOLDOWNS, obj.toString()).apply()
    }

    // --- IMPULSES DEFLECTED ---
    private fun ensureImpulsesDateCurrent() {
        val today = todayKey()
        if (prefs.getString(KEY_IMPULSES_DATE, "") != today) {
            prefs.edit()
                .putString(KEY_IMPULSES_DATE, today)
                .putInt(KEY_IMPULSES_TODAY, 0)
                .apply()
        }
    }

    fun incrementImpulsesDeflected() {
        ensureImpulsesDateCurrent()
        val total = prefs.getInt(KEY_IMPULSES_DEFLECTED, 0) + 1
        val today = prefs.getInt(KEY_IMPULSES_TODAY, 0) + 1
        prefs.edit()
            .putInt(KEY_IMPULSES_DEFLECTED, total)
            .putInt(KEY_IMPULSES_TODAY, today)
            .apply()
    }

    fun getImpulsesTotal(): Int = prefs.getInt(KEY_IMPULSES_DEFLECTED, 0)

    fun getImpulsesToday(): Int {
        ensureImpulsesDateCurrent()
        return prefs.getInt(KEY_IMPULSES_TODAY, 0)
    }
}
