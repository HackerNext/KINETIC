package com.kinetic.app

import android.accessibilityservice.AccessibilityService
import android.animation.ValueAnimator
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.LayerDrawable
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.view.Gravity
import android.view.KeyEvent
import android.view.View
import android.view.WindowManager
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import android.view.accessibility.AccessibilityWindowInfo
import android.view.animation.LinearInterpolator
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import android.text.TextUtils
import java.util.Calendar
import java.util.Locale

class KineticAccessibilityService : AccessibilityService() {

    companion object {
        @Volatile
        var isRunning: Boolean = false
    }

    private lateinit var prefs: KineticPrefs
    private lateinit var windowManager: WindowManager
    private val mainHandler = Handler(Looper.getMainLooper())

    private var activeOverlayView: View? = null
    private var activeOverlayType: String? = null // "INTERSTITIAL" or "LOCK"
    private var activeOverlayPkg: String? = null
    private var lastForegroundPackage: String = ""
    private var lastSurgicalBackElapsed: Long = 0L
    private var lastTamperHomeElapsed: Long = 0L
    private var serviceConnectedElapsedMs: Long = 0L
    private var pendingBounceHomeRunnable: Runnable? = null
    private var overlayTickRunnable: Runnable? = null
    private var breatheAnimator: ValueAnimator? = null
    private val autoEjectRunnables = mutableMapOf<String, Runnable>()
    private val launcherPackages = mutableSetOf<String>()

    private val heartbeatRunnable = object : Runnable {
        override fun run() {
            if (isRunning) {
                prefs.updateFocusHeartbeat()
                mainHandler.postDelayed(this, 15_000L)
            }
        }
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        prefs = KineticPrefs(applicationContext)
        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager
        cacheLauncherPackages()
        serviceConnectedElapsedMs = SystemClock.elapsedRealtime()
        isRunning = true
        mainHandler.post(heartbeatRunnable)
    }

