import WidgetKit
import SwiftUI
import AppIntents

// MARK: - Renkler (sitedeki bento paleti)

extension Color {
    init(light: UInt, dark: UInt) {
        self = Color(UIColor { tc in
            let v = tc.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255, blue: CGFloat(v & 0xFF) / 255, alpha: 1)
        })
    }
    static let fxBg = Color(light: 0xE6EFE6, dark: 0x18241C)
    static let wxBg = Color(light: 0xE1ECF7, dark: 0x152130)
    static let panelBg = Color(light: 0xF2EFE8, dark: 0x121110)
    static let ink = Color(light: 0x1B1A17, dark: 0xF2EEE6)
    static let ink2 = Color(light: 0x57524A, dark: 0xB5AFA4)
    static let up = Color(light: 0x1D7A48, dark: 0x5CC58C)
    static let down = Color(light: 0xC0352E, dark: 0xF27A71)
    static let upLight = Color(hex: 0x7BE3A8)
    static let downLight = Color(hex: 0xFF9C93)
    init(hex v: UInt) { self.init(red: Double((v >> 16) & 0xFF) / 255, green: Double((v >> 8) & 0xFF) / 255, blue: Double(v & 0xFF) / 255) }
}

/// Namaz kutusu: vakte göre gökyüzü rengi (sitedeki gibi). Ramazan'da sıcak gün batımı.
func skyGradient(_ phase: Int, ramadan: Bool) -> LinearGradient {
    let pairs: [(UInt, UInt)] = [(0x0D1424, 0x26335C), (0x1E1B3A, 0xC9755A), (0x2D3A6B, 0xF0B072), (0x1F5D93, 0x3E8BC6), (0x2E5578, 0xC08A4A), (0x3A1E4C, 0xB5523A)]
    let p = ramadan ? (0x2A1640 as UInt, 0x8C3B2E as UInt) : pairs[max(0, min(5, phase))]
    func c(_ v: UInt) -> Color { Color(red: Double((v >> 16) & 0xFF) / 255, green: Double((v >> 8) & 0xFF) / 255, blue: Double(v & 0xFF) / 255) }
    return LinearGradient(colors: [c(p.0), c(p.1)], startPoint: .topLeading, endPoint: .bottomTrailing)
}

struct ChangeText: View {
    let v: Double
    var dark = false
    var body: some View {
        Text((v > 0 ? "▲ " : v < 0 ? "▼ " : "") + Fmt.pct(v))
            .font(.caption2.weight(.bold))
            .foregroundStyle(dark ? (v > 0 ? Color.upLight : v < 0 ? Color.downLight : .white.opacity(0.7)) : (v > 0 ? Color.up : v < 0 ? Color.down : Color.ink2))
    }
}

/// Değişim rozeti: koyu zeminde hap şeklinde ▲ %0,03
struct ChangeChip: View {
    let v: Double; var size: CGFloat = 11
    var body: some View {
        Text((v > 0 ? "▲ " : v < 0 ? "▼ " : "") + Fmt.pct(v))
            .font(.system(size: size, weight: .bold)).monospacedDigit().lineLimit(1)
            .foregroundStyle(v > 0 ? Color.upLight : v < 0 ? Color.downLight : .white.opacity(0.8))
            .padding(.horizontal, 6).padding(.vertical, 2)
            .background((v > 0 ? Color.upLight : v < 0 ? Color.downLight : .white).opacity(0.16), in: Capsule())
    }
}

/// Döviz kartlarının zemini: koyu zümrüt yeşili, üstte hafif ışık
struct FxBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x0D3527), Color(hex: 0x1C6446)], startPoint: .topLeading, endPoint: .bottomTrailing)
            RadialGradient(colors: [.white.opacity(0.16), .clear], center: .topTrailing, startRadius: 0, endRadius: 140)
            Image(systemName: "chart.line.uptrend.xyaxis").font(.system(size: 64, weight: .semibold)).foregroundStyle(.white.opacity(0.05))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing).offset(x: 8, y: 6)
        }
    }
}

/// Küçük para birimi rozeti ($, €, altın)
struct CoinBadge: View {
    let text: String; var gold = false; var size: CGFloat = 18
    var body: some View {
        Text(text).font(.system(size: size * 0.58, weight: .heavy, design: .rounded)).foregroundStyle(gold ? Color(hex: 0x5A3B00) : .white)
            .frame(width: size, height: size)
            .background(gold ? AnyShapeStyle(LinearGradient(colors: [Color(hex: 0xFFE38A), Color(hex: 0xE0A82E)], startPoint: .top, endPoint: .bottom)) : AnyShapeStyle(Color.white.opacity(0.2)), in: Circle())
    }
}

/// Dolar + gram altın kartı (küçük Piyasa widget'ı ve paneldeki döviz kutusu)
struct FxCard: View {
    let m: Market; var compact = false; var time: Date? = nil
    var body: some View {
        let usd = m.rates["USD"], gra = m.rates["GRA"]
        VStack(alignment: .leading, spacing: compact ? 3 : 4) {
            HStack(spacing: 5) {
                CoinBadge(text: "$", size: compact ? 16 : 18)
                Text(T("Dolar")).font(.system(size: compact ? 11 : 12, weight: .semibold)).foregroundStyle(.white.opacity(0.85)).lineLimit(1)
                Spacer(minLength: 0)
                if let time { Text(Fmt.time(time)).font(.system(size: 10, weight: .medium)).foregroundStyle(.white.opacity(0.6)) }
            }
            Text(Fmt.num(usd?.sell ?? 0, 2) + " ₺").font(.system(size: compact ? 20 : 25, weight: .bold, design: .rounded)).monospacedDigit()
                .foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.6)
            if let usd { ChangeChip(v: usd.change, size: compact ? 10 : 11) }
            Spacer(minLength: 2)
            Rectangle().fill(.white.opacity(0.14)).frame(height: 1)
            HStack(spacing: 5) {
                CoinBadge(text: "g", gold: true, size: compact ? 16 : 18)
                VStack(alignment: .leading, spacing: 0) {
                    Text(T("Gram altın")).font(.system(size: 10, weight: .semibold)).foregroundStyle(.white.opacity(0.75)).lineLimit(1)
                    HStack(spacing: 4) {
                        Text(Fmt.num(gra?.sell ?? 0, 0) + " ₺").font(.system(size: compact ? 13 : 15, weight: .bold, design: .rounded)).monospacedDigit().foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.7)
                        if let gra, !compact { ChangeText(v: gra.change, dark: true).lineLimit(1).minimumScaleFactor(0.7) }
                    }
                }
            }
            if let gra, compact { ChangeText(v: gra.change, dark: true).lineLimit(1).minimumScaleFactor(0.7) }
        }
    }
}

// MARK: - Namaz

extension Prayer {
    var symbol: String { ["moon.stars.fill", "sunrise.fill", "sun.max.fill", "sun.haze.fill", "sunset.fill", "moon.fill"][rawValue] }
}

