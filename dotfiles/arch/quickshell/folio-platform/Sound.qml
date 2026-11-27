pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// The default output: how loud it is and whether it is muted.
QtObject {
    readonly property var audio: Pipewire.defaultAudioSink?.audio ?? null
    readonly property bool available: audio !== null
    // PipeWire lets a sink go past its nominal full volume.
    readonly property real loudest: 1.5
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
        Quickshell.execDetached(["pavucontrol"]);
    }
    property PwObjectTracker tracker: PwObjectTracker {
        objects: Pipewire.defaultAudioSink ? [Pipewire.defaultAudioSink] : []
    }
}
