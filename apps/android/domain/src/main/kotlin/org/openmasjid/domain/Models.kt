package org.openmasjid.domain

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable

@Serializable data class Site(
    val schemaVersion: Int, val updatedAt: String, val organization: Organization,
    val campuses: List<Campus>, val events: List<Event>, val announcements: List<Announcement>,
    val donation: Donation = Donation(DonationMode.none, null, ""),
    val volunteer: Volunteer = Volunteer(),
    val programs: List<Program> = emptyList(),
    val services: List<Service> = emptyList(),
    val displayBackground: Map<String, String> = mapOf("type" to "preset", "preset" to "arches")
) {
    init {
        require(when (displayBackground["type"]) {
            "preset" -> displayBackground.keys == setOf("type", "preset") && displayBackground["preset"] in setOf("arches", "dunes", "mountains")
            "custom" -> displayBackground.keys == setOf("type", "image") && displayBackground["image"]?.let { value ->
                val local = value.length <= 512 && Regex("""^/?[A-Za-z0-9_-]+(?:/[A-Za-z0-9_-]+)*\.(?:svg|png|webp|jpg|jpeg|avif)$""", RegexOption.IGNORE_CASE).matches(value)
                val remote = runCatching { val uri = java.net.URI(value); value.length <= 2048 && uri.scheme.equals("https", true) && uri.host != null && uri.rawUserInfo == null && value.none { it.isWhitespace() || it == '\\' } }.getOrDefault(false)
                local || remote
            } == true
            else -> false
        }) { "Invalid display background" }
    }
}
@Serializable data class Organization(val name: String, val tagline: String, val description: String, val email: String, val phone: String, val website: String, val logo: String, val theme: Theme)
@Serializable data class Theme(val accent: String, val background: String)
@Serializable enum class DonationMode { none, external, custom }
@Serializable data class Donation(val mode: DonationMode, val externalUrl: String?, val customHtml: String)
@Serializable enum class VolunteerMode { external, page }
@Serializable data class VolunteerOpportunity(val id: String, val title: String, val description: String, val buttonLabel: String, val url: String)
@Serializable data class Volunteer(
    val enabled: Boolean = false,
    val title: String = "Volunteer with us",
    val description: String = "Share your time and talents with the community.",
    val mode: VolunteerMode = VolunteerMode.external,
    val buttonLabel: String = "Become a volunteer",
    val externalUrl: String? = null,
    val opportunities: List<VolunteerOpportunity> = emptyList()
)
@Serializable data class Campus(
    val id: String, val name: String, val address: String, val city: String, val timezone: String,
    val latitude: Double, val longitude: Double, val phone: String, val email: String, val facilities: List<String>,
    val calculation: Calculation, val iqamah: Iqamah, val jumuah: List<Jumuah>, val timetable: List<PrayerDay>
)
@Serializable data class Calculation(val method: Method, val madhab: Madhab)
@Serializable enum class Method { NorthAmerica, MuslimWorldLeague, Egyptian, Karachi, UmmAlQura, Dubai, MoonsightingCommittee }
@Serializable enum class Madhab { Shafi, Hanafi }
@Serializable data class Iqamah(val fajr: String, val dhuhr: String, val asr: String, val maghrib: String, val isha: String)
@Serializable data class Jumuah(val label: String, val time: String)
@Serializable data class PrayerDay(val date: String, val fajr: String, val sunrise: String, val dhuhr: String, val asr: String, val maghrib: String, val isha: String, val iqamah: Iqamah? = null, val source: Source? = null)
@Serializable enum class Source { calculated, uploaded }
@Serializable data class OfferingDetails(val enabled: Boolean, val content: String, val image: String = "")
@Serializable data class Program(val id: String, val title: String, val description: String, val campusIds: List<String>, val details: OfferingDetails = OfferingDetails(false, ""))
typealias Service = Program
@Serializable data class Event(val id: String, val title: String, val description: String, val startsAt: String, val endsAt: String, val campusIds: List<String>, val location: String, val category: String)
@Serializable data class Announcement(val id: String, val title: String, val body: String, val campusIds: List<String>, val publishedAt: String, val expiresAt: String?)

data class NextPrayer(val name: String, val time: String, val iqamah: String)