struct PrayerState {
    var city: String
    var day: PrayerDay?
    var targetName: String
    var target: Date?
    var prev: Date?
    var nextIndex: Int
    var phase: Int
    var ramadan: Bool
    var hijri: String        // "Ramazan'ın 5. günü" (yalnız Ramazan'da)
    var hijriDate: String    // "7 Cemaziyelahir 1448"

    static func compute(days: [PrayerDay], at now: Date, city: String) -> PrayerState {
        guard let today = days.first(where: { Calendar.current.isDate($0.date, inSameDayAs: now) }) ?? days.first else {
            return PrayerState(city: city, day: nil, targetName: T("Vakitler alınamadı"), target: nil, prev: nil, nextIndex: -1, phase: 0, ramadan: false, hijri: "", hijriDate: "")
        }
        let tomorrow = days.first { $0.date > today.date }
        var idx = today.times.firstIndex { $0 > now } ?? -1
        var target: Date? = idx >= 0 ? today.times[idx] : tomorrow?.times.first
        let lastPassed = today.times.last { $0 <= now }
        var prev: Date? = lastPassed ?? today.times.last.map { $0.addingTimeInterval(-86400) }
        if idx < 0 { idx = 0 }
        let phase = (idx + 5) % 6
        let ramadanNow = today.hijriMonth == 9 || (tomorrow?.hijriMonth == 9 && now > today.times[4])
        var name = String(format: T("%@ vaktine"), Prayer(rawValue: idx)!.name)
        if ramadanNow {
            let iftar = today.times[4], imsak = today.times[0]
            if today.hijriMonth == 9 && now >= imsak && now < iftar { target = iftar; prev = imsak; name = T("İftara") }
            else { target = now < imsak ? imsak : tomorrow?.times.first; prev = now < imsak ? today.times[4].addingTimeInterval(-86400) : iftar; name = T("Sahura (imsak)") }
        }
        let hijri = today.hijriMonth == 9 ? String(format: T("Ramazan'ın %d. günü"), today.hijriDay) : ""
        return PrayerState(city: city, day: today, targetName: name, target: target, prev: prev, nextIndex: idx, phase: phase, ramadan: ramadanNow, hijri: hijri, hijriDate: Hijri.date(today))
    }
}

struct NamazEntry: TimelineEntry { let date: Date; let s: PrayerState }

struct NamazProvider: TimelineProvider {
    func placeholder(in context: Context) -> NamazEntry { NamazEntry(date: Date(), s: sample()) }
    func getSnapshot(in context: Context, completion: @escaping (NamazEntry) -> Void) { completion(placeholder(in: context)) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<NamazEntry>) -> Void) {
        Task {
            let city = await WidgetCity.resolve()
            let days = await API.within(10) { try await API.prayerDays(city, days: 3) } ?? []
            let now = Date()
            var points = [now]
            for d in days { points += d.times.filter { $0 > now } }
            points = Array(points.sorted().prefix(context.family == .systemLarge ? 4 : 14))
            let entries = points.map { NamazEntry(date: $0, s: PrayerState.compute(days: days, at: $0.addingTimeInterval(1), city: city.name)) }
            let next = days.isEmpty ? now.addingTimeInterval(900) : min((points.last ?? now).addingTimeInterval(60), now.addingTimeInterval(6 * 3600))
            WDiag.log("namaz-\(context.family)", "tamam")
            completion(Timeline(entries: entries.isEmpty ? [placeholder(in: context)] : entries, policy: .after(next)))
        }
    }
    func sample() -> PrayerState {
        let now = Date()
        let base = Calendar.current.startOfDay(for: now)
        let t = [6.2, 7.7, 12.9, 15.5, 17.9, 19.3].map { base.addingTimeInterval($0 * 3600) }
        let day = PrayerDay(date: base, times: t, hijriMonth: 6, hijriDay: 7, hijriYear: "1448")
        return PrayerState.compute(days: [day], at: now, city: Store.city.name)
    }
}

/// İki vakit arasındaki ilerleme (widget içinde kendiliğinden ilerler)
struct PrayerProgress: View {
    let s: PrayerState
    var body: some View {
        if let a = s.prev, let b = s.target, a < b {
            ProgressView(timerInterval: a...b, countsDown: false) { EmptyView() } currentValueLabel: { EmptyView() }
                .progressViewStyle(.linear).tint(.white).background(.white.opacity(0.18), in: Capsule())
        }
    }
}

struct PrayerRow: View {
    let p: Prayer; let time: Date; let isNext: Bool; var big = false
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: p.symbol).font(.system(size: big ? 15 : 11, weight: .semibold)).frame(width: big ? 22 : 16)
                .symbolRenderingMode(.hierarchical)
            Text(p.name).font(.system(size: big ? 15 : 12, weight: isNext ? .bold : .medium)).lineLimit(1)
            Spacer(minLength: 4)
            Text(Fmt.time(time)).font(.system(size: big ? 16 : 12.5, weight: .bold)).monospacedDigit()
        }
        .padding(.horizontal, big ? 12 : 7).padding(.vertical, big ? 7 : 2.5)
        .background(.white.opacity(isNext ? 0.24 : 0), in: RoundedRectangle(cornerRadius: big ? 10 : 7))
        .foregroundStyle(.white.opacity(isNext ? 1 : 0.85))
    }
}

/// Kalan süre, küçük: "10:06:59 kaldı"
struct Remaining: View {
    let from: Date; let to: Date; var size: CGFloat = 11
    var body: some View {
        if to > from {
            HStack(spacing: 3) {
                Text(timerInterval: from...to, countsDown: true).monospacedDigit().fixedSize()
                Text(T("kaldı"))
            }
            .font(.system(size: size, weight: .semibold)).foregroundStyle(.white.opacity(0.9)).lineLimit(1)
        }
    }
}

