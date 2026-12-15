//
//  MushafRecitation.swift
//  hidayah-app
//

import AVFoundation
import Foundation

/// Where the Mushaf finds each ayah's recitation: the same audio List mode
/// plays, from the reciter chosen there.
protocol MushafRecitationSource: Sendable {
    /// Each ayah of the surah's audio, by ayah number.
    func audioURLs(surah: Int, recitationId: String) async throws -> [Int: URL]
}

struct SurahRecitationSource: MushafRecitationSource {
    let service: SurahServiceable

    func audioURLs(surah: Int, recitationId: String) async throws -> [Int: URL] {
        let response = try await service.getSurahRecitation(
            surahNo: surah,
            recitationId: recitationId
        )
        let ayahs = response.data?.first?.ayahs ?? []
        return Dictionary(
            ayahs.compactMap { ayah -> (Int, URL)? in
                guard let number = ayah.numberInSurah,
                      let url = ayah.audio.flatMap(URL.init(string:)) else {
                    return nil
                }
                return (number, url)
            },
            uniquingKeysWith: { first, _ in first }
        )
    }
}

/// Plays one ayah's audio at a time.
@MainActor
protocol MushafAudioPlaying: AnyObject {
    /// Plays `url` from the start, calling `onFinish` when it ends.
    func play(_ url: URL, onFinish: @escaping @MainActor () -> Void)
    func pause()
    func resume()
    func stop()
}

@MainActor
final class MushafAudioPlayer: MushafAudioPlaying {
    private let player = AVPlayer()
    private var endObserver: NSObjectProtocol?

    func play(_ url: URL, onFinish: @escaping @MainActor () -> Void) {
        removeObserver()
        let item = AVPlayerItem(url: url)
        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { _ in
            MainActor.assumeIsolated {
                onFinish()
            }
        }
        // Plays with the ring switch on silent, as a recitation should.
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
        player.replaceCurrentItem(with: item)
        player.play()
    }

    func pause() {
        player.pause()
    }

    func resume() {
        player.play()
    }

    func stop() {
        removeObserver()
        player.pause()
        player.replaceCurrentItem(with: nil)
    }

    private func removeObserver() {
        if let endObserver {
            NotificationCenter.default.removeObserver(endObserver)
            self.endObserver = nil
        }
    }
}
