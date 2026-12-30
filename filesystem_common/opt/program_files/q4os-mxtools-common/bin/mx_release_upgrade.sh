#!/bin/sh

#Run by the package scripts, also whenever Debian's os-release file changes. After an upgrade to the next Q4OS:
#- the MX sources point to the new release
#- the MX pin (50, pin50-mxtoolsq4) is raised for the installed packages no other repository offers. With 50 they would
#  stay at the version of the previous release for ever, as apt never upgrades an installed package below priority 100
#The packages themselves come with the next regular update.

ROOTD="$QMX_ROOT" #tests only
STAMPF="$ROOTD/var/lib/q4os/mxtools_release.stp"
SRCD="$ROOTD/etc/apt/sources.list.d"
PINFL="$ROOTD/etc/apt/preferences.d/pin51-mxtoolsq4-upgrade"
PIN50="$ROOTD/etc/apt/preferences.d/pin50-mxtoolsq4"
TMPLD="$ROOTD/opt/program_files/q4os-mxtools-common/repos_template"

#the pin of older package versions names the releases one by one, so MX would not be held back on a newer one
if [ -f "$PIN50" ] && ! cmp -s "$TMPLD/pin50-mxtoolsq4" "$PIN50" ; then
  cp "$TMPLD/pin50-mxtoolsq4" "$PIN50"
fi

NEWREL="$( . "$ROOTD/etc/os-release" ; echo "$VERSION_CODENAME" )"
[ -n "$NEWREL" ] || exit 0

if [ "$1" = "--stamp" ] ; then #new installation
  echo "$NEWREL" > "$STAMPF"
  exit 0
fi

OLDREL="$( cat "$STAMPF" 2>/dev/null )"
if [ -z "$OLDREL" ] ; then
  #installed by an older version of this package: take the release its MX source was written for
  OLDREL="$( sed -n 's#^deb .*/mx/repo/* \([a-z]*\) main.*#\1#p' "$SRCD/mx.list" 2>/dev/null | head -n1 )"
  #the Q4OS source of the previous releases, still there although the MX source is already changed: upgraded before
  [ "$NEWREL" = "trixie" ] && [ -f "$SRCD/mxrepo1.list" ] && OLDREL="bookworm"
fi
if [ -z "$OLDREL" ] || [ "$OLDREL" = "$NEWREL" ] ; then
  echo "$NEWREL" > "$STAMPF"
  exit 0
fi

#Debian's own index of the new release has to be there, otherwise every package would look like an MX one
if ! apt-cache policy base-files | grep -q " $NEWREL/main " ; then
  echo "MX tools: no package index of $NEWREL, nothing done."
  exit 0
fi

echo "MX tools: system upgraded from $OLDREL to $NEWREL, adjusting the MX repositories ..."
[ -f "$SRCD/mx.list" ] && sed -i "s#\(/mx/[a-z]*repo/* \)$OLDREL #\1$NEWREL #" "$SRCD/mx.list"
if [ "$NEWREL" = "trixie" ] && [ -f "$SRCD/mxrepo1.list" ] ; then
  sed "s/_subst_debian_codename_/$NEWREL/" "$TMPLD/mxrepo2.sources" > "$SRCD/mxrepo2.sources" && rm -f "$SRCD/mxrepo1.list"
fi

#installed packages made by MX, by version or maintainer, with no other source than MX: lines "  <priority> <source>" of the version table
MXPKGS="$( dpkg-query -W -f '${db:Status-Status} ${Package} ${Version} ${Maintainer}\n' | grep '^installed ' | \
  grep -i 'mx[^ ]* \|mx[^ ]*$\|mxlinux\|antix\|anticapitalista\|dolphin *oracle' | awk '{ print $2 }' | sort -u | xargs apt-cache policy | awk '
  /^[^ ]/ { if (p != "" && !other) print p ; p = $1 ; sub(/:$/, "", p) ; other = 0 ; table = 0 ; next }
  /^  Version table:/ { table = 1 ; next }
  table && /^ +-?[0-9]+ / && $2 != "/var/lib/dpkg/status" && $2 !~ /\/mx\/repo/ { other = 1 }
  END { if (p != "" && !other) print p }' | tr '\n' ' ' )"
if [ -n "$MXPKGS" ] ; then
  {
    echo "Explanation: written at the upgrade from $OLDREL to $NEWREL, so that the installed MX packages follow"
    echo "Package: ${MXPKGS% }"
    echo "Pin: release a=mx,n=$NEWREL"
    echo "Pin-Priority: 500"
    echo
    echo "Explanation: the Q4OS build of a package goes before the MX one"
    echo "Package: ${MXPKGS% }"
    echo "Pin: release n=$NEWREL-mxtools-cn"
    echo "Pin-Priority: 600"
  } > "$PINFL"
  chmod 644 "$PINFL"
fi
echo "$NEWREL" > "$STAMPF"
exit 0
