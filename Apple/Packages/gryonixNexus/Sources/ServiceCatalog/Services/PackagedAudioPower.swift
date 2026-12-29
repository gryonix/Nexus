/// Speaker power switches of the audio players.
extension PackagedAudioService {
    /// Players that can switch the speaker on and off
    public static let powering: Set<ServiceID> = [.raspotify, .snapclient, .upmpdcli, .bluealsa, .odio]

    /// A player's power switches; waking is off until chosen
    public static func speakerPower(_ settings: ServiceSettings) -> ShairportSyncService.SpeakerPower {
        ShairportSyncService.speakerPower(options: settings.powerOptions, onDefault: false)
    }
}
