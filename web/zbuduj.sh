#!/bin/sh
# Buduje wersję przeglądarkową do build/web. Uruchom w folderze projektu.
set -e
mkdir -p build/web
godot --headless --path . --export-release Przegladarka build/web/index.html
python3 -c "import base64,json;json.dump({'pck':base64.b64encode(open('build/web/index.pck','rb').read()).decode()},open('build/web/dane.json','w'))"
rm -f build/web/index.pck build/web/index.png
