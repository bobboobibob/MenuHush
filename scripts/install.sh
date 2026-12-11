#!/bin/zsh
set -euo pipefail
cd "${0:A:h}/.."
./scripts/build.sh Release
if pgrep -x MenuHush >/dev/null; then
    osascript -e 'tell application id "com.alcolife.menuhush" to quit'
    sleep 1
    if pgrep -x MenuHush >/dev/null; then
        echo "MenuHush 尚未退出，请退出后重新安装。" >&2
        exit 1
    fi
fi
rm -rf /Applications/MenuHush.app
ditto build/Build/Products/Release/MenuHush.app /Applications/MenuHush.app
open /Applications/MenuHush.app
echo "已安装到 /Applications/MenuHush.app"