struct NamazView: View {
    @Environment(\.widgetFamily) var family
    let e: NamazEntry
    var nextTime: String {
        guard let d = e.s.day, e.s.nextIndex >= 0 else { return "" }
        return Fmt.time(e.s.target ?? d.times[e.s.nextIndex])
    }
    var body: some View {
        let s = e.s
        switch family {
        case .accessoryInline:
            Group {
                if let t = s.target { Text("\(s.targetName) \(t, style: .timer)") } else { Text(s.targetName) }
            }.containerBackground(for: .widget) { Color.clear }
        case .accessoryCircular:
            Group {
                if let a = s.prev, let b = s.target, a < b {
                    ProgressView(timerInterval: a...b, countsDown: true) {
                        Image(systemName: s.ramadan ? "moon.stars.fill" : (Prayer(rawValue: s.nextIndex)?.symbol ?? "moon.fill"))
                    } currentValueLabel: {
                        Text(nextTime).font(.system(size: 11, weight: .bold)).monospacedDigit()
                    }
                    .progressViewStyle(.circular)
                } else {
                    Image(systemName: "moon.fill")
                }
            }.containerBackground(for: .widget) { AccessoryWidgetBackground() }
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 4) {
                    Image(systemName: s.ramadan ? "moon.stars.fill" : (Prayer(rawValue: s.nextIndex)?.symbol ?? "moon.fill"))
                    Text(s.targetName).lineLimit(1)
                }.font(.caption.weight(.semibold))
                if let t = s.target { Text(t, style: .timer).font(.title3.weight(.bold)).monospacedDigit() }
                Text("\(nextTime) · \(s.city)").font(.caption2).foregroundStyle(.secondary).lineLimit(1)
            }.containerBackground(for: .widget) { Color.clear }
        case .systemSmall:
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 5) {
                    Image(systemName: s.ramadan ? "moon.stars.fill" : (Prayer(rawValue: s.nextIndex)?.symbol ?? "moon.fill")).symbolRenderingMode(.hierarchical)
                    Text(s.city).lineLimit(1)
                }.font(.system(size: 12, weight: .semibold)).foregroundStyle(.white.opacity(0.9))
                Text(Prayer(rawValue: s.nextIndex)?.name ?? s.targetName).font(.system(size: 14, weight: .semibold)).foregroundStyle(.white.opacity(0.9)).lineLimit(1).padding(.top, 4)
                Text(nextTime).font(.system(size: 30, weight: .bold, design: .rounded)).monospacedDigit().foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.7)
                Spacer(minLength: 0)
                if let t = s.target { Remaining(from: e.date, to: t).padding(.bottom, 3) }
                PrayerProgress(s: s).frame(width: 96)
                Text(s.hijri.isEmpty ? nextTime : s.hijri).font(.system(size: 11, weight: .semibold)).foregroundStyle(.white.opacity(0.85)).lineLimit(1).padding(.top, 3)
            }
            .shadow(color: .black.opacity(0.25), radius: 2, y: 1)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .containerBackground(for: .widget) { PrayerSky(phase: s.phase, ramadan: s.ramadan, mosqueScale: 0.44) }
        case .systemMedium:
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(s.city).font(.system(size: 13, weight: .bold)).foregroundStyle(.white).lineLimit(1)
                    Text(s.hijri.isEmpty ? s.hijriDate : s.hijri).font(.system(size: 11, weight: .medium)).foregroundStyle(.white.opacity(0.8)).lineLimit(1)
                    Spacer(minLength: 0)
                    Text(Prayer(rawValue: s.nextIndex)?.name ?? s.targetName).font(.system(size: 14, weight: .semibold)).foregroundStyle(.white.opacity(0.9)).lineLimit(1)
                    Text(nextTime).font(.system(size: 32, weight: .bold, design: .rounded)).monospacedDigit().foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.7)
                    if let t = s.target { Remaining(from: e.date, to: t).padding(.top, 2) }
                    PrayerProgress(s: s).frame(maxWidth: 120).padding(.top, 3)
                }
                .shadow(color: .black.opacity(0.25), radius: 2, y: 1)
                .frame(maxWidth: .infinity, alignment: .leading)
                if let d = s.day {
                    VStack(spacing: 1) {
                        ForEach(Prayer.allCases, id: \.rawValue) { p in
                            PrayerRow(p: p, time: d.times[p.rawValue], isNext: p.rawValue == s.nextIndex && !s.ramadan)
                        }
                    }
                    .padding(4)
                    .background(.black.opacity(0.22), in: RoundedRectangle(cornerRadius: 12))
                    .frame(width: 146)
                }
            }
            .containerBackground(for: .widget) { PrayerSky(phase: s.phase, ramadan: s.ramadan, mosqueScale: 0.62, mosqueAlign: .bottomLeading) }
        default:
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(s.city).font(.system(size: 17, weight: .bold)).foregroundStyle(.white)
                        Text(s.hijriDate).font(.system(size: 12, weight: .medium)).foregroundStyle(.white.opacity(0.8))
                    }
                    Spacer()
                    if !s.hijri.isEmpty { Text(s.hijri).font(.system(size: 12, weight: .bold)).foregroundStyle(hexWarm).padding(.horizontal, 8).padding(.vertical, 4).background(.black.opacity(0.25), in: Capsule()) }
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(Prayer(rawValue: s.nextIndex)?.name ?? s.targetName).font(.system(size: 15, weight: .semibold)).foregroundStyle(.white.opacity(0.9))
                    HStack(alignment: .lastTextBaseline) {
                        Text(nextTime).font(.system(size: 40, weight: .bold, design: .rounded)).monospacedDigit().foregroundStyle(.white)
                        Spacer()
                        if let t = s.target { Remaining(from: e.date, to: t, size: 13) }
                    }
                    PrayerProgress(s: s).padding(.top, 2)
                }
                .shadow(color: .black.opacity(0.25), radius: 2, y: 1)
                Spacer(minLength: 0)
                if let d = s.day {
                    VStack(spacing: 2) {
                        ForEach(Prayer.allCases, id: \.rawValue) { p in
                            PrayerRow(p: p, time: d.times[p.rawValue], isNext: p.rawValue == s.nextIndex && !s.ramadan, big: true)
                        }
                    }
                    .padding(5)
                    .background(.black.opacity(0.24), in: RoundedRectangle(cornerRadius: 16))
                }
            }
            .containerBackground(for: .widget) { PrayerSky(phase: s.phase, ramadan: s.ramadan, mosqueScale: 0.5, mosqueAlign: .bottomTrailing) }
        }
    }
    private var hexWarm: Color { Color(red: 1, green: 0.85, blue: 0.5) }
}

struct NamazWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "namaz", provider: NamazProvider()) { e in
            NamazView(e: e).widgetURL(URL(string: "rahimov://namaz"))
        }
        .configurationDisplayName(T("Namaz vakti"))
        .description(T("Sıradaki vakte geri sayım; Ramazan'da iftar ve sahur."))
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

// MARK: - Döviz

struct MarketEntry: TimelineEntry { let date: Date; let m: Market }

struct MarketProvider: TimelineProvider {
    func placeholder(in context: Context) -> MarketEntry { MarketEntry(date: Date(), m: API.cachedMarket ?? .placeholder) }
    func getSnapshot(in context: Context, completion: @escaping (MarketEntry) -> Void) { completion(placeholder(in: context)) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<MarketEntry>) -> Void) {
        Task {
            let m = await API.within(10) { try await API.market() } ?? API.cachedMarket ?? .placeholder
            WDiag.log("doviz-\(context.family)", "tamam")
            completion(Timeline(entries: [MarketEntry(date: Date(), m: m)], policy: .after(Date().addingTimeInterval(15 * 60))))
        }
    }
}

