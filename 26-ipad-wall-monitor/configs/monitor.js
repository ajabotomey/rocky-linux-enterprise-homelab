// Pure decision logic for the wall monitor. No DOM, so it can be tested under node.
(function (root) {
  var STALE_MS = 60000;

  function level(pct) {
    if (!isFinite(pct)) return 'unknown';
    if (pct >= 85) return 'crit';
    if (pct >= 70) return 'warn';
    return 'ok';
  }

  function isStale(src, now) {
    return src.lastOk === null || now - src.lastOk > STALE_MS;
  }

  function overallStatus(s, hostCount, alertCount, kumaDownCount, kumaCount, now) {
    if (isStale(s.prom, now) || isStale(s.am, now)) return 'stale';
    if (hostCount === 0 || kumaCount === 0 || alertCount > 0 || kumaDownCount > 0 || isStale(s.kuma, now)) return 'attention';
    return 'ok';
  }

  // Kuma status values: 0 down, 1 up, 2 pending, 3 maintenance. Only 0 counts as down.
  function parseKumaMonitors(text) {
    var all = [];
    String(text).split('\n').forEach(function (line) {
      var m = /^monitor_status\{([^}]*)\}\s+(\S+)/.exec(line);
      if (!m) return;
      var n = /monitor_name="((?:[^"\\]|\\.)*)"/.exec(m[1]);
      all.push({ name: n ? n[1] : 'unknown monitor', status: Number(m[2]) });
    });
    return all;
  }

  function sparklinePath(values, w, h) {
    var pts = [];
    values.forEach(function (v, i) { if (isFinite(v)) pts.push([i, v]); });
    if (pts.length < 2) return '';
    var last = values.length - 1 || 1;
    var min = Math.min.apply(null, pts.map(function (p) { return p[1]; }));
    var max = Math.max.apply(null, pts.map(function (p) { return p[1]; }));
    var span = max - min || 1;
    return pts.map(function (p, i) {
      var x = (p[0] / last * w).toFixed(1);
      var y = (h - (p[1] - min) / span * h).toFixed(1);
      return (i ? 'L' : 'M') + x + ' ' + y;
    }).join(' ');
  }

  var api = { level: level, overallStatus: overallStatus, parseKumaMonitors: parseKumaMonitors, sparklinePath: sparklinePath };
  if (typeof module !== 'undefined' && module.exports) module.exports = api;
  else root.WallMonitor = api;
})(typeof window !== 'undefined' ? window : this);
