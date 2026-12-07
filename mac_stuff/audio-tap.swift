// what the mac plays, all of it, as raw 16 bit stereo on stdout: cava's fifo input for the music bars
// (sketchybar/plugins/music-bars.sh). A core audio process tap on every process, so no loopback driver
// and the volume keys keep working; macOS asks once for "system audio recording".
// Built by music-bars.sh into ~/.local/bin/audio-tap; the sample rate goes to stderr.

import CoreAudio
import Foundation

func fail(_ what: String, _ status: OSStatus) -> Never {
    FileHandle.standardError.write("audio-tap: \(what) failed (\(status))\n".data(using: .utf8)!)
    exit(1)
}

func property<T>(_ object: AudioObjectID, _ selector: AudioObjectPropertySelector, _ value: inout T) -> OSStatus {
    var address = AudioObjectPropertyAddress(
        mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
    var size = UInt32(MemoryLayout<T>.size)
    return withUnsafeMutablePointer(to: &value) { AudioObjectGetPropertyData(object, &address, 0, nil, &size, $0) }
}

// the tap: every process, nothing muted, only visible to this process
let tap = CATapDescription(stereoGlobalTapButExcludeProcesses: [])
tap.uuid = UUID()
tap.isPrivate = true
tap.muteBehavior = .unmuted
var tapID = AudioObjectID(kAudioObjectUnknown)
var status = AudioHardwareCreateProcessTap(tap, &tapID)
if status != noErr { fail("creating the tap", status) }

var format = AudioStreamBasicDescription()
status = property(tapID, kAudioTapPropertyFormat, &format)
if status != noErr { fail("reading the tap format", status) }

// a tap is read through an aggregate device; the default output is its clock
var output = AudioObjectID(kAudioObjectUnknown)
status = property(AudioObjectID(kAudioObjectSystemObject), kAudioHardwarePropertyDefaultSystemOutputDevice, &output)
if status != noErr { fail("finding the output device", status) }
var uid: Unmanaged<CFString>?
status = property(output, kAudioDevicePropertyDeviceUID, &uid)
guard status == noErr, let outputUID = uid?.takeRetainedValue() else { fail("reading the output device uid", status) }

let aggregate: [String: Any] = [
    kAudioAggregateDeviceNameKey: "audio-tap",
    kAudioAggregateDeviceUIDKey: UUID().uuidString,
    kAudioAggregateDeviceMainSubDeviceKey: outputUID as String,
    kAudioAggregateDeviceIsPrivateKey: true,
    kAudioAggregateDeviceIsStackedKey: false,
    kAudioAggregateDeviceTapAutoStartKey: true,
    kAudioAggregateDeviceSubDeviceListKey: [[kAudioSubDeviceUIDKey: outputUID as String]],
    kAudioAggregateDeviceTapListKey: [[kAudioSubTapUIDKey: tap.uuid.uuidString, kAudioSubTapDriftCompensationKey: true]],
]
var deviceID = AudioObjectID(kAudioObjectUnknown)
status = AudioHardwareCreateAggregateDevice(aggregate as CFDictionary, &deviceID)
if status != noErr { fail("creating the aggregate device", status) }

func cleanUp() {
    AudioHardwareDestroyAggregateDevice(deviceID)
    AudioHardwareDestroyProcessTap(tapID)
}

FileHandle.standardError.write("\(Int(format.mSampleRate))\n".data(using: .utf8)!)

// float frames (interleaved, or one buffer per channel) -> interleaved int16 stereo
signal(SIGPIPE, SIG_IGN)
var out = [Int16]()
var procID: AudioDeviceIOProcID?
status = AudioDeviceCreateIOProcIDWithBlock(&procID, deviceID, nil) { _, input, _, _, _ in
    let buffers = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: input))
    guard let first = buffers.first, first.mData != nil else { return }
    let channels = Int(first.mNumberChannels)
    let frames = Int(first.mDataByteSize) / MemoryLayout<Float32>.size / max(channels, 1)
    out.removeAll(keepingCapacity: true)
    for frame in 0..<frames {
        for channel in 0..<2 {
            var sample: Float32 = 0
            if channels >= 2 {
                sample = first.mData!.assumingMemoryBound(to: Float32.self)[frame * channels + channel]
            } else if buffers.count > channel, let data = buffers[channel].mData {
                sample = data.assumingMemoryBound(to: Float32.self)[frame]
            } else {
                sample = first.mData!.assumingMemoryBound(to: Float32.self)[frame]
            }
            out.append(Int16(max(-1, min(1, sample)) * 32767))
        }
    }
    // cava gone: stop
    let written = out.withUnsafeBytes { write(1, $0.baseAddress, $0.count) }
    if written < 0 {
        cleanUp()
        exit(0)
    }
}
if status != noErr { fail("adding the io proc", status) }
status = AudioDeviceStart(deviceID, procID)
if status != noErr { fail("starting the device", status) }

// killed (music-bars.sh stops it with the music): leave no aggregate device behind
for sig in [SIGTERM, SIGINT, SIGHUP] {
    signal(sig, SIG_IGN)
    let source = DispatchSource.makeSignalSource(signal: sig, queue: .main)
    source.setEventHandler { cleanUp(); exit(0) }
    source.resume()
    _ = Unmanaged.passRetained(source as AnyObject)
}
dispatchMain()
