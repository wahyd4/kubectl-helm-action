#!/bin/sh
set -eu

commands=${INPUT_ARGS-$*}
if [ -z "$commands" ]; then
    echo 'Pass a shell command using the args input.' >&2
    exit 2
fi
exec /bin/sh -e -c "$commands"
