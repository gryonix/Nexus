package com.skaymer.gryonixnexus.app.ui

import androidx.annotation.StringRes
import com.skaymer.gryonixnexus.R

/** Resource ids for the title and note of configuration-file settings */
internal object AppSettingTextConfigA {
    @StringRes
    fun title(key: String): Int? = when (key) {
        "mosquitto_max_connections" -> R.string.app_setting_mosquitto_max_connections
        "mosquitto_message_size_limit" -> R.string.app_setting_mosquitto_message_size_limit
        "mosquitto_persistence" -> R.string.app_setting_mosquitto_persistence
        "mosquitto_connection_messages" -> R.string.app_setting_mosquitto_connection_messages
        "mosquitto_log_level" -> R.string.app_setting_mosquitto_log_level
        "mosquitto_client_expiration" -> R.string.app_setting_mosquitto_client_expiration
        "mosquitto_max_queued" -> R.string.app_setting_mosquitto_max_queued
        "zigbee2mqtt_log_level" -> R.string.app_setting_zigbee2mqtt_log_level
        "zigbee2mqtt_last_seen" -> R.string.app_setting_zigbee2mqtt_last_seen
        "zigbee2mqtt_homeassistant" -> R.string.app_setting_zigbee2mqtt_homeassistant
        "zigbee2mqtt_availability" -> R.string.app_setting_zigbee2mqtt_availability
        "zigbee2mqtt_channel" -> R.string.app_setting_zigbee2mqtt_channel
        "home_assistant_keep_days" -> R.string.app_setting_home_assistant_keep_days
        "home_assistant_commit_interval" -> R.string.app_setting_home_assistant_commit_interval
        "home_assistant_log_level" -> R.string.app_setting_home_assistant_log_level
        "qdrant_log_level" -> R.string.app_setting_qdrant_log_level
        "qdrant_telemetry_disabled" -> R.string.app_setting_qdrant_telemetry_disabled
        "qdrant_max_request_mb" -> R.string.app_setting_qdrant_max_request_mb
        "qdrant_enable_cors" -> R.string.app_setting_qdrant_enable_cors
        "qdrant_max_search_threads" -> R.string.app_setting_qdrant_max_search_threads
        else -> null
    }

    @StringRes
    fun note(key: String): Int? = when (key) {
        "mosquitto_max_connections" -> R.string.app_setting_mosquitto_max_connections_note
        "mosquitto_message_size_limit" -> R.string.app_setting_mosquitto_message_size_limit_note
        "mosquitto_persistence" -> R.string.app_setting_mosquitto_persistence_note
        "mosquitto_connection_messages" -> R.string.app_setting_mosquitto_connection_messages_note
        "mosquitto_log_level" -> R.string.app_setting_mosquitto_log_level_note
        "mosquitto_client_expiration" -> R.string.app_setting_mosquitto_client_expiration_note
        "mosquitto_max_queued" -> R.string.app_setting_mosquitto_max_queued_note
        "zigbee2mqtt_log_level" -> R.string.app_setting_zigbee2mqtt_log_level_note
        "zigbee2mqtt_last_seen" -> R.string.app_setting_zigbee2mqtt_last_seen_note
        "zigbee2mqtt_homeassistant" -> R.string.app_setting_zigbee2mqtt_homeassistant_note
        "zigbee2mqtt_availability" -> R.string.app_setting_zigbee2mqtt_availability_note
        "zigbee2mqtt_channel" -> R.string.app_setting_zigbee2mqtt_channel_note
        "home_assistant_keep_days" -> R.string.app_setting_home_assistant_keep_days_note
        "home_assistant_commit_interval" -> R.string.app_setting_home_assistant_commit_interval_note
        "home_assistant_log_level" -> R.string.app_setting_home_assistant_log_level_note
        "qdrant_log_level" -> R.string.app_setting_qdrant_log_level_note
        "qdrant_telemetry_disabled" -> R.string.app_setting_qdrant_telemetry_disabled_note
        "qdrant_max_request_mb" -> R.string.app_setting_qdrant_max_request_mb_note
        "qdrant_enable_cors" -> R.string.app_setting_qdrant_enable_cors_note
        "qdrant_max_search_threads" -> R.string.app_setting_qdrant_max_search_threads_note
        else -> null
    }
}
