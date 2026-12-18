#!/bin/sh
# Feature code must go through the design system; only lib/design_system/ and
# lib/main.dart may import the glass library directly.
set -e
BAD=$(grep -rn "package:liquid_glass_widgets" lib/pages lib/router.dart 2>/dev/null || true)
if [ -n "$BAD" ]; then
  echo "FAIL — feature code imports the glass library directly:"
  echo "$BAD"
  exit 1
fi
echo "OK — design-system boundary respected"
