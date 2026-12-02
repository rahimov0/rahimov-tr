import SwiftUI
import CoreLocation
import WidgetKit
import UIKit
import AVFoundation

struct SettingsView: View {
    @Binding var path: [String]
    @ObservedObject private var loc = AutoLocation.shared
    @State private var notifOn = Notif.enabled
    @State private var prayers: [Bool] = Prayer.allCases.map { Notif.isOn($0) }
    @State private var offset = Notif.offset
    @State private var ramadan = Notif.ramadan
    @State private var sahur = Notif.sahurBefore
    @State private var denied = false
    @State private var remindSound = Notif.remindSound
    @State private var versionTaps = 0
    @State private var showDiag = false
    @State private var playing = false

    var body: some View {
        NavigationStack(path: $path) {
            Form {
                Section(T("Araçlar")) {
                    NavigationLink(value: "deprem") { Label(T("Son depremler"), systemImage: "waveform.path.ecg") }
                    NavigationLink(value: "tatil") { Label(T("Resmî tatiller"), systemImage: "calendar") }
                }
                Section {
                    LabeledContent(T("Şehir"), value: loc.city.name)
                    Toggle(isOn: Binding(get: { loc.auto }, set: { v in if v { loc.useAuto() } else { Store.autoLocation = false; loc.auto = false } })) {
                        Label(loc.busy ? T("Konum alınıyor…") : T("Bulunduğum yeri kullan"), systemImage: "location.fill")
                    }
                    NavigationLink { CitySearch(onPick: { c in loc.setManual(c) }, onAuto: nil) } label: { Label(T("Şehir ara"), systemImage: "magnifyingglass") }
                    if let e = loc.error { Text(e).font(.footnote).foregroundStyle(.secondary) }
                } header: { Text(T("Konum")) } footer: {
                    Text(loc.auto ? T("Uygulamayı her açtığında bulunduğun yere göre güncellenir.") : T("Elle seçtiğin şehir kullanılıyor. Otomatik için “Bulunduğum yeri kullan”ı aç."))
                }

                Section {
                    Toggle(T("Namaz vakti bildirimleri"), isOn: $notifOn)
                        .onChange(of: notifOn) { _, v in
                            Task {
                                if v { let ok = await Notif.requestPermission(); if !ok { denied = true; notifOn = false; return } }
                                Notif.enabled = notifOn; await Notif.reschedule()
                            }
                        }
                    if notifOn {
                        ForEach(Prayer.allCases, id: \.rawValue) { p in
                            Toggle(p.name, isOn: Binding(get: { prayers[p.rawValue] }, set: { prayers[p.rawValue] = $0; Notif.set(p, $0); Task { await Notif.reschedule() } }))
                        }
                        Button {
                            playing = SoundPreview.toggle("ezan")
                        } label: {
                            Label(playing ? T("Ezanı durdur") : T("Ezan sesini dinle"), systemImage: playing ? "stop.circle.fill" : "play.circle.fill")
                        }
                        Picker(T("Önceden hatırlat"), selection: $offset) {
                            Text(T("Hatırlatma yok")).tag(0)
                            ForEach([5, 10, 15, 30, 45], id: \.self) { m in Text(String(format: T("%d dk önce"), m)).tag(m) }
                        }
                        .onChange(of: offset) { _, v in Notif.offset = v; Task { await Notif.reschedule() } }
                        if offset > 0 || ramadan {
                            Picker(T("Hatırlatma sesi"), selection: $remindSound) {
                                Text(T("Yumuşak zil")).tag("zil")
                                Text(T("iOS varsayılanı")).tag("default")
                            }
                            .onChange(of: remindSound) { _, v in Notif.remindSound = v; SoundPreview.stop(); playing = false; if v == "zil" { _ = SoundPreview.toggle("zil") }; Task { await Notif.reschedule() } }
                        }
                        Toggle(T("Ramazan'da sahur ve iftar hatırlatması"), isOn: $ramadan)
                            .onChange(of: ramadan) { _, v in Notif.ramadan = v; Task { await Notif.reschedule() } }
                        if ramadan {
                            Picker(T("Sahur hatırlatması"), selection: $sahur) {
                                ForEach([30, 45, 60, 90], id: \.self) { m in Text(String(format: T("İmsaktan %d dk önce"), m)).tag(m) }
                            }
                            .onChange(of: sahur) { _, v in Notif.sahurBefore = v; Task { await Notif.reschedule() } }
                        }
                    }
                } header: { Text(T("Bildirimler")) } footer: {
                    Text(denied ? T("Bildirim izni kapalı. Ayarlar > KROV > Bildirimler'den açabilirsin.") : T("Vakitler Diyanet yöntemiyle, seçtiğin şehre göre hesaplanır.") + " " + T("Vakit girince kısa ezan okunur (Güneş hariç). Hatırlatma sesi yalnız önceden hatırlatmalarda ve sahurda çalar.") + " " + T("Ezan sesi telefonun zil sesi seviyesine bağlıdır: Ayarlar > Ses ve Dokunuş."))
                }

                Section(T("Widget'lar")) {
                    Text(T("Ana ekranda boş bir yere basılı tut, sol üstteki + düğmesine dokun ve “KROV”u ara. Panel, Namaz, Döviz ve Hava widget'larından istediğini ekleyebilirsin. Namaz widget'ı kilit ekranına da eklenebilir."))
                        .font(.callout).foregroundStyle(.secondary)
                }

                Section {
                    ForEach(Sources.all, id: \.name) { src in
                        Link(destination: URL(string: src.url)!) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(src.name).foregroundStyle(.primary)
                                Text(T(src.what)).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                } header: { Text(T("Veri kaynakları")) } footer: { Text(T("Veriler bilgilendirme amaçlıdır; yatırım tavsiyesi değildir. Lisanslar ve ayrıntılar için kaynağa dokun.")) }

                if showDiag {
                Section {
                    DisclosureGroup(T("Widget teşhisi")) {
                        let lines = WDiag.lines.reversed()
                        if lines.isEmpty { Text(T("Henüz kayıt yok.")).foregroundStyle(.secondary) }
                        ForEach(Array(lines.prefix(30).enumerated()), id: \.offset) { _, l in
                            Text(l).font(.system(size: 11, design: .monospaced)).textSelection(.enabled)
                        }
                        Button(T("Kopyala")) { UIPasteboard.general.string = WDiag.lines.joined(separator: "\n") }
                        Button(T("Temizle"), role: .destructive) { WDiag.clear() }
                    }
                }
                }
                Section(T("Hakkında")) {
                    Link(destination: URL(string: "https://rahimov.tr" + Lang.current.sitePrefix + "/gizlilik/")!) { Label(T("Gizlilik Politikası"), systemImage: "hand.raised.fill") }
                    Link(destination: URL(string: "https://rahimov.tr" + Lang.current.sitePrefix + "/iletisim/")!) { Label(T("İletişim"), systemImage: "envelope.fill") }
                    // Gizli teşhis ekranı: sürüm satırına 7 kez dokun
                    LabeledContent(T("Sürüm"), value: (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String) ?? "")
                        .contentShape(Rectangle())
                        .onTapGesture { versionTaps += 1; if versionTaps >= 7 { versionTaps = 0; withAnimation { showDiag.toggle() } } }
                }
            }
            .frame(maxWidth: 760)                                   // iPad: ortada okunaklı genişlik
            .frame(maxWidth: .infinity)
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle(T("Daha fazla"))
            .navigationDestination(for: String.self) { d in
                Group {
                    if d == "deprem" { WebTab(id: "daha:deprem", path: "/deprem/").navigationTitle(T("Son depremler")) }
                    else { WebTab(id: "daha:tatil", path: "/resmi-tatiller/").navigationTitle(T("Resmî tatiller")) }
                }
                .navigationBarTitleDisplayMode(.inline)
            }
                    }
    }

}

// MARK: - Konum

// MARK: - Şehir arama (Open-Meteo)

struct CitySearch: View {
    var onPick: (City) -> Void
    var onAuto: (() -> Void)? = nil
    @Environment(\.dismiss) var dismiss
    @State private var q = ""
    @State private var results: [Hit] = []
    struct Hit: Identifiable { let id = UUID(); let city: City; let sub: String }

