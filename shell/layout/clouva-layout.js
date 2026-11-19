// Clouva Plasma layout (run through plasmashell evaluateScript by install.sh).
//   shelf   : bottom, full-width floating, [spacer] [launcher] [icon tasks] [spacer]
//   topbar  : thin top strip that only reserves space; the real bar is the Quickshell overlay
//   desktop : Up next / Media / Weather / Notes widgets
// Idempotent. install.sh substitutes @REPLACE_PANELS@ (1 = remove foreign panels first).
var REPLACE = @REPLACE_PANELS@;
var log = [];

function hasWidget(p, type) {
  var ws = p.widgets();
  for (var i = 0; i < ws.length; i++) if (ws[i].type == type) return true;
  return false;
}

var ps = panels();
var shelf = null, top = null;
for (var i = 0; i < ps.length; i++) {
  if (hasWidget(ps[i], "org.clouva.launcher")) shelf = ps[i];
  else if (ps[i].location == "top" && ps[i].widgets().length <= 1 && !hasWidget(ps[i], "org.kde.plasma.icontasks")) top = ps[i];
}
if (REPLACE) {
  for (var j = 0; j < ps.length; j++) {
    if (ps[j] !== shelf && ps[j] !== top) { log.push("removed panel " + ps[j].id); ps[j].remove(); }
  }
}

if (!shelf) {
  shelf = new Panel();
  shelf.location = "bottom";
  shelf.height = 60;
  shelf.lengthMode = "fill";
  shelf.floating = true;
  shelf.hiding = "none";
  shelf.addWidget("org.kde.plasma.panelspacer");
  shelf.addWidget("org.clouva.launcher");
  var tasks = shelf.addWidget("org.kde.plasma.icontasks");
  tasks.currentConfigGroup = ["General"];
  tasks.writeConfig("launchers", "preferred://filemanager,applications:org.kde.konsole.desktop,applications:systemsettings.desktop,preferred://browser");
  tasks.writeConfig("iconSpacing", "0");
  tasks.writeConfig("maxStripes", "1");
  tasks.writeConfig("indicateAudioStreams", "true");
  tasks.writeConfig("highlightWindows", "true");
  shelf.addWidget("org.kde.plasma.panelspacer");
  try { shelf.opacity = "translucent"; } catch (e) {}
  log.push("created shelf " + shelf.id);
}

if (!top) {
  top = new Panel();
  top.location = "top";
  top.height = 36;
  top.lengthMode = "fill";
  top.floating = false;
  top.hiding = "none";
  var sp = top.addWidget("org.kde.plasma.panelspacer");
  sp.currentConfigGroup = ["General"];
  sp.writeConfig("expanding", "false");
  sp.writeConfig("length", "2");
  try { top.opacity = "translucent"; } catch (e) {}
  log.push("created topbar " + top.id);
}

var d = desktops()[0];
if (d) {
  var have = {};
  d.widgets().forEach(function (w) { have[w.type] = true; });
  var put = function (type, x, y, w, h) {
    if (have[type]) return;
    d.addWidget(type, x, y, w, h);
    log.push("added " + type);
  };
  put("org.clouva.upnext", 32, 32, 240, 352);
  put("org.clouva.media", 288, 32, 384, 160);
  put("org.clouva.weather", 288, 208, 272, 192);
  put("org.clouva.notes", 32, 400, 320, 400);
}
print(log.join("; ") || "layout already in place");
