import Foundation
import UIKit
import WebKit
import Capacitor
import UserNotifications
import StoreKit

/// PressureOnceBridgePlugin — iOS counterpart of the Android shell's native
/// surface for PressureOnce: `BillingBridge` (Play Billing) + `AndroidBridge`
/// (saveTextFile / saveBlob) + `NotificationBridge` (measurement reminders,
/// v1.2) + `ReviewBridge` (in-app review, v1.2). A document-start user script
/// defines all four objects with the exact JS-facing names/signatures the
/// shipped web core calls; StoreKit 2 (product pressureonce_pro_unlock,
/// $0.99 non-consumable) backs billing, and state is pushed through
/// `window.__onBilling` as a JSON string in the Android shape:
///   {"owned": <bool>, "status": ..., "price": "...", "debug": "..."}
/// Blob-anchor downloads (the core's export/backup path) are intercepted
/// exactly like the Android shell's BLOB_SHIM and routed to the share sheet
/// via saveBlob. Safe-area insets are pushed through `window.__setInsets`,
/// mirroring the Android shell's CSS-var transport.
/// Reminders: the page owns the schedule and pushes the whole payload
/// ({enabled, slots:[{id,label,time}], weekdays:[bool x7, Mon-first]});
/// native computes the fire times with the same rules as the page's
/// nextReminder() (strictly after now, earliest slot on an enabled day)
/// and schedules one-shot UNCalendarNotificationTrigger requests for the
/// next 14 days. A reminder tap lands on the Log view via
/// `window.__openView('log')`, mirroring the Android open_view handoff.
/// The core's promo-code entry is cut from the iOS copy (Jim's 2026-12-02
/// ruling: promo-code entry never ships on iOS), so the promo grant path
/// has no writer on this platform.
@objc(PressureOnceBridgePlugin)
public class PressureOnceBridgePlugin: CAPPlugin, CAPBridgedPlugin, UNUserNotificationCenterDelegate {

    public let identifier = "PressureOnceBridgePlugin"
    public let jsName = "PressureOnceBridge"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "billingBuy", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "billingRestore", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "billingRefresh", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "saveTextFile", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "saveBlob", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "openExternal", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "notifSet", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "notifClear", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "notifRequestPermission", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "notifRefreshGranted", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "reviewRequest", returnType: CAPPluginReturnPromise)
    ]

    private static let shimJS = #"""