    var body: some View {
        List {
            if let onAuto, q.isEmpty {
                Button { onAuto() } label: { Label(T("Bulunduğum yeri kullan"), systemImage: "location.fill") }
            }
            ForEach(results) { item in
                Button { onPick(item.city); dismiss() } label: {
                    VStack(alignment: .leading) { Text(item.city.name).foregroundStyle(.primary); Text(item.sub).font(.caption).foregroundStyle(.secondary) }
                }
            }
        }
        .searchable(text: $q, prompt: T("Şehir ya da ilçe"))
        .task(id: q) {
            guard q.count >= 2 else { results = []; return }
            try? await Task.sleep(nanoseconds: 300_000_000)
            if Task.isCancelled { return }
            let u = "https://geocoding-api.open-meteo.com/v1/search?name=\(q.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")&count=10&language=\(Lang.current.rawValue)"
            guard let d = try? await API.get(u), let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any], let r = j["results"] as? [[String: Any]] else { results = []; return }
            results = r.compactMap { o in
                guard let n = o["name"] as? String, let la = (o["latitude"] as? NSNumber)?.doubleValue, let lo = (o["longitude"] as? NSNumber)?.doubleValue else { return nil }
                let sub = [o["admin1"] as? String, o["country"] as? String].compactMap { $0 }.joined(separator: ", ")
                return Hit(city: City(name: n, lat: la, lon: lo), sub: sub)
            }
        }
        .navigationTitle(T("Şehir ara"))
    }
}

