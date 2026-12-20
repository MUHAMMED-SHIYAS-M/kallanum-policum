package com.kallanumpolicum.kallanum_policum

import android.Manifest
import android.app.Activity
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.location.LocationManager
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.net.Uri
import android.net.nsd.NsdManager
import android.net.nsd.NsdServiceInfo
import android.net.wifi.WifiManager
import android.net.wifi.WifiNetworkSpecifier
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import androidx.core.location.LocationManagerCompat
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.net.Inet4Address
import java.net.NetworkInterface
import java.nio.charset.StandardCharsets
import java.util.concurrent.ConcurrentLinkedQueue

/**
 * Native Android bridge for Local-Only Hotspot, NSD discovery/registration,
 * Wi-Fi multicast locks, local hotspot IP detection, and runtime permissions.
 */
class HotspotBridge(private val activity: Activity) :
    MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    companion object {
        const val METHOD_CHANNEL = "com.kallanumpolicum/hotspot"
        const val NSD_EVENT_CHANNEL = "com.kallanumpolicum/nsd_events"
        const val NSD_SERVICE_TYPE = "_kallanumpolicum._tcp."
        const val PERMISSION_REQUEST_CODE = 4412
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private val appContext: Context = activity.applicationContext
    private val wifiManager: WifiManager by lazy {
        appContext.getSystemService(Context.WIFI_SERVICE) as WifiManager
    }
    private val connectivityManager: ConnectivityManager by lazy {
        appContext.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
    }
    private val nsdManager: NsdManager by lazy {
        appContext.getSystemService(Context.NSD_SERVICE) as NsdManager
    }

    private var hotspotReservation: WifiManager.LocalOnlyHotspotReservation? = null
    private var activeSsid: String? = null
    private var activePassphrase: String? = null
    private var multicastLock: WifiManager.MulticastLock? = null
    private var wifiNetworkCallback: ConnectivityManager.NetworkCallback? = null

    private var registrationListener: NsdManager.RegistrationListener? = null
    private var registeredServiceName: String? = null
    private var discoveryListener: NsdManager.DiscoveryListener? = null
    private var eventSink: EventChannel.EventSink? = null

    private val resolveQueue = ConcurrentLinkedQueue<NsdServiceInfo>()
    private val resolveLock = Any()
    private var isResolving = false

    private var pendingPermissionResult: MethodChannel.Result? = null

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "requestPermissions" -> handleRequestPermissions(result)
            "hasPermissions" -> result.success(hasRequiredPermissions())
            "startLocalOnlyHotspot" -> handleStartLocalOnlyHotspot(result)
            "stopLocalOnlyHotspot" -> handleStopLocalOnlyHotspot(result)
            "getHotspotStatus" -> result.success(buildHotspotStatusMap())
            "getLocalIpAddress" -> result.success(findBestLocalIpv4())
            "openHotspotSettings" -> handleOpenHotspotSettings(result)
            "openLocationSettings" -> handleOpenLocationSettings(result)
            "openAppSettings" -> handleOpenAppSettings(result)
            "acquireMulticastLock" -> handleAcquireMulticastLock(result)
            "releaseMulticastLock" -> handleReleaseMulticastLock(result)
            "registerNsdService" -> handleRegisterNsdService(call, result)
            "unregisterNsdService" -> handleUnregisterNsdService(result)
            "startNsdDiscovery" -> handleStartNsdDiscovery(result)
            "stopNsdDiscovery" -> handleStopNsdDiscovery(result)
            "getAppVersionInfo" -> handleGetAppVersionInfo(result)
            "installApk" -> handleInstallApk(call, result)
            "connectToWifi" -> handleConnectToWifi(call, result)
            "disconnectWifi" -> handleDisconnectWifi(result)
            else -> result.notImplemented()
        }
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
    }

    fun onRequestPermissionsResult(
        requestCode: Int,
        grantResults: IntArray
    ): Boolean {
        if (requestCode != PERMISSION_REQUEST_CODE) return false
        val pending = pendingPermissionResult
        pendingPermissionResult = null
        val granted = hasRequiredPermissions() ||
            (grantResults.isNotEmpty() && grantResults.all { it == PackageManager.PERMISSION_GRANTED })
        mainHandler.post { pending?.success(granted) }
        return true
    }

    fun dispose() {
        stopHotspotInternal()
        unregisterNsdInternal()
        stopNsdDiscoveryInternal()
        releaseMulticastLockInternal()
        disconnectWifiInternal()
    }

    private fun requiredPermissions(): Array<String> {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            arrayOf(
                Manifest.permission.NEARBY_WIFI_DEVICES,
                Manifest.permission.ACCESS_FINE_LOCATION,
                Manifest.permission.ACCESS_COARSE_LOCATION
            )
        } else {
            arrayOf(
                Manifest.permission.ACCESS_FINE_LOCATION,
                Manifest.permission.ACCESS_COARSE_LOCATION
            )
        }
    }

    private fun hasLocationPermission(): Boolean {
        val fine = ContextCompat.checkSelfPermission(
            appContext,
            Manifest.permission.ACCESS_FINE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED
        val coarse = ContextCompat.checkSelfPermission(
            appContext,
            Manifest.permission.ACCESS_COARSE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED
        return fine || coarse
    }

    private fun hasRequiredPermissions(): Boolean {
        val locationOk = hasLocationPermission()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val nearbyOk = ContextCompat.checkSelfPermission(
                appContext,
                Manifest.permission.NEARBY_WIFI_DEVICES
            ) == PackageManager.PERMISSION_GRANTED
            return locationOk && nearbyOk
        }
        return locationOk
    }

    private fun isLocationServicesEnabled(): Boolean {
        return try {
            val lm = appContext.getSystemService(Context.LOCATION_SERVICE) as LocationManager
            LocationManagerCompat.isLocationEnabled(lm)
        } catch (_: Exception) {
            true
        }
    }

    private fun handleRequestPermissions(result: MethodChannel.Result) {
        if (hasRequiredPermissions()) {
            result.success(true)
            return
        }
        pendingPermissionResult?.let { stale ->
            mainHandler.post { stale.success(false) }
        }
        pendingPermissionResult = result
        ActivityCompat.requestPermissions(activity, requiredPermissions(), PERMISSION_REQUEST_CODE)
    }

    private fun handleStartLocalOnlyHotspot(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            result.success(
                mapOf(
                    "supported" to false,
                    "errorCode" to "UNSUPPORTED_ANDROID_VERSION",
                    "message" to "Local-Only Hotspot requires Android 8.0 or higher. Enable phone hotspot manually."
                )
            )
            return
        }

        if (!hasRequiredPermissions()) {
            result.success(
                mapOf(
                    "supported" to true,
                    "isActive" to false,
                    "errorCode" to "PERMISSION_REQUIRED",
                    "message" to "Location and Nearby Wi-Fi permissions are required. Tap Open App Settings and allow Location."
                )
            )
            return
        }

        if (!isLocationServicesEnabled()) {
            result.success(
                mapOf(
                    "supported" to true,
                    "isActive" to false,
                    "errorCode" to "LOCATION_DISABLED",
                    "message" to "Phone Location (GPS) is turned off. Please turn on Location to start Local-Only Hotspot."
                )
            )
            return
        }

        if (hotspotReservation != null) {
            result.success(buildHotspotStatusMap())
            return
        }

        try {
            var replied = false
            wifiManager.startLocalOnlyHotspot(
                object : WifiManager.LocalOnlyHotspotCallback() {
                    override fun onStarted(reservation: WifiManager.LocalOnlyHotspotReservation) {
                        hotspotReservation = reservation
                        extractHotspotCredentials(reservation)
                        if (!replied) {
                            replied = true
                            mainHandler.post {
                                result.success(buildHotspotStatusMap())
                            }
                        }
                    }

                    override fun onStopped() {
                        hotspotReservation = null
                        activeSsid = null
                        activePassphrase = null
                    }

                    override fun onFailed(reason: Int) {
                        hotspotReservation = null
                        activeSsid = null
                        activePassphrase = null
                        if (!replied) {
                            replied = true
                            val errorName = when (reason) {
                                ERROR_NO_CHANNEL -> "ERROR_NO_CHANNEL"
                                ERROR_TETHERING_DISALLOWED -> "ERROR_TETHERING_DISALLOWED"
                                ERROR_INCOMPATIBLE_MODE -> "ERROR_INCOMPATIBLE_MODE"
                                else -> "ERROR_GENERIC_$reason"
                            }
                            mainHandler.post {
                                result.success(
                                    mapOf(
                                        "supported" to true,
                                        "isActive" to false,
                                        "errorCode" to errorName,
                                        "message" to "Could not start Local-Only Hotspot ($errorName). You can turn on your regular Wi-Fi Hotspot instead."
                                    )
                                )
                            }
                        }
                    }
                },
                mainHandler
            )
        } catch (e: SecurityException) {
            result.success(
                mapOf(
                    "supported" to true,
                    "isActive" to false,
                    "errorCode" to "SECURITY_EXCEPTION",
                    "message" to (e.message ?: "Missing permission for hotspot")
                )
            )
        } catch (e: IllegalStateException) {
            result.success(
                mapOf(
                    "supported" to true,
                    "isActive" to false,
                    "errorCode" to "ILLEGAL_STATE",
                    "message" to (e.message ?: "Hotspot may already be active")
                )
            )
        }
    }

    @Suppress("DEPRECATION")
    private fun extractHotspotCredentials(reservation: WifiManager.LocalOnlyHotspotReservation) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val config = reservation.softApConfiguration
            activeSsid = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                config.wifiSsid?.toString()?.removeSurrounding("\"") ?: config.ssid
            } else {
                config.ssid
            }
            activePassphrase = config.passphrase
        } else {
            val legacy = reservation.wifiConfiguration
            activeSsid = legacy?.SSID?.removeSurrounding("\"")
            activePassphrase = legacy?.preSharedKey?.removeSurrounding("\"")
        }
    }

    private fun handleStopLocalOnlyHotspot(result: MethodChannel.Result) {
        stopHotspotInternal()
        result.success(true)
    }

    private fun stopHotspotInternal() {
        try {
            hotspotReservation?.close()
        } catch (_: Exception) {
        }
        hotspotReservation = null
        activeSsid = null
        activePassphrase = null
    }

    private fun buildHotspotStatusMap(): Map<String, Any?> {
        return mapOf(
            "supported" to (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O),
            "isActive" to (hotspotReservation != null),
            "ssid" to activeSsid,
            "passphrase" to activePassphrase,
            "ipAddress" to findBestLocalIpv4(),
            "wifiEnabled" to wifiManager.isWifiEnabled
        )
    }

    private fun handleOpenLocationSettings(result: MethodChannel.Result) {
        try {
            activity.startActivity(Intent(Settings.ACTION_LOCATION_SOURCE_SETTINGS))
            result.success(true)
        } catch (e: Exception) {
            result.error("SETTINGS_ERROR", e.message, null)
        }
    }

    private fun handleOpenAppSettings(result: MethodChannel.Result) {
        try {
            val intent = Intent(
                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                Uri.parse("package:${appContext.packageName}")
            ).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            activity.startActivity(intent)
            result.success(true)
        } catch (e: Exception) {
            result.error("SETTINGS_ERROR", e.message, null)
        }
    }

    private fun handleOpenHotspotSettings(result: MethodChannel.Result) {
        try {
            val tetherIntent = Intent("android.settings.TETHER_SETTINGS").apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            if (tetherIntent.resolveActivity(appContext.packageManager) != null) {
                activity.startActivity(tetherIntent)
            } else {
                activity.startActivity(Intent(Settings.ACTION_WIRELESS_SETTINGS))
            }
            result.success(true)
        } catch (_: Exception) {
            try {
                activity.startActivity(Intent(Settings.ACTION_WIFI_SETTINGS))
                result.success(true)
            } catch (e: Exception) {
                result.error("SETTINGS_ERROR", e.message, null)
            }
        }
    }

    private fun findBestLocalIpv4(): String? {
        try {
            val interfaces = NetworkInterface.getNetworkInterfaces()?.toList().orEmpty()
            val candidates = mutableListOf<Pair<Int, String>>()

            for (iface in interfaces) {
                if (!iface.isUp || iface.isLoopback) continue
                val name = iface.name.lowercase()
                val priority = when {
                    name.startsWith("ap") -> 1
                    name.startsWith("swlan") -> 2
                    name.startsWith("wlan") -> 3
                    name.startsWith("eth") -> 4
                    else -> 5
                }
                for (addr in iface.inetAddresses) {
                    if (addr is Inet4Address && !addr.isLoopbackAddress && addr.isSiteLocalAddress) {
                        val hostAddress = addr.hostAddress ?: continue
                        candidates.add(priority to hostAddress)
                    }
                }
            }
            candidates.sortBy { it.first }
            return candidates.firstOrNull()?.second
        } catch (_: Exception) {
            return null
        }
    }

    private fun handleAcquireMulticastLock(result: MethodChannel.Result) {
        try {
            if (multicastLock == null) {
                multicastLock = wifiManager.createMulticastLock("kallanum_policum_nsd").apply {
                    setReferenceCounted(false)
                }
            }
            if (multicastLock?.isHeld == false) {
                multicastLock?.acquire()
            }
            result.success(true)
        } catch (e: Exception) {
            result.success(false)
        }
    }

    private fun handleReleaseMulticastLock(result: MethodChannel.Result) {
        releaseMulticastLockInternal()
        result.success(true)
    }

    private fun releaseMulticastLockInternal() {
        try {
            if (multicastLock?.isHeld == true) {
                multicastLock?.release()
            }
        } catch (_: Exception) {
        }
    }

    private fun handleRegisterNsdService(call: MethodCall, result: MethodChannel.Result) {
        val roomName = call.argument<String>("roomName") ?: "Kallanum Policum"
        val roomCode = call.argument<String>("roomCode") ?: "0000"
        val hostName = call.argument<String>("hostName") ?: "Host"
        val port = call.argument<Int>("port") ?: 45454
        val playerCount = call.argument<Int>("playerCount") ?: 1
        val maxPlayers = call.argument<Int>("maxPlayers") ?: 8

        unregisterNsdInternal()

        val serviceInfo = NsdServiceInfo().apply {
            // Keep NSD serviceName short ASCII (<=63 bytes) even when roomName is Malayalam.
            serviceName = "KP_$roomCode"
            serviceType = NSD_SERVICE_TYPE
            setPort(port)
            setAttribute("roomCode", roomCode)
            setAttribute("roomName", roomName.take(30))
            setAttribute("hostName", hostName.take(24))
            setAttribute("playerCount", playerCount.toString())
            setAttribute("maxPlayers", maxPlayers.toString())
        }

        var replied = false
        val listener = object : NsdManager.RegistrationListener {
            override fun onServiceRegistered(info: NsdServiceInfo) {
                registeredServiceName = info.serviceName
                if (!replied) {
                    replied = true
                    mainHandler.post { result.success(info.serviceName) }
                }
            }

            override fun onRegistrationFailed(info: NsdServiceInfo, errorCode: Int) {
                registrationListener = null
                if (!replied) {
                    replied = true
                    mainHandler.post {
                        result.error("NSD_REGISTER_FAILED", "Error code: $errorCode", null)
                    }
                }
            }

            override fun onServiceUnregistered(info: NsdServiceInfo) {
                registeredServiceName = null
            }

            override fun onUnregistrationFailed(info: NsdServiceInfo, errorCode: Int) {}
        }

        registrationListener = listener
        try {
            nsdManager.registerService(serviceInfo, NsdManager.PROTOCOL_DNS_SD, listener)
        } catch (e: Exception) {
            registrationListener = null
            if (!replied) {
                result.error("NSD_REGISTER_EXCEPTION", e.message, null)
            }
        }
    }

    private fun handleUnregisterNsdService(result: MethodChannel.Result) {
        unregisterNsdInternal()
        result.success(true)
    }

    private fun unregisterNsdInternal() {
        val listener = registrationListener ?: return
        registrationListener = null
        try {
            nsdManager.unregisterService(listener)
        } catch (_: Exception) {
        }
        registeredServiceName = null
    }

    private fun handleStartNsdDiscovery(result: MethodChannel.Result) {
        stopNsdDiscoveryInternal()

        val listener = object : NsdManager.DiscoveryListener {
            override fun onDiscoveryStarted(regType: String) {}

            override fun onServiceFound(service: NsdServiceInfo) {
                if (service.serviceType != NSD_SERVICE_TYPE) return
                if (registeredServiceName != null && service.serviceName == registeredServiceName) {
                    return
                }
                enqueueResolve(service)
            }

            override fun onServiceLost(service: NsdServiceInfo) {
                emitNsdEvent(
                    mapOf(
                        "type" to "lost",
                        "serviceName" to service.serviceName
                    )
                )
            }

            override fun onDiscoveryStopped(serviceType: String) {}

            override fun onStartDiscoveryFailed(serviceType: String, errorCode: Int) {
                stopNsdDiscoveryInternal()
            }

            override fun onStopDiscoveryFailed(serviceType: String, errorCode: Int) {}
        }

        discoveryListener = listener
        try {
            nsdManager.discoverServices(NSD_SERVICE_TYPE, NsdManager.PROTOCOL_DNS_SD, listener)
            result.success(true)
        } catch (e: Exception) {
            discoveryListener = null
            result.error("NSD_DISCOVERY_ERROR", e.message, null)
        }
    }

    private fun handleStopNsdDiscovery(result: MethodChannel.Result) {
        stopNsdDiscoveryInternal()
        result.success(true)
    }

    private fun stopNsdDiscoveryInternal() {
        val listener = discoveryListener
        discoveryListener = null
        resolveQueue.clear()
        synchronized(resolveLock) {
            isResolving = false
        }
        if (listener != null) {
            try {
                nsdManager.stopServiceDiscovery(listener)
            } catch (_: Exception) {
            }
        }
    }

    private fun enqueueResolve(service: NsdServiceInfo) {
        resolveQueue.add(service)
        processNextResolve()
    }

    @Suppress("DEPRECATION")
    private fun processNextResolve() {
        val next: NsdServiceInfo
        synchronized(resolveLock) {
            if (isResolving) return
            next = resolveQueue.poll() ?: return
            isResolving = true
        }

        try {
            nsdManager.resolveService(
                next,
                object : NsdManager.ResolveListener {
                    override fun onResolveFailed(serviceInfo: NsdServiceInfo, errorCode: Int) {
                        synchronized(resolveLock) {
                            isResolving = false
                        }
                        processNextResolve()
                    }

                    override fun onServiceResolved(serviceInfo: NsdServiceInfo) {
                        val hostAddress = serviceInfo.host?.hostAddress
                        val attrs = serviceInfo.attributes
                        val roomCode = attrs["roomCode"]?.toString(StandardCharsets.UTF_8) ?: ""
                        val roomName = attrs["roomName"]?.toString(StandardCharsets.UTF_8)
                            ?: serviceInfo.serviceName
                        val hostName = attrs["hostName"]?.toString(StandardCharsets.UTF_8) ?: "Host"
                        val playerCount = attrs["playerCount"]?.toString(StandardCharsets.UTF_8)?.toIntOrNull() ?: 1
                        val maxPlayers = attrs["maxPlayers"]?.toString(StandardCharsets.UTF_8)?.toIntOrNull() ?: 8

                        if (hostAddress != null) {
                            emitNsdEvent(
                                mapOf(
                                    "type" to "found",
                                    "serviceName" to serviceInfo.serviceName,
                                    "host" to hostAddress,
                                    "port" to serviceInfo.port,
                                    "roomCode" to roomCode,
                                    "roomName" to roomName,
                                    "hostName" to hostName,
                                    "playerCount" to playerCount,
                                    "maxPlayers" to maxPlayers
                                )
                            )
                        }

                        synchronized(resolveLock) {
                            isResolving = false
                        }
                        processNextResolve()
                    }
                }
            )
        } catch (_: Exception) {
            synchronized(resolveLock) {
                isResolving = false
            }
            processNextResolve()
        }
    }

    private fun emitNsdEvent(payload: Map<String, Any?>) {
        mainHandler.post {
            eventSink?.success(payload)
        }
    }

    @Suppress("DEPRECATION")
    private fun handleGetAppVersionInfo(result: MethodChannel.Result) {
        try {
            val info = appContext.packageManager.getPackageInfo(appContext.packageName, 0)
            val versionCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                info.longVersionCode
            } else {
                info.versionCode.toLong()
            }
            val cacheDir = (appContext.externalCacheDir ?: appContext.cacheDir).absolutePath
            result.success(
                mapOf(
                    "versionName" to (info.versionName ?: "1.0.0"),
                    "versionCode" to versionCode,
                    "cacheDir" to cacheDir
                )
            )
        } catch (e: Exception) {
            result.error("VERSION_ERROR", e.message, null)
        }
    }

    private fun handleInstallApk(call: MethodCall, result: MethodChannel.Result) {
        val filePath = call.argument<String>("filePath")
        if (filePath.isNullOrBlank()) {
            result.error("INVALID_PATH", "Missing APK file path", null)
            return
        }
        val apkFile = File(filePath)
        val canonicalApk = try {
            apkFile.canonicalPath
        } catch (e: Exception) {
            result.error("INVALID_PATH", "Cannot resolve APK path", null)
            return
        }
        val allowedRoots = listOfNotNull(
            appContext.cacheDir?.canonicalPath,
            appContext.externalCacheDir?.canonicalPath
        )
        val insideCache = allowedRoots.any { root ->
            canonicalApk.startsWith("$root${File.separator}")
        }
        if (!insideCache || !apkFile.exists()) {
            result.error("FILE_NOT_FOUND", "APK file not found in app cache", null)
            return
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            !appContext.packageManager.canRequestPackageInstalls()
        ) {
            val settingsIntent = Intent(
                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                Uri.parse("package:${appContext.packageName}")
            ).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            activity.startActivity(settingsIntent)
            result.success("PERMISSION_NEEDED")
            return
        }

        val apkUri = FileProvider.getUriForFile(
            appContext,
            "${appContext.packageName}.fileprovider",
            apkFile
        )
        val installIntent = Intent(Intent.ACTION_VIEW).apply {
            setDataAndType(apkUri, "application/vnd.android.package-archive")
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        activity.startActivity(installIntent)
        result.success("LAUNCHED")
    }

    private fun handleConnectToWifi(call: MethodCall, result: MethodChannel.Result) {
        val ssid = call.argument<String>("ssid")?.trim().orEmpty()
        val passphrase = call.argument<String>("passphrase") ?: ""
        if (ssid.isEmpty()) {
            result.error("INVALID_SSID", "SSID cannot be empty", null)
            return
        }

        // Always copy passphrase so user can paste immediately if system falls back.
        if (passphrase.isNotEmpty()) {
            val clipboard =
                appContext.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
            clipboard.setPrimaryClip(ClipData.newPlainText("Hotspot Password", passphrase))
        }

        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            try {
                activity.startActivity(Intent(Settings.ACTION_WIFI_SETTINGS))
            } catch (_: Exception) {
            }
            result.success(
                mapOf(
                    "connected" to false,
                    "mode" to "clipboard_settings",
                    "ssid" to ssid
                )
            )
            return
        }

        disconnectWifiInternal()

        try {
            val specBuilder = WifiNetworkSpecifier.Builder().setSsid(ssid)
            if (passphrase.isNotEmpty()) {
                specBuilder.setWpa2Passphrase(passphrase)
            }
            val request = NetworkRequest.Builder()
                .addTransportType(NetworkCapabilities.TRANSPORT_WIFI)
                .removeCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
                .setNetworkSpecifier(specBuilder.build())
                .build()

            var replied = false
            val callback = object : ConnectivityManager.NetworkCallback() {
                override fun onAvailable(network: Network) {
                    connectivityManager.bindProcessToNetwork(network)
                    if (!replied) {
                        replied = true
                        mainHandler.post {
                            result.success(
                                mapOf(
                                    "connected" to true,
                                    "mode" to "specifier",
                                    "ssid" to ssid
                                )
                            )
                        }
                    }
                }

                override fun onUnavailable() {
                    disconnectWifiInternal()
                    if (!replied) {
                        replied = true
                        mainHandler.post {
                            result.success(
                                mapOf(
                                    "connected" to false,
                                    "mode" to "unavailable",
                                    "ssid" to ssid
                                )
                            )
                        }
                    }
                }

                override fun onLost(network: Network) {
                    connectivityManager.bindProcessToNetwork(null)
                }
            }

            wifiNetworkCallback = callback
            connectivityManager.requestNetwork(request, callback, 20000)
        } catch (e: Exception) {
            disconnectWifiInternal()
            result.success(
                mapOf(
                    "connected" to false,
                    "mode" to "error",
                    "message" to (e.message ?: "Failed to connect")
                )
            )
        }
    }

    private fun handleDisconnectWifi(result: MethodChannel.Result) {
        disconnectWifiInternal()
        result.success(true)
    }

    private fun disconnectWifiInternal() {
        try {
            connectivityManager.bindProcessToNetwork(null)
        } catch (_: Exception) {
        }
        val cb = wifiNetworkCallback
        wifiNetworkCallback = null
        if (cb != null) {
            try {
                connectivityManager.unregisterNetworkCallback(cb)
            } catch (_: Exception) {
            }
        }
    }
}