(function(){
  if (window.BillingBridge) return;
  function plugin(){ return window.Capacitor && window.Capacitor.Plugins && window.Capacitor.Plugins.PressureOnceBridge; }
  function callNative(name, opts){ var p = plugin(); if (p && p[name]) { try { var r = p[name](opts || {}); if (r && r.catch) r.catch(function(){}); } catch(e){} } }
  window.__poBillingState = '';
  window.BillingBridge = {
    getState: function(){ callNative('billingRefresh', {}); return window.__poBillingState || ''; },
    refresh: function(){ callNative('billingRefresh', {}); },
    buy: function(){ callNative('billingBuy', {}); },
    restore: function(){ callNative('billingRestore', {}); }
  };
  window.AndroidBridge = {
    saveTextFile: function(name, content){ callNative('saveTextFile', {name: name || 'export.txt', content: content || ''}); },
    saveBlob: function(b64, name){ callNative('saveBlob', {base64: b64 || '', name: name || 'export.txt'}); },
    setSubScreen: function(sub){ window.__poSubScreen = sub; },
    openExternal: function(url){
      var u = (url || '').trim();
      var low = u.toLowerCase();
      if (low.indexOf('http://') !== 0 && low.indexOf('https://') !== 0) return 'badurl';
      callNative('openExternal', {url: u});
      return 'ok';
    }
  };
  window.__poNotifGranted = false;
  window.NotificationBridge = {
    setMeasurementReminders: function(json){ callNative('notifSet', {json: json || '{}'}); },
    clearMeasurementReminders: function(){ callNative('notifClear', {}); },
    notificationsGranted: function(){ callNative('notifRefreshGranted', {}); return !!window.__poNotifGranted; },
    requestNotificationPermission: function(){ callNative('notifRequestPermission', {}); }
  };
  window.ReviewBridge = {
    requestReview: function(){ callNative('reviewRequest', {}); }
  };
  // Blob-download shim — mirrors the Android shell's BLOB_SHIM exactly:
  // intercept <a download> clicks on blob: URLs and hand the bytes to native.
  function blobToB64(blob, cb){ var r = new FileReader(); r.onload = function(){ cb((r.result || '').split(',')[1] || ''); }; r.readAsDataURL(blob); }
  document.addEventListener('click', function(e){
    var a = e.target && e.target.closest ? e.target.closest('a[download]') : null;
    if (!a) return;
    var href = a.getAttribute('href') || '';
    if (href.indexOf('blob:') === 0) {
      e.preventDefault();
      fetch(href).then(function(r){ return r.blob(); }).then(function(b){
        blobToB64(b, function(b64){ try { window.AndroidBridge.saveBlob(b64, a.getAttribute('download') || 'export.txt'); } catch(x){} });
      }).catch(function(){});
    }
  }, true);
  // Safe-area insets -> the page's __setInsets transport (Android parity).
  function probeInsets(){ try {
    var d = document.createElement('div');
    d.style.cssText = 'position:fixed;top:0;left:0;width:0;visibility:hidden;padding-top:env(safe-area-inset-top,0px);padding-bottom:env(safe-area-inset-bottom,0px)';
    (document.documentElement || document.body).appendChild(d);
    var cs = getComputedStyle(d);
    var t = parseFloat(cs.paddingTop) || 0, b = parseFloat(cs.paddingBottom) || 0;
    d.remove();
    if (window.__setInsets) window.__setInsets(Math.round(t), Math.round(b));
  } catch(e){} }
  document.addEventListener('DOMContentLoaded', function(){ probeInsets(); setTimeout(probeInsets, 600); });
  window.addEventListener('resize', probeInsets);
})();
"""#

    private let store = StoreKitManager()
    private let reminderPrefix = "po.reminder."
    private var pendingOpenView: String?

    override public func load() {
        if let webView = bridge?.webView {
            webView.configuration.userContentController.addUserScript(
                WKUserScript(source: PressureOnceBridgePlugin.shimJS, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        }
        store.onState = { [weak self] json in self?.pushBilling(json) }
        store.onToast = { [weak self] msg in self?.toast(msg) }
        store.refresh()
        UNUserNotificationCenter.current().delegate = self
        refreshNotifGranted(push: false)
        NotificationCenter.default.addObserver(self, selector: #selector(appDidBecomeActive),
                                               name: UIApplication.didBecomeActiveNotification, object: nil)
        for delay in [2.0, 5.0] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                guard let self else { return }
                self.pushBilling(self.store.stateJSON())
            }
        }
    }

    @objc private func appDidBecomeActive() {
        store.refresh()
        refreshNotifGranted(push: true)
        eval("window.__onNativeResume&&window.__onNativeResume()")
        pushOpenView()
    }

    private func eval(_ js: String) {
        DispatchQueue.main.async { [weak self] in
            self?.bridge?.webView?.evaluateJavaScript(js, completionHandler: nil)
        }
    }

    private func jsStringLiteral(_ s: String) -> String {
        guard let data = try? JSONSerialization.data(withJSONObject: [s]),
              let arr = String(data: data, encoding: .utf8),
              arr.count >= 2 else { return "\"\"" }
        return String(arr.dropFirst().dropLast())
    }

    private func pushBilling(_ json: String) {
        eval("window.__poBillingState=\(jsStringLiteral(json));window.__onBilling&&window.__onBilling(\(jsStringLiteral(json)))")
    }

    private func toast(_ msg: String) {
        eval("window.toast&&window.toast(\(jsStringLiteral(msg)))")
    }

    @objc func billingBuy(_ call: CAPPluginCall) { store.buy(); call.resolve() }
    @objc func billingRestore(_ call: CAPPluginCall) { store.restore(); call.resolve() }
    @objc func billingRefresh(_ call: CAPPluginCall) { store.refresh(); call.resolve() }

    private func presentShare(items: [Any], _ call: CAPPluginCall) {
        DispatchQueue.main.async { [weak self] in
            guard let vc = self?.bridge?.viewController else { call.resolve(); return }
            let activity = UIActivityViewController(activityItems: items, applicationActivities: nil)
            if let pop = activity.popoverPresentationController {
                pop.sourceView = vc.view
                pop.sourceRect = CGRect(x: vc.view.bounds.midX, y: vc.view.bounds.midY, width: 0, height: 0)
            }
            vc.present(activity, animated: true, completion: nil)
            call.resolve()
        }
    }

    @objc func saveTextFile(_ call: CAPPluginCall) {
        let name = call.getString("name") ?? "export.txt"
        let content = call.getString("content") ?? ""
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        do {
            try content.write(to: url, atomically: true, encoding: .utf8)
            presentShare(items: [url], call)
        } catch {
            presentShare(items: [content], call)
        }
    }

    @objc func saveBlob(_ call: CAPPluginCall) {
        let name = call.getString("name") ?? "export.txt"
        let base64 = call.getString("base64") ?? ""
        guard let data = Data(base64Encoded: base64) else {
            presentShare(items: [base64], call)
            return
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        do {
            try data.write(to: url, options: .atomic)
            presentShare(items: [url], call)
        } catch {
            call.resolve()
        }
    }

    @objc func openExternal(_ call: CAPPluginCall) {
        let raw = (call.getString("url") ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let low = raw.lowercased()
        guard (low.hasPrefix("http://") || low.hasPrefix("https://")), let url = URL(string: raw) else {
            call.resolve()
            return
        }
        DispatchQueue.main.async {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
        }
        call.resolve()
    }

    // MARK: - NotificationBridge (measurement reminders)

    private func refreshNotifGranted(push: Bool) {
        UNUserNotificationCenter.current().getNotificationSettings { [weak self] settings in
            let granted = settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional
            DispatchQueue.main.async {
                self?.eval("window.__poNotifGranted=\(granted ? "true" : "false")")
                if push {
                    self?.eval("window.__onNotificationPermission&&window.__onNotificationPermission(\(granted ? "true" : "false"))")
                }
            }
        }
    }

    @objc func notifRefreshGranted(_ call: CAPPluginCall) {
        refreshNotifGranted(push: false)
        call.resolve()
    }

    @objc func notifRequestPermission(_ call: CAPPluginCall) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { [weak self] _, _ in
            self?.refreshNotifGranted(push: true)
        }
        call.resolve()
    }

    private func clearReminders() {
        let center = UNUserNotificationCenter.current()
        center.getPendingNotificationRequests { [reminderPrefix] requests in
            let ids = requests.map { $0.identifier }.filter { $0.hasPrefix(reminderPrefix) }
            center.removePendingNotificationRequests(withIdentifiers: ids)
        }
    }

    @objc func notifClear(_ call: CAPPluginCall) {
        clearReminders()
        call.resolve()
    }

    @objc func notifSet(_ call: CAPPluginCall) {
        let json = call.getString("json") ?? "{}"
        clearReminders()
        guard let data = json.data(using: .utf8),
              let sched = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let enabled = sched["enabled"] as? Bool, enabled,
              let slots = sched["slots"] as? [[String: Any]], !slots.isEmpty,
              let weekdays = sched["weekdays"] as? [Bool], weekdays.count == 7,
              weekdays.contains(true) else {
            call.resolve()
            return
        }
        // Mirror the page's nextReminder() rules over the next 14 days:
        // enabled weekday (Mon-first), slot time strictly after now.
        let cal = Calendar.current
        let now = Date()
        var fires: [(Date, String)] = []
        for dayOffset in 0..<14 {
            guard let day = cal.date(byAdding: .day, value: dayOffset, to: now) else { continue }
            let weekday = cal.component(.weekday, from: day) // 1=Sun..7=Sat
            let monFirst = (weekday + 5) % 7 // Mon=0..Sun=6
            guard weekdays[monFirst] else { continue }
            for slot in slots {
                guard let timeStr = slot["time"] as? String else { continue }
                let parts = timeStr.split(separator: ":")
                guard parts.count == 2, let hh = Int(parts[0]), let mm = Int(parts[1]),
                      (0...23).contains(hh), (0...59).contains(mm) else { continue }
                var comps = cal.dateComponents([.year, .month, .day], from: day)
                comps.hour = hh
                comps.minute = mm
                comps.second = 0
                guard let fire = cal.date(from: comps), fire > now else { continue }
                fires.append((fire, (slot["label"] as? String) ?? ""))
            }
        }
        fires.sort { $0.0 < $1.0 }
        let center = UNUserNotificationCenter.current()
        for (fire, label) in fires.prefix(32) {
            let content = UNMutableNotificationContent()
            content.title = "Time to measure"
            let slotPrefix = label.isEmpty ? "" : label + " — "
            content.body = slotPrefix + "take a reading with your cuff, then tap to log the numbers in PressureOnce."
            content.sound = .default
            content.userInfo = ["open_view": "log"]
            let comps = cal.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            let id = reminderPrefix + String(Int(fire.timeIntervalSince1970))
            center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger), withCompletionHandler: nil)
        }
        call.resolve()
    }

    // A reminder tap lands on the Log view (Android open_view parity).
    private func pushOpenView() {
        guard let v = pendingOpenView else { return }
        pendingOpenView = nil
        eval("window.__openView&&window.__openView(\(jsStringLiteral(v)))")
    }

    public func userNotificationCenter(_ center: UNUserNotificationCenter,
                                       didReceive response: UNNotificationResponse,
                                       withCompletionHandler completionHandler: @escaping () -> Void) {
        if let v = response.notification.request.content.userInfo["open_view"] as? String {
            pendingOpenView = v
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in self?.pushOpenView() }
        }
        completionHandler()
    }

    public func userNotificationCenter(_ center: UNUserNotificationCenter,
                                       willPresent notification: UNNotification,
                                       withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }

    // MARK: - ReviewBridge (gated in-app review prompt)

    @objc func reviewRequest(_ call: CAPPluginCall) {
        DispatchQueue.main.async { [weak self] in
            if let scene = self?.bridge?.viewController?.view.window?.windowScene {
                SKStoreReviewController.requestReview(in: scene)
            }
            self?.eval("window.__onReviewResult&&window.__onReviewResult(true)")
        }
        call.resolve()
    }
}