    private fun cacheLauncherPackages() {
        launcherPackages.clear()
        val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
        val infos = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            packageManager.queryIntentActivities(intent, PackageManager.ResolveInfoFlags.of(0))
        } else {
            @Suppress("DEPRECATION")
            packageManager.queryIntentActivities(intent, 0)
        }
        infos.mapNotNull { it.activityInfo?.packageName }.forEach { launcherPackages.add(it) }
    }

    override fun onDestroy() {
        isRunning = false
        mainHandler.removeCallbacksAndMessages(null)
        removeActiveOverlay()
        super.onDestroy()
    }

    override fun onInterrupt() {
        removeActiveOverlay()
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null) return
        val pkg = event.packageName?.toString() ?: return
        val eventType = event.eventType
        val cls = event.className?.toString() ?: ""

        // CRITICAL FIX: Ignore events emitted by our own Accessibility Overlay!
        // Only dismiss an active overlay when the user actually navigates to KINETIC's MainActivity.
        if (pkg == applicationContext.packageName) {
            pendingBounceHomeRunnable?.let { mainHandler.removeCallbacks(it) }
            pendingBounceHomeRunnable = null
            if (eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED &&
                cls.contains("MainActivity")
            ) {
                removeActiveOverlay()
                lastForegroundPackage = pkg
            }
            return
        }

        // Ignore transient notifications, status bar shade, keyboards, and toasts
        if (pkg == "com.android.systemui" ||
            pkg.contains("inputmethod") ||
            pkg.contains("keyboard") ||
            cls == "android.widget.Toast"
        ) {
            return
        }

        // 1. Settings / Package Installer / OEM App Manager Tamper Protection
        if (isSettingsOrInstaller(pkg)) {
            if (checkTamperGuard(pkg, event)) {
                return
            }
            // If Settings wasn't blocked by tamper guard, clear any lingering app overlay
            if (eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) {
                removeActiveOverlay()
                lastForegroundPackage = pkg
            }
            return
        }

        // 2. Launcher check — ALSO intercept home-screen long-press Uninstall dialogs for KINETIC!
        if (launcherPackages.contains(pkg)) {
            if (checkLauncherUninstallDialog(event)) {
                return
            }
            if (eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) {
                lastForegroundPackage = pkg
                removeActiveOverlay()
            }
            return
        }

        // 3. Split-Screen / Multi-Window Guard
        checkSplitScreenGuard()

        // 4. Surgical Feed Blocker (YouTube Shorts, Instagram Reels/Explore, In-App Browsers)
        if (eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED ||
            eventType == AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED
        ) {
            if (checkSurgicalFeedBlocker(pkg, cls)) {
                return
            }
        }

        // 5. App Interception on Window State Change
        if (eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) {
            lastForegroundPackage = pkg
            evaluateAppPolicy(pkg)
        }
    }

    private fun evaluateAppPolicy(pkg: String) {
        val emergencyDock = prefs.getEmergencyDock()
        if (emergencyDock.contains(pkg)) {
            removeActiveOverlay()
            return
        }

        // Full-day Cat Neglect Penalty Check (blocks yesterday's top apps until midnight)
        val penaltyPackages = prefs.getActivePenaltyPackagesForToday()
        if (penaltyPackages.contains(pkg)) {
            val midnightCal = Calendar.getInstance().apply {
                add(Calendar.DAY_OF_YEAR, 1)
                set(Calendar.HOUR_OF_DAY, 0)
                set(Calendar.MINUTE, 0)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }
            val msUntilMidnight = (midnightCal.timeInMillis - System.currentTimeMillis()).coerceAtLeast(60_000L)
            showHardLockOverlay(
                blockedPkg = pkg,
                reason = "CAT CARE PENALTY · FULL DAY SEAL",
                remainingMs = msUntilMidnight,
                showCooldownTrigger = false
            )
            return
        }

        val focus = prefs.getFocusSession()
        val rules = prefs.getRulesMap()
        val rule = rules[pkg]
        val now = SystemClock.elapsedRealtime()

        if (focus.active) {
            if (focus.mode == "ALLOWLIST") {
                if (!focus.allowlistPackages.contains(pkg)) {
                    showHardLockOverlay(
                        blockedPkg = pkg,
                        reason = "EXAM ALLOWLIST ACTIVE",
                        remainingMs = (focus.endElapsedRealtimeMs - now).coerceAtLeast(0L),
                        showCooldownTrigger = focus.strictCooldown
                    )
                    return
                }
            } else {
                if (rule != null && (rule.mode == "SEAL" || rule.mode == "LIMIT")) {
                    showHardLockOverlay(
                        blockedPkg = pkg,
                        reason = "DEEP FOCUS LOCKDOWN",
                        remainingMs = (focus.endElapsedRealtimeMs - now).coerceAtLeast(0L),
                        showCooldownTrigger = focus.strictCooldown
                    )
                    return
                }
            }
        }

        if (rule == null || rule.mode == "OPEN") {
            removeActiveOverlay()
            return
        }

        if (rule.mode == "SEAL") {
            showHardLockOverlay(
                blockedPkg = pkg,
                reason = "APP SEALED BY RULE",
                remainingMs = 0L,
                showCooldownTrigger = false
            )
            return
        }

        if (rule.mode == "LIMIT") {
            val grantedUntil = prefs.getAppSessionExpiry(pkg)
            if (grantedUntil > now) {
                removeActiveOverlay()
                scheduleAutoEject(pkg, grantedUntil - now, rule.cooldownMinutes)
                return
            }

            val cooldownUntil = prefs.getAppCooldownExpiry(pkg)
            if (cooldownUntil > now) {
                showHardLockOverlay(
                    blockedPkg = pkg,
                    reason = "SESSION COOLDOWN ACTIVE",
                    remainingMs = cooldownUntil - now,
                    showCooldownTrigger = false
                )
                return
            }

            val opensToday = prefs.getDailyOpensMap()[pkg] ?: 0
            if (opensToday >= rule.dailyOpenCap) {
                showHardLockOverlay(
                    blockedPkg = pkg,
                    reason = "DAILY CAP REACHED ($opensToday/${rule.dailyOpenCap})",
                    remainingMs = 0L,
                    showCooldownTrigger = false
                )
                return
            }

            showInterstitialOverlay(pkg, rule)
        }
    }

    private fun scheduleAutoEject(pkg: String, delayMs: Long, cooldownMinutes: Int) {
        autoEjectRunnables[pkg]?.let { mainHandler.removeCallbacks(it) }
        val runnable = Runnable {
            prefs.clearAppSessionExpiry(pkg)
            val cooldownMs = cooldownMinutes.toLong() * 60L * 1000L
            val now = SystemClock.elapsedRealtime()
            if (cooldownMs > 0L) {
                prefs.setAppCooldownExpiry(pkg, now + cooldownMs)
            }
            if (lastForegroundPackage == pkg) {
                showHardLockOverlay(
                    blockedPkg = pkg,
                    reason = "MICRO-SESSION EXPIRED",
                    remainingMs = cooldownMs,
                    showCooldownTrigger = false
                )
            }
        }
        autoEjectRunnables[pkg] = runnable
        mainHandler.postDelayed(runnable, delayMs.coerceAtLeast(1000L))
    }

    // --- SURGICAL FEED BLOCKER ---
    private fun checkSurgicalFeedBlocker(pkg: String, className: String): Boolean {
        val cfg = prefs.getSurgicalConfig()
        val now = SystemClock.elapsedRealtime()
        if (now - lastSurgicalBackElapsed < 650L) return false

        val root = rootInActiveWindow ?: return false

        if (cfg.blockYoutubeShorts && pkg == "com.google.android.youtube") {
            val shortIds = listOf(
                "com.google.android.youtube:id/reel_recycler",
                "com.google.android.youtube:id/reel_watch_fragment_root",
                "com.google.android.youtube:id/reel_player_page_container",
                "com.google.android.youtube:id/shorts_pivot_button"
            )
            for (id in shortIds) {
                val found = root.findAccessibilityNodeInfosByViewId(id)
                if (!found.isNullOrEmpty() && found.any { it.isVisibleToUser }) {
                    triggerSurgicalBack()
                    return true
                }
            }
        }

        if (cfg.blockInstagramReels && pkg == "com.instagram.android") {
            val reelIds = listOf(
                "com.instagram.android:id/clips_viewer_view_pager",
                "com.instagram.android:id/clips_video_container",
                "com.instagram.android:id/explore_grid_container",
                "com.instagram.android:id/destination_hscroll"
            )
            for (id in reelIds) {
                val found = root.findAccessibilityNodeInfosByViewId(id)
                if (!found.isNullOrEmpty() && found.any { it.isVisibleToUser }) {
                    triggerSurgicalBack()
                    return true
                }
            }
        }

        if (cfg.blockInAppBrowsers) {
            val socialHosts = setOf(
                "com.instagram.android",
                "com.facebook.katana",
                "com.twitter.android",
                "com.zhiliaoapp.musically",
                "com.reddit.frontpage"
            )
            if (socialHosts.contains(pkg)) {
                val lowerClass = className.lowercase(Locale.US)
                if (lowerClass.contains("customtab") ||
                    lowerClass.contains("browseractivity") ||
                    lowerClass.contains("inappbrowser") ||
                    lowerClass.contains("webviewactivity")
                ) {
                    triggerSurgicalBack()
                    return true
                }
            }
        }
        return false
    }

    private fun triggerSurgicalBack() {
        lastSurgicalBackElapsed = SystemClock.elapsedRealtime()
        performGlobalAction(GLOBAL_ACTION_BACK)
    }

    // --- SETTINGS & UNINSTALL TAMPER GUARD ---
    private fun checkLauncherUninstallDialog(event: AccessibilityEvent): Boolean {
        val now = SystemClock.elapsedRealtime()
        if (now - serviceConnectedElapsedMs < 3000L) return false
        val activePkg = rootInActiveWindow?.packageName?.toString() ?: ""
        if (activePkg == applicationContext.packageName) return false

        val tamper = prefs.getTamperConfig()
        val focus = prefs.getFocusSession()
        val vault = prefs.getVaultLock()
        if (!tamper.blockForceStopUninstall && !focus.active && !vault.active) return false

        // Only inspect actual popups / dialogs on the launcher, never the normal app drawer or home screen
        val cls = (event.className?.toString() ?: "").lowercase(Locale.US)
        val isDialogLike = cls.contains("dialog") || cls.contains("popup") || cls.contains("alert") || cls.contains("sheet")
        if (!isDialogLike) return false

        val text = collectActiveWindowText(event)
        if (text.contains("kinetic") &&
            (text.contains("uninstall") || text.contains("remove app") || text.contains("delete app"))
        ) {
            bounceTamper()
            return true
        }
        return false
    }

    private fun checkTamperGuard(pkg: String, event: AccessibilityEvent): Boolean {
        val now = SystemClock.elapsedRealtime()
        // Grace period right after enabling Accessibility so the user isn't kicked into a closing loop
        if (now - serviceConnectedElapsedMs < 3000L) return false

        // Verify KINETIC itself is NOT the active foreground window (prevents stale Settings events from closing KINETIC!)
        val activePkg = rootInActiveWindow?.packageName?.toString() ?: ""
        if (activePkg == applicationContext.packageName) return false
        if (activePkg.isNotEmpty() && !isSettingsOrInstaller(activePkg)) return false

        val tamper = prefs.getTamperConfig()
        val focus = prefs.getFocusSession()
        val vault = prefs.getVaultLock()
        val strictLocked = focus.active || vault.active

        // If user enabled "Block Entire Settings App During Lock" (or during active lock), bounce immediately
        if (tamper.blockSettingsDuringLock &&
            (strictLocked || prefs.getRulesMap().values.any { it.mode != "OPEN" })
        ) {
            bounceTamper()
            return true
        }

        val anyGuardEnabled = tamper.blockForceStopUninstall ||
            tamper.blockAccessibilityToggle ||
            tamper.blockDateTimeChanges ||
            strictLocked

        if (!anyGuardEnabled) return false

        val screenText = collectActiveWindowText(event)
        val lowerPkg = pkg.lowercase(Locale.US)
        val lowerCls = (event.className?.toString() ?: "").lowercase(Locale.US)

        // 1. Force-stop, Uninstall, App Info, or Device Admin deactivation for KINETIC
        val isInstallerPkg = lowerPkg.contains("packageinstaller") ||
            lowerPkg.contains("appdetail") ||
            lowerPkg.contains("appmanager") ||
            lowerCls.contains("uninstaller") ||
            lowerCls.contains("installedappdetails") ||
            lowerCls.contains("deviceadminadd") || lowerCls.contains("deviceadmin")

        val mentionsKinetic = screenText.contains("kinetic")

        val shouldBlockForceStopOrUninstall = (tamper.blockForceStopUninstall || strictLocked) &&
            (
                (mentionsKinetic && (
                    isInstallerPkg ||
                        screenText.contains("force stop") ||
                        screenText.contains("uninstall") ||
                        screenText.contains("app info") ||
                        screenText.contains("disable") ||
                        screenText.contains("clear data") ||
                        screenText.contains("clear storage") ||
                        screenText.contains("deactivate") ||
                        screenText.contains("device admin")
                    )) ||
                    (lowerCls.contains("deviceadmin") && mentionsKinetic)
                )

        // 2. Accessibility settings protection
        val shouldBlockAccessibility = (tamper.blockAccessibilityToggle || strictLocked) &&
            (
                lowerCls.contains("accessibility") ||
                    (screenText.contains("accessibility") && (
                        mentionsKinetic ||
                            screenText.contains("downloaded apps") ||
                            screenText.contains("installed apps") ||
                            screenText.contains("use kinetic") ||
                            screenText.contains("shield engine")
                        ))
                )

        // 3. Date & Time tamper protection
        val shouldBlockDateTime = (tamper.blockDateTimeChanges || strictLocked) &&
            (
                lowerCls.contains("datetime") ||
                    screenText.contains("date & time") ||
                    screenText.contains("date and time") ||
                    screenText.contains("set time automatically") ||
                    screenText.contains("set date")
                )

        if (shouldBlockForceStopOrUninstall || shouldBlockAccessibility || shouldBlockDateTime) {
            bounceTamper()
            return true
        }
        return false
    }

    private fun bounceTamper() {
        val now = SystemClock.elapsedRealtime()
        if (now - lastTamperHomeElapsed < 500L) return
        val activePkg = rootInActiveWindow?.packageName?.toString() ?: ""
        if (activePkg == applicationContext.packageName) return

        lastTamperHomeElapsed = now
        removeActiveOverlay()
        performGlobalAction(GLOBAL_ACTION_BACK)
        pendingBounceHomeRunnable?.let { mainHandler.removeCallbacks(it) }
        val homeTask = Runnable {
            val currentTop = rootInActiveWindow?.packageName?.toString() ?: ""
            if (currentTop != applicationContext.packageName &&
                (currentTop.isEmpty() || isSettingsOrInstaller(currentTop) || launcherPackages.contains(currentTop))
            ) {
                performGlobalAction(GLOBAL_ACTION_HOME)
            }
        }
        pendingBounceHomeRunnable = homeTask
        mainHandler.postDelayed(homeTask, 90L)
    }

    private fun checkSplitScreenGuard() {
        val tamper = prefs.getTamperConfig()
        if (!tamper.blockSplitScreen) return
        val focus = prefs.getFocusSession()
        if (!focus.active) return

        val appWindows = windows?.count {
            it.type == AccessibilityWindowInfo.TYPE_APPLICATION
        } ?: 0

        if (appWindows > 1) {
            val now = SystemClock.elapsedRealtime()
            if (now - lastTamperHomeElapsed > 800L) {
                lastTamperHomeElapsed = now
                performGlobalAction(GLOBAL_ACTION_HOME)
            }
        }
    }

    private fun collectActiveWindowText(event: AccessibilityEvent): String {
        val sb = StringBuilder()
        event.text?.forEach { sb.append(it).append(' ') }
        event.contentDescription?.let { sb.append(it).append(' ') }

        var visited = 0
        fun walk(node: AccessibilityNodeInfo?, depth: Int) {
            if (node == null || depth > 24 || visited > 320) return
            visited++
            node.text?.let { sb.append(it).append(' ') }
            node.contentDescription?.let { sb.append(it).append(' ') }
            for (i in 0 until node.childCount) {
                walk(node.getChild(i), depth + 1)
                if (visited > 320) break
            }
        }

        val root = rootInActiveWindow
        if (root != null && root.packageName?.toString() != applicationContext.packageName) {
            walk(root, 0)
        }

        // Only scan other windows if they belong to the same system/settings package (never KINETIC!)
        val eventPkg = event.packageName?.toString() ?: ""
        windows?.forEach { win ->
            val wRoot = win.root
            val wPkg = wRoot?.packageName?.toString() ?: ""
            if (visited <= 320 && wRoot != null && wPkg == eventPkg && wPkg != applicationContext.packageName) {
                walk(wRoot, 0)
            }
        }

        return sb.toString().lowercase(Locale.US)
    }

    // --- NEO-BRUTALIST NATIVE OVERLAYS ---
    private fun dp(value: Int): Int =
        (value * resources.displayMetrics.density).toInt()

    private fun brutalBox(
        fillColor: Int,
        borderColor: Int,
        shadowColor: Int,
        borderDp: Int = 3,
        shadowDp: Int = 4
    ): LayerDrawable {
        val shadow = GradientDrawable().apply {
            shape = GradientDrawable.RECTANGLE
            setColor(shadowColor)
        }
        val body = GradientDrawable().apply {
            shape = GradientDrawable.RECTANGLE
            setColor(fillColor)
            setStroke(dp(borderDp), borderColor)
        }
        val layer = LayerDrawable(arrayOf(shadow, body))
        val s = dp(shadowDp)
        layer.setLayerInset(0, s, s, 0, 0)
        layer.setLayerInset(1, 0, 0, s, s)
        return layer
    }

    private fun applyBrutalStyle(
        view: View,
        fillColor: Int,
        borderColor: Int,
        shadowColor: Int,
        padH: Int,
        padV: Int,
        borderDp: Int = 3,
        shadowDp: Int = 4
    ) {
        // IMPORTANT: set background FIRST, then setPadding so LayerDrawable insets never wipe padding
        view.background = brutalBox(fillColor, borderColor, shadowColor, borderDp, shadowDp)
        view.setPadding(dp(padH), dp(padV), dp(padH + shadowDp), dp(padV + shadowDp))
    }

    private fun wrapRootWithBackGuard(content: View, bgColor: Int): View {
        val scroll = ScrollView(this).apply {
            isFillViewport = true
            setBackgroundColor(bgColor)
            isFocusableInTouchMode = true
            setOnKeyListener { _, keyCode, keyEvent ->
                if (keyCode == KeyEvent.KEYCODE_BACK && keyEvent.action == KeyEvent.ACTION_UP) {
                    removeActiveOverlay()
                    performGlobalAction(GLOBAL_ACTION_HOME)
                    true
                } else {
                    false
                }
            }
        }
        scroll.addView(
            content,
            FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.WRAP_CONTENT
            )
        )
        return scroll
    }

    private fun showInterstitialOverlay(pkg: String, rule: AppRuleNative) {
        mainHandler.post {
            if (activeOverlayView != null &&
                activeOverlayType == "INTERSTITIAL" &&
                activeOverlayPkg == pkg
            ) {
                return@post
            }
            removeActiveOverlayInternal()

            val bgPitch = Color.parseColor("#0D0D0D")
            val surfaceCharcoal = Color.parseColor("#121212")
            val accentYellow = Color.parseColor("#FCD34D")
            val accentMint = Color.parseColor("#4ADE80")
            val starkWhite = Color.WHITE
            val pureBlack = Color.BLACK

            var selectedIntent = "Check Message"
            var selectedMinutes = rule.sessionMinutes.coerceIn(2, 10)
            var breatheRemainingSec = 8

            val content = LinearLayout(this).apply {
                orientation = LinearLayout.VERTICAL
                setBackgroundColor(bgPitch)
                gravity = Gravity.CENTER
                setPadding(dp(22), dp(48), dp(22), dp(36))
            }

            val badge = TextView(this).apply {
                text = "● KINETIC FRICTION INTERCEPT"
                setTextColor(pureBlack)
                textSize = 11f
                typeface = Typeface.MONOSPACE
                setTypeface(typeface, Typeface.BOLD)
            }
            applyBrutalStyle(badge, accentYellow, pureBlack, starkWhite, 12, 7, 2, 3)
            content.addView(
                badge,
                LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.WRAP_CONTENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT
                )
            )

            val appName = getAppLabel(pkg).uppercase(Locale.US)
            val title = TextView(this).apply {
                text = "PAUSE BEFORE\n$appName"
                setTextColor(starkWhite)
                textSize = 26f
                gravity = Gravity.CENTER
                typeface = Typeface.DEFAULT_BOLD
                setPadding(0, dp(22), 0, dp(12))
            }
            content.addView(title)

            // 8-Second Breathing Square Container
            val breathContainer = FrameLayout(this).apply {
                layoutParams = LinearLayout.LayoutParams(dp(150), dp(150)).apply {
                    topMargin = dp(6)
                    bottomMargin = dp(12)
                }
            }
            val breathSquare = View(this).apply {
                background = brutalBox(accentYellow, pureBlack, starkWhite, 3, 4)
                layoutParams = FrameLayout.LayoutParams(dp(84), dp(84), Gravity.CENTER)
            }
            val breathLabel = TextView(this).apply {
                text = "BREATHE\n8S"
                setTextColor(pureBlack)
                textSize = 14f
                gravity = Gravity.CENTER
                typeface = Typeface.MONOSPACE
                setTypeface(typeface, Typeface.BOLD)
                layoutParams = FrameLayout.LayoutParams(
                    FrameLayout.LayoutParams.WRAP_CONTENT,
                    FrameLayout.LayoutParams.WRAP_CONTENT,
                    Gravity.CENTER
                )
            }
            breathContainer.addView(breathSquare)
            breathContainer.addView(breathLabel)
            content.addView(breathContainer)

            breatheAnimator = ValueAnimator.ofFloat(0.80f, 1.32f).apply {
                duration = 4000L
                repeatCount = ValueAnimator.INFINITE
                repeatMode = ValueAnimator.REVERSE
                interpolator = LinearInterpolator()
                addUpdateListener { anim ->
                    val scale = anim.animatedValue as Float
                    breathSquare.scaleX = scale
                    breathSquare.scaleY = scale
                }
                start()
            }

            // Secondary Proceed Button declared early
            val proceedBtn = TextView(this).apply {
                text = "WAIT 8S TO PROCEED..."
                setTextColor(Color.parseColor("#888888"))
                textSize = 12f
                gravity = Gravity.CENTER
                typeface = Typeface.MONOSPACE
                setTypeface(typeface, Typeface.BOLD)
                isEnabled = false
            }
            applyBrutalStyle(proceedBtn, surfaceCharcoal, starkWhite, starkWhite, 16, 14, 2, 3)

            fun updateProceedLabel() {
                if (proceedBtn.isEnabled) {
                    proceedBtn.text =
                        "PROCEED FOR ${selectedMinutes}M (${selectedIntent.uppercase(Locale.US)})"
                }
            }

            // Intent Tag Selector (evenly weighted so zero horizontal clipping)
            val intentHeader = TextView(this).apply {
                text = "SELECT INTENT TAG"
                setTextColor(starkWhite)
                textSize = 11f
                typeface = Typeface.MONOSPACE
                setTypeface(typeface, Typeface.BOLD)
                setPadding(0, dp(8), 0, dp(8))
            }
            content.addView(intentHeader)

            val intentRow = LinearLayout(this).apply {
                orientation = LinearLayout.HORIZONTAL
                gravity = Gravity.CENTER
            }
            val intents = listOf("Check Message", "Study Lookup", "Quick Break")
            val intentButtons = mutableListOf<TextView>()

            fun refreshIntentStyles() {
                intentButtons.forEachIndexed { idx, tv ->
                    val chosen = intents[idx] == selectedIntent
                    tv.setTextColor(if (chosen) pureBlack else starkWhite)
                    applyBrutalStyle(
                        tv,
                        fillColor = if (chosen) accentYellow else surfaceCharcoal,
                        borderColor = if (chosen) pureBlack else starkWhite,
                        shadowColor = starkWhite,
                        padH = 6,
                        padV = 9,
                        borderDp = 2,
                        shadowDp = 3
                    )
                }
                updateProceedLabel()
            }

            for (tag in intents) {
                val tv = TextView(this).apply {
                    text = tag.uppercase(Locale.US)
                    textSize = 10f
                    gravity = Gravity.CENTER
                    maxLines = 2
                    typeface = Typeface.MONOSPACE
                    setTypeface(typeface, Typeface.BOLD)
                    setOnClickListener {
                        selectedIntent = tag
                        refreshIntentStyles()
                    }
                }
                val lp = LinearLayout.LayoutParams(
                    0,
                    LinearLayout.LayoutParams.WRAP_CONTENT,
                    1f
                ).apply { setMargins(dp(4), 0, dp(4), 0) }
                intentButtons.add(tv)
                intentRow.addView(tv, lp)
            }
            refreshIntentStyles()
            content.addView(
                intentRow,
                LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT
                )
            )

            // Session Timer Selector (2m, 5m, 10m)
            val timerHeader = TextView(this).apply {
                text = "AUTO-EJECT MICRO-TIMER"
                setTextColor(starkWhite)
                textSize = 11f
                typeface = Typeface.MONOSPACE
                setTypeface(typeface, Typeface.BOLD)
                setPadding(0, dp(18), 0, dp(8))
            }
            content.addView(timerHeader)

            val timerRow = LinearLayout(this).apply {
                orientation = LinearLayout.HORIZONTAL
                gravity = Gravity.CENTER
            }
            val durations = listOf(2, 5, 10)
            val timerButtons = mutableListOf<TextView>()

            fun refreshTimerStyles() {
                timerButtons.forEachIndexed { idx, tv ->
                    val chosen = durations[idx] == selectedMinutes
                    tv.setTextColor(if (chosen) pureBlack else starkWhite)
                    applyBrutalStyle(
                        tv,
                        fillColor = if (chosen) accentYellow else surfaceCharcoal,
                        borderColor = if (chosen) pureBlack else starkWhite,
                        shadowColor = starkWhite,
                        padH = 14,
                        padV = 10,
                        borderDp = 2,
                        shadowDp = 3
                    )
                }
                updateProceedLabel()
            }

            for (mins in durations) {
                val tv = TextView(this).apply {
                    text = "${mins}M"
                    textSize = 13f
                    gravity = Gravity.CENTER
                    typeface = Typeface.MONOSPACE
                    setTypeface(typeface, Typeface.BOLD)
                    setOnClickListener {
                        selectedMinutes = mins
                        refreshTimerStyles()
                    }
                }
                val lp = LinearLayout.LayoutParams(
                    0,
                    LinearLayout.LayoutParams.WRAP_CONTENT,
                    1f
                ).apply { setMargins(dp(6), 0, dp(6), 0) }
                timerButtons.add(tv)
                timerRow.addView(tv, lp)
            }
            refreshTimerStyles()
            content.addView(
                timerRow,
                LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT
                )
            )

            // Primary Mint CTA: RETURN TO WORK
            val returnBtn = TextView(this).apply {
                text = "RETURN TO WORK"
                setTextColor(pureBlack)
                textSize = 16f
                gravity = Gravity.CENTER
                typeface = Typeface.DEFAULT_BOLD
                setOnClickListener {
                    prefs.incrementImpulsesDeflected()
                    removeActiveOverlay()
                    performGlobalAction(GLOBAL_ACTION_HOME)
                }
            }
            applyBrutalStyle(returnBtn, accentMint, pureBlack, starkWhite, 18, 16, 3, 4)
            content.addView(
                returnBtn,
                LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT
                ).apply { topMargin = dp(26) }
            )

            proceedBtn.setOnClickListener {
                val now = SystemClock.elapsedRealtime()
                val sessionMs = selectedMinutes.toLong() * 60L * 1000L
                prefs.incrementDailyOpen(pkg)
                prefs.setAppSessionExpiry(pkg, now + sessionMs)
                scheduleAutoEject(pkg, sessionMs, rule.cooldownMinutes)
                removeActiveOverlay()
            }
            content.addView(
                proceedBtn,
                LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT
                ).apply { topMargin = dp(14) }
            )

            overlayTickRunnable = object : Runnable {
                override fun run() {
                    if (breatheRemainingSec > 0) {
                        breathLabel.text = "BREATHE\n${breatheRemainingSec}S"
                        proceedBtn.text = "WAIT ${breatheRemainingSec}S TO PROCEED..."
                        breatheRemainingSec--
                        mainHandler.postDelayed(this, 1000L)
                    } else {
                        breathLabel.text = "READY"
                        proceedBtn.setTextColor(starkWhite)
                        proceedBtn.isEnabled = true
                        updateProceedLabel()
                    }
                }
            }
            mainHandler.post(overlayTickRunnable!!)

            val root = wrapRootWithBackGuard(content, bgPitch)
            attachOverlayView(root, "INTERSTITIAL", pkg)
        }
    }

    private fun showHardLockOverlay(
        blockedPkg: String,
        reason: String,
        remainingMs: Long,
        showCooldownTrigger: Boolean
    ) {
        mainHandler.post {
            if (activeOverlayView != null &&
                activeOverlayType == "LOCK" &&
                activeOverlayPkg == blockedPkg
            ) {
                return@post
            }
            removeActiveOverlayInternal()

            val bgPitch = Color.parseColor("#0D0D0D")
            val surfaceCharcoal = Color.parseColor("#121212")
            val accentYellow = Color.parseColor("#FCD34D")
            val dangerRed = Color.parseColor("#EF4444")
            val starkWhite = Color.WHITE
            val pureBlack = Color.BLACK

            // Full-screen vertically balanced container (occupies entire screen cleanly)
            val content = LinearLayout(this).apply {
                orientation = LinearLayout.VERTICAL
                setBackgroundColor(bgPitch)
                gravity = Gravity.CENTER_HORIZONTAL
                setPadding(dp(22), dp(54), dp(22), dp(36))
            }

            // Top brand label centered cleanly
            val brandTag = TextView(this).apply {
                text = "KINETIC · SHIELD ACTIVE"
                setTextColor(Color.parseColor("#9CA3AF"))
                textSize = 11f
                gravity = Gravity.CENTER
                typeface = Typeface.MONOSPACE
                setTypeface(typeface, Typeface.BOLD)
            }
            content.addView(
                brandTag,
                LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.WRAP_CONTENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT
                )
            )

            // Top flexible spacer to vertically center main lock block
            content.addView(
                View(this),
                LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f)
            )

            // Centerpiece Hazard Yellow Card — all elements middle-aligned
            val hazardCard = LinearLayout(this).apply {
                orientation = LinearLayout.VERTICAL
                gravity = Gravity.CENTER_HORIZONTAL
            }
            applyBrutalStyle(hazardCard, accentYellow, pureBlack, starkWhite, 22, 28, 3, 5)

            val reasonTag = TextView(this).apply {
                text = "● $reason"
                setTextColor(starkWhite)
                textSize = 11f
                gravity = Gravity.CENTER
                typeface = Typeface.MONOSPACE
                setTypeface(typeface, Typeface.BOLD)
            }
            applyBrutalStyle(reasonTag, pureBlack, pureBlack, starkWhite, 12, 6, 2, 2)
            hazardCard.addView(
                reasonTag,
                LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.WRAP_CONTENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT
                )
            )

            val lockedHeading = TextView(this).apply {
                text = "ACCESS SEALED"
                setTextColor(pureBlack)
                textSize = 32f
                gravity = Gravity.CENTER
                typeface = Typeface.DEFAULT_BOLD
                setPadding(0, dp(20), 0, dp(6))
            }
            hazardCard.addView(
                lockedHeading,
                LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT
                )
            )

            val appLine = TextView(this).apply {
                text = "${getAppLabel(blockedPkg).uppercase(Locale.US)} IS LOCKED."
                setTextColor(pureBlack)
                textSize = 14f
                gravity = Gravity.CENTER
                typeface = Typeface.MONOSPACE
                setTypeface(typeface, Typeface.BOLD)
            }
            hazardCard.addView(
                appLine,
                LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT
                )
            )

            val countdownView = TextView(this).apply {
                text = if (remainingMs > 0L) formatDuration(remainingMs) else "LOCKED"
                setTextColor(pureBlack)
                textSize = 46f
                gravity = Gravity.CENTER
                typeface = Typeface.MONOSPACE
                setTypeface(typeface, Typeface.BOLD)
                setPadding(0, dp(20), 0, dp(4))
            }
            hazardCard.addView(
                countdownView,
                LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT
                )
            )

            content.addView(
                hazardCard,
                LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT
                )
            )

            // Centered Exit CTA
            val exitBtn = TextView(this).apply {
                text = "EXIT TO HOME SCREEN"
                setTextColor(starkWhite)
                textSize = 15f
                gravity = Gravity.CENTER
                typeface = Typeface.DEFAULT_BOLD
                setOnClickListener {
                    removeActiveOverlay()
                    performGlobalAction(GLOBAL_ACTION_HOME)
                }
            }
            applyBrutalStyle(exitBtn, surfaceCharcoal, starkWhite, starkWhite, 18, 18, 3, 4)
            content.addView(
                exitBtn,
                LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT
                ).apply { topMargin = dp(24) }
            )

            // Optional 15M Strict Cooldown Trigger
            if (showCooldownTrigger) {
                val cooldownBtn = TextView(this).apply {
                    text = "REQUEST 15M COOLDOWN UNLOCK"
                    setTextColor(starkWhite)
                    textSize = 12f
                    gravity = Gravity.CENTER
                    typeface = Typeface.MONOSPACE
                    setTypeface(typeface, Typeface.BOLD)
                    setOnClickListener {
                        val session = prefs.getFocusSession()
                        if (session.active && session.cooldownUnlockRequestedAtElapsedMs == 0L) {
                            prefs.saveFocusSession(
                                session.copy(cooldownUnlockRequestedAtElapsedMs = SystemClock.elapsedRealtime())
                            )
                        }
                        text = "COOLDOWN TIMER STARTED (15:00)"
                    }
                }
                applyBrutalStyle(cooldownBtn, dangerRed, pureBlack, starkWhite, 14, 14, 3, 3)
                content.addView(
                    cooldownBtn,
                    LinearLayout.LayoutParams(
                        LinearLayout.LayoutParams.MATCH_PARENT,
                        LinearLayout.LayoutParams.WRAP_CONTENT
                    ).apply { topMargin = dp(14) }
                )
            }

            // Bottom flexible spacer pushes Emergency Dock cleanly toward bottom of screen
            content.addView(
                View(this),
                LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f)
            )

            // Properly formatted, middle-aligned Emergency Utility Dock (max 3 chips per row -> zero text wrapping!)
            val dockPackages = prefs.getEmergencyDock().take(5)
            if (dockPackages.isNotEmpty()) {
                val dockHeader = TextView(this).apply {
                    text = "EMERGENCY UTILITY DOCK"
                    setTextColor(Color.parseColor("#D1D5DB"))
                    textSize = 11f
                    gravity = Gravity.CENTER
                    typeface = Typeface.MONOSPACE
                    setTypeface(typeface, Typeface.BOLD)
                    setPadding(0, dp(16), 0, dp(12))
                }
                content.addView(
                    dockHeader,
                    LinearLayout.LayoutParams(
                        LinearLayout.LayoutParams.MATCH_PARENT,
                        LinearLayout.LayoutParams.WRAP_CONTENT
                    )
                )

                val rows = dockPackages.chunked(3)
                for ((rowIndex, rowPkgs) in rows.withIndex()) {
                    val dockRow = LinearLayout(this).apply {
                        orientation = LinearLayout.HORIZONTAL
                        gravity = Gravity.CENTER
                    }
                    for (dockPkg in rowPkgs) {
                        val chip = TextView(this).apply {
                            text = getAppLabel(dockPkg).uppercase(Locale.US)
                            setTextColor(pureBlack)
                            textSize = 11f
                            maxLines = 1
                            isSingleLine = true
                            ellipsize = TextUtils.TruncateAt.END
                            gravity = Gravity.CENTER
                            typeface = Typeface.MONOSPACE
                            setTypeface(typeface, Typeface.BOLD)
                            setOnClickListener {
                                removeActiveOverlay()
                                val launch = packageManager.getLaunchIntentForPackage(dockPkg)
                                if (launch != null) {
                                    launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                    startActivity(launch)
                                }
                            }
                        }
                        applyBrutalStyle(chip, starkWhite, pureBlack, accentYellow, 10, 13, 2, 3)
                        val lp = LinearLayout.LayoutParams(
                            0,
                            LinearLayout.LayoutParams.WRAP_CONTENT,
                            1f
                        ).apply { setMargins(dp(5), 0, dp(5), 0) }
                        dockRow.addView(chip, lp)
                    }
                    content.addView(
                        dockRow,
                        LinearLayout.LayoutParams(
                            LinearLayout.LayoutParams.MATCH_PARENT,
                            LinearLayout.LayoutParams.WRAP_CONTENT
                        ).apply { topMargin = if (rowIndex == 0) 0 else dp(10) }
                    )
                }
            }

            if (remainingMs > 0L) {
                val endTarget = SystemClock.elapsedRealtime() + remainingMs
                overlayTickRunnable = object : Runnable {
                    override fun run() {
                        val rem = (endTarget - SystemClock.elapsedRealtime()).coerceAtLeast(0L)
                        countdownView.text = formatDuration(rem)
                        if (rem > 0L) {
                            mainHandler.postDelayed(this, 1000L)
                        } else {
                            removeActiveOverlay()
                        }
                    }
                }
                mainHandler.post(overlayTickRunnable!!)
            }

            val root = wrapRootWithBackGuard(content, bgPitch)
            attachOverlayView(root, "LOCK", blockedPkg)
        }
    }

    private fun attachOverlayView(view: View, type: String, pkg: String) {
        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
            WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.OPAQUE
        )
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            params.layoutInDisplayCutoutMode =
                WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
        }
        try {
            windowManager.addView(view, params)
            view.requestFocus()
            activeOverlayView = view
            activeOverlayType = type
            activeOverlayPkg = pkg
        } catch (_: Exception) {
        }
    }

    private fun removeActiveOverlay() {
        mainHandler.post { removeActiveOverlayInternal() }
    }

    private fun removeActiveOverlayInternal() {
        overlayTickRunnable?.let { mainHandler.removeCallbacks(it) }
        overlayTickRunnable = null
        breatheAnimator?.cancel()
        breatheAnimator = null
        activeOverlayView?.let {
            try {
                windowManager.removeView(it)
            } catch (_: Exception) {
            }
        }
        activeOverlayView = null
        activeOverlayType = null
        activeOverlayPkg = null
    }

    private fun isSettingsOrInstaller(pkg: String): Boolean {
        val p = pkg.lowercase(Locale.US)
        return p == "com.android.settings" ||
            p.contains("settings") && (p.startsWith("com.android.") || p.startsWith("com.oplus.") || p.startsWith("com.coloros.") || p.startsWith("com.oneplus.") || p.startsWith("com.samsung.") || p.startsWith("com.miui.") || p.startsWith("com.vivo.") || p.startsWith("com.realme.")) ||
            p.contains("packageinstaller") ||
            p.contains("appdetail") ||
            p.contains("appmanager") ||
            p.contains("securitycenter") ||
            p.contains("safecenter") ||
            p.contains("securitypermission") ||
            p.contains("permissioncontroller")
    }

    private fun getAppLabel(pkg: String): String {
        return try {
            val ai = packageManager.getApplicationInfo(pkg, 0)
            packageManager.getApplicationLabel(ai).toString()
        } catch (_: Exception) {
            pkg
        }
    }

    private fun formatDuration(ms: Long): String {
        val totalSec = ms / 1000L
        val h = totalSec / 3600L
        val m = (totalSec % 3600L) / 60L
        val s = totalSec % 60L
        return if (h > 0) {
            String.format(Locale.US, "%02d:%02d:%02d", h, m, s)
        } else {
            String.format(Locale.US, "%02d:%02d", m, s)
        }
    }
}
