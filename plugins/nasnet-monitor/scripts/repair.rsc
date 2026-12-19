# nasnet-monitor repair: puts the router's side of the plugin back after its routes, rules, scripts
# or schedulers were deleted (a wizard run, a firewall reset, a manual clean-up) without
# removing and installing the plugin again. Settings, env values, mounts and the data
# folder are left as they are. Everything below is idempotent, so running it on a
# healthy router changes nothing.
# Kept in step with pre-install.rsc and post-install.rsc: when one changes, change this.

# --- router side (same as pre-install.rsc and post-install.rsc) ---
:log info "nasnet-monitor: applying Safe Route configuration"

:if ([:len [/ip/firewall/address-list find where list="Safe" && address="192.168.50.15"]] = 0) do={

    /ip/firewall/address-list add \
        list="Safe" \
        address="192.168.50.15" \
        comment="Safe"
}
:log info "nasnet-monitor: applying Safe Route configuration completed"

:if ([:len [/system/scheduler find where comment="nasnet-monitor:daily-restart" || name="nasnet-monitor-daily-restart"]] = 0) do={

    /system/scheduler add \
        name="nasnet-monitor-daily-restart" \
        start-time=00:00:00 \
        interval=1d \
        on-event="/container restart [find where name=\"nasnet-monitor\"]" \
        comment="nasnet-monitor:daily-restart"

    :log info "nasnet-monitor: added daily restart scheduler"
}

# --- container check -------------------------------------------------------
# The container, its veth, env list, mounts and data folder are not touched. If it
# exists but is not running, start it.
:local rpC [/container find where name="nasnet-monitor"]
:if ([:len $rpC] = 0) do={
    :log warning "nasnet-monitor: repair found no container, install the plugin instead"
} else={
    :if ([:len [/container find where name="nasnet-monitor" && running]] = 0) do={
        :do { /container start ($rpC->0) } on-error={ :log warning "nasnet-monitor: repair could not start the container" }
    }
    :log info "nasnet-monitor: repair finished"
}