struct RateRow: View {
    let label: String; let r: Rate?; let digits: Int; var badge: String = ""; var gold = false
    var body: some View {
        HStack(alignment: .center, spacing: 8) {
            if !badge.isEmpty { CoinBadge(text: badge, gold: gold, size: 22) }
            Text(label).font(.caption.weight(.semibold)).foregroundStyle(.white.opacity(0.85)).lineLimit(1)
            Spacer(minLength: 4)
            VStack(alignment: .trailing, spacing: 1) {
                Text((r.map { Fmt.num($0.sell, digits) } ?? "—") + " ₺").font(.subheadline.weight(.bold)).monospacedDigit().foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.7)
                if let r { ChangeText(v: r.change, dark: true) }
            }
        }
    }
}

struct MarketView: View {
    @Environment(\.widgetFamily) var family
    let e: MarketEntry
    var body: some View {
        let r = e.m.rates
        Group {
            if family == .systemSmall {
                FxCard(m: e.m, time: e.date)
            } else {
                VStack(alignment: .leading, spacing: family == .systemLarge ? 9 : 5) {
                    HStack { Text(T("Piyasa")).font(.caption.weight(.bold)).foregroundStyle(.white.opacity(0.85)); Spacer(); Text(Fmt.time(e.date)).font(.caption2).foregroundStyle(.white.opacity(0.6)) }
                    RateRow(label: T("Dolar"), r: r["USD"], digits: 4, badge: "$")
                    RateRow(label: T("Euro"), r: r["EUR"], digits: 4, badge: "€")
                    RateRow(label: T("Gram altın"), r: r["GRA"], digits: 2, badge: "g", gold: true)
                    if family == .systemLarge {
                        RateRow(label: T("Sterlin"), r: r["GBP"], digits: 4, badge: "£")
                        RateRow(label: T("Çeyrek altın"), r: r["CEYREKALTIN"], digits: 2, badge: "¼", gold: true)
                        RateRow(label: T("Gümüş"), r: r["GUMUS"], digits: 2, badge: "Ag")
                        Spacer(minLength: 0)
                    }
                }
            }
        }
        .containerBackground(for: .widget) { FxBackground() }
    }
}

struct DovizWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "doviz", provider: MarketProvider()) { e in
            MarketView(e: e).widgetURL(URL(string: "rahimov://doviz"))
        }
        .configurationDisplayName(T("Döviz ve altın"))
        .description(T("Dolar, euro ve gram altın; yaklaşık 20 dakikada bir yenilenir."))
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

// MARK: - Hava

/// Önümüzdeki saat başları (widget internetsiz de saat saat ilerlesin)
func nextHours(_ n: Int, from now: Date = Date()) -> [Date] {
    guard n > 0 else { return [] }
    let cal = Calendar.current
    guard let h0 = cal.dateInterval(of: .hour, for: now)?.start else { return [] }
    return (1...n).compactMap { cal.date(byAdding: .hour, value: $0, to: h0) }
}

func wxGradient(_ code: Int, day: Bool) -> LinearGradient {
    func c(_ v: UInt) -> Color { Color(red: Double((v >> 16) & 0xFF) / 255, green: Double((v >> 8) & 0xFF) / 255, blue: Double(v & 0xFF) / 255) }
    let p: (UInt, UInt)
    switch code {
    case 95...99: p = (0x23253A, 0x4A3F66)
    case 71...77, 85, 86: p = day ? (0x6F86A6, 0xAFC2D8) : (0x2A3550, 0x51607E)
    case 51...67, 80...82: p = day ? (0x3B4C66, 0x667A94) : (0x141C2E, 0x2F3D57)
    case 3, 45, 48: p = day ? (0x5A6A80, 0x8D9CB0) : (0x1A2133, 0x3A4459)
    default: p = day ? (0x2B74CF, 0x6BB2EE) : (0x0B1430, 0x2A3A6B)
    }
    return LinearGradient(colors: [c(p.0), c(p.1)], startPoint: .top, endPoint: .bottom)
}

struct WeatherEntry: TimelineEntry { let date: Date; let w: Weather; let city: String }

struct WeatherProvider: TimelineProvider {
    func placeholder(in context: Context) -> WeatherEntry { WeatherEntry(date: Date(), w: API.cachedWeather ?? .placeholder, city: Store.city.name) }
    func getSnapshot(in context: Context, completion: @escaping (WeatherEntry) -> Void) { completion(placeholder(in: context)) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<WeatherEntry>) -> Void) {
        Task {
            let c = await WidgetCity.resolve()
            let w = await API.within(10) { try await API.weather(c) } ?? API.cachedWeather ?? .placeholder
            let now = Date()
            var entries = [WeatherEntry(date: now, w: w, city: c.name)]
            let n = context.family == .systemLarge ? 2 : context.family == .systemMedium ? 6 : 12
            for (k, d) in (w.hours.isEmpty ? [] : nextHours(min(n, w.hours.count))).enumerated() { entries.append(WeatherEntry(date: d, w: w.advanced(hours: k + 1), city: c.name)) }
            WDiag.log("hava-\(context.family)", "tamam")
            completion(Timeline(entries: entries, policy: .after(now.addingTimeInterval(30 * 60))))
        }
    }
}

struct WxIcon: View {
    let code: Int; let day: Bool; var size: CGFloat = 16
    var body: some View { Image(systemName: WX.symbol(code, day: day)).symbolRenderingMode(.multicolor).font(.system(size: size)).frame(height: size + 4) }
}

struct HourCell: View {
    let h: Weather.Hour
    var body: some View {
        VStack(spacing: 3) {
            Text(h.time).font(.system(size: 11, weight: .medium)).foregroundStyle(.white.opacity(0.8))
            WxIcon(code: h.code, day: h.isDay ?? true, size: 15)
            Text((h.pop ?? 0) >= 20 ? Fmt.pctShort(h.pop!) : " ").font(.system(size: 9.5, weight: .bold)).foregroundStyle(Color(red: 0.6, green: 0.85, blue: 1))
            Text("\(Int(h.temp.rounded()))°").font(.system(size: 14, weight: .semibold)).foregroundStyle(.white)
        }.frame(maxWidth: .infinity)
    }
}

struct DayRow: View {
    let d: Weather.Day; let lo: Double; let hi: Double; let first: Bool
    var body: some View {
        HStack(spacing: 8) {
            Text(first ? T("Bugün") : Fmt.weekday(d.date)).font(.system(size: 14, weight: .semibold)).frame(width: 46, alignment: .leading)
            WxIcon(code: d.code, day: true, size: 15).frame(width: 24)
            Text(d.pop >= 20 ? Fmt.pctShort(d.pop) : "").font(.system(size: 10.5, weight: .bold)).foregroundStyle(Color(red: 0.6, green: 0.85, blue: 1)).frame(width: 32, alignment: .leading)
            Text("\(Int(d.min.rounded()))°").font(.system(size: 14, weight: .medium)).foregroundStyle(.white.opacity(0.7)).frame(width: 30, alignment: .trailing)
            GeometryReader { g in
                let span = max(hi - lo, 1), x0 = (d.min - lo) / span * g.size.width, x1 = (d.max - lo) / span * g.size.width
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.18))
                    Capsule().fill(LinearGradient(colors: [Color(red: 0.45, green: 0.8, blue: 1), Color(red: 1, green: 0.75, blue: 0.3)], startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(x1 - x0, 6)).offset(x: x0)
                }
            }.frame(height: 5)
            Text("\(Int(d.max.rounded()))°").font(.system(size: 14, weight: .semibold)).frame(width: 30, alignment: .trailing)
        }.foregroundStyle(.white)
    }
}

