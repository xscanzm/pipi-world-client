package com.follow.clash.service.models

data class NotificationParams(
    val title: String = "皮皮看世界",
    val stopText: String = "STOP",
    val onlyStatisticsProxy: Boolean = false,
    val showStopAction: Boolean = true,
)
