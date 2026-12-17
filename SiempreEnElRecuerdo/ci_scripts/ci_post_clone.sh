#!/bin/sh
set -e
cd "$CI_PRIMARY_REPOSITORY_PATH/SiempreEnElRecuerdo"
base64 -D -i Sources/Assets.xcassets/AppIcon.appiconset/AppIcon.png.base64 -o Sources/Assets.xcassets/AppIcon.appiconset/AppIcon.png
