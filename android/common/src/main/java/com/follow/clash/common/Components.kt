package com.follow.clash.common

import android.content.ComponentName

object Components {
    // Kotlin class namespace (must stay aligned with android.namespace in app/build.gradle.kts).
    const val PACKAGE_NAME = "com.follow.clash"

    // Flutter MethodChannel/EventChannel namespace (must match packageName in lib/common/constant.dart
    // and applicationId in app/build.gradle.kts, including debug builds where applicationId has .dev).
    const val CHANNEL_NAMESPACE = "cc.ccwu.pipiworld"

    val mainActivity =
        ComponentName(GlobalState.packageName, "${PACKAGE_NAME}.MainActivity")

    val quickActionActivity =
        ComponentName(GlobalState.packageName, "${PACKAGE_NAME}.QuickActionActivity")

    val serviceBroadcastReceiver =
        ComponentName(GlobalState.packageName, "${PACKAGE_NAME}.ServiceBroadcastReceiver")
}
