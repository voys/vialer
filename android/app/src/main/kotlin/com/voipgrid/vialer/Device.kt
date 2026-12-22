package com.voipgrid.vialer

import android.content.Context
import android.net.ConnectivityManager
import android.telephony.TelephonyManager
import java.util.Locale

class Device(private val context: Context) : NativeDevice {
    override fun getRegion(): String? = Locale.getDefault().country

    // The replacement for activeNetworkInfo only works once the user has granted READ_PHONE_STATE.
    @Suppress("DEPRECATION")
    override fun getMobileNetworkGeneration(): String {
        val connectivityManager = context.getSystemService(ConnectivityManager::class.java)

        return when (connectivityManager.activeNetworkInfo?.subtype) {
            TelephonyManager.NETWORK_TYPE_GPRS,
            TelephonyManager.NETWORK_TYPE_EDGE,
            TelephonyManager.NETWORK_TYPE_CDMA,
            TelephonyManager.NETWORK_TYPE_1xRTT,
            TelephonyManager.NETWORK_TYPE_IDEN -> "2G"
            TelephonyManager.NETWORK_TYPE_UMTS,
            TelephonyManager.NETWORK_TYPE_EVDO_0,
            TelephonyManager.NETWORK_TYPE_EVDO_A,
            TelephonyManager.NETWORK_TYPE_EVDO_B,
            TelephonyManager.NETWORK_TYPE_HSDPA,
            TelephonyManager.NETWORK_TYPE_HSUPA,
            TelephonyManager.NETWORK_TYPE_HSPA,
            TelephonyManager.NETWORK_TYPE_HSPAP,
            TelephonyManager.NETWORK_TYPE_EHRPD,
            TelephonyManager.NETWORK_TYPE_TD_SCDMA -> "3G"
            TelephonyManager.NETWORK_TYPE_LTE -> "4G"
            TelephonyManager.NETWORK_TYPE_NR -> "5G"
            else -> "other"
        }
    }
}
