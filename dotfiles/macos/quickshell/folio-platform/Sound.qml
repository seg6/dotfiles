pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Macos

// The default output: how loud it is and whether it is muted.
QtObject {
    readonly property var audio: MacAudio.defaultAudioSink?.audio ?? null
    readonly property bool available: audio !== null
    readonly property real loudest: 1
    readonly property real volume: audio?.volume ?? 0
    readonly property bool muted: audio?.muted ?? false
    function setVolume(volume: real): void {
        if (audio)
            audio.volume = volume;
    }
    function setMuted(muted: bool): void {
        if (audio)
            audio.muted = muted;
    }
    function openMixer(): void {
        Quickshell.execDetached(["/usr/bin/open", "x-apple.systempreferences:com.apple.Sound-Settings.extension"]);
    }
}
