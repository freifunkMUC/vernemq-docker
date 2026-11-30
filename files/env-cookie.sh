#!/bin/sh
# Build step: patches /vernemq/lib/env.sh so that a readable ~/.erlang.cookie keeps the cookie out of every
# argv (beam.smp, nodetool): no -setcookie for nodetool, and the one cuttlefish always generates is dropped.
set -eu
f=/vernemq/lib/env.sh
old='COOKIE_ARG=`grep '"'"'^\-setcookie'"'"' $RUNNER_ETC_DIR/vm.args 2> /dev/null`'
[ "$(grep -cF "$old" "$f")" = 1 ] || { echo "env.sh: COOKIE_ARG line not found" >&2; exit 1; }
[ "$(grep -c '^    MUTE=`$NODETOOL_LITE chkconfig $CONFIG_ARGS`$' "$f")" = 1 ] || { echo "env.sh: chkconfig line not found" >&2; exit 1; }
OLD=$old awk '
  $0 == ENVIRON["OLD"] {
    print "# FFMUC: with a readable ~/.erlang.cookie the node and nodetool read the cookie from that file"
    print "if [ -r \"$HOME/.erlang.cookie\" ]; then COOKIE_ARG=\" \"; else"
    print "    " $0
    print "fi"; next }
  /^    MUTE=`\$NODETOOL_LITE chkconfig \$CONFIG_ARGS`$/ {
    print "    # FFMUC: drop the -setcookie that cuttlefish always writes when ~/.erlang.cookie is used"
    print "    if [ -r \"$HOME/.erlang.cookie\" ]; then"
    print "        for a in $CONFIG_ARGS; do case \"$a\" in *.args) [ -f \"$a\" ] && sed -i \"/^-setcookie/d\" \"$a\" ;; esac; done"
    print "    fi" }
  { print }' "$f" > "$f.new"
[ "$(grep -c 'FFMUC:' "$f.new")" = 2 ] || { echo "env.sh: patch incomplete" >&2; exit 1; }
cat "$f.new" > "$f" && rm -f "$f.new"