struct WeatherView: View {
    @Environment(\.widgetFamily) var family
    let e: WeatherEntry
    var summary: some View {
        let w = e.w
        return VStack(alignment: .leading, spacing: 1) {
            HStack(spacing: 4) {
                Text(e.city).font(.system(size: 15, weight: .semibold)).lineLimit(1)
                Image(systemName: "location.fill").font(.system(size: 9))
            }
            Text("\(Int(w.temp.rounded()))°").font(.system(size: family == .systemSmall ? 44 : 46, weight: .light)).minimumScaleFactor(0.7).lineLimit(1)
            Spacer(minLength: 0)
            WxIcon(code: w.code, day: w.isDay, size: 17)
            Text(WX.desc(w.code)).font(.system(size: 13, weight: .semibold)).lineLimit(1)
            Text("↑\(Int(w.max.rounded()))°  ↓\(Int(w.min.rounded()))°").font(.system(size: 13, weight: .medium)).opacity(0.85)
        }.foregroundStyle(.white)
    }
    var body: some View {
        let w = e.w
        Group {
            switch family {
            case .systemSmall:
                summary.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            case .systemMedium:
                HStack(alignment: .top, spacing: 8) {
                    summary.frame(width: 104, alignment: .leading)
                    VStack(spacing: 6) {
                        if let pop = w.pop, pop >= 30 {
                            HStack(spacing: 4) { Image(systemName: "umbrella.fill"); Text(String(format: T("Bugün yağış olasılığı %@"), Fmt.pctShort(pop))) }
                                .font(.system(size: 11, weight: .semibold)).foregroundStyle(.white.opacity(0.9)).lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
                        } else if let f = w.feels {
                            Text(String(format: T("Hissedilen %d°"), Int(f.rounded()))).font(.system(size: 11, weight: .semibold)).foregroundStyle(.white.opacity(0.9)).frame(maxWidth: .infinity, alignment: .leading)
                        }
                        Spacer(minLength: 0)
                        HStack(spacing: 0) { ForEach(Array(w.hours.prefix(5).enumerated()), id: \.offset) { _, h in HourCell(h: h) } }
                    }
                }
            default:
                VStack(spacing: 10) {
                    HStack(alignment: .top) {
                        summary
                        Spacer()
                        if let f = w.feels {
                            VStack(alignment: .trailing, spacing: 2) {
                                Text(String(format: T("Hissedilen %d°"), Int(f.rounded())))
                                if let pop = w.pop { Text(String(format: T("Yağış %@"), Fmt.pctShort(pop))) }
                            }.font(.system(size: 12, weight: .semibold)).foregroundStyle(.white.opacity(0.85))
                        }
                    }.frame(height: 128)
                    HStack(spacing: 0) { ForEach(Array(w.hours.prefix(6).enumerated()), id: \.offset) { _, h in HourCell(h: h) } }
                        .padding(.vertical, 8).background(.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 14))
                    let days = Array(w.days.prefix(5))
                    let lo = days.map(\.min).min() ?? 0, hi = days.map(\.max).max() ?? 1
                    VStack(spacing: 7) { ForEach(Array(days.enumerated()), id: \.offset) { i, d in DayRow(d: d, lo: lo, hi: hi, first: i == 0) } }
                    Spacer(minLength: 0)
                }
            }
        }
        .containerBackground(for: .widget) { wxGradient(w.code, day: w.isDay) }
    }
}

struct HavaWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "hava", provider: WeatherProvider()) { e in
            WeatherView(e: e).widgetURL(URL(string: "rahimov://hava"))
        }
        .configurationDisplayName(T("Hava durumu"))
        .description(T("Şehrinin anlık hava durumu ve sonraki saatler."))
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

// MARK: - Panel (hepsi bir arada)

enum PanelThird { case doviz, kible }

struct PanelEntry: TimelineEntry { let date: Date; let m: Market; let w: Weather; let p: PrayerState; var city: City = Store.city; var third: PanelThird = .doviz }

struct PanelProvider: TimelineProvider {
    var third: PanelThird = .doviz
    func placeholder(in context: Context) -> PanelEntry {
        PanelEntry(date: Date(), m: API.cachedMarket ?? .placeholder, w: API.cachedWeather ?? .placeholder, p: NamazProvider().sample(), third: third)
    }
    func getSnapshot(in context: Context, completion: @escaping (PanelEntry) -> Void) { completion(placeholder(in: context)) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<PanelEntry>) -> Void) {
        let f = context.family, tag = "panel-\(third == .kible ? "kible" : "doviz")-\(f)"
        WDiag.log(tag, "başladı")
        let once = Once<Timeline<PanelEntry>>(completion)
        Task {
            let t = await build(family: f, tag: tag)
            if once.call(t) { WDiag.log(tag, "tamam: \(t.entries.count) kayıt") } else { WDiag.log(tag, "geç bitti (yedek kullanıldı)") }
        }
        // 8 sn içinde bitmezse kayıtlı veriyle hemen göster
        DispatchQueue.global().asyncAfter(deadline: .now() + 8) {
            let e = placeholder(in: context)
            if once.call(Timeline(entries: [e], policy: .after(Date().addingTimeInterval(5 * 60)))) { WDiag.log(tag, "zaman aşımı → kayıtlı veri") }
        }
    }
    private func build(family: WidgetFamily, tag: String) async -> Timeline<PanelEntry> {
        let c = await WidgetCity.resolve()
        WDiag.log(tag, "konum: \(c.name)")
        async let m = API.within(10) { try await API.market() }
        async let w = API.within(10) { try await API.weather(c) }
        async let d = API.within(10) { try await API.prayerDays(c, days: 3) }
        let market = await m ?? API.cachedMarket ?? .placeholder
        let weather = await w ?? API.cachedWeather ?? .placeholder
        let days = await d ?? []
        WDiag.log(tag, "veri: döviz \(market.rates.count), saat \(weather.hours.count), gün \(days.count)")
        let now = Date()
        // Namaz vakitleri (24 saat) ve saat başları (12 saat) önceden hazırlanır: iOS yenilemeyi geciktirse de widget doğru kalır
        let big = family == .systemLarge
        let hours = weather.hours.isEmpty || big ? [] : nextHours(min(4, weather.hours.count), from: now)
        var points = [now] + hours
        for dd in days { points += dd.times.filter { $0 > now && $0 < now.addingTimeInterval((big ? 8 : 14) * 3600) } }
        // Büyük boyutta en fazla 4 kayıt: her kaydın görüntüsü önceden hazırlanıyor, fazlası bellek sınırını aşıp widget'ı boş bırakıyor
        let entries = Array(Array(Set(points)).sorted().prefix(big ? 4 : 10)).map { t -> PanelEntry in
            let k = hours.lastIndex { $0 <= t }.map { $0 + 1 } ?? 0
            return PanelEntry(date: t, m: market, w: weather.advanced(hours: k), p: PrayerState.compute(days: days, at: t.addingTimeInterval(1), city: c.name), city: c, third: third)
        }
        return Timeline(entries: entries, policy: .after(now.addingTimeInterval(20 * 60)))
    }
}

