import Foundation

public enum SiteError: Error, Equatable, LocalizedError { case invalid(String); public var errorDescription: String? { if case .invalid(let s) = self { return s }; return nil } }

private struct AnyCodingKey: CodingKey {
    let stringValue: String
    let intValue: Int? = nil
    init?(stringValue: String) { self.stringValue = stringValue }
    init?(intValue: Int) { return nil }
}
private func strict(_ decoder: Decoder, _ allowed: Set<String>) throws {
    let container = try decoder.container(keyedBy: AnyCodingKey.self)
    let unknown = Set(container.allKeys.map { $0.stringValue }).subtracting(allowed)
    if let key = unknown.sorted().first { throw SiteError.invalid("Unknown field: \(key)") }
}
private func validText(_ value: String, _ max: Int) -> Bool { !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && value.utf16.count <= max }
private func validID(_ value: String) -> Bool { value.range(of: "^[a-z0-9]+(?:-[a-z0-9]+)*$", options: .regularExpression) != nil && value.utf16.count <= 64 }
private func validTime(_ value: String) -> Bool { value.range(of: "^(?:[01][0-9]|2[0-3]):[0-5][0-9]$", options: .regularExpression) != nil }
private func validDate(_ value: String) -> Bool {
    guard value.range(of: "^\\d{4}-\\d{2}-\\d{2}$", options: .regularExpression) != nil else { return false }
    let parts = value.split(separator: "-").compactMap { Int($0) }
    guard parts.count == 3 else { return false }
    var calendar = Calendar(identifier: .gregorian); calendar.timeZone = TimeZone(secondsFromGMT: 0)!
    let components = DateComponents(calendar: calendar, timeZone: calendar.timeZone, year: parts[0], month: parts[1], day: parts[2])
    guard let date = calendar.date(from: components) else { return false }
    return parts[0] >= 1900 && parts[0] <= 2200 && calendar.dateComponents([.year, .month, .day], from: date).year == parts[0] && calendar.dateComponents([.year, .month, .day], from: date).month == parts[1] && calendar.dateComponents([.year, .month, .day], from: date).day == parts[2]
}
private func parseTimestamp(_ value: String) -> Date? {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    return formatter.date(from: value) ?? ISO8601DateFormatter().date(from: value)
}
private func validTimestamp(_ value: String) -> Bool {
    guard value.utf16.count <= 40, value.range(of: "^\\d{4}-\\d{2}-\\d{2}T\\d{2}:\\d{2}:\\d{2}(?:\\.\\d+)?(?:Z|[+-]\\d{2}:\\d{2})$", options: .regularExpression) != nil else { return false }
    return validDate(String(value.prefix(10))) && parseTimestamp(value) != nil
}
private func validURL(_ value: String, allowPath: Bool = false) -> Bool {
    if allowPath && !value.contains("://") {
        return value.utf16.count <= 512 && !value.isEmpty && !value.contains("..") && value.range(of: "^/?[A-Za-z0-9_-]+(?:/[A-Za-z0-9_-]+)*\\.(?:svg|png|webp|jpg|jpeg|avif)$", options: [.regularExpression, .caseInsensitive]) != nil
    }
    guard value.utf16.count <= 2048, !value.contains(where: { $0.isWhitespace || $0 == "\\" }), let u = URL(string: value), u.scheme?.lowercased() == "https", u.host != nil, u.user == nil, u.password == nil else { return false }
    return true
}
private func validHex(_ value: String) -> Bool { value.range(of: "^#[0-9A-Fa-f]{6}$", options: .regularExpression) != nil }
private func validEmail(_ value: String) -> Bool { value.utf16.count <= 254 && value.range(of: "^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", options: .regularExpression) != nil }
private func validAssetPath(_ value: String) -> Bool { value.range(of: "^/?[A-Za-z0-9_-]+(?:/[A-Za-z0-9_-]+)*\\.(?:svg|png|webp|jpg|jpeg|avif)$", options: [.regularExpression, .caseInsensitive]) != nil }

