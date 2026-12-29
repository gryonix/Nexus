package com.skaymer.gryonixnexus.catalog

/** Settings stored in the service's own configuration file. */
internal object AppSettingRegistryConfigC {
    val all: List<AppSetting> = listOf(
        AppSetting(
            key = "seafile_site_name", service = ServiceID.SEAFILE, group = AppSetting.Group.CONFIG_FILE,
            kind = AppSetting.Kind.Text("Seafile", AppSetting.Validation.NAME),
            defaultValue = "", title = "Site name",
            note = "The name in the page title and in emails. Leave empty to keep the current name.",
            needsRestart = true
        ),
        AppSetting(
            key = "seafile_language", service = ServiceID.SEAFILE, group = AppSetting.Group.CONFIG_FILE,
            kind = AppSetting.Kind.Choices(listOf(AppSetting.Choice("en", "English"), AppSetting.Choice("de", "Deutsch"), AppSetting.Choice("fr", "Français"), AppSetting.Choice("es", "Español"), AppSetting.Choice("it", "Italiano"), AppSetting.Choice("nl", "Nederlands"), AppSetting.Choice("pl", "Polski"), AppSetting.Choice("pt-br", "Português (Brasil)"), AppSetting.Choice("ru", "Русский"), AppSetting.Choice("uk", "Українська"), AppSetting.Choice("cs", "Čeština"), AppSetting.Choice("ja", "日本語"), AppSetting.Choice("zh-cn", "简体中文"))),
            defaultValue = "en", title = "Default language",
            note = "The language of the web pages and emails until a person picks their own.",
            needsRestart = true
        ),
        AppSetting(
            key = "seafile_timezone", service = ServiceID.SEAFILE, group = AppSetting.Group.CONFIG_FILE,
            kind = AppSetting.Kind.Choices(listOf(AppSetting.Choice("Etc/UTC", "Etc/UTC"), AppSetting.Choice("Europe/London", "Europe/London"), AppSetting.Choice("Europe/Berlin", "Europe/Berlin"), AppSetting.Choice("Europe/Kyiv", "Europe/Kyiv"), AppSetting.Choice("Europe/Moscow", "Europe/Moscow"), AppSetting.Choice("America/New_York", "America/New_York"), AppSetting.Choice("America/Chicago", "America/Chicago"), AppSetting.Choice("America/Denver", "America/Denver"), AppSetting.Choice("America/Los_Angeles", "America/Los_Angeles"), AppSetting.Choice("Asia/Dubai", "Asia/Dubai"), AppSetting.Choice("Asia/Kolkata", "Asia/Kolkata"), AppSetting.Choice("Asia/Tokyo", "Asia/Tokyo"), AppSetting.Choice("Australia/Sydney", "Australia/Sydney"))),
            defaultValue = "Etc/UTC", title = "Time zone",
            note = "The time zone used for dates and times shown to everyone.",
            needsRestart = true
        ),
        AppSetting(
            key = "seafile_enable_signup", service = ServiceID.SEAFILE, group = AppSetting.Group.CONFIG_FILE,
            kind = AppSetting.Kind.Toggle,
            defaultValue = "false", title = "Open sign-up",
            note = "Lets visitors create their own account on the sign-in page. Off means only an administrator adds people.",
            needsRestart = true
        ),
        AppSetting(
            key = "seafile_file_preview_mb", service = ServiceID.SEAFILE, group = AppSetting.Group.CONFIG_FILE,
            kind = AppSetting.Kind.Choices(listOf(AppSetting.Choice("10", "10 MB"), AppSetting.Choice("30", "30 MB"), AppSetting.Choice("50", "50 MB"), AppSetting.Choice("100", "100 MB"), AppSetting.Choice("200", "200 MB"))),
            defaultValue = "30", title = "Preview size limit",
            note = "The largest file the browser will preview. Larger files can only be downloaded.",
            needsRestart = true
        ),
        AppSetting(
            key = "seafile_share_link_expire_days", service = ServiceID.SEAFILE, group = AppSetting.Group.CONFIG_FILE,
            kind = AppSetting.Kind.Choices(listOf(AppSetting.Choice("0", "No default"), AppSetting.Choice("7", "7 days"), AppSetting.Choice("14", "14 days"), AppSetting.Choice("30", "30 days"), AppSetting.Choice("90", "90 days"))),
            defaultValue = "0", title = "Share link expiry",
            note = "Days until a new share link stops working. Once set, links cannot be made without an expiry.",
            needsRestart = true
        ),
        AppSetting(
            key = "seafile_login_remember_days", service = ServiceID.SEAFILE, group = AppSetting.Group.CONFIG_FILE,
            kind = AppSetting.Kind.Choices(listOf(AppSetting.Choice("1", "1 day"), AppSetting.Choice("7", "7 days"), AppSetting.Choice("30", "30 days"), AppSetting.Choice("90", "90 days"))),
            defaultValue = "7", title = "Remember sign-in",
            note = "How long a browser stays signed in when asked to remember the account.",
            needsRestart = true
        ),
        AppSetting(
            key = "psono_allow_registration", service = ServiceID.PSONO, group = AppSetting.Group.CONFIG_FILE,
            kind = AppSetting.Kind.Toggle,
            defaultValue = "false", title = "Open registration",
            note = "Lets anyone who reaches the server create an account. Off means only invited people join.",
            needsRestart = true
        ),
        AppSetting(
            key = "psono_allow_lost_password", service = ServiceID.PSONO, group = AppSetting.Group.CONFIG_FILE,
            kind = AppSetting.Kind.Toggle,
            defaultValue = "false", title = "Password reset",
            note = "Shows the lost password link. Reset mails need outgoing mail set up in the Psono configuration file.",
            needsRestart = true
        ),
        AppSetting(
            key = "psono_enforce_matching_email", service = ServiceID.PSONO, group = AppSetting.Group.CONFIG_FILE,
            kind = AppSetting.Kind.Toggle,
            defaultValue = "false", title = "Username must match email",
            note = "Registration accepts only a username that equals the email address.",
            needsRestart = true
        ),
        AppSetting(
            key = "psono_registration_domains", service = ServiceID.PSONO, group = AppSetting.Group.CONFIG_FILE,
            kind = AppSetting.Kind.Text("example.com,example.org", AppSetting.Validation.HOST_LIST),
            defaultValue = "", title = "Allowed email domains",
            note = "Only email addresses at these domains may register. Separate with commas; leave empty to allow any.",
            needsRestart = true
        ),
        AppSetting(
            key = "psono_session_seconds", service = ServiceID.PSONO, group = AppSetting.Group.CONFIG_FILE,
            kind = AppSetting.Kind.Choices(listOf(AppSetting.Choice("3600", "1 hour"), AppSetting.Choice("28800", "8 hours"), AppSetting.Choice("86400", "24 hours"), AppSetting.Choice("604800", "7 days"))),
            defaultValue = "86400", title = "Session length",
            note = "How long a sign-in lasts before the password is asked for again.",
            needsRestart = true
        ),
        AppSetting(
            key = "psono_user_search_by_email", service = ServiceID.PSONO, group = AppSetting.Group.CONFIG_FILE,
            kind = AppSetting.Kind.Toggle,
            defaultValue = "false", title = "Find people by email",
            note = "Lets people look up other accounts by their full email address when sharing.",
            needsRestart = true
        ),
        AppSetting(
            key = "searxng_instance_name", service = ServiceID.SEARXNG, group = AppSetting.Group.CONFIG_FILE,
            kind = AppSetting.Kind.Text("SearXNG", AppSetting.Validation.NAME),
            defaultValue = "", title = "Instance name",
            note = "The name in the page title and on the About page. Leave empty for SearXNG.",
            needsRestart = true
        ),
        AppSetting(
            key = "searxng_safe_search", service = ServiceID.SEARXNG, group = AppSetting.Group.CONFIG_FILE,
            kind = AppSetting.Kind.Choices(listOf(AppSetting.Choice("0", "Off"), AppSetting.Choice("1", "Moderate"), AppSetting.Choice("2", "Strict"))),
            defaultValue = "0", title = "Safe search",
            note = "How strongly results with adult content are filtered out.",
            needsRestart = true
        ),
        AppSetting(
            key = "searxng_autocomplete", service = ServiceID.SEARXNG, group = AppSetting.Group.CONFIG_FILE,
            kind = AppSetting.Kind.Choices(listOf(AppSetting.Choice("off", "Off"), AppSetting.Choice("duckduckgo", "DuckDuckGo"), AppSetting.Choice("google", "Google"), AppSetting.Choice("brave", "Brave"), AppSetting.Choice("startpage", "Startpage"), AppSetting.Choice("wikipedia", "Wikipedia"), AppSetting.Choice("qwant", "Qwant"))),
            defaultValue = "off", title = "Search suggestions",
            note = "Which engine suggests completions while typing. Every keystroke is sent to it.",
            needsRestart = true
        ),
        AppSetting(
            key = "searxng_default_lang", service = ServiceID.SEARXNG, group = AppSetting.Group.CONFIG_FILE,
            kind = AppSetting.Kind.Choices(listOf(AppSetting.Choice("none", "Browser language"), AppSetting.Choice("auto", "Automatic"), AppSetting.Choice("en", "English"), AppSetting.Choice("de", "Deutsch"), AppSetting.Choice("fr", "Français"), AppSetting.Choice("es", "Español"), AppSetting.Choice("it", "Italiano"), AppSetting.Choice("nl", "Nederlands"), AppSetting.Choice("pl", "Polski"), AppSetting.Choice("pt", "Português"), AppSetting.Choice("ru", "Русский"), AppSetting.Choice("uk", "Українська"), AppSetting.Choice("cs", "Čeština"), AppSetting.Choice("ja", "日本語"), AppSetting.Choice("zh", "中文"))),
            defaultValue = "none", title = "Search language",
            note = "The language searches use unless a person picks another.",
            needsRestart = true
        ),
        AppSetting(
            key = "searxng_image_proxy", service = ServiceID.SEARXNG, group = AppSetting.Group.CONFIG_FILE,
            kind = AppSetting.Kind.Toggle,
            defaultValue = "false", title = "Image proxy",
            note = "Loads result images through this server so the engines never see the reader. Uses memory.",
            needsRestart = true
        ),
        AppSetting(
            key = "litellm_drop_params", service = ServiceID.LITE_LLM, group = AppSetting.Group.CONFIG_FILE,
            kind = AppSetting.Kind.Toggle,
            defaultValue = "false", title = "Drop unsupported parameters",
            note = "Removes request parameters a model does not support instead of failing the request.",
            needsRestart = true
        ),
        AppSetting(
            key = "litellm_request_timeout", service = ServiceID.LITE_LLM, group = AppSetting.Group.CONFIG_FILE,
            kind = AppSetting.Kind.Choices(listOf(AppSetting.Choice("60", "1 minute"), AppSetting.Choice("300", "5 minutes"), AppSetting.Choice("600", "10 minutes"), AppSetting.Choice("1800", "30 minutes"), AppSetting.Choice("6000", "100 minutes"))),
            defaultValue = "6000", title = "Request timeout",
            note = "How long a request may run before the gateway gives up.",
            needsRestart = true
        ),
        AppSetting(
            key = "litellm_num_retries", service = ServiceID.LITE_LLM, group = AppSetting.Group.CONFIG_FILE,
            kind = AppSetting.Kind.Choices(listOf(AppSetting.Choice("0", "None"), AppSetting.Choice("1", "1"), AppSetting.Choice("2", "2"), AppSetting.Choice("3", "3"), AppSetting.Choice("5", "5"))),
            defaultValue = "0", title = "Retries",
            note = "How often a failed request is tried again.",
            needsRestart = true
        ),
        AppSetting(
            key = "litellm_json_logs", service = ServiceID.LITE_LLM, group = AppSetting.Group.CONFIG_FILE,
            kind = AppSetting.Kind.Toggle,
            defaultValue = "false", title = "JSON logs",
            note = "Writes the gateway log as JSON lines.",
            needsRestart = true
        ),
        AppSetting(
            key = "litellm_disable_spend_logs", service = ServiceID.LITE_LLM, group = AppSetting.Group.CONFIG_FILE,
            kind = AppSetting.Kind.Toggle,
            defaultValue = "false", title = "Skip spend logs",
            note = "Stops writing each request to the database. Usage and cost reports then stay empty.",
            needsRestart = true
        ),
    )
}
