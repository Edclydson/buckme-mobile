package app.buckme.buckme

import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.media.SoundPool
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec

open class MainActivity : FlutterActivity() {
    private var sessionChannel: MethodChannel? = null
    private var audioChannel: MethodChannel? = null
    private var brandingChannel: MethodChannel? = null
    private var soundPool: SoundPool? = null

    private fun brandingPrefs() =
        applicationContext.getSharedPreferences("buckme_branding", Context.MODE_PRIVATE)

    private fun applyLauncherIcon(premium: Boolean) {
        val pm = applicationContext.packageManager
        val pkg = applicationContext.packageName
        val defaultAlias = ComponentName(pkg, "$pkg.MainActivityDefault")
        val premiumAlias = ComponentName(pkg, "$pkg.MainActivityPremium")

        val desiredDefault = if (premium) {
            PackageManager.COMPONENT_ENABLED_STATE_DISABLED
        } else {
            PackageManager.COMPONENT_ENABLED_STATE_ENABLED
        }
        val desiredPremium = if (premium) {
            PackageManager.COMPONENT_ENABLED_STATE_ENABLED
        } else {
            PackageManager.COMPONENT_ENABLED_STATE_DISABLED
        }

        if (pm.getComponentEnabledSetting(premiumAlias) != desiredPremium) {
            pm.setComponentEnabledSetting(
                premiumAlias,
                desiredPremium,
                PackageManager.DONT_KILL_APP
            )
        }
        if (pm.getComponentEnabledSetting(defaultAlias) != desiredDefault) {
            pm.setComponentEnabledSetting(
                defaultAlias,
                desiredDefault,
                PackageManager.DONT_KILL_APP
            )
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        val sessions = SessionStore(applicationContext)
        sessionChannel = MethodChannel(
            messenger,
            "buckme/session",
            StandardMethodCodec.INSTANCE,
            messenger.makeBackgroundTaskQueue()
        ).apply {
            setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "read" -> result.success(sessions.read())
                        "save" -> {
                            sessions.save(
                                requireNotNull(call.argument<String>("address")),
                                requireNotNull(call.argument<String>("token"))
                            )
                            result.success(null)
                        }
                        "clear" -> {
                            sessions.clear()
                            result.success(null)
                        }
                        else -> result.notImplemented()
                    }
                } catch (_: Exception) {
                    result.error("SESSION_STORAGE", "Secure session storage is unavailable.", null)
                }
            }
        }
        brandingChannel = MethodChannel(messenger, "buckme/branding").apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "isPremium" -> result.success(brandingPrefs().getBoolean("premium", false))
                    "setPremium" -> {
                        val premium = call.arguments as? Boolean ?: false
                        brandingPrefs().edit().putBoolean("premium", premium).apply()
                        try {
                            applyLauncherIcon(premium)
                        } catch (_: Exception) {
                            // Ignore launcher alias toggle errors on unsupported OEMs.
                        }
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        }
        val pool = SoundPool.Builder()
            .setMaxStreams(4)
            .setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_GAME)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
            )
            .build()
        soundPool = pool
        val ready = mutableSetOf<Int>()
        pool.setOnLoadCompleteListener { _, id, status ->
            if (status == 0) ready.add(id)
        }
        val sounds = mapOf(
            "tap" to pool.load(this, R.raw.tap, 1),
            "step" to pool.load(this, R.raw.step, 1),
            "thud" to pool.load(this, R.raw.thud, 1),
            "deposit" to pool.load(this, R.raw.deposit, 1),
            "transfer" to pool.load(this, R.raw.transfer, 1),
            "buck_yourself" to pool.load(this, R.raw.buck_yourself, 1),
            "error_limit" to pool.load(this, R.raw.error_limit, 1)
        )
        audioChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "buckme/sfx").apply {
            setMethodCallHandler { call, result ->
                if (call.method != "play") {
                    result.notImplemented()
                } else {
                    val cue = call.arguments as? String
                    val id = sounds[cue]
                    if (id != null && id in ready) {
                        val volume = if (cue == "tap" || cue == "step") 0.85f else 1f
                        pool.play(id, volume, volume, 1, 0, 1f)
                    }
                    result.success(null)
                }
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        sessionChannel?.setMethodCallHandler(null)
        sessionChannel = null
        brandingChannel?.setMethodCallHandler(null)
        brandingChannel = null
        audioChannel?.setMethodCallHandler(null)
        audioChannel = null
        soundPool?.release()
        soundPool = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}

class PremiumActivity : MainActivity()