struct PanelView: View {
    @Environment(\.widgetFamily) var family
    let e: PanelEntry
    var body: some View {
        let _ = WDiag.log("panel-\(family)", "çiziliyor \(Fmt.time(e.date))")
        if family == .accessoryRectangular { lockRect } else if family == .accessoryInline { lockInline } else { home }
    }

    /// Kilit ekranı: üç bilgi tek kutuda (namaz geri sayımı, hava, dolar + gram altın)
    private var lockRect: some View {
        let r = e.m.rates
        return VStack(alignment: .leading, spacing: 1) {
            HStack(spacing: 4) {
                Image(systemName: e.p.ramadan ? "moon.stars.fill" : (Prayer(rawValue: e.p.nextIndex)?.symbol ?? "moon.fill"))
                Text(Prayer(rawValue: e.p.nextIndex)?.name ?? e.p.targetName).lineLimit(1)
                Spacer(minLength: 2)
                if let t = e.p.target { Text(t, style: .timer).monospacedDigit().multilineTextAlignment(.trailing).frame(maxWidth: 64, alignment: .trailing) }
            }
            .font(.system(size: 14, weight: .bold))
            HStack(spacing: 4) {
                Image(systemName: WX.symbol(e.w.code, day: e.w.isDay))
                Text("\(Int(e.w.temp.rounded()))°").fontWeight(.bold)
                Text("↑\(Int(e.w.max.rounded()))° ↓\(Int(e.w.min.rounded()))°").foregroundStyle(.secondary)
            }
            .font(.system(size: 12)).lineLimit(1)
            HStack(spacing: 4) {
                Text("$").fontWeight(.heavy)
                Text(Fmt.num(r["USD"]?.sell ?? 0, 2)).fontWeight(.bold)
                if let u = r["USD"] { Text(u.change > 0 ? "▲" : u.change < 0 ? "▼" : "") }
                Text("·").foregroundStyle(.secondary)
                Text("g").fontWeight(.heavy)
                Text(Fmt.num(r["GRA"]?.sell ?? 0, 0)).fontWeight(.bold)
                if let g = r["GRA"] { Text(g.change > 0 ? "▲" : g.change < 0 ? "▼" : "") }
            }
            .font(.system(size: 12)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.8)
        }
        .containerBackground(for: .widget) { Color.clear }
    }

    private var lockInline: some View {
        HStack {
            Image(systemName: WX.symbol(e.w.code, day: e.w.isDay))
            Text("\(Int(e.w.temp.rounded()))° · $ \(Fmt.num(e.m.rates["USD"]?.sell ?? 0, 2))")
        }
        .containerBackground(for: .widget) { Color.clear }
    }

    private var home: some View {
        let r = e.m.rates
        return VStack(spacing: 6) {
            HStack(spacing: 6) {
                // Namaz
                // Üstte vaktin adı ve saati; kalan süre küçük harfle çubuğun üstünde
                VStack(alignment: .leading, spacing: 0) {
                    Text(Prayer(rawValue: e.p.nextIndex)?.name ?? e.p.targetName).font(.system(size: 12, weight: .semibold)).foregroundStyle(.white.opacity(0.85)).lineLimit(1)
                    if let t = e.p.target {
                        Text(Fmt.time(t)).font(.system(size: 26, weight: .bold, design: .rounded)).monospacedDigit().foregroundStyle(.white)
                            .shadow(color: .black.opacity(0.25), radius: 2, y: 1).lineLimit(1).minimumScaleFactor(0.7)
                    }
                    Spacer(minLength: 0)
                    if let t = e.p.target, t > e.date {
                        HStack(spacing: 3) {
                            Text(timerInterval: e.date...t, countsDown: true).monospacedDigit().fixedSize()
                            Text(T("kaldı"))
                        }
                        .font(.system(size: 11, weight: .semibold)).foregroundStyle(.white.opacity(0.9)).lineLimit(1)
                        .padding(.bottom, 3)
                    }
                    PrayerProgress(s: e.p)
                    Text(e.p.city).font(.system(size: 10)).foregroundStyle(.white.opacity(0.7)).lineLimit(1).padding(.top, 3)
                }
                .padding(10).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .background(PrayerSky(phase: e.p.phase, ramadan: e.p.ramadan, mosqueScale: 0.42, celestialRight: true).clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous)))
                // Hava
                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .top, spacing: 2) {
                        Text("\(Int(e.w.temp.rounded()))°").font(.system(size: 26, weight: .bold, design: .rounded)).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.7)
                        Spacer(minLength: 0)
                        Image(systemName: WX.symbol(e.w.code, day: e.w.isDay)).symbolRenderingMode(.multicolor).font(.system(size: 24))
                            .shadow(color: .black.opacity(0.2), radius: 3, y: 2)
                    }
                    Text(WX.desc(e.w.code)).font(.system(size: 11, weight: .semibold)).foregroundStyle(.white.opacity(0.9)).lineLimit(2).minimumScaleFactor(0.8)
                    Spacer(minLength: 0)
                    if let pop = e.w.pop, pop >= 10 {
                        Label("%\(pop)", systemImage: "drop.fill").font(.system(size: 10, weight: .bold)).foregroundStyle(Color(hex: 0xBFE1FF)).labelStyle(.titleAndIcon).lineLimit(1)
                    }
                    HStack(spacing: 6) {
                        Text("↑\(Int(e.w.max.rounded()))°").foregroundStyle(.white)
                        Text("↓\(Int(e.w.min.rounded()))°").foregroundStyle(.white.opacity(0.7))
                    }.font(.system(size: 11, weight: .bold)).lineLimit(1)
                }
                .padding(10).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .background(wxGradient(e.w.code, day: e.w.isDay), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                if family == .systemMedium {
                    if e.third == .kible {
                        QiblaTile(city: e.city)
                            .padding(10).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                            .background(QiblaBackground().clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous)))
                    } else {
                        FxCard(m: e.m, compact: true)
                            .padding(10).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                            .background(FxBackground().clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous)))
                    }
                }
            }
            if family == .systemLarge {
                VStack(spacing: 5) {
                    RateRow(label: T("Dolar"), r: r["USD"], digits: 4, badge: "$")
                    RateRow(label: T("Euro"), r: r["EUR"], digits: 4, badge: "€")
                    RateRow(label: T("Sterlin"), r: r["GBP"], digits: 4, badge: "£")
                    RateRow(label: T("Çeyrek altın"), r: r["CEYREKALTIN"], digits: 2, badge: "¼", gold: true)
                    RateRow(label: T("Gram altın"), r: r["GRA"], digits: 2, badge: "g", gold: true)
                }
                .padding(12).background(FxBackground().clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous)))
            }
        }
        .padding(8)
        .containerBackground(for: .widget) { Color.panelBg }
    }
}

