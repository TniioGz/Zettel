#!/bin/bash
# SPDX-License-Identifier: LicenseRef-Zettel-NonCommercial-1.0
set -eu
cd "$(dirname "$0")"
app=build/Zettel.app/Contents
mkdir -p "$app/MacOS" "$app/Resources" build/Zettel.iconset
export CLANG_MODULE_CACHE_PATH="$PWD/build/cache"
swift icon.swift
cp SpaceGrotesk.ttf OFL.txt LICENSE "$app/Resources/"
cp Info.plist "$app/"
swiftc -O main.swift -o "$app/MacOS/Zettel"
codesign --force --sign - build/Zettel.app
codesign --verify build/Zettel.app
"$app/MacOS/Zettel" --test
