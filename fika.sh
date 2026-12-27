#!/bin/sh
# Builds Fika for Logic, checks it, copies it to Applications and opens the launcher.
# "sh fika.sh log" only copies the drawing notes of the last Logic session into this folder.
cd "$(dirname "$0")" || exit 1
notes="$HOME/Library/Caches/io.github.karlingen.i-see-logic-pro/fika-trace.txt"
mkdir -p check
if [ -f "$notes" ]; then
   cp "$notes" check/logic-notes.txt
fi
if [ "$1" = log ]; then
   echo "Copied the notes to check/logic-notes.txt"
   exit 0
fi
rm -f .w
{
   xcodebuild -version 2>/dev/null; clang --version | head -1; sw_vers
   sh tests/run.sh &&
   clang -arch arm64 -fobjc-arc -Wall -Wno-deprecated-declarations -Wno-undeclared-selector -Wno-unused-function -Wno-frame-address \
      -framework AppKit -framework QuartzCore -o check/render-check tests/render-check.m &&
   check/render-check check/dabs.png &&
   sh app/build.sh &&
   echo "BUILD OK"
} > check/build.log 2>&1
if tail -1 check/build.log | grep -q "BUILD OK"; then
   home="/Applications/Fika for Logic.app"
   if rm -rf "$home" && ditto "app/Fika for Logic.app" "$home"; then
      echo "Built, and copied to Applications. Opening the launcher."
      open "$home"
   else
      echo "Built, but the copy to Applications failed. Opening it from this folder."
      open "app/Fika for Logic.app"
   fi
else
   echo "The build stopped. Tell Claude: the details are in check/build.log"
   tail -15 check/build.log
fi