struct PanelWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "panel", provider: PanelProvider(third: .doviz)) { e in
            PanelView(e: e).widgetURL(URL(string: "rahimov://panel"))
        }
        .contentMarginsDisabled()
        .configurationDisplayName(T("Günlük panel"))
        .description(T("Namaz, hava ve döviz bir arada."))
        .supportedFamilies([.systemMedium, .systemLarge, .accessoryRectangular, .accessoryInline])
    }
}

/// Namaz · Hava · Kıble üçlüsü (ayrı widget: ayar menüsü gerektirmez)
struct PanelQiblaWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "panel-kible", provider: PanelProvider(third: .kible)) { e in
            PanelView(e: e).widgetURL(URL(string: "rahimov://namaz"))
        }
        .contentMarginsDisabled()
        .configurationDisplayName(T("Namaz · Hava · Kıble"))
        .description(T("Namaz, hava ve kıble bir arada."))
        .supportedFamilies([.systemMedium])
    }
}

// MARK: - Kıble

struct QiblaEntry: TimelineEntry { let date: Date; let city: City }

struct QiblaProvider: TimelineProvider {
    func placeholder(in context: Context) -> QiblaEntry { QiblaEntry(date: Date(), city: Store.city) }
    func getSnapshot(in context: Context, completion: @escaping (QiblaEntry) -> Void) { completion(placeholder(in: context)) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<QiblaEntry>) -> Void) {
        Task {
            let c = await WidgetCity.resolve()
            WDiag.log("kible-\(context.family)", "tamam")
            completion(Timeline(entries: [QiblaEntry(date: Date(), city: c)], policy: .after(Date().addingTimeInterval(3 * 3600))))
        }
    }
}

/// Premium kıble paleti: koyu, sıcak siyah + altın
enum QStyle {
    static let gold1 = Color(hex: 0xF3DFA2), gold2 = Color(hex: 0xC9A15A), ivory = Color(hex: 0xF2EBDD)
    static var gold: LinearGradient { LinearGradient(colors: [gold1, gold2], startPoint: .top, endPoint: .bottom) }
}

/// Kâbe simgesi: siyah küp, altın çerçeve ve kuşak. mono: kilit ekranı (tek renk)
struct KaabaGlyph: View {
    var mono = false
    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack(alignment: .top) {
                RoundedRectangle(cornerRadius: w * 0.1, style: .continuous)
                    .fill(mono ? Color.white : Color(hex: 0x0A0908))
                    .overlay(RoundedRectangle(cornerRadius: w * 0.1, style: .continuous).stroke(mono ? Color.clear : Color(hex: 0xE9CE8A), lineWidth: max(0.8, w * 0.08)))
                Rectangle().fill(mono ? Color.black.opacity(0.55) : Color(hex: 0xE2C27A)).frame(height: h * 0.14).offset(y: h * 0.24)
            }
        }
        .aspectRatio(0.95, contentMode: .fit)
    }
}

/// İbre: merkezdeki göbekten uca doğru incelen altın üçgen (yukarı bakar, sonra döndürülür)
struct NeedleShape: Shape {
    let baseR: CGFloat, tipR: CGFloat, halfW: CGFloat
    func path(in r: CGRect) -> Path {
        let c = CGPoint(x: r.midX, y: r.midY)
        return Path { p in
            p.move(to: CGPoint(x: c.x - halfW, y: c.y - baseR))
            p.addLine(to: CGPoint(x: c.x, y: c.y - tipR))
            p.addLine(to: CGPoint(x: c.x + halfW, y: c.y - baseR))
            p.closeSubpath()
        }
    }
}

/// Saat kadranı gibi kıble kadranı (kuzey yukarıda). hub: göbek yarıçapı / boyut
struct QiblaDial: View {
    let q: Double
    var mono = false
    var hub: CGFloat = 0.21
    var showCenter = true
    var dirText = ""
    var body: some View {
        GeometryReader { g in
            let S = min(g.size.width, g.size.height), R = S / 2 - 1, hubR = S * hub, tip = R - S * 0.155
            let goldS: AnyShapeStyle = mono ? AnyShapeStyle(Color.white) : AnyShapeStyle(QStyle.gold)
            let faint: Color = mono ? .white.opacity(0.45) : QStyle.ivory.opacity(0.28)
            ZStack {
                Circle().stroke(mono ? Color.white.opacity(0.5) : Color(hex: 0xD8B46A).opacity(0.45), lineWidth: 1).frame(width: R * 2, height: R * 2)
                ForEach(0..<72, id: \.self) { i in
                    let a = i * 5, card = a % 90 == 0, maj = a % 30 == 0
                    let L = S * (card ? 0.07 : maj ? 0.05 : 0.028)
                    Capsule().fill(card ? goldS : AnyShapeStyle(faint))
                        .frame(width: card ? 1.8 : maj ? 1.1 : 0.7, height: L)
                        .offset(y: -(R - 3) + L / 2).rotationEffect(.degrees(Double(a)))
                }
                // Kıble yönünde altın yay
                Circle().trim(from: 0, to: 14.0 / 360)
                    .stroke(goldS, style: StrokeStyle(lineWidth: max(1.5, S * 0.022), lineCap: .round))
                    .frame(width: (R - 1) * 2, height: (R - 1) * 2)
                    .rotationEffect(.degrees(-90 + q - 7))
                ForEach(Array(["K", "D", "G", "B"].enumerated()), id: \.offset) { i, l in
                    Text(T(l)).font(.system(size: S * 0.075, weight: .bold, design: .rounded))
                        .foregroundStyle(i == 0 ? (mono ? AnyShapeStyle(Color.white) : AnyShapeStyle(QStyle.gold1)) : AnyShapeStyle(faint))
                        .rotationEffect(.degrees(-Double(i) * 90))
                        .offset(y: -(R - S * 0.15)).rotationEffect(.degrees(Double(i) * 90))
                }
                NeedleShape(baseR: hubR, tipR: tip - S * 0.06, halfW: S * 0.018)
                    .fill(goldS).frame(width: S, height: S).rotationEffect(.degrees(q))
                KaabaGlyph(mono: mono).frame(width: S * 0.11)
                    .shadow(color: mono ? .clear : QStyle.gold1.opacity(0.45), radius: S * 0.03)
                    .rotationEffect(.degrees(-q)).offset(y: -tip).rotationEffect(.degrees(q))
                Circle()
                    .fill(mono ? AnyShapeStyle(Color.clear) : AnyShapeStyle(RadialGradient(colors: [Color(hex: 0x1B1712), Color(hex: 0x0B0A08)], center: .center, startRadius: 0, endRadius: hubR)))
                    .overlay(Circle().stroke(mono ? Color.white.opacity(0.6) : Color(hex: 0xD8B46A).opacity(0.55), lineWidth: 1))
                    .frame(width: hubR * 2, height: hubR * 2)
                if showCenter {
                    VStack(spacing: hubR * 0.04) {
                        Text("\(Int(q.rounded()))°").font(.system(size: hubR * 0.62, weight: .bold, design: .rounded))
                            .foregroundStyle(mono ? Color.white : QStyle.ivory).monospacedDigit().minimumScaleFactor(0.6)
                        if !dirText.isEmpty {
                            Text(dirText.uppercased()).font(.system(size: hubR * 0.24, weight: .bold)).tracking(0.8)
                                .foregroundStyle(mono ? AnyShapeStyle(Color.white) : AnyShapeStyle(QStyle.gold1)).lineLimit(1).minimumScaleFactor(0.6)
                        }
                    }
                    .frame(width: hubR * 1.8)
                }
            }
            .frame(width: S, height: S)
            .position(x: g.size.width / 2, y: g.size.height / 2)
        }
    }
}

