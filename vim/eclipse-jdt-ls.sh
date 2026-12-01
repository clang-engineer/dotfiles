#!/bin/sh
set -eu

root=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)/jdtls
case $(uname -s) in
  Darwin) config=config_mac ;;
  Linux) config=config_linux ;;
  *) printf '%s\n' 'JDT LS launcher supports macOS and Linux' >&2; exit 1 ;;
esac

# Select an installed server JDK without changing JAVA_HOME for project builds.
if [ -n "${JDTLS_JAVA_HOME:-}" ]; then
  java=$JDTLS_JAVA_HOME/bin/java
elif command -v mise >/dev/null 2>&1 && home=$(mise where java@temurin-21 2>/dev/null); then
  java=$home/bin/java
else
  java=java
fi

cache=${XDG_CACHE_HOME:-$HOME/.cache}/vim-jdtls
set -- "$root"/plugins/org.eclipse.equinox.launcher_*.jar
exec "$java" \
  -Declipse.application=org.eclipse.jdt.ls.core.id1 \
  -Dosgi.bundles.defaultStartLevel=4 \
  -Declipse.product=org.eclipse.jdt.ls.core.product \
  -Dosgi.checkConfiguration=true \
  "-Dosgi.sharedConfiguration.area=$root/$config" \
  -Dosgi.sharedConfiguration.area.readOnly=true \
  -Dosgi.configuration.cascaded=true \
  -Xmx1G \
  --add-modules=ALL-SYSTEM \
  --add-opens java.base/java.util=ALL-UNNAMED \
  --add-opens java.base/java.lang=ALL-UNNAMED \
  "-javaagent:$root/lombok.jar" \
  -jar "$1" \
  -configuration "$cache/config" \
  -data "$cache/data"