// MARK: - Veri kaynakları (kaynak gösterimi)

enum Sources {
    struct S { let name: String; let what: String; let url: String }
    static let all: [S] = [
        S(name: "Truncgil Finans", what: "Döviz ve altın fiyatları", url: "https://finans.truncgil.com/"),
        S(name: "Frankfurter (ECB)", what: "Döviz kuru grafikleri", url: "https://frankfurter.dev/"),
        S(name: "Exchange API (fawazahmed0)", what: "Diğer para birimlerinin grafikleri", url: "https://github.com/fawazahmed0/exchange-api"),
        S(name: "Open-Meteo", what: "Hava durumu ve şehir arama (CC BY 4.0)", url: "https://open-meteo.com/"),
        S(name: "AlAdhan", what: "Namaz vakitleri (Diyanet yöntemi)", url: "https://aladhan.com/"),
        S(name: "Kandilli Rasathanesi (KOERI)", what: "Son depremler", url: "http://www.koeri.boun.edu.tr/scripts/lst0.asp"),
        S(name: "CoinGecko", what: "Kripto para fiyatları", url: "https://www.coingecko.com/"),
        S(name: "Nager.Date", what: "Resmî tatiller", url: "https://date.nager.at/"),
        S(name: "BigDataCloud", what: "Konumdan şehir adı", url: "https://www.bigdatacloud.com/"),
        S(name: "“patara ezan” · sazman (Freesound)", what: "Bildirim ezan sesi (CC BY 4.0, kısaltılıp düzenlendi)", url: "https://freesound.org/people/sazman/sounds/28775/"),
    ]
}

/// Ayarlarda ses önizlemesi: sessiz modda da duyulsun diye playback kategorisi.
@MainActor enum SoundPreview {
    private static var player: AVAudioPlayer?
    static func stop() { player?.stop(); player = nil }
    /// Çalıyorsa durdurur, değilse başlatır. Çalmaya başladıysa true döner.
    static func toggle(_ name: String) -> Bool {
        if let p = player, p.isPlaying { stop(); return false }
        guard let url = Bundle.main.url(forResource: name, withExtension: "caf") else { return false }
        try? AVAudioSession.sharedInstance().setCategory(.playback, options: [.duckOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        player = try? AVAudioPlayer(contentsOf: url)
        player?.play()
        return player?.isPlaying ?? false
    }
}
