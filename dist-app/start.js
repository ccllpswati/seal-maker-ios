// While a new version is being published, the page and its scripts can belong to different versions for
// a few seconds. Then a script is missing and nothing would appear, so this waits and tries again.
;(function () {
  var KEY = 'seal-maker.tries', app = function () { return document.getElementById('app') }
  var tries = 0, waiting = false
  try { tries = +sessionStorage.getItem(KEY) || 0 } catch (e) { /* no storage */ }
  addEventListener('load', function () { setTimeout(function () { if (!waiting) try { sessionStorage.removeItem(KEY) } catch (e) { /* no storage */ } }, 4000) })
  // Text is drawn by WebAssembly. Without it (Lockdown Mode on an iPhone turns it off) nothing can be shown.
  function cannotRun() {
    app().innerHTML = '<p style="padding:24px;max-width:34em;font:18px/1.5 system-ui,sans-serif;color:#f2f7f2"></p>'
    app().firstChild.textContent = 'Seal Maker cannot start here, because this browser does not let it use WebAssembly. On an iPhone or iPad in Lockdown Mode, allow this site in the page menu of Safari. Otherwise use a current version of Chrome, Firefox, Edge or Safari.'
  }
  addEventListener('error', function (e) {
    var t = e.target
    if (e.message && !waiting && app() && !app().childElementCount) return cannotRun()
    if (waiting || !t || t.tagName !== 'SCRIPT' || t.type !== 'module') return
    waiting = true
    var again = tries < 12
    var show = function () {
      if (!app() || app().childElementCount) return
      app().innerHTML = '<p style="padding:24px;font:18px/1.5 system-ui,sans-serif;color:#f2f7f2"></p>'
      app().firstChild.textContent = again ? 'Seal Maker is being updated. It opens in a moment.' : 'Seal Maker could not be loaded. Check your connection, then reload this page.'
    }
    if (app()) show(); else addEventListener('DOMContentLoaded', show)
    if (!again) return
    try { sessionStorage.setItem(KEY, tries + 1) } catch (e2) { return }
    setTimeout(function () { location.reload() }, 2500)
  }, true)
})()
