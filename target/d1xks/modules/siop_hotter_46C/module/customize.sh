# siop_hotter_46C install script (run by KernelSU install_module after extracting the zip)

# Target check: OneROM One UI 9 for d1xks (SM-N971N) only
# - ro.boot.em.model: the real device model passed by the bootloader. Unlike the ro.product.* values the ROM
#   rewrites, it keeps the original model
# - /system/etc/s10-sdhms/siop_model: where this ROM reads the SDHMS policy. The policy is encrypted with the
#   SM-N971N SIOP model name, so it cannot be used on other devices
if [ "$(getprop ro.boot.em.model)" != "SM-N971N" ]; then
    abort "! This module is for SM-N971N only (this device: $(getprop ro.boot.em.model))"
fi
if [ ! -f /system/etc/s10-sdhms/siop_model ]; then
    abort "! This module is for OneROM One UI 9 (d1xks) only (/system/etc/s10-sdhms/siop_model not found)"
fi

# Give the overlaid files the same permissions and SELinux label as the original files
set_perm_recursive "$MODPATH/system" 0 0 0755 0644 u:object_r:system_file:s0

# Optional GOS (Game Optimizing Service) removal
# - Vol+: remove, Vol-: keep, no key within 10 s: keep
# - Removal uses the KernelSU REMOVE list: after customize.sh, the installer creates a whiteout
#   (character device 0:0) at $MODPATH/system/priv-app/GameOptimizingService, and overlayfs uses it
#   to hide the original /system/priv-app/GameOptimizingService folder
# - Disabling or removing the module brings GOS back
GOS_DIR=/system/priv-app/GameOptimizingService

# getevent -lq: print key events by name (KEY_VOLUMEUP etc.) without device info
# timeout 10: stop getevent after 10 s, so the grep result is empty
wait_volume_key() {
    timeout 10 /system/bin/getevent -lq 2>/dev/null | grep -m 1 -E 'KEY_VOLUME(UP|DOWN) +DOWN'
}

ui_print " "
ui_print "- Remove GOS (Game Optimizing Service)?"
ui_print "  Vol+: remove / Vol-: keep"
ui_print "  No key within 10 s: keep"
KEY=$(wait_volume_key)
case "$KEY" in
    *KEY_VOLUMEUP*)
        ui_print "- Selected: remove GOS ($GOS_DIR)"
        REMOVE="$GOS_DIR"
        # Mark the description so the module list shows that GOS was removed
        sed -i 's/^description=.*/& [GOS removed]/' "$MODPATH/module.prop"
        ;;
    *KEY_VOLUMEDOWN*)
        ui_print "- Selected: keep GOS"
        ;;
    *)
        ui_print "- No key pressed: keep GOS"
        ;;
esac
ui_print " "