/// Sıcak siyah zemin, ortada hafif altın ışıma
struct QiblaBackground: View {
    var body: some View {
        RadialGradient(colors: [Color(hex: 0x2B251B), Color(hex: 0x13110D), Color(hex: 0x070605)], center: UnitPoint(x: 0.5, y: 0.45), startRadius: 0, endRadius: 130)
    }
}

/// Paneldeki kıble kutusu
struct QiblaTile: View {
    let city: City
    var body: some View {
        let q = Qibla.bearing(lat: city.lat, lon: city.lon)
        VStack(spacing: 4) {
            HStack {
                Text(T("Kıble").uppercased()).font(.system(size: 9, weight: .bold)).tracking(1.2).foregroundStyle(QStyle.gold1)
                Spacer(minLength: 0)
            }
            QiblaDial(q: q, hub: 0.24)
            Text(Qibla.direction(q)).font(.system(size: 10, weight: .semibold)).foregroundStyle(QStyle.ivory.opacity(0.75)).lineLimit(1).minimumScaleFactor(0.7)
        }
    }
}

/// Widget canlı pusula olamaz (iOS widget'ları sensör okuyamaz): kıble açısını gösterir, dokununca pusula açılır.
struct QiblaWidgetView: View {
    @Environment(\.widgetFamily) var family
    let e: QiblaEntry
    var body: some View {
        let q = Qibla.bearing(lat: e.city.lat, lon: e.city.lon)
        let km = Fmt.num(Qibla.distanceKm(lat: e.city.lat, lon: e.city.lon), 0) + " km"
        switch family {
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                QiblaDial(q: q, mono: true, hub: 0.21).padding(1)
            }
            .widgetAccentable()
            .containerBackground(for: .widget) { Color.clear }
        case .accessoryRectangular:
            HStack(spacing: 8) {
                QiblaDial(q: q, mono: true, hub: 0.14, showCenter: false).frame(width: 56, height: 56).widgetAccentable()
                VStack(alignment: .leading, spacing: 0) {
                    Text(T("Kıble").uppercased()).font(.system(size: 10, weight: .bold)).tracking(1).foregroundStyle(.secondary)
                    Text("\(Int(q.rounded()))° \(Qibla.direction(q))").font(.system(size: 15, weight: .heavy)).lineLimit(1).minimumScaleFactor(0.7)
                    Text("\(T("Kâbe")) \(km)").font(.system(size: 11)).foregroundStyle(.secondary).lineLimit(1)
                }
            }
            .containerBackground(for: .widget) { Color.clear }
        default:
            ZStack {
                QiblaDial(q: q, hub: 0.21, dirText: Qibla.direction(q)).padding(14)
                VStack {
                    HStack(alignment: .top) {
                        Text(T("Kıble").uppercased()).font(.system(size: 9, weight: .bold)).tracking(1.4).foregroundStyle(QStyle.gold1)
                        Spacer()
                        Text(e.city.name).font(.system(size: 9, weight: .semibold)).foregroundStyle(QStyle.ivory.opacity(0.55)).lineLimit(1).frame(maxWidth: 60, alignment: .trailing)
                    }
                    Spacer()
                    HStack {
                        Spacer()
                        Text(km).font(.system(size: 9, weight: .semibold)).foregroundStyle(QStyle.ivory.opacity(0.55)).monospacedDigit()
                    }
                }
                .padding(12)
            }
            .containerBackground(for: .widget) { QiblaBackground() }
        }
    }
}

struct QiblaWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "kible", provider: QiblaProvider()) { e in
            QiblaWidgetView(e: e).widgetURL(URL(string: "rahimov://kible"))
        }
        .contentMarginsDisabled()
        .configurationDisplayName(T("Kıble"))
        .description(T("Bulunduğun yere göre kıble açısı; dokununca pusula açılır."))
        .supportedFamilies([.systemSmall, .accessoryCircular, .accessoryRectangular])
    }
}

/// Denetim Merkezi ve kilit ekranı düğmesi (iOS 18+): tek dokunuşla pusula
@available(iOSApplicationExtension 18.0, *)
struct QiblaControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "tr.rahimov.app.kible") {
            ControlWidgetButton(action: OpenQiblaIntent()) {
                Label(T("Kıble"), systemImage: "location.north.circle.fill")
            }
        }
        .displayName("Kıble")
        .description("KROV kıble pusulasını açar.")
    }
}

@main
struct RahimovWidgets: WidgetBundle {
    var body: some Widget {
        PanelWidget()
        PanelQiblaWidget()
        NamazWidget()
        DovizWidget()
        HavaWidget()
        QiblaWidget()
        if #available(iOSApplicationExtension 18.0, *) { QiblaControl() }
    }
}


/// Otomatik konumdaysa widget kendi konumunu alır (kullanıcı widget'lar için konuma izin verdiyse)
enum WidgetCity {
    static func resolve() async -> City {
        let stored = Store.city
        guard Store.autoLocation else { return stored }
        let o = await MainActor.run { OneShotLocation() }
        let ok = await MainActor.run { o.authorizedForWidgets }
        guard ok, let l = await o.get(timeout: 4) else { return stored }
        let here = City(name: stored.name, lat: l.coordinate.latitude, lon: l.coordinate.longitude)
        if stored.distance(to: here) < 800 { return stored }
        let named = await Geo.city(from: l)
        Store.city = named
        return named
    }
}
