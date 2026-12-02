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
import android.view.View
import android.view.WindowManager
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import android.view.accessibility.AccessibilityWindowInfo
import android.view.animation.LinearInterpolator
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView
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
    private var lastForegroundPackage: String = ""
    private var lastSurgicalBackElapsed: Long = 0L
    private var lastTamperHomeElapsed: Long = 0L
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

        if (pkg == applicationContext.packageName) {
            removeActiveOverlay()
            return
        }

        if (pkg == "com.android.systemui" || pkg.contains("inputmethod") || pkg.contains("keyboard")) {
            return
        }

        val eventType = event.eventType

        // 1. Settings / Package Installer Tamper Protection
        if (isSettingsOrInstaller(pkg)) {
            checkTamperGuard(pkg)
            return
        }

        // 2. Split-Screen / Multi-Window Guard
        checkSplitScreenGuard()

        // 3. Surgical Feed Blocker
        if (eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED ||
            eventType == AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED
        ) {
            if (checkSurgicalFeedBlocker(pkg, event.className?.toString() ?: "")) {
                return
            }
        }

        // 4. App Interception on Window State Change
        if (eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) {
            if (launcherPackages.contains(pkg)) {
                lastForegroundPackage = pkg
                removeActiveOverlay()
                return
            }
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

    // --- SETTINGS TAMPER GUARD ---
    private fun checkTamperGuard(pkg: String) {
        val tamper = prefs.getTamperConfig()
        val focus = prefs.getFocusSession()
        val hasAnyRules = prefs.getRulesMap().values.any { it.mode != "OPEN" }

        if (!focus.active && !hasAnyRules) return

        val now = SystemClock.elapsedRealtime()
        if (now - lastTamperHomeElapsed < 500L) return

        val root = rootInActiveWindow ?: return
        val screenText = collectNodeText(root).lowercase(Locale.US)

        val shouldBlockForceStop = tamper.blockForceStopUninstall &&
            screenText.contains("kinetic") &&
            (screenText.contains("force stop") ||
                screenText.contains("uninstall") ||
                screenText.contains("app info") ||
                pkg.contains("packageinstaller"))

        val shouldBlockAccessibility = tamper.blockAccessibilityToggle &&
            (focus.active || hasAnyRules) &&
            screenText.contains("accessibility") &&
            (screenText.contains("kinetic") || screenText.contains("downloaded apps"))

        val shouldBlockDeviceAdmin = tamper.blockForceStopUninstall &&
            screenText.contains("device admin") &&
            screenText.contains("kinetic")

        val shouldBlockDateTime = tamper.blockDateTimeChanges &&
            (screenText.contains("date & time") ||
                screenText.contains("set time automatically") ||
                screenText.contains("set date"))

        if (shouldBlockForceStop || shouldBlockAccessibility || shouldBlockDeviceAdmin || shouldBlockDateTime) {
            lastTamperHomeElapsed = now
            performGlobalAction(GLOBAL_ACTION_HOME)
        }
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

    private fun collectNodeText(node: AccessibilityNodeInfo?, depth: Int = 0): String {
        if (node == null || depth > 8) return ""
        val sb = StringBuilder()
        node.text?.let { sb.append(it).append(' ') }
        node.contentDescription?.let { sb.append(it).append(' ') }
        for (i in 0 until node.childCount) {
            sb.append(collectNodeText(node.getChild(i), depth + 1))
        }
        return sb.toString()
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

    private fun showInterstitialOverlay(pkg: String, rule: AppRuleNative) {
        mainHandler.post {
            if (activeOverlayType == "INTERSTITIAL" && activeOverlayView != null) return@post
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

            val root = LinearLayout(this).apply {
                orientation = LinearLayout.VERTICAL
                setBackgroundColor(bgPitch)
                gravity = Gravity.CENTER_HORIZONTAL
                setPadding(dp(20), dp(48), dp(20), dp(28))
            }

            val badge = TextView(this).apply {
                text = "● KINETIC FRICTION INTERCEPT"
                setTextColor(pureBlack)
                textSize = 12f
                typeface = Typeface.MONOSPACE
                setTypeface(typeface, Typeface.BOLD)
                setPadding(dp(12), dp(6), dp(12), dp(6))
                background = brutalBox(accentYellow, pureBlack, starkWhite, 2, 3)
            }
            root.addView(badge, LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ))

            val appName = getAppLabel(pkg).uppercase(Locale.US)
            val title = TextView(this).apply {
                text = "PAUSE BEFORE\n$appName"
                setTextColor(starkWhite)
                textSize = 26f
                gravity = Gravity.CENTER
                typeface = Typeface.DEFAULT_BOLD
                setPadding(0, dp(20), 0, dp(12))
            }
            root.addView(title)

            // 8-Second Breathing Square Container
            val breathContainer = FrameLayout(this).apply {
                layoutParams = LinearLayout.LayoutParams(dp(140), dp(140)).apply {
                    topMargin = dp(8)
                    bottomMargin = dp(12)
                }
            }
            val breathSquare = View(this).apply {
                background = brutalBox(accentYellow, pureBlack, starkWhite, 3, 4)
                layoutParams = FrameLayout.LayoutParams(dp(80), dp(80), Gravity.CENTER)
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
            root.addView(breathContainer)

            breatheAnimator = ValueAnimator.ofFloat(0.75f, 1.35f).apply {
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

            // Secondary Proceed Button declared early so chip updates reflect immediately
            val proceedBtn = TextView(this).apply {
                text = "WAIT 8S TO PROCEED..."
                setTextColor(Color.parseColor("#888888"))
                textSize = 13f
                gravity = Gravity.CENTER
                typeface = Typeface.MONOSPACE
                setTypeface(typeface, Typeface.BOLD)
                setPadding(dp(16), dp(14), dp(16), dp(14))
                background = brutalBox(surfaceCharcoal, starkWhite, starkWhite, 2, 3)
                isEnabled = false
            }

            fun updateProceedLabel() {
                if (proceedBtn.isEnabled) {
                    proceedBtn.text = "PROCEED FOR ${selectedMinutes}M (${selectedIntent.uppercase(Locale.US)})"
                }
            }

            // Intent Tag Selector
            val intentHeader = TextView(this).apply {
                text = "SELECT INTENT TAG"
                setTextColor(starkWhite)
                textSize = 11f
                typeface = Typeface.MONOSPACE
                setTypeface(typeface, Typeface.BOLD)
                setPadding(0, dp(8), 0, dp(8))
            }
            root.addView(intentHeader)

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
                    tv.background = brutalBox(
                        fillColor = if (chosen) accentYellow else surfaceCharcoal,
                        borderColor = if (chosen) pureBlack else starkWhite,
                        shadowColor = starkWhite,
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
                    typeface = Typeface.MONOSPACE
                    setTypeface(typeface, Typeface.BOLD)
                    setPadding(dp(8), dp(8), dp(8), dp(8))
                    setOnClickListener {
                        selectedIntent = tag
                        refreshIntentStyles()
                    }
                }
                val lp = LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.WRAP_CONTENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT
                ).apply { setMargins(dp(4), 0, dp(4), 0) }
                intentButtons.add(tv)
                intentRow.addView(tv, lp)
            }
            refreshIntentStyles()
            root.addView(intentRow)

            // Session Timer Selector (2m, 5m, 10m)
            val timerHeader = TextView(this).apply {
                text = "AUTO-EJECT MICRO-TIMER"
                setTextColor(starkWhite)
                textSize = 11f
                typeface = Typeface.MONOSPACE
                setTypeface(typeface, Typeface.BOLD)
                setPadding(0, dp(16), 0, dp(8))
            }
            root.addView(timerHeader)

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
                    tv.background = brutalBox(
                        fillColor = if (chosen) accentYellow else surfaceCharcoal,
                        borderColor = if (chosen) pureBlack else starkWhite,
                        shadowColor = starkWhite,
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
                    typeface = Typeface.MONOSPACE
                    setTypeface(typeface, Typeface.BOLD)
                    setPadding(dp(18), dp(10), dp(18), dp(10))
                    setOnClickListener {
                        selectedMinutes = mins
                        refreshTimerStyles()
                    }
                }
                val lp = LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.WRAP_CONTENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT
                ).apply { setMargins(dp(6), 0, dp(6), 0) }
                timerButtons.add(tv)
                timerRow.addView(tv, lp)
            }
            refreshTimerStyles()
            root.addView(timerRow)

            // Primary Mint CTA: RETURN TO WORK
            val returnBtn = TextView(this).apply {
                text = "RETURN TO WORK"
                setTextColor(pureBlack)
                textSize = 16f
                gravity = Gravity.CENTER
                typeface = Typeface.DEFAULT_BOLD
                setPadding(dp(20), dp(16), dp(20), dp(16))
                background = brutalBox(accentMint, pureBlack, starkWhite, 3, 4)
                setOnClickListener {
                    prefs.incrementImpulsesDeflected()
                    removeActiveOverlay()
                    performGlobalAction(GLOBAL_ACTION_HOME)
                }
            }
            root.addView(returnBtn, LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { topMargin = dp(28) })

            proceedBtn.setOnClickListener {
                val now = SystemClock.elapsedRealtime()
                val sessionMs = selectedMinutes.toLong() * 60L * 1000L
                prefs.incrementDailyOpen(pkg)
                prefs.setAppSessionExpiry(pkg, now + sessionMs)
                scheduleAutoEject(pkg, sessionMs, rule.cooldownMinutes)
                removeActiveOverlay()
            }
            root.addView(proceedBtn, LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { topMargin = dp(14) })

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

            attachOverlayView(root, "INTERSTITIAL")
        }
    }

    private fun showHardLockOverlay(
        blockedPkg: String,
        reason: String,
        remainingMs: Long,
        showCooldownTrigger: Boolean
    ) {
        mainHandler.post {
            removeActiveOverlayInternal()

            val bgPitch = Color.parseColor("#0D0D0D")
            val surfaceCharcoal = Color.parseColor("#121212")
            val accentYellow = Color.parseColor("#FCD34D")
            val dangerRed = Color.parseColor("#EF4444")
            val starkWhite = Color.WHITE
            val pureBlack = Color.BLACK

            val root = LinearLayout(this).apply {
                orientation = LinearLayout.VERTICAL
                setBackgroundColor(bgPitch)
                setPadding(dp(20), dp(48), dp(20), dp(24))
            }

            val hazardCard = LinearLayout(this).apply {
                orientation = LinearLayout.VERTICAL
                setPadding(dp(20), dp(24), dp(20), dp(24))
                background = brutalBox(accentYellow, pureBlack, starkWhite, 3, 5)
            }

            val reasonTag = TextView(this).apply {
                text = "● $reason"
                setTextColor(starkWhite)
                textSize = 11f
                typeface = Typeface.MONOSPACE
                setTypeface(typeface, Typeface.BOLD)
                setPadding(dp(10), dp(5), dp(10), dp(5))
                background = brutalBox(pureBlack, pureBlack, starkWhite, 2, 2)
            }
            hazardCard.addView(reasonTag, LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ))

            val lockedHeading = TextView(this).apply {
                text = "ACCESS SEALED"
                setTextColor(pureBlack)
                textSize = 30f
                typeface = Typeface.DEFAULT_BOLD
                setPadding(0, dp(16), 0, dp(4))
            }
            hazardCard.addView(lockedHeading)

            val appLine = TextView(this).apply {
                text = "${getAppLabel(blockedPkg).uppercase(Locale.US)} IS LOCKED."
                setTextColor(pureBlack)
                textSize = 14f
                typeface = Typeface.MONOSPACE
                setTypeface(typeface, Typeface.BOLD)
            }
            hazardCard.addView(appLine)

            val countdownView = TextView(this).apply {
                text = if (remainingMs > 0L) formatDuration(remainingMs) else "LOCKED"
                setTextColor(pureBlack)
                textSize = 36f
                typeface = Typeface.MONOSPACE
                setTypeface(typeface, Typeface.BOLD)
                setPadding(0, dp(16), 0, 0)
            }
            hazardCard.addView(countdownView)

            root.addView(hazardCard, LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ))

            val exitBtn = TextView(this).apply {
                text = "EXIT TO HOME SCREEN"
                setTextColor(starkWhite)
                textSize = 15f
                gravity = Gravity.CENTER
                typeface = Typeface.DEFAULT_BOLD
                setPadding(dp(18), dp(16), dp(18), dp(16))
                background = brutalBox(surfaceCharcoal, starkWhite, starkWhite, 3, 4)
                setOnClickListener {
                    removeActiveOverlay()
                    performGlobalAction(GLOBAL_ACTION_HOME)
                }
            }
            root.addView(exitBtn, LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { topMargin = dp(20) })

            if (showCooldownTrigger) {
                val cooldownBtn = TextView(this).apply {
                    text = "REQUEST 15M COOLDOWN UNLOCK"
                    setTextColor(starkWhite)
                    textSize = 12f
                    gravity = Gravity.CENTER
                    typeface = Typeface.MONOSPACE
                    setTypeface(typeface, Typeface.BOLD)
                    setPadding(dp(14), dp(12), dp(14), dp(12))
                    background = brutalBox(dangerRed, pureBlack, starkWhite, 3, 3)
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
                root.addView(cooldownBtn, LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT
                ).apply { topMargin = dp(14) })
            }

            root.addView(View(this), LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f
            ))

            val dockPackages = prefs.getEmergencyDock()
            if (dockPackages.isNotEmpty()) {
                val dockHeader = TextView(this).apply {
                    text = "EMERGENCY UTILITY DOCK"
                    setTextColor(starkWhite)
                    textSize = 11f
                    typeface = Typeface.MONOSPACE
                    setTypeface(typeface, Typeface.BOLD)
                    setPadding(0, 0, 0, dp(8))
                }
                root.addView(dockHeader)

                val dockRow = LinearLayout(this).apply {
                    orientation = LinearLayout.HORIZONTAL
                    gravity = Gravity.START
                }
                for (dockPkg in dockPackages.take(5)) {
                    val chip = TextView(this).apply {
                        text = getAppLabel(dockPkg).take(8).uppercase(Locale.US)
                        setTextColor(pureBlack)
                        textSize = 10f
                        gravity = Gravity.CENTER
                        typeface = Typeface.MONOSPACE
                        setTypeface(typeface, Typeface.BOLD)
                        setPadding(dp(8), dp(10), dp(8), dp(10))
                        background = brutalBox(starkWhite, pureBlack, accentYellow, 2, 3)
                        setOnClickListener {
                            removeActiveOverlay()
                            val launch = packageManager.getLaunchIntentForPackage(dockPkg)
                            if (launch != null) {
                                launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                startActivity(launch)
                            }
                        }
                    }
                    val lp = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f)
                        .apply { setMargins(dp(3), 0, dp(3), 0) }
                    dockRow.addView(chip, lp)
                }
                root.addView(dockRow, LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT
                ))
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

            attachOverlayView(root, "LOCK")
        }
    }

    private fun attachOverlayView(view: View, type: String) {
        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
            WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                WindowManager.LayoutParams.FLAG_FULLSCREEN,
            PixelFormat.OPAQUE
        )
        try {
            windowManager.addView(view, params)
            activeOverlayView = view
            activeOverlayType = type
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
    }

    private fun isSettingsOrInstaller(pkg: String): Boolean {
        return pkg == "com.android.settings" ||
            pkg == "com.android.packageinstaller" ||
            pkg == "com.google.android.packageinstaller" ||
            pkg == "com.samsung.android.packageinstaller"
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