public struct Theme: Codable, Equatable { public let accent, background: String; public init(accent: String, background: String) { self.accent = accent; self.background = background }; enum K: String, CodingKey,CaseIterable { case accent, background }; public init(from d: Decoder) throws { let c = try d.container(keyedBy: K.self); try strict(d,["accent","background"]); accent = try c.decode(String.self,forKey:.accent); background = try c.decode(String.self,forKey:.background) } }
public struct Organization: Codable, Equatable { public let name, tagline, description, email, phone, website, logo: String; public let theme: Theme; enum K: String,CodingKey,CaseIterable { case name,tagline,description,email,phone,website,logo,theme }; public init(from d: Decoder)throws{let c=try d.container(keyedBy:K.self);try strict(d,Set(K.allCases.map{$0.rawValue}));name=try c.decode(String.self,forKey:.name);tagline=try c.decode(String.self,forKey:.tagline);description=try c.decode(String.self,forKey:.description);email=try c.decode(String.self,forKey:.email);phone=try c.decode(String.self,forKey:.phone);website=try c.decode(String.self,forKey:.website);logo=try c.decode(String.self,forKey:.logo);theme=try c.decode(Theme.self,forKey:.theme)} }
public enum DonationMode: String, Codable { case none, external, custom }
public struct Donation: Codable, Equatable { public let mode: DonationMode; public let externalUrl: String?; public let customHtml: String; public init(mode:DonationMode = .none, externalUrl:String? = nil, customHtml:String = ""){self.mode=mode;self.externalUrl=externalUrl;self.customHtml=customHtml}; enum K:String,CodingKey,CaseIterable{case mode,externalUrl,customHtml}; public init(from d:Decoder)throws{let c=try d.container(keyedBy:K.self);try strict(d,Set(K.allCases.map{$0.rawValue}));mode=try c.decode(DonationMode.self,forKey:.mode);externalUrl=try c.decodeIfPresent(String.self,forKey:.externalUrl);customHtml=try c.decode(String.self,forKey:.customHtml)} }
public enum VolunteerMode: String, Codable { case external, page }
public struct VolunteerOpportunity: Codable, Equatable, Identifiable { public let id,title,description,buttonLabel,url:String; public init(id:String,title:String,description:String,buttonLabel:String,url:String){self.id=id;self.title=title;self.description=description;self.buttonLabel=buttonLabel;self.url=url}; enum K:String,CodingKey,CaseIterable{case id,title,description,buttonLabel,url}; public init(from d:Decoder)throws{let c=try d.container(keyedBy:K.self);try strict(d,Set(K.allCases.map{$0.rawValue}));id=try c.decode(String.self,forKey:.id);title=try c.decode(String.self,forKey:.title);description=try c.decode(String.self,forKey:.description);buttonLabel=try c.decode(String.self,forKey:.buttonLabel);url=try c.decode(String.self,forKey:.url)} }
public struct Volunteer: Codable, Equatable { public let enabled:Bool; public let title,description:String; public let mode:VolunteerMode; public let buttonLabel:String; public let externalUrl:String?; public let opportunities:[VolunteerOpportunity]; public init(enabled:Bool=false,title:String="Volunteer with us",description:String="Share your time and talents with the community.",mode:VolunteerMode = .external,buttonLabel:String="Become a volunteer",externalUrl:String?=nil,opportunities:[VolunteerOpportunity]=[]){self.enabled=enabled;self.title=title;self.description=description;self.mode=mode;self.buttonLabel=buttonLabel;self.externalUrl=externalUrl;self.opportunities=opportunities}; enum K:String,CodingKey,CaseIterable{case enabled,title,description,mode,buttonLabel,externalUrl,opportunities}; public init(from d:Decoder)throws{let c=try d.container(keyedBy:K.self);try strict(d,Set(K.allCases.map{$0.rawValue}));enabled=try c.decode(Bool.self,forKey:.enabled);title=try c.decode(String.self,forKey:.title);description=try c.decode(String.self,forKey:.description);mode=try c.decode(VolunteerMode.self,forKey:.mode);buttonLabel=try c.decode(String.self,forKey:.buttonLabel);guard c.contains(.externalUrl) else { throw DecodingError.keyNotFound(K.externalUrl,.init(codingPath:c.codingPath,debugDescription:"Missing externalUrl")) };externalUrl=try c.decodeIfPresent(String.self,forKey:.externalUrl);opportunities=try c.decode([VolunteerOpportunity].self,forKey:.opportunities)} }
public struct Calculation: Codable, Equatable { public let method, madhab: String; enum K:String,CodingKey,CaseIterable{case method,madhab}; public init(method:String,madhab:String){self.method=method;self.madhab=madhab}; public init(from d:Decoder)throws{let c=try d.container(keyedBy:K.self);try strict(d,["method","madhab"]);method=try c.decode(String.self,forKey:.method);madhab=try c.decode(String.self,forKey:.madhab)} }
public struct Iqamah: Codable, Equatable { public let fajr,dhuhr,asr,maghrib,isha:String; enum K:String,CodingKey,CaseIterable{case fajr,dhuhr,asr,maghrib,isha}; public init(fajr:String,dhuhr:String,asr:String,maghrib:String,isha:String){self.fajr=fajr;self.dhuhr=dhuhr;self.asr=asr;self.maghrib=maghrib;self.isha=isha}; public init(from d:Decoder)throws{let c=try d.container(keyedBy:K.self);try strict(d,Set(K.allCases.map{$0.rawValue}));fajr=try c.decode(String.self,forKey:.fajr);dhuhr=try c.decode(String.self,forKey:.dhuhr);asr=try c.decode(String.self,forKey:.asr);maghrib=try c.decode(String.self,forKey:.maghrib);isha=try c.decode(String.self,forKey:.isha)} }
public struct Jumuah: Codable, Equatable { public let label,time:String; enum K:String,CodingKey,CaseIterable{case label,time}; public init(label:String,time:String){self.label=label;self.time=time}; public init(from d:Decoder)throws{let c=try d.container(keyedBy:K.self);try strict(d,["label","time"]);label=try c.decode(String.self,forKey:.label);time=try c.decode(String.self,forKey:.time)} }
public struct PrayerDay: Codable, Equatable { public let date,fajr,sunrise,dhuhr,asr,maghrib,isha:String; public let iqamah:Iqamah?; public let source:String?; enum K:String,CodingKey,CaseIterable{case date,fajr,sunrise,dhuhr,asr,maghrib,isha,iqamah,source}; public init(from d:Decoder)throws{let c=try d.container(keyedBy:K.self);try strict(d,Set(K.allCases.map{$0.rawValue}));date=try c.decode(String.self,forKey:.date);fajr=try c.decode(String.self,forKey:.fajr);sunrise=try c.decode(String.self,forKey:.sunrise);dhuhr=try c.decode(String.self,forKey:.dhuhr);asr=try c.decode(String.self,forKey:.asr);maghrib=try c.decode(String.self,forKey:.maghrib);isha=try c.decode(String.self,forKey:.isha);iqamah=try c.decodeIfPresent(Iqamah.self,forKey:.iqamah);source=try c.decodeIfPresent(String.self,forKey:.source)} }
public struct Campus: Codable, Equatable, Identifiable { public let id,name,address,city,timezone,phone,email:String; public let latitude,longitude:Double; public let facilities:[String]; public let calculation:Calculation; public let iqamah:Iqamah; public let jumuah:[Jumuah]; public let timetable:[PrayerDay]; enum K:String,CodingKey,CaseIterable{case id,name,address,city,timezone,latitude,longitude,phone,email,facilities,calculation,iqamah,jumuah,timetable}; public init(from d:Decoder)throws{let c=try d.container(keyedBy:K.self);try strict(d,Set(K.allCases.map{$0.rawValue}));id=try c.decode(String.self,forKey:.id);name=try c.decode(String.self,forKey:.name);address=try c.decode(String.self,forKey:.address);city=try c.decode(String.self,forKey:.city);timezone=try c.decode(String.self,forKey:.timezone);latitude=try c.decode(Double.self,forKey:.latitude);longitude=try c.decode(Double.self,forKey:.longitude);phone=try c.decode(String.self,forKey:.phone);email=try c.decode(String.self,forKey:.email);facilities=try c.decode([String].self,forKey:.facilities);calculation=try c.decode(Calculation.self,forKey:.calculation);iqamah=try c.decode(Iqamah.self,forKey:.iqamah);jumuah=try c.decode([Jumuah].self,forKey:.jumuah);timetable=try c.decode([PrayerDay].self,forKey:.timetable)} }
public struct OfferingDetails: Codable, Equatable {
 public let enabled: Bool
 public let content: String
 public let image: String
 public init(enabled: Bool = false, content: String = "", image: String = "") { self.enabled=enabled; self.content=content; self.image=image }
 enum K: String, CodingKey, CaseIterable { case enabled, content, image }
 public init(from d: Decoder) throws { let c=try d.container(keyedBy:K.self);try strict(d,Set(K.allCases.map{$0.rawValue}));enabled=try c.decode(Bool.self,forKey:.enabled);content=try c.decode(String.self,forKey:.content);image=c.contains(.image) ? try c.decode(String.self,forKey:.image) : "" }
}
public struct Program: Codable, Equatable, Identifiable {
 public let id, title, description: String
 public let campusIds: [String]
 public let details: OfferingDetails
 enum K: String, CodingKey, CaseIterable { case id, title, description, campusIds, details }
 public init(from d: Decoder) throws {
  let c = try d.container(keyedBy: K.self)
  try strict(d, Set(K.allCases.map { $0.rawValue }))
  id = try c.decode(String.self, forKey: .id)
  title = try c.decode(String.self, forKey: .title)
  description = try c.decode(String.self, forKey: .description)
  campusIds = try c.decode([String].self, forKey: .campusIds)
  details = c.contains(.details) ? try c.decode(OfferingDetails.self, forKey: .details) : OfferingDetails()
 }
}
public typealias Service = Program
public struct Event: Codable, Equatable, Identifiable { public let id,title,description,startsAt,endsAt:String; public let campusIds:[String]; public let location,category:String; enum K:String,CodingKey,CaseIterable{case id,title,description,startsAt,endsAt,campusIds,location,category}; public init(from d:Decoder)throws{let c=try d.container(keyedBy:K.self);try strict(d,Set(K.allCases.map{$0.rawValue}));id=try c.decode(String.self,forKey:.id);title=try c.decode(String.self,forKey:.title);description=try c.decode(String.self,forKey:.description);startsAt=try c.decode(String.self,forKey:.startsAt);endsAt=try c.decode(String.self,forKey:.endsAt);campusIds=try c.decode([String].self,forKey:.campusIds);location=try c.decode(String.self,forKey:.location);category=try c.decode(String.self,forKey:.category)} }
public struct Announcement: Codable, Equatable, Identifiable { public let id,title,body,publishedAt:String; public let campusIds:[String]; public let expiresAt:String?; enum K:String,CodingKey,CaseIterable{case id,title,body,campusIds,publishedAt,expiresAt}; public init(from d:Decoder)throws{let c=try d.container(keyedBy:K.self);try strict(d,Set(K.allCases.map{$0.rawValue}));id=try c.decode(String.self,forKey:.id);title=try c.decode(String.self,forKey:.title);body=try c.decode(String.self,forKey:.body);campusIds=try c.decode([String].self,forKey:.campusIds);publishedAt=try c.decode(String.self,forKey:.publishedAt);expiresAt=try c.decodeIfPresent(String.self,forKey:.expiresAt)} }
private func timestampDate(_ value: String) -> Date? {
    parseTimestamp(value)
}
public struct Site: Codable, Equatable { public let displayBackground:[String:String]; public let schemaVersion:Int; public let updatedAt:String; public let organization:Organization; public let donation:Donation; public let volunteer:Volunteer; public let campuses:[Campus]; public let events:[Event]; public let announcements:[Announcement]; public let programs:[Program]; public let services:[Service]; enum K:String,CodingKey,CaseIterable{case displayBackground,schemaVersion,updatedAt,organization,donation,volunteer,campuses,events,announcements,programs,services}; public init(from d:Decoder)throws{let c=try d.container(keyedBy:K.self);try strict(d,Set(K.allCases.map{$0.rawValue}));displayBackground=c.contains(.displayBackground) ? try c.decode([String:String].self,forKey:.displayBackground) : ["type":"preset","preset":"arches"];schemaVersion=try c.decode(Int.self,forKey:.schemaVersion);updatedAt=try c.decode(String.self,forKey:.updatedAt);organization=try c.decode(Organization.self,forKey:.organization);donation=c.contains(.donation) ? try c.decode(Donation.self,forKey:.donation) : Donation();volunteer=c.contains(.volunteer) ? try c.decode(Volunteer.self,forKey:.volunteer) : Volunteer();campuses=try c.decode([Campus].self,forKey:.campuses);events=try c.decode([Event].self,forKey:.events);announcements=try c.decode([Announcement].self,forKey:.announcements);programs=c.contains(.programs) ? try c.decode([Program].self,forKey:.programs) : [];services=c.contains(.services) ? try c.decode([Service].self,forKey:.services) : [];try validate()}
 public func validate() throws {
  switch displayBackground["type"] {
  case "preset": guard Set(displayBackground.keys) == Set(["type","preset"]), ["arches","dunes","mountains"].contains(displayBackground["preset"] ?? "") else { throw SiteError.invalid("display background") }
  case "custom": guard Set(displayBackground.keys) == Set(["type","image"]), let image=displayBackground["image"], validURL(image,allowPath:true) else { throw SiteError.invalid("display background") }
  default: throw SiteError.invalid("display background")
  }
  guard schemaVersion == 1, validTimestamp(updatedAt), !campuses.isEmpty, campuses.count <= 20, events.count <= 500, announcements.count <= 500, programs.count <= 500, services.count <= 500 else { throw SiteError.invalid("site metadata or array bounds") }
  guard validText(organization.name, 200), validText(organization.tagline, 300), validText(organization.description, 20000), validEmail(organization.email), validText(organization.phone, 40), validURL(organization.website), (organization.logo.contains("://") ? validURL(organization.logo) : validURL(organization.logo, allowPath: true)), validHex(organization.theme.accent), validHex(organization.theme.background) else { throw SiteError.invalid("organization fields") }
  guard donation.customHtml.utf16.count <= 100000 else { throw SiteError.invalid("donation HTML") }
  switch donation.mode {
  case .none: guard donation.externalUrl == nil && donation.customHtml.isEmpty else { throw SiteError.invalid("disabled donation configuration") }
  case .external: guard let url=donation.externalUrl, validURL(url), donation.customHtml.isEmpty else { throw SiteError.invalid("external donation configuration") }
  case .custom: guard donation.externalUrl == nil && !donation.customHtml.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty else { throw SiteError.invalid("custom donation configuration") }
  }
  guard validText(volunteer.title,200), validText(volunteer.description,10000), validText(volunteer.buttonLabel,80), volunteer.opportunities.count <= 50, Set(volunteer.opportunities.map(\.id)).count == volunteer.opportunities.count else { throw SiteError.invalid("volunteer content") }
  for opportunity in volunteer.opportunities { guard validID(opportunity.id), validText(opportunity.title,200), validText(opportunity.description,10000), validText(opportunity.buttonLabel,80), validURL(opportunity.url) else { throw SiteError.invalid("volunteer opportunity") } }
  switch volunteer.mode {
  case .external:
   guard volunteer.opportunities.isEmpty, volunteer.externalUrl == nil || validURL(volunteer.externalUrl!), !volunteer.enabled || volunteer.externalUrl != nil else { throw SiteError.invalid("direct volunteer configuration") }
  case .page:
   guard volunteer.externalUrl == nil, !volunteer.enabled || !volunteer.opportunities.isEmpty else { throw SiteError.invalid("volunteer page configuration") }
  }
  let ids=campuses.map(\.id); guard Set(ids).count == ids.count, ids.allSatisfy(validID) else { throw SiteError.invalid("campus IDs") }
  for c in campuses {
   guard validText(c.name,160), validText(c.address,500), validText(c.city,120), validText(c.timezone,100), validText(c.phone,40), validEmail(c.email), c.facilities.count <= 40, c.facilities.allSatisfy({ validText($0,100) }), c.jumuah.count <= 10, c.timetable.count <= 1500, ["NorthAmerica","MuslimWorldLeague","Egyptian","Karachi","UmmAlQura","Dubai","MoonsightingCommittee"].contains(c.calculation.method), ["Shafi","Hanafi"].contains(c.calculation.madhab), TimeZone(identifier:c.timezone) != nil, c.latitude >= -90 && c.latitude <= 90, c.longitude >= -180 && c.longitude <= 180 else { throw SiteError.invalid("campus \(c.id)") }
   var dates=Set<String>(); for p in c.timetable { guard dates.insert(p.date).inserted, validDate(p.date), [p.fajr,p.sunrise,p.dhuhr,p.asr,p.maghrib,p.isha].allSatisfy(validTime) else { throw SiteError.invalid("prayer row") }; if let source=p.source, source != "calculated" && source != "uploaded" { throw SiteError.invalid("source") }; if let i=p.iqamah, ![i.fajr,i.dhuhr,i.asr,i.maghrib,i.isha].allSatisfy(validTime) { throw SiteError.invalid("prayer iqamah") } }
  guard c.jumuah.allSatisfy({ validText($0.label,100) && validTime($0.time) }), [c.iqamah.fajr,c.iqamah.dhuhr,c.iqamah.asr,c.iqamah.maghrib,c.iqamah.isha].allSatisfy(validTime) else { throw SiteError.invalid("schedule") }
  }
  var programIDs = Set<String>()
  for p in programs {
   guard programIDs.insert(p.id).inserted, validID(p.id), validText(p.title,200), validText(p.description,10000), p.campusIds.count <= 20, Set(p.campusIds).count == p.campusIds.count, p.campusIds.allSatisfy({ validID($0) && ids.contains($0) }), p.details.content.utf16.count <= 50000, !p.details.enabled || !p.details.content.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty, p.details.image.isEmpty || validURL(p.details.image, allowPath: true) else { throw SiteError.invalid("program") }
  }
  var serviceIDs = Set<String>()
  for s in services {
   guard serviceIDs.insert(s.id).inserted, validID(s.id), validText(s.title,200), validText(s.description,10000), s.campusIds.count <= 20, Set(s.campusIds).count == s.campusIds.count, s.campusIds.allSatisfy({ validID($0) && ids.contains($0) }), s.details.content.utf16.count <= 50000, !s.details.enabled || !s.details.content.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty, s.details.image.isEmpty || validURL(s.details.image, allowPath: true) else { throw SiteError.invalid("service") }
  }
  var eventIDs=Set<String>(); for e in events { guard eventIDs.insert(e.id).inserted, validID(e.id), validText(e.title,200), validText(e.description,10000), validText(e.location,300), validText(e.category,80), validTimestamp(e.startsAt), validTimestamp(e.endsAt), e.campusIds.count <= 20, Set(e.campusIds).count == e.campusIds.count, e.campusIds.allSatisfy({ validID($0) && ids.contains($0) }), let start=timestampDate(e.startsAt), let end=timestampDate(e.endsAt), end > start else { throw SiteError.invalid("event") } }
  var announcementIDs=Set<String>(); for a in announcements { guard announcementIDs.insert(a.id).inserted, validID(a.id), validText(a.title,200), validText(a.body,10000), a.campusIds.count <= 20, Set(a.campusIds).count == a.campusIds.count, a.campusIds.allSatisfy({ validID($0) && ids.contains($0) }), validTimestamp(a.publishedAt), a.expiresAt == nil || validTimestamp(a.expiresAt!), let published=timestampDate(a.publishedAt), a.expiresAt == nil || timestampDate(a.expiresAt!)! > published else { throw SiteError.invalid("announcement") } }
 }
}
private extension DateFormatter { static let rfc3339: DateFormatter = { let f=DateFormatter();f.locale=Locale(identifier:"en_US_POSIX");f.dateFormat="yyyy-MM-dd'T'HH:mm:ssXXXXX";return f }() }
public func localDateISO(_ now: Date, timeZone: TimeZone) -> String { var cal=Calendar(identifier:.gregorian);cal.timeZone=timeZone;let c=cal.dateComponents([.year,.month,.day],from:now);return String(format:"%04d-%02d-%02d",c.year!,c.month!,c.day!) }
public func getPrayerDay(_ site: Site, campusId: String, dateISO: String) -> PrayerDay? { site.campuses.first{$0.id==campusId}?.timetable.first{$0.date==dateISO} }
public func getCampusEvents(_ site: Site, campusId: String) -> [Event] { site.events.filter{$0.campusIds.isEmpty || $0.campusIds.contains(campusId)}.sorted{$0.startsAt<$1.startsAt} }
public func getCampusAnnouncements(_ site: Site, campusId: String) -> [Announcement] { site.announcements.filter{$0.campusIds.isEmpty || $0.campusIds.contains(campusId)}.sorted{$0.publishedAt>$1.publishedAt} }
