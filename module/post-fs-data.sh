#!/system/bin/sh
MODDIR=${0%/*}
DIR=/data/adb/ultrapower

mkdir -p $DIR 2>/dev/null
bn=$(cat $DIR/boot_try 2>/dev/null); bn=$(( ${bn:-0} + 1 )); echo $bn > $DIR/boot_try
if [ $bn -ge 3 ]; then
  rm -rf $MODDIR/zygisk
  : > $DIR/skip
  echo "$(date '+%F %T') bootloop terdeteksi: zygisk dihapus dan modul dinonaktifkan (file skip)" >> $DIR/bootguard.log
  echo 0 > $DIR/boot_try
fi
off=0
[ -f $DIR/config ] && grep -q '^THERMAL=off' $DIR/config && [ ! -f $DIR/skip ] && off=1

rm -f $DIR/spoofg $DIR/spoofg.orig
[ -f $DIR/spoof_apps ] && sed -i 's/^\([^|]*|gt50p|INFINIX|\)X6891|/\1Infinix X6891|/;s/^\([^|]*|gt30p|INFINIX|\)X6873|/\1Infinix X6873|/' $DIR/spoof_apps

if [ -f $DIR/config ] && grep -q '^SPOOF' $DIR/config; then
  grep -v '^SPOOF' $DIR/config > $DIR/config.t && mv $DIR/config.t $DIR/config
fi
rm -f $DIR/spoof_orig

[ ! -f $DIR/skip ] && [ -f $DIR/f_nobootanim ] && resetprop -n debug.sf.nobootanimation 1   # fitur 'Hilangkan Animasi Boot'

# Boot animasi kustom (Comatoze): salin ban.zip ke overlay modul SEBELUM modul dipasang (mount) oleh KernelSU
for _d in $MODDIR/system/media $MODDIR/system/product/media $MODDIR/system/vendor/media; do rm -f $_d/bootanimation.zip 2>/dev/null; done
if [ -f $DIR/ban.zip ] && [ ! -f $DIR/skip ] && [ ! -f $DIR/f_nobootanim ]; then
  for _t in system/media product/media vendor/media; do
    if [ "$_t" = system/media ] || [ -f /$_t/bootanimation.zip ]; then
      case $_t in product/media) _d=$MODDIR/system/product/media;; vendor/media) _d=$MODDIR/system/vendor/media;; *) _d=$MODDIR/system/media;; esac
      mkdir -p $_d; cp -f $DIR/ban.zip $_d/bootanimation.zip && chmod 644 $_d/bootanimation.zip
      chcon u:object_r:system_file:s0 $_d/bootanimation.zip 2>/dev/null
    fi
  done
fi

EP=$DIR/early_props   # nilai ASLI properti sebelum ditimpa; dipakai `thermal on` untuk memulihkan
if [ $off = 1 ] && [ -f $MODDIR/thermal_props.list ]; then
  mkdir -p $DIR; : > $EP
  while IFS= read -r kv; do
    case "$kv" in ''|\#*) continue;; esac
    pn=${kv%%=*}
    echo "$pn|$(getprop $pn)" >> $EP
    resetprop -n "$pn" "${kv#*=}"
  done < $MODDIR/thermal_props.list
else
  rm -f $EP
fi

if [ -f $MODDIR/thermal_overlay.list ]; then
  while IFS= read -r f; do
    case "$f" in ''|/*|*..*) continue;; esac
    rm -f "$MODDIR/$f"
  done < $MODDIR/thermal_overlay.list
  [ -d $MODDIR/system/vendor ] && find $MODDIR/system/vendor -depth -type d -empty -exec rmdir {} \; 2>/dev/null
  [ -d $MODDIR/system/etc ] && find $MODDIR/system/etc -depth -type d -empty -exec rmdir {} \; 2>/dev/null
fi
exit 0
