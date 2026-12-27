#!/system/bin/sh

FILES="\
/system/etc/permissions/services.cn.google.xml
/system/etc/permissions/com.oppo.features.cn_google.xml
/vendor/etc/permissions/services.cn.google.xml
/vendor/etc/permissions/cn.google.services.xml
/product/etc/permissions/services.cn.google.xml
/product/etc/permissions/cn.google.services.xml
/product/etc/sysconfig/cn_feature.xml
/odm/etc/permissions/com.gnss.bds_preference.xml
/my_bigball/etc/permissions/oplus_google_cn_gms_features.xml
/my_product/etc/permissions/oplus_google_cn_gms_features.xml
/my_heytap/etc/permissions/my_heytap_cn_gms_features.xml"

found=false
rm -f "$MODPATH/post-fs-data.sh" "$MODPATH/post-mount.sh" "$MODPATH/mount_list"

add_mount() {
    echo "$1 $2" >> "$MODPATH/mount_list"
}

for origin in $FILES; do
    [ ! -e "$origin" ] && continue
    found=true

    # 按分区目录存放，KernelSU 元模块才能自动挂载
    target=$MODPATH$origin
    add_mount "${origin#/}" "$origin"

    mkdir -p "$(dirname "$target")"
    cp -f "$origin" "$target"
    sed -i '/cn.google.services/d' "$target"
    sed -i '/services_updater/d' "$target"
    ui_print "modify $origin"
done

origin=/my_heytap/etc/permissions/my_heytap_cn_features.xml
if [ -e "$origin" ]; then
    target=$MODPATH$origin
    add_mount "${origin#/}" "$origin"

    mkdir -p "$(dirname "$target")"
    cp -f "$origin" "$target"
    sed -i '/cn.google.services/d' "$target"
    sed -i '/services_updater/d' "$target"
    ui_print "modify $origin"
fi

if [ -s "$MODPATH/mount_list" ]; then
    cat > "$MODPATH/post-fs-data.sh" <<'EOF'
#!/system/bin/sh
MODDIR=${0%/*}

if [ -e /data/adb/metamodule ] && [ ! -f /data/adb/metamodule/disable ] && [ ! -f /data/adb/metamodule/remove ]; then
    exit 0
fi

while read -r src target; do
    [ -e "$MODDIR/$src" ] || continue
    [ -e "$target" ] || continue
    mount -o ro,bind "$MODDIR/$src" "$target"
done < "$MODDIR/mount_list"
EOF

    cat > "$MODPATH/post-mount.sh" <<'EOF'
#!/system/bin/sh
MODDIR=${0%/*}

while read -r src target; do
    [ -e "$MODDIR/$src" ] || continue
    [ -e "$target" ] || continue
    if grep -q 'cn.google.services' "$target" 2>/dev/null || grep -q 'services_updater' "$target" 2>/dev/null; then
        mount -o ro,bind "$MODDIR/$src" "$target"
    fi
done < "$MODDIR/mount_list"
EOF
fi

$found || abort "No suitable permission file found!"
