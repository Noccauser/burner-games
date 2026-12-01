#!/bin/bash
# Construit la version installable dans pwa/ avec un numéro de build unique
set -e
cd /home/claude/burner/pwa
BUILD=$(date +%Y%m%d-%H%M%S)
VER=$(cat /home/claude/burner/VERSION)
python3 - "$BUILD" "$VER" <<'PY'
import sys, re
build=sys.argv[1]; ver=sys.argv[2]
src=open("/home/claude/burner/app.html",encoding="utf-8").read()
i=src.index('<section id="home"')
head_part=src[:i].replace('<meta name="claude:viewport-fit-sides" content="cover">\n','')
body_part=src[i:].replace('<script>\n(function () {','<script>\nwindow.__BG_PWA = true;\nwindow.__BG_BUILD = "'+build+'";\nwindow.__BG_VER = "'+ver+'";\n(function () {',1)
assert "__BG_BUILD" in body_part
html='''<!doctype html>
<html lang="fr">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover, user-scalable=no">
<meta name="apple-mobile-web-app-capable" content="yes">
<meta name="mobile-web-app-capable" content="yes">
<meta name="apple-mobile-web-app-status-bar-style" content="black-translucent">
<meta name="apple-mobile-web-app-title" content="Burner Games">
<meta name="theme-color" content="#1C2A8C">
<link rel="apple-touch-icon" href="icon-180.png">
<link rel="manifest" href="manifest.webmanifest">
'''+head_part+'</head>\n<body>\n'+body_part+'\n</body>\n</html>\n'
open("index.html","w",encoding="utf-8").write(html)
open("version.json","w").write('{"build":"'+build+'","version":"'+ver+'"}\n')
sw=open("sw.js",encoding="utf-8").read()
sw=re.sub(r'var CACHE = "[^"]+";','var CACHE = "burner-games-'+build+'";',sw)
if "version.json" not in sw:
    sw=sw.replace('var req = e.request; if (req.method !== "GET") return;','var req = e.request; if (req.method !== "GET") return;\n  if (req.url.indexOf("version.json") !== -1) return; /* toujours en direct */')
open("sw.js","w",encoding="utf-8").write(sw)
open("_headers","w").write("/sw.js\n  Cache-Control: no-cache\n/version.json\n  Cache-Control: no-cache\n/index.html\n  Cache-Control: no-cache\n")
PY
node -e "
const fs=require('fs');const h=fs.readFileSync('index.html','utf8');new Function(h.slice(h.lastIndexOf('<script>')+8,h.lastIndexOf('</script>')));new Function(fs.readFileSync('sw.js','utf8'));"
rm -f /mnt/user-data/outputs/burner-games*.zip
zip -qr /mnt/user-data/outputs/burner-games.zip index.html sw.js version.json manifest.webmanifest icon-180.png icon-192.png icon-512.png img
echo "build $BUILD"
