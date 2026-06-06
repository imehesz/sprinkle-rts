# Sprinkler RTS - Export Guide

## Quick Export to Web

### Option 1: Using Godot Editor (Recommended)
1. Open Godot Editor
2. Open this project (sprinkler-rts/project.godot)
3. Go to Project → Export
4. Select "HTML5" preset
5. Click "Export Project"
6. Files will be created in build/web/

### Option 2: Command Line Export
```bash
# Linux/Mac
godot --export-release "HTML5" build/web/index.html

# Windows
godot --export-release "HTML5" build/web/index.html
```

### Option 3: Export with Debug
```bash
godot --export-debug "HTML5" build/web/index.html
```

## Test Locally

```bash
cd build/web
python3 -m http.server 8000
# Open http://localhost:8000
```

Or with Node.js:
```bash
npx serve build/web
```

## Export Output Files

After export, you'll have:
```
build/web/
├── index.html          # Main HTML file
├── index.js            # JavaScript loader
├── index.wasm          # WebAssembly binary (the game)
├── index.pck           # Game assets pack
└── index.png           # Splash screen
```

## Deploy to Web

### GitHub Pages
1. Push build/web/ to a gh-pages branch
2. Enable GitHub Pages in repo settings
3. Game will be at: https://username.github.io/repo-name/

### itch.io
1. Zip the build/web/ folder
2. Upload to itch.io
3. Set "This file will be played in the browser"

### Any Web Server
Just copy build/web/ contents to your web server's public directory.

## Notes

- Godot web exports use WebAssembly (WASM), not plain JavaScript
- File sizes are typically 10-30MB (engine + assets)
- Requires CORS headers if hosting on different domain
- Touch controls work automatically on mobile browsers
- First load may take a few seconds to cache WASM

## Troubleshooting

**White screen?**
- Check browser console for errors
- Ensure all files are in same directory
- Try a different browser

**Touch not working?**
- Canvas needs to be focused first
- Try clicking/tapping the game area

**Slow loading?**
- WASM files are large, first load is slow
- Subsequent loads use browser cache
