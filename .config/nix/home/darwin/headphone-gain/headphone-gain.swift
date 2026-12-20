import AudioToolbox
import CoreAudio
import Darwin
import Foundation
import IOKit
import IOKit.pwr_mgt

private let minGainDB = -60.0
private let maxGainDB = 0.0
private let headphoneDataSourceID: UInt32 = 0x6864706E // 'hdpn'
private let debounceSeconds = 0.15
private let restartDebounceSeconds = 0.25
private let aggregateReadyTimeoutSeconds = 2.0
private let retrySeconds = 5.0
private let idleStopSeconds = 5.0
// iokit_common_msg() is a C macro that Swift cannot import directly.
private let ioMessageCanSystemSleep: UInt32 = 0xE000_0270
private let ioMessageSystemWillSleep: UInt32 = 0xE000_0280
private let ioMessageSystemHasPoweredOn: UInt32 = 0xE000_0300

private struct BufferMapping {
  let inputBufferStart: Int
  let inputBufferSpan: Int
  let outputBufferStart: Int
  let outputBufferSpan: Int
}

private struct FormatSignature: Equatable {
  let sampleRate: Float64
  let formatID: AudioFormatID
  let formatFlags: AudioFormatFlags
  let bytesPerFrame: UInt32
  let channelsPerFrame: UInt32
  let bitsPerChannel: UInt32

  init(_ asbd: AudioStreamBasicDescription) {
    sampleRate = asbd.mSampleRate
    formatID = asbd.mFormatID
    formatFlags = asbd.mFormatFlags
    bytesPerFrame = asbd.mBytesPerFrame
    channelsPerFrame = asbd.mChannelsPerFrame
    bitsPerChannel = asbd.mBitsPerChannel
  }

  var isFloat32PCM: Bool {
    guard formatID == kAudioFormatLinearPCM,
      bitsPerChannel == 32,
      channelsPerFrame > 0,
      (formatFlags & kAudioFormatFlagIsFloat) != 0,
      (formatFlags & kAudioFormatFlagIsBigEndian) == 0
    else {
      return false
    }

    let expectedBytesPerFrame = isNonInterleaved ? UInt32(4) : UInt32(4) * channelsPerFrame
    return bytesPerFrame == expectedBytesPerFrame
  }

  var isNonInterleaved: Bool {
    (formatFlags & kAudioFormatFlagIsNonInterleaved) != 0
  }

  var bufferCount: Int {
    isNonInterleaved ? Int(channelsPerFrame) : 1
  }
}

private struct OutputSnapshot: Equatable {
  let uid: String
  let transportType: UInt32?
  let dataSource: UInt32?
  let sampleRate: Float64
  let outputChannelCount: UInt32
  let gainDB: Double
}

private struct OutputTarget {
  let deviceID: AudioDeviceID
  let snapshot: OutputSnapshot
  let isHeadphoneOrUnknown: Bool
}

private enum CLIAction {
  case selfTest
  case run(gainDB: Double)
}

private enum ParseError: Error, CustomStringConvertible {
  case message(String)

  var description: String {
    switch self {
    case .message(let text):
      return text
    }
  }
}

private func logMessage(_ message: String) {
  var tv = timeval()
  gettimeofday(&tv, nil)
  var localTime = tm()
  var sec = tv.tv_sec
  localtime_r(&sec, &localTime)

  var timeBuf = [CChar](repeating: 0, count: 32)
  strftime(&timeBuf, timeBuf.count, "%Y-%m-%d %H:%M:%S", &localTime)
  let timestamp = String(cString: timeBuf)
  let line = String(format: "%@.%03d headphone-gain: %@\n", timestamp, Int(tv.tv_usec / 1000), message)
  fputs(line, stderr)
  fflush(stderr)
}

private func formatOSStatus(_ status: OSStatus) -> String {
  let bytes = [
    UInt8((UInt32(bitPattern: status) >> 24) & 0xFF),
    UInt8((UInt32(bitPattern: status) >> 16) & 0xFF),
    UInt8((UInt32(bitPattern: status) >> 8) & 0xFF),
    UInt8(UInt32(bitPattern: status) & 0xFF),
  ]
  if bytes.allSatisfy({ $0 >= 0x20 && $0 <= 0x7E }),
    let fourCC = String(bytes: bytes, encoding: .ascii)
  {
    return "\(status) ('\(fourCC)')"
  }
  return "\(status)"
}

private func parseArguments(_ args: [String]) -> Result<CLIAction, ParseError> {
  if args.count == 1 && args[0] == "--self-test" {
    return .success(.selfTest)
  }

  guard args.count == 1 else {
    return .failure(.message("使い方: headphone-gain <dB> (範囲: -60〜0) または --self-test"))
  }

  let raw = args[0]
  guard !raw.isEmpty,
    raw == raw.trimmingCharacters(in: .whitespacesAndNewlines),
    let value = Double(raw)
  else {
    return .failure(.message("数値として解釈できません: '\(raw)'"))
  }

  guard value.isFinite else {
    return .failure(.message("有限な数値を指定してください: '\(raw)'"))
  }

  guard value >= minGainDB && value <= maxGainDB else {
    return .failure(.message("dB値は -60〜0 の範囲で指定してください: \(raw)"))
  }

  return .success(.run(gainDB: value == 0.0 ? 0.0 : value))
}

private func dbToLinearGain(_ db: Double) -> Float {
  Float(pow(10.0, db / 20.0))
}

private func isHeadphoneOrUnknown(transportType: UInt32?, dataSource: UInt32?) -> Bool {
  guard let transportType else { return true }
  guard transportType == kAudioDeviceTransportTypeBuiltIn else { return false }
  guard let dataSource else { return true }
  return dataSource == headphoneDataSourceID
}

private func selectGainDB(
  transportType: UInt32?,
  dataSource: UInt32?,
  attenuationDB: Double
) -> Double {
  isHeadphoneOrUnknown(transportType: transportType, dataSource: dataSource) ? attenuationDB : 0.0
}

private func shouldUseTapDriftCompensation(
  transportType: UInt32?,
  tapSampleRate: Float64,
  outputSampleRate: Float64
) -> Bool {
  if tapSampleRate > 0 && outputSampleRate > 0 && abs(tapSampleRate - outputSampleRate) > 0.5 {
    return true
  }
  guard let transportType else { return false }
  // Bluetooth outputs share the BT clock domain with the tap; enabling drift
  // compensation on a matching rate causes periodic sample-slip crackles.
  return transportType != kAudioDeviceTransportTypeBluetooth
    && transportType != kAudioDeviceTransportTypeBluetoothLE
}

// MARK: - Real-time safe buffer processing

private func processAudioBuffers(
  inputBufferList: UnsafePointer<AudioBufferList>,
  outputBufferList: UnsafeMutablePointer<AudioBufferList>,
  gain: Float,
  mapping: BufferMapping
) {
  let outputBuffers = UnsafeMutableAudioBufferListPointer(outputBufferList)
  for index in 0..<outputBuffers.count {
    let buffer = outputBuffers[index]
    if let data = buffer.mData, buffer.mDataByteSize > 0 {
      memset(data, 0, Int(buffer.mDataByteSize))
    }
  }

  let inputBuffers = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: inputBufferList))
  guard mapping.inputBufferStart >= 0,
    mapping.outputBufferStart >= 0,
    mapping.inputBufferSpan > 0,
    mapping.outputBufferSpan > 0
  else {
    return
  }

  let floatSize = MemoryLayout<Float>.size

  // Non-interleaved stereo input -> mono output downmix
  if mapping.inputBufferSpan == 2,
    mapping.outputBufferSpan == 1,
    mapping.inputBufferStart + 1 < inputBuffers.count,
    mapping.outputBufferStart < outputBuffers.count
  {
    let leftBuffer = inputBuffers[mapping.inputBufferStart]
    let rightBuffer = inputBuffers[mapping.inputBufferStart + 1]
    let outBuffer = outputBuffers[mapping.outputBufferStart]
    if leftBuffer.mNumberChannels == 1,
      rightBuffer.mNumberChannels == 1,
      outBuffer.mNumberChannels == 1
    {
      guard let leftData = leftBuffer.mData,
        let rightData = rightBuffer.mData,
        let outData = outBuffer.mData,
        leftBuffer.mDataByteSize >= floatSize,
        rightBuffer.mDataByteSize >= floatSize,
        outBuffer.mDataByteSize >= floatSize
      else {
        return
      }

      let frameCount = min(
        Int(leftBuffer.mDataByteSize) / floatSize,
        min(
          Int(rightBuffer.mDataByteSize) / floatSize,
          Int(outBuffer.mDataByteSize) / floatSize
        )
      )
      let leftSamples = leftData.assumingMemoryBound(to: Float.self)
      let rightSamples = rightData.assumingMemoryBound(to: Float.self)
      let outSamples = outData.assumingMemoryBound(to: Float.self)
      let halfGain = gain * 0.5
      for frame in 0..<frameCount {
        outSamples[frame] = (leftSamples[frame] + rightSamples[frame]) * halfGain
      }
      return
    }
  }

  // Interleaved stereo input -> non-interleaved output (writes first 2 buffers)
  if mapping.inputBufferSpan == 1,
    mapping.outputBufferSpan >= 2,
    mapping.inputBufferStart < inputBuffers.count,
    mapping.outputBufferStart + 1 < outputBuffers.count
  {
    let inBuffer = inputBuffers[mapping.inputBufferStart]
    let leftOut = outputBuffers[mapping.outputBufferStart]
    let rightOut = outputBuffers[mapping.outputBufferStart + 1]
    if inBuffer.mNumberChannels == 2,
      leftOut.mNumberChannels == 1,
      rightOut.mNumberChannels == 1
    {
      guard let inData = inBuffer.mData,
        let leftData = leftOut.mData,
        let rightData = rightOut.mData,
        inBuffer.mDataByteSize >= floatSize * 2,
        leftOut.mDataByteSize >= floatSize,
        rightOut.mDataByteSize >= floatSize
      else {
        return
      }

      let frameCount = min(
        Int(inBuffer.mDataByteSize) / (floatSize * 2),
        min(Int(leftOut.mDataByteSize) / floatSize, Int(rightOut.mDataByteSize) / floatSize)
      )
      let inSamples = inData.assumingMemoryBound(to: Float.self)
      let leftSamples = leftData.assumingMemoryBound(to: Float.self)
      let rightSamples = rightData.assumingMemoryBound(to: Float.self)
      for frame in 0..<frameCount {
        let inBase = frame * 2
        leftSamples[frame] = inSamples[inBase] * gain
        rightSamples[frame] = inSamples[inBase + 1] * gain
      }
      return
    }
  }

  let pairCount = min(mapping.inputBufferSpan, mapping.outputBufferSpan)
  for offset in 0..<pairCount {
    let inputIndex = mapping.inputBufferStart + offset
    let outputIndex = mapping.outputBufferStart + offset
    guard inputIndex < inputBuffers.count, outputIndex < outputBuffers.count else {
      break
    }

    let inBuffer = inputBuffers[inputIndex]
    let outBuffer = outputBuffers[outputIndex]
    guard let inData = inBuffer.mData,
      let outData = outBuffer.mData,
      inBuffer.mDataByteSize >= floatSize,
      outBuffer.mDataByteSize >= floatSize
    else {
      continue
    }

    let inChannels = Int(inBuffer.mNumberChannels)
    let outChannels = Int(outBuffer.mNumberChannels)
    guard inChannels > 0, outChannels > 0 else {
      continue
    }

    let inSampleCount = Int(inBuffer.mDataByteSize) / floatSize
    let outSampleCount = Int(outBuffer.mDataByteSize) / floatSize
    let frameCount = min(inSampleCount / inChannels, outSampleCount / outChannels)
    guard frameCount > 0 else {
      continue
    }

    let inSamples = inData.assumingMemoryBound(to: Float.self)
    let outSamples = outData.assumingMemoryBound(to: Float.self)

    if mapping.inputBufferSpan == 1 && mapping.outputBufferSpan == 1 && inChannels == 2 && outChannels == 1 {
      let halfGain = gain * 0.5
      for frame in 0..<frameCount {
        let inBase = frame * 2
        outSamples[frame] = (inSamples[inBase] + inSamples[inBase + 1]) * halfGain
      }
    } else if inChannels == outChannels {
      let sampleCount = frameCount * inChannels
      for i in 0..<sampleCount {
        outSamples[i] = inSamples[i] * gain
      }
    } else {
      let copyChannels = min(inChannels, outChannels)
      for frame in 0..<frameCount {
        let inBase = frame * inChannels
        let outBase = frame * outChannels
        for ch in 0..<copyChannels {
          outSamples[outBase + ch] = inSamples[inBase + ch] * gain
        }
      }
    }
  }
}

// MARK: - CoreAudio property helpers

private let systemObjectID = AudioObjectID(kAudioObjectSystemObject)
private let unknownObjectID = AudioObjectID(kAudioObjectUnknown)

private func makeAddress(
  _ selector: AudioObjectPropertySelector,
  scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal
) -> AudioObjectPropertyAddress {
  AudioObjectPropertyAddress(
    mSelector: selector,
    mScope: scope,
    mElement: kAudioObjectPropertyElementMain
  )
}

private func readScalar<T: BitwiseCopyable>(
  _ objectID: AudioObjectID,
  selector: AudioObjectPropertySelector,
  scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal
) -> (value: T?, status: OSStatus) {
  var address = makeAddress(selector, scope: scope)
  guard AudioObjectHasProperty(objectID, &address) else {
    return (nil, kAudioHardwareUnknownPropertyError)
  }

  var size = UInt32(MemoryLayout<T>.size)
  let raw = UnsafeMutableRawPointer.allocate(byteCount: Int(size), alignment: MemoryLayout<T>.alignment)
  defer { raw.deallocate() }
  memset(raw, 0, Int(size))

  let status = AudioObjectGetPropertyData(objectID, &address, 0, nil, &size, raw)
  guard status == noErr else {
    return (nil, status)
  }
  return (raw.load(as: T.self), noErr)
}

private func readArray<T: BitwiseCopyable>(
  _ objectID: AudioObjectID,
  selector: AudioObjectPropertySelector,
  scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal
) -> (values: [T], status: OSStatus) {
  var address = makeAddress(selector, scope: scope)
  guard AudioObjectHasProperty(objectID, &address) else {
    return ([], kAudioHardwareUnknownPropertyError)
  }

  var size: UInt32 = 0
  let sizeStatus = AudioObjectGetPropertyDataSize(objectID, &address, 0, nil, &size)
  guard sizeStatus == noErr else {
    return ([], sizeStatus)
  }

  let stride = MemoryLayout<T>.size
  let count = Int(size) / stride
  guard count > 0 else {
    return ([], noErr)
  }

  let raw = UnsafeMutableRawPointer.allocate(byteCount: Int(size), alignment: MemoryLayout<T>.alignment)
  defer { raw.deallocate() }

  var actualSize = size
  let status = AudioObjectGetPropertyData(objectID, &address, 0, nil, &actualSize, raw)
  guard status == noErr else {
    return ([], status)
  }

  let actualCount = Int(actualSize) / stride
  let ptr = raw.bindMemory(to: T.self, capacity: actualCount)
  return (Array(UnsafeBufferPointer(start: ptr, count: actualCount)), noErr)
}

private func readCFString(
  _ objectID: AudioObjectID,
  selector: AudioObjectPropertySelector,
  scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal
) -> (value: String?, status: OSStatus) {
  var address = makeAddress(selector, scope: scope)
  guard AudioObjectHasProperty(objectID, &address) else {
    return (nil, kAudioHardwareUnknownPropertyError)
  }

  // CoreAudio returns CFString properties with +1 ownership.
  var unmanaged: Unmanaged<CFString>?
  var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
  let status = withUnsafeMutablePointer(to: &unmanaged) { ptr in
    AudioObjectGetPropertyData(objectID, &address, 0, nil, &size, UnsafeMutableRawPointer(ptr))
  }
  guard status == noErr, let unmanaged else {
    return (nil, status)
  }
  return (unmanaged.takeRetainedValue() as String, noErr)
}

private func readStreamConfiguration(
  _ deviceID: AudioObjectID,
  scope: AudioObjectPropertyScope
) -> (bufferCount: Int, channelCount: UInt32)? {
  var address = makeAddress(kAudioDevicePropertyStreamConfiguration, scope: scope)
  var size: UInt32 = 0
  let sizeStatus = AudioObjectGetPropertyDataSize(deviceID, &address, 0, nil, &size)
  guard sizeStatus == noErr, size >= UInt32(MemoryLayout<AudioBufferList>.size) else {
    return nil
  }

  let raw = UnsafeMutableRawPointer.allocate(byteCount: Int(size), alignment: MemoryLayout<AudioBufferList>.alignment)
  defer { raw.deallocate() }

  let listPtr = raw.bindMemory(to: AudioBufferList.self, capacity: 1)
  var actualSize = size
  let status = AudioObjectGetPropertyData(deviceID, &address, 0, nil, &actualSize, listPtr)
  guard status == noErr else {
    return nil
  }

  let buffers = UnsafeMutableAudioBufferListPointer(listPtr)
  let channels = buffers.reduce(UInt32(0)) { $0 + $1.mNumberChannels }
  return (buffers.count, channels)
}

private func readStreamFormat(_ streamID: AudioObjectID) -> (format: FormatSignature?, status: OSStatus) {
  let result: (value: AudioStreamBasicDescription?, status: OSStatus) = readScalar(
    streamID,
    selector: kAudioStreamPropertyVirtualFormat
  )
  guard result.status == noErr, let asbd = result.value else {
    return (nil, result.status)
  }
  return (FormatSignature(asbd), noErr)
}

private func readSelfProcessObjectID() -> (objectID: AudioObjectID, status: OSStatus) {
  var pid = getpid()
  var processObjectID = unknownObjectID
  var size = UInt32(MemoryLayout<AudioObjectID>.size)
  var address = makeAddress(kAudioHardwarePropertyTranslatePIDToProcessObject)

  let status = AudioObjectGetPropertyData(
    systemObjectID,
    &address,
    UInt32(MemoryLayout<pid_t>.size),
    &pid,
    &size,
    &processObjectID
  )
  return (processObjectID, status)
}

private func isDeviceAlive(_ deviceID: AudioObjectID) -> Bool {
  let result: (value: UInt32?, status: OSStatus) = readScalar(
    deviceID,
    selector: kAudioDevicePropertyDeviceIsAlive
  )
  return result.status == noErr && (result.value ?? 0) != 0
}

// MARK: - Controller

private struct AudioSession {
  var tapID: AudioObjectID = unknownObjectID
  var tapDescription: CATapDescription?
  var tapFormat: FormatSignature?
  var selfProcessObjectID: AudioObjectID = unknownObjectID

  var aggregateDeviceID: AudioObjectID = unknownObjectID
  var aggregateUID: String?
  var ioProcID: AudioDeviceIOProcID?
  var isIORunning = false

  var hasTap: Bool { tapID != unknownObjectID }
  var hasAggregate: Bool { aggregateDeviceID != unknownObjectID || ioProcID != nil }
  var hasAnyResource: Bool { hasTap || hasAggregate }

  mutating func destroyAggregate(logPrefix: String) {
    if aggregateDeviceID != unknownObjectID, let procID = ioProcID {
      let stopStatus = AudioDeviceStop(aggregateDeviceID, procID)
      if stopStatus != noErr {
        logMessage("\(logPrefix): AudioDeviceStop失敗 OSStatus \(formatOSStatus(stopStatus))")
      }

      let destroyProcStatus = AudioDeviceDestroyIOProcID(aggregateDeviceID, procID)
      if destroyProcStatus != noErr {
        logMessage("\(logPrefix): AudioDeviceDestroyIOProcID失敗 OSStatus \(formatOSStatus(destroyProcStatus))")
      }
    }
    ioProcID = nil
    isIORunning = false

    if aggregateDeviceID != unknownObjectID {
      let destroyAggStatus = AudioHardwareDestroyAggregateDevice(aggregateDeviceID)
      if destroyAggStatus != noErr {
        logMessage("\(logPrefix): AudioHardwareDestroyAggregateDevice失敗 OSStatus \(formatOSStatus(destroyAggStatus))")
      }
    }
    aggregateDeviceID = unknownObjectID
    aggregateUID = nil
  }

  mutating func destroyTap(logPrefix: String) {
    if tapID != unknownObjectID {
      let destroyTapStatus = AudioHardwareDestroyProcessTap(tapID)
      if destroyTapStatus != noErr {
        logMessage("\(logPrefix): AudioHardwareDestroyProcessTap失敗 OSStatus \(formatOSStatus(destroyTapStatus))")
      }
    }
    tapID = unknownObjectID
    tapDescription = nil
    tapFormat = nil
    selfProcessObjectID = unknownObjectID
  }

  mutating func destroyAll(logPrefix: String) {
    destroyAggregate(logPrefix: logPrefix)
    destroyTap(logPrefix: logPrefix)
  }

  mutating func clearWithoutDestroy() {
    ioProcID = nil
    isIORunning = false
    aggregateDeviceID = unknownObjectID
    aggregateUID = nil
    tapID = unknownObjectID
    tapDescription = nil
    tapFormat = nil
    selfProcessObjectID = unknownObjectID
  }
}

private struct RegisteredListener {
  let objectID: AudioObjectID
  let address: AudioObjectPropertyAddress
  let block: AudioObjectPropertyListenerBlock
}

private final class HeadphoneGainController {
  private let gainDB: Double
  private let controlQueue = DispatchQueue(label: "com.suzuuuuu09.headphone-gain.control")

  private var session = AudioSession()
  private var activeTargetIsHeadphoneOrUnknown = true
  // Recorded even when starting fails: our own create/destroy calls trigger
  // device notifications, which would otherwise retry in a tight loop.
  private var attemptedSnapshot: OutputSnapshot?

  private var systemListeners: [RegisteredListener] = []
  private var watchedDeviceID: AudioDeviceID = unknownObjectID
  private var deviceListeners: [RegisteredListener] = []
  private var processListeners: [AudioObjectID: [RegisteredListener]] = [:]

  private var pendingWorkItem: DispatchWorkItem?
  private var pendingForceRebuild = false
  private var pendingResetListeners = false
  private var retryWorkItem: DispatchWorkItem?
  private var idleStopWorkItem: DispatchWorkItem?
  private var isShuttingDown = false

  private var signalSources: [DispatchSourceSignal] = []

  fileprivate var rootPowerPort: io_connect_t = 0
  private var powerNotificationPort: IONotificationPortRef?
  private var powerNotifier: io_object_t = 0

  init(gainDB: Double) {
    self.gainDB = gainDB
  }

  func start() {
    installSignalHandlers()
    controlQueue.async { [weak self] in
      guard let self else { return }
      logMessage(String(format: "起動: イヤホン減衰 %.2f dB (線形ゲイン %.6f)", self.gainDB, dbToLinearGain(self.gainDB)))
      self.installPowerNotifications()
      self.installSystemListeners()
      self.refreshDefaultDeviceListeners()
      self.refreshProcessListeners()
      self.reconcile(forceRebuild: false)
    }
  }

  private func installSignalHandlers() {
    for sig in [SIGTERM, SIGINT] {
      signal(sig, SIG_IGN)
      let source = DispatchSource.makeSignalSource(signal: sig, queue: controlQueue)
      source.setEventHandler { [weak self] in
        guard let self else { return }
        logMessage("シグナル \(sig) を受信、停止します")
        self.shutdownAndExit()
      }
      source.resume()
      signalSources.append(source)
    }
  }

  private func shutdownAndExit() {
    guard !isShuttingDown else { return }
    isShuttingDown = true

    pendingWorkItem?.cancel()
    pendingWorkItem = nil
    cancelRetry()
    cancelIdleStop()

    removePowerNotifications()
    removeAllProcessListeners()
    removeDeviceListeners()
    removeSystemListeners()

    if session.hasAnyResource {
      session.destroyAll(logPrefix: "終了時破棄")
      logMessage("停止完了")
    }

    for source in signalSources {
      source.cancel()
    }
    signalSources.removeAll()
    exit(0)
  }

  private func installPowerNotifications() {
    let refcon = Unmanaged.passUnretained(self).toOpaque()
    var notifier: io_object_t = 0
    var port: IONotificationPortRef?

    let rootPort = IORegisterForSystemPower(refcon, &port, powerCallback, &notifier)
    guard rootPort != 0, let port else {
      logMessage("スリープ復帰通知の登録に失敗")
      return
    }

    rootPowerPort = rootPort
    powerNotificationPort = port
    powerNotifier = notifier
    IONotificationPortSetDispatchQueue(port, controlQueue)
  }

  private func removePowerNotifications() {
    if powerNotifier != 0 {
      var notifier = powerNotifier
      IODeregisterForSystemPower(&notifier)
      powerNotifier = 0
    }
    if let port = powerNotificationPort {
      IONotificationPortDestroy(port)
      powerNotificationPort = nil
    }
    if rootPowerPort != 0 {
      IOServiceClose(rootPowerPort)
      rootPowerPort = 0
    }
  }

  fileprivate func handlePowerMessage(messageType: UInt32, messageArgument: UnsafeMutableRawPointer?) {
    switch messageType {
    case ioMessageCanSystemSleep, ioMessageSystemWillSleep:
      IOAllowPowerChange(rootPowerPort, Int(bitPattern: messageArgument))
    case ioMessageSystemHasPoweredOn:
      logMessage("スリープ復帰を検知、aggregate再構築を予約")
      scheduleReconcile(delay: restartDebounceSeconds, forceRebuild: true, resetListeners: false)
    default:
      break
    }
  }

  private func addListener(
    objectID: AudioObjectID,
    address: AudioObjectPropertyAddress,
    requireProperty: Bool = true,
    handler: @escaping () -> Void
  ) -> RegisteredListener? {
    var addr = address
    if requireProperty && !AudioObjectHasProperty(objectID, &addr) {
      return nil
    }

    let block: AudioObjectPropertyListenerBlock = { _, _ in
      handler()
    }
    let status = AudioObjectAddPropertyListenerBlock(objectID, &addr, controlQueue, block)
    guard status == noErr else {
      if status != OSStatus(kAudioHardwareBadObjectError) {
        logMessage("リスナー登録失敗 object=\(objectID) selector=\(addr.mSelector): OSStatus \(formatOSStatus(status))")
      }
      return nil
    }
    return RegisteredListener(objectID: objectID, address: addr, block: block)
  }

  private func removeListener(_ listener: RegisteredListener) {
    var addr = listener.address
    AudioObjectRemovePropertyListenerBlock(listener.objectID, &addr, controlQueue, listener.block)
  }

  private func installSystemListeners() {
    removeSystemListeners()

    let reconcileSelectors: [AudioObjectPropertySelector] = [
      kAudioHardwarePropertyDefaultOutputDevice,
      kAudioHardwarePropertyDevices,
    ]
    for selector in reconcileSelectors {
      if let listener = addListener(
        objectID: systemObjectID,
        address: makeAddress(selector),
        handler: { [weak self] in
          guard let self else { return }
          self.scheduleReconcile(delay: debounceSeconds, forceRebuild: false, resetListeners: false)
        }
      ) {
        systemListeners.append(listener)
      }
    }

    if let processListListener = addListener(
      objectID: systemObjectID,
      address: makeAddress(kAudioHardwarePropertyProcessObjectList),
      handler: { [weak self] in
        guard let self, !self.isShuttingDown else { return }
        self.refreshProcessListeners()
        self.evaluateOutputActivity()
      }
    ) {
      systemListeners.append(processListListener)
    }

    // kAudioHardwarePropertyServiceRestarted is notification-only:
    // AudioObjectHasProperty returns false even though listener registration succeeds.
    if let restartListener = addListener(
      objectID: systemObjectID,
      address: makeAddress(kAudioHardwarePropertyServiceRestarted),
      requireProperty: false,
      handler: { [weak self] in
        guard let self else { return }
        logMessage("coreaudiodの再起動を検知、再初期化を予約")
        self.scheduleReconcile(delay: restartDebounceSeconds, forceRebuild: true, resetListeners: true)
      }
    ) {
      systemListeners.append(restartListener)
    }
  }

  private func removeSystemListeners() {
    for listener in systemListeners {
      removeListener(listener)
    }
    systemListeners.removeAll()
  }

  private func readDefaultOutputDeviceID() -> AudioDeviceID? {
    let result: (value: AudioDeviceID?, status: OSStatus) = readScalar(
      systemObjectID,
      selector: kAudioHardwarePropertyDefaultOutputDevice
    )
    guard result.status == noErr,
      let deviceID = result.value,
      deviceID != unknownObjectID,
      deviceID != session.aggregateDeviceID
    else {
      return nil
    }
    return deviceID
  }

  private func refreshDefaultDeviceListeners() {
    let defaultID = readDefaultOutputDeviceID() ?? unknownObjectID
    if defaultID == watchedDeviceID && !deviceListeners.isEmpty {
      return
    }

    removeDeviceListeners()
    guard defaultID != unknownObjectID else { return }

    let watchedAddresses: [AudioObjectPropertyAddress] = [
      makeAddress(kAudioDevicePropertyDataSource, scope: kAudioObjectPropertyScopeOutput),
      makeAddress(kAudioDevicePropertyNominalSampleRate, scope: kAudioObjectPropertyScopeGlobal),
      makeAddress(kAudioDevicePropertyStreams, scope: kAudioObjectPropertyScopeOutput),
      makeAddress(kAudioDevicePropertyStreamConfiguration, scope: kAudioObjectPropertyScopeOutput),
    ]

    var listeners: [RegisteredListener] = []
    for address in watchedAddresses {
      if let listener = addListener(objectID: defaultID, address: address, handler: { [weak self] in
        guard let self else { return }
        self.scheduleReconcile(delay: debounceSeconds, forceRebuild: false, resetListeners: false)
      }) {
        listeners.append(listener)
      }
    }
    watchedDeviceID = defaultID
    deviceListeners = listeners
  }

  private func removeDeviceListeners() {
    for listener in deviceListeners {
      removeListener(listener)
    }
    deviceListeners.removeAll()
    watchedDeviceID = unknownObjectID
  }

  private func currentSelfProcessObjectID() -> AudioObjectID {
    if session.selfProcessObjectID != unknownObjectID {
      return session.selfProcessObjectID
    }
    let result = readSelfProcessObjectID()
    return result.status == noErr ? result.objectID : unknownObjectID
  }

  private func listOtherProcessObjectIDs() -> [AudioObjectID]? {
    let result: (values: [AudioObjectID], status: OSStatus) = readArray(
      systemObjectID,
      selector: kAudioHardwarePropertyProcessObjectList
    )
    guard result.status == noErr else {
      logMessage("プロセス一覧取得に失敗: OSStatus \(formatOSStatus(result.status))")
      return nil
    }

    let selfID = currentSelfProcessObjectID()
    let myPID = getpid()
    return result.values.filter { objectID in
      if objectID == unknownObjectID || objectID == selfID {
        return false
      }
      let pidResult: (value: pid_t?, status: OSStatus) = readScalar(
        objectID,
        selector: kAudioProcessPropertyPID
      )
      return !(pidResult.status == noErr && pidResult.value == myPID)
    }
  }

  private func refreshProcessListeners() {
    guard let otherIDs = listOtherProcessObjectIDs() else { return }
    let liveIDs = Set(otherIDs)

    for (objectID, listeners) in processListeners where !liveIDs.contains(objectID) {
      for listener in listeners {
        removeListener(listener)
      }
      processListeners.removeValue(forKey: objectID)
    }

    // Listeners on IsRunningOutput register successfully but never fire, so watch
    // the properties that do change when a process starts or stops output.
    let activityAddresses: [AudioObjectPropertyAddress] = [
      makeAddress(kAudioProcessPropertyIsRunning),
      makeAddress(kAudioProcessPropertyDevices, scope: kAudioObjectPropertyScopeOutput),
    ]
    for objectID in liveIDs where processListeners[objectID] == nil {
      var listeners: [RegisteredListener] = []
      for address in activityAddresses {
        if let listener = addListener(objectID: objectID, address: address, handler: { [weak self] in
          guard let self, !self.isShuttingDown else { return }
          self.evaluateOutputActivity()
        }) {
          listeners.append(listener)
        }
      }
      processListeners[objectID] = listeners
    }
  }

  private func removeAllProcessListeners() {
    for listeners in processListeners.values {
      for listener in listeners {
        removeListener(listener)
      }
    }
    processListeners.removeAll()
  }

  private func hasOtherOutputRunning() -> Bool {
    guard let otherIDs = listOtherProcessObjectIDs() else {
      // Avoid mistakenly stopping IO while process state cannot be queried.
      return true
    }

    return otherIDs.contains { objectID in
      let runningResult: (value: UInt32?, status: OSStatus) = readScalar(
        objectID,
        selector: kAudioProcessPropertyIsRunningOutput
      )
      return runningResult.status == noErr && (runningResult.value ?? 0) != 0
    }
  }

  private func cancelIdleStop() {
    idleStopWorkItem?.cancel()
    idleStopWorkItem = nil
  }

  private func evaluateOutputActivity() {
    guard !isShuttingDown, session.aggregateDeviceID != unknownObjectID, let procID = session.ioProcID else {
      cancelIdleStop()
      return
    }

    if hasOtherOutputRunning() {
      cancelIdleStop()
      guard !session.isIORunning else { return }

      let startStatus = AudioDeviceStart(session.aggregateDeviceID, procID)
      guard startStatus == noErr else {
        logMessage("IOProc再開失敗: OSStatus \(formatOSStatus(startStatus))")
        handleSessionFailure(keepTapOnFailure: activeTargetIsHeadphoneOrUnknown)
        return
      }
      session.isIORunning = true
      logMessage("出力検知によりIOProcを開始")
      return
    }

    guard session.isIORunning, idleStopWorkItem == nil else { return }

    let workItem = DispatchWorkItem { [weak self] in
      guard let self, !self.isShuttingDown else { return }
      self.idleStopWorkItem = nil
      guard self.session.isIORunning,
        self.session.aggregateDeviceID != unknownObjectID,
        let procID = self.session.ioProcID,
        !self.hasOtherOutputRunning()
      else {
        return
      }

      let stopStatus = AudioDeviceStop(self.session.aggregateDeviceID, procID)
      if stopStatus != noErr {
        logMessage("休止時のAudioDeviceStop失敗: OSStatus \(formatOSStatus(stopStatus))")
        return
      }
      self.session.isIORunning = false
      logMessage("無音継続のためIOProcを休止 (タップ保持)")
    }
    idleStopWorkItem = workItem
    controlQueue.asyncAfter(deadline: .now() + idleStopSeconds, execute: workItem)
  }

  private func cancelRetry() {
    retryWorkItem?.cancel()
    retryWorkItem = nil
  }

  private func scheduleRetry() {
    guard !isShuttingDown, retryWorkItem == nil else { return }

    let workItem = DispatchWorkItem { [weak self] in
      guard let self, !self.isShuttingDown else { return }
      self.retryWorkItem = nil
      self.attemptedSnapshot = nil
      self.reconcile(forceRebuild: false)
    }
    retryWorkItem = workItem
    controlQueue.asyncAfter(deadline: .now() + retrySeconds, execute: workItem)
  }

  private func handleSessionFailure(keepTapOnFailure: Bool) {
    cancelIdleStop()
    session.destroyAggregate(logPrefix: "失敗時破棄")
    if keepTapOnFailure {
      logMessage("イヤホン側出力の失敗: 安全のためタップを保持し無音のまま再試行します")
    } else {
      logMessage("非イヤホン出力の失敗: タップを破棄して通常経路に戻します")
      session.destroyTap(logPrefix: "非イヤホン失敗時破棄")
    }
    scheduleRetry()
  }

  private func scheduleReconcile(delay: TimeInterval, forceRebuild: Bool, resetListeners: Bool) {
    guard !isShuttingDown else { return }

    pendingForceRebuild = pendingForceRebuild || forceRebuild
    pendingResetListeners = pendingResetListeners || resetListeners
    pendingWorkItem?.cancel()

    let workItem = DispatchWorkItem { [weak self] in
      guard let self, !self.isShuttingDown else { return }
      let shouldForce = self.pendingForceRebuild
      let shouldReset = self.pendingResetListeners
      self.pendingForceRebuild = false
      self.pendingResetListeners = false
      self.pendingWorkItem = nil

      if shouldReset {
        // After coreaudiod restarts, old AudioObjectIDs belong to a dead server
        // and may be reused by unrelated objects, so drop handles without destroying.
        self.cancelIdleStop()
        self.cancelRetry()
        self.session.clearWithoutDestroy()
        self.attemptedSnapshot = nil
        self.processListeners.removeAll()
        self.deviceListeners.removeAll()
        self.watchedDeviceID = unknownObjectID
        self.systemListeners.removeAll()
        self.installSystemListeners()
      }

      self.refreshDefaultDeviceListeners()
      self.refreshProcessListeners()
      self.reconcile(forceRebuild: shouldForce)
    }

    pendingWorkItem = workItem
    controlQueue.asyncAfter(deadline: .now() + delay, execute: workItem)
  }

  private func readDefaultOutputTarget() -> OutputTarget? {
    guard let deviceID = readDefaultOutputDeviceID() else {
      return nil
    }

    let uidResult = readCFString(deviceID, selector: kAudioDevicePropertyDeviceUID)
    guard uidResult.status == noErr, let uid = uidResult.value else {
      return nil
    }
    if let activeUID = session.aggregateUID, uid == activeUID {
      return nil
    }

    let transportResult: (value: UInt32?, status: OSStatus) = readScalar(
      deviceID,
      selector: kAudioDevicePropertyTransportType
    )
    let transportType = transportResult.status == noErr ? transportResult.value : nil

    let dataSource: UInt32?
    if transportType == kAudioDeviceTransportTypeBuiltIn {
      let dataSourceResult: (value: UInt32?, status: OSStatus) = readScalar(
        deviceID,
        selector: kAudioDevicePropertyDataSource,
        scope: kAudioObjectPropertyScopeOutput
      )
      dataSource = dataSourceResult.status == noErr ? dataSourceResult.value : nil
    } else {
      dataSource = nil
    }

    let sampleRateResult: (value: Float64?, status: OSStatus) = readScalar(
      deviceID,
      selector: kAudioDevicePropertyNominalSampleRate
    )
    let sampleRate = (sampleRateResult.status == noErr ? sampleRateResult.value : nil) ?? 0.0
    let outputChannels = readStreamConfiguration(deviceID, scope: kAudioObjectPropertyScopeOutput)?.channelCount ?? 0

    let headphoneSide = isHeadphoneOrUnknown(transportType: transportType, dataSource: dataSource)
    let appliedGainDB = selectGainDB(
      transportType: transportType,
      dataSource: dataSource,
      attenuationDB: gainDB
    )

    let snapshot = OutputSnapshot(
      uid: uid,
      transportType: transportType,
      dataSource: dataSource,
      sampleRate: sampleRate,
      outputChannelCount: outputChannels,
      gainDB: appliedGainDB
    )
    return OutputTarget(
      deviceID: deviceID,
      snapshot: snapshot,
      isHeadphoneOrUnknown: headphoneSide
    )
  }

  private func ensureTap() -> Bool {
    if session.hasTap {
      return true
    }

    let selfProcess = readSelfProcessObjectID()
    guard selfProcess.status == noErr, selfProcess.objectID != unknownObjectID else {
      logMessage("自プロセスのAudioObjectID取得に失敗したためタップを作成しません (フィードバック防止): OSStatus \(formatOSStatus(selfProcess.status))")
      return false
    }

    let tapDescription = CATapDescription(stereoGlobalTapButExcludeProcesses: [selfProcess.objectID])
    tapDescription.name = "headphone-gain"
    tapDescription.uuid = UUID()
    tapDescription.isExclusive = true
    tapDescription.isMixdown = true
    tapDescription.isMono = false
    tapDescription.isPrivate = true
    tapDescription.muteBehavior = .muted

    var tapID = unknownObjectID
    let tapStatus = AudioHardwareCreateProcessTap(tapDescription, &tapID)
    guard tapStatus == noErr, tapID != unknownObjectID else {
      logMessage("AudioHardwareCreateProcessTap失敗: OSStatus \(formatOSStatus(tapStatus))")
      return false
    }

    session.tapID = tapID
    session.tapDescription = tapDescription
    session.selfProcessObjectID = selfProcess.objectID

    let tapFormatResult: (value: AudioStreamBasicDescription?, status: OSStatus) = readScalar(
      tapID,
      selector: kAudioTapPropertyFormat
    )
    guard tapFormatResult.status == noErr,
      let tapASBD = tapFormatResult.value,
      FormatSignature(tapASBD).isFloat32PCM
    else {
      logMessage("タップフォーマットがFloat32 PCMではないか取得失敗のため破棄します: OSStatus \(formatOSStatus(tapFormatResult.status))")
      session.destroyTap(logPrefix: "タップ検証失敗")
      return false
    }

    let tapFormat = FormatSignature(tapASBD)
    session.tapFormat = tapFormat
    logMessage(String(
      format: "常時タップ作成: id=%u sr=%.0fHz ch=%u nonInterleaved=%@",
      tapID,
      tapFormat.sampleRate,
      tapFormat.channelsPerFrame,
      tapFormat.isNonInterleaved ? "true" : "false"
    ))
    return true
  }

  private func reconcile(forceRebuild: Bool) {
    guard !isShuttingDown else { return }

    let target = readDefaultOutputTarget()
    let desiredSnapshot = target?.snapshot

    if !forceRebuild && desiredSnapshot == attemptedSnapshot {
      return
    }

    cancelRetry()
    attemptedSnapshot = desiredSnapshot

    guard let target else {
      if session.hasAggregate {
        cancelIdleStop()
        session.destroyAggregate(logPrefix: "既定出力なし")
      }
      logMessage("既定出力デバイスを取得できないため待機")
      scheduleRetry()
      return
    }

    activeTargetIsHeadphoneOrUnknown = target.isHeadphoneOrUnknown

    if session.hasAggregate {
      cancelIdleStop()
      session.destroyAggregate(logPrefix: "再構築前破棄")
    }

    guard ensureTap() else {
      scheduleRetry()
      return
    }

    guard startAggregate(for: target) else {
      handleSessionFailure(keepTapOnFailure: target.isHeadphoneOrUnknown)
      return
    }

    evaluateOutputActivity()
  }

  private func waitUntilAggregateReady(_ aggregateID: AudioObjectID) -> Bool {
    let deadline = Date().addingTimeInterval(aggregateReadyTimeoutSeconds)
    while Date() < deadline {
      if isShuttingDown {
        return false
      }
      if isDeviceAlive(aggregateID) {
        return true
      }
      Thread.sleep(forTimeInterval: 0.01)
    }
    return false
  }

  private func resolveBufferMapping(
    aggregateID: AudioObjectID,
    tapBufferCount: Int
  ) -> BufferMapping? {
    let inputStreamsResult: (values: [AudioObjectID], status: OSStatus) = readArray(
      aggregateID,
      selector: kAudioDevicePropertyStreams,
      scope: kAudioObjectPropertyScopeInput
    )
    let outputStreamsResult: (values: [AudioObjectID], status: OSStatus) = readArray(
      aggregateID,
      selector: kAudioDevicePropertyStreams,
      scope: kAudioObjectPropertyScopeOutput
    )

    guard inputStreamsResult.status == noErr,
      outputStreamsResult.status == noErr,
      tapBufferCount > 0,
      inputStreamsResult.values.count >= tapBufferCount,
      !outputStreamsResult.values.isEmpty
    else {
      logMessage("aggregateのストリーム構成取得に失敗 (inStatus=\(formatOSStatus(inputStreamsResult.status)), outStatus=\(formatOSStatus(outputStreamsResult.status)))")
      return nil
    }

    let tapFirstStreamIndex = inputStreamsResult.values.count - tapBufferCount
    var inputBufferStart = 0
    var inputBufferSpan = 0
    for (index, streamID) in inputStreamsResult.values.enumerated() {
      let formatResult = readStreamFormat(streamID)
      guard formatResult.status == noErr, let format = formatResult.format else {
        logMessage("aggregate入力ストリーム[\(index)]のフォーマット取得に失敗: OSStatus \(formatOSStatus(formatResult.status))")
        return nil
      }
      if index < tapFirstStreamIndex {
        inputBufferStart += format.bufferCount
      } else {
        guard format.isFloat32PCM else {
          logMessage("タップ入力ストリームがFloat32 PCMではありません (formatID=\(format.formatID), bits=\(format.bitsPerChannel), flags=\(format.formatFlags))")
          return nil
        }
        inputBufferSpan += format.bufferCount
      }
    }

    var outputBufferSpan = 0
    for (index, streamID) in outputStreamsResult.values.enumerated() {
      let formatResult = readStreamFormat(streamID)
      guard formatResult.status == noErr, let format = formatResult.format else {
        logMessage("aggregate出力ストリーム[\(index)]のフォーマット取得に失敗: OSStatus \(formatOSStatus(formatResult.status))")
        return nil
      }
      guard format.isFloat32PCM else {
        logMessage("aggregate出力ストリームがFloat32 PCMではありません (formatID=\(format.formatID), bits=\(format.bitsPerChannel), flags=\(format.formatFlags))")
        return nil
      }
      if index == 0 {
        outputBufferSpan = format.bufferCount
        if !format.isNonInterleaved {
          break
        }
      } else if format.isNonInterleaved && format.channelsPerFrame == 1 {
        outputBufferSpan += 1
      } else {
        break
      }
    }

    guard let totalInputBuffers = readStreamConfiguration(aggregateID, scope: kAudioObjectPropertyScopeInput)?.bufferCount,
      let totalOutputBuffers = readStreamConfiguration(aggregateID, scope: kAudioObjectPropertyScopeOutput)?.bufferCount,
      inputBufferSpan > 0,
      outputBufferSpan > 0,
      inputBufferStart + inputBufferSpan <= totalInputBuffers,
      outputBufferSpan <= totalOutputBuffers
    else {
      logMessage("aggregateのバッファ構成が不正なため開始しません")
      return nil
    }

    return BufferMapping(
      inputBufferStart: inputBufferStart,
      inputBufferSpan: inputBufferSpan,
      outputBufferStart: 0,
      outputBufferSpan: outputBufferSpan
    )
  }

  private func disableHardwareInputStreams(
    aggregateID: AudioObjectID,
    ioProcID: AudioDeviceIOProcID,
    tapStreamCount: Int
  ) {
    let inputStreamsResult: (values: [AudioObjectID], status: OSStatus) = readArray(
      aggregateID,
      selector: kAudioDevicePropertyStreams,
      scope: kAudioObjectPropertyScopeInput
    )
    let inputStreamCount = inputStreamsResult.values.count
    // Only the trailing stream(s) belong to the process tap; disabling earlier
    // hardware input streams prevents powering on a mic or forcing BT HFP mode.
    guard inputStreamsResult.status == noErr, inputStreamCount > tapStreamCount, tapStreamCount > 0 else {
      return
    }

    let numberStreamsOffset = MemoryLayout<AudioHardwareIOProcStreamUsage>.offset(of: \.mNumberStreams)
      ?? MemoryLayout<UnsafeMutableRawPointer>.size
    let streamIsOnOffset = MemoryLayout<AudioHardwareIOProcStreamUsage>.offset(of: \.mStreamIsOn)
      ?? (numberStreamsOffset + MemoryLayout<UInt32>.size)
    let totalSize = streamIsOnOffset + inputStreamCount * MemoryLayout<UInt32>.size
    let raw = UnsafeMutableRawPointer.allocate(
      byteCount: totalSize,
      alignment: MemoryLayout<AudioHardwareIOProcStreamUsage>.alignment
    )
    defer { raw.deallocate() }
    memset(raw, 0, totalSize)

    raw.storeBytes(of: unsafeBitCast(ioProcID, to: UnsafeMutableRawPointer.self), as: UnsafeMutableRawPointer.self)
    raw.storeBytes(of: UInt32(inputStreamCount), toByteOffset: numberStreamsOffset, as: UInt32.self)
    for index in (inputStreamCount - tapStreamCount)..<inputStreamCount {
      raw.storeBytes(
        of: UInt32(1),
        toByteOffset: streamIsOnOffset + index * MemoryLayout<UInt32>.size,
        as: UInt32.self
      )
    }

    var address = makeAddress(kAudioDevicePropertyIOProcStreamUsage, scope: kAudioObjectPropertyScopeInput)
    let status = AudioObjectSetPropertyData(aggregateID, &address, 0, nil, UInt32(totalSize), raw)
    if status != noErr {
      logMessage("ハードウェア入力ストリームの無効化に失敗 (継続): OSStatus \(formatOSStatus(status))")
    }
  }

  private func startAggregate(for target: OutputTarget) -> Bool {
    guard let tapDescription = session.tapDescription,
      let tapFormat = session.tapFormat
    else {
      return false
    }

    let tapDriftCompensation = shouldUseTapDriftCompensation(
      transportType: target.snapshot.transportType,
      tapSampleRate: tapFormat.sampleRate,
      outputSampleRate: target.snapshot.sampleRate
    )

    let aggregateUID = "com.suzuuuuu09.headphone-gain.\(UUID().uuidString)"
    let aggregateDescription: [String: Any] = [
      kAudioAggregateDeviceNameKey: "headphone-gain",
      kAudioAggregateDeviceUIDKey: aggregateUID,
      kAudioAggregateDeviceMainSubDeviceKey: target.snapshot.uid,
      kAudioAggregateDeviceClockDeviceKey: target.snapshot.uid,
      kAudioAggregateDeviceIsPrivateKey: true,
      kAudioAggregateDeviceIsStackedKey: false,
      kAudioAggregateDeviceTapAutoStartKey: false,
      kAudioAggregateDeviceSubDeviceListKey: [
        [
          kAudioSubDeviceUIDKey: target.snapshot.uid,
          kAudioSubDeviceDriftCompensationKey: false,
        ]
      ],
      kAudioAggregateDeviceTapListKey: [
        [
          kAudioSubTapUIDKey: tapDescription.uuid.uuidString,
          kAudioSubTapDriftCompensationKey: tapDriftCompensation,
        ]
      ],
    ]

    var aggregateID = unknownObjectID
    let aggStatus = AudioHardwareCreateAggregateDevice(aggregateDescription as CFDictionary, &aggregateID)
    guard aggStatus == noErr, aggregateID != unknownObjectID else {
      logMessage("AudioHardwareCreateAggregateDevice失敗 (uid=\(target.snapshot.uid)): OSStatus \(formatOSStatus(aggStatus))")
      return false
    }
    session.aggregateDeviceID = aggregateID
    session.aggregateUID = aggregateUID

    guard waitUntilAggregateReady(aggregateID) else {
      logMessage("aggregate deviceの準備がタイムアウトしました (uid=\(target.snapshot.uid))")
      return false
    }

    let tapStreamCount = tapFormat.bufferCount
    guard let mapping = resolveBufferMapping(
      aggregateID: aggregateID,
      tapBufferCount: tapStreamCount
    ) else {
      return false
    }

    let gain = dbToLinearGain(target.snapshot.gainDB)
    var ioProcID: AudioDeviceIOProcID?
    let ioProcStatus = AudioDeviceCreateIOProcIDWithBlock(
      &ioProcID,
      aggregateID,
      nil
    ) { _, inInputData, _, outOutputData, _ in
      processAudioBuffers(
        inputBufferList: inInputData,
        outputBufferList: outOutputData,
        gain: gain,
        mapping: mapping
      )
    }
    guard ioProcStatus == noErr, let ioProcID else {
      logMessage("AudioDeviceCreateIOProcIDWithBlock失敗: OSStatus \(formatOSStatus(ioProcStatus))")
      return false
    }
    session.ioProcID = ioProcID

    disableHardwareInputStreams(
      aggregateID: aggregateID,
      ioProcID: ioProcID,
      tapStreamCount: tapStreamCount
    )

    let mode = target.isHeadphoneOrUnknown ? "イヤホン/判定不能" : "非イヤホン"
    logMessage(String(
      format: "aggregate準備完了: uid=%@ mode=%@ sr=%.0fHz tapSR=%.0fHz drift=%@ inBuf=%d+%d outBuf=%d+%d gain=%.2fdB",
      target.snapshot.uid,
      mode,
      target.snapshot.sampleRate,
      tapFormat.sampleRate,
      tapDriftCompensation ? "on" : "off",
      mapping.inputBufferStart,
      mapping.inputBufferSpan,
      mapping.outputBufferStart,
      mapping.outputBufferSpan,
      target.snapshot.gainDB
    ))
    return true
  }
}

private let powerCallback: IOServiceInterestCallback = { refcon, _, messageType, messageArgument in
  guard let refcon else { return }
  let controller = Unmanaged<HeadphoneGainController>.fromOpaque(refcon).takeUnretainedValue()
  controller.handlePowerMessage(messageType: messageType, messageArgument: messageArgument)
}

// MARK: - Self-test

private func check(_ condition: Bool, _ message: String) -> Bool {
  if !condition {
    fputs("SELF-TEST FAIL: \(message)\n", stderr)
    fflush(stderr)
    return false
  }
  return true
}

private func runBufferTest(
  inputBuffers: [[Float]],
  inputChannels: [UInt32],
  inputByteSizes: [UInt32],
  outputBuffers: [[Float]],
  outputChannels: [UInt32],
  outputByteSizes: [UInt32],
  nilInputIndices: Set<Int> = [],
  gain: Float,
  mapping: BufferMapping
) -> [[Float]] {
  let inList = AudioBufferList.allocate(maximumBuffers: inputBuffers.count)
  let outList = AudioBufferList.allocate(maximumBuffers: outputBuffers.count)
  defer {
    free(inList.unsafeMutablePointer)
    free(outList.unsafeMutablePointer)
  }

  let inStorage = inputBuffers.map { UnsafeMutablePointer<Float>.allocate(capacity: max(1, $0.count)) }
  let outStorage = outputBuffers.map { UnsafeMutablePointer<Float>.allocate(capacity: max(1, $0.count)) }
  defer {
    for ptr in inStorage { ptr.deallocate() }
    for ptr in outStorage { ptr.deallocate() }
  }

  for i in 0..<inputBuffers.count {
    for j in 0..<inputBuffers[i].count {
      inStorage[i][j] = inputBuffers[i][j]
    }
    inList[i] = AudioBuffer(
      mNumberChannels: inputChannels[i],
      mDataByteSize: inputByteSizes[i],
      mData: nilInputIndices.contains(i) ? nil : UnsafeMutableRawPointer(inStorage[i])
    )
  }

  for i in 0..<outputBuffers.count {
    for j in 0..<outputBuffers[i].count {
      outStorage[i][j] = outputBuffers[i][j]
    }
    outList[i] = AudioBuffer(
      mNumberChannels: outputChannels[i],
      mDataByteSize: outputByteSizes[i],
      mData: UnsafeMutableRawPointer(outStorage[i])
    )
  }

  processAudioBuffers(
    inputBufferList: UnsafePointer(inList.unsafeMutablePointer),
    outputBufferList: outList.unsafeMutablePointer,
    gain: gain,
    mapping: mapping
  )

  return (0..<outputBuffers.count).map { i in
    Array(UnsafeBufferPointer(start: outStorage[i], count: outputBuffers[i].count))
  }
}

private func runSelfTest() -> Bool {
  var ok = true

  // Argument parsing
  switch parseArguments(["-12"]) {
  case .success(.run(let db)): ok = check(db == -12.0, "parse -12") && ok
  default: ok = check(false, "parse -12 should succeed") && ok
  }

  switch parseArguments(["0"]) {
  case .success(.run(let db)): ok = check(db == 0.0, "parse 0") && ok
  default: ok = check(false, "parse 0 should succeed") && ok
  }

  switch parseArguments(["-60"]) {
  case .success(.run(let db)): ok = check(db == -60.0, "parse -60") && ok
  default: ok = check(false, "parse -60 should succeed") && ok
  }

  switch parseArguments(["--self-test"]) {
  case .success(.selfTest): break
  default: ok = check(false, "parse --self-test should succeed") && ok
  }

  let invalidArgs: [[String]] = [
    [],
    ["-12", "-6"],
    [""],
    ["abc"],
    ["nan"],
    ["NaN"],
    ["inf"],
    ["-inf"],
    ["-60.1"],
    ["0.1"],
    [" -12 "],
  ]
  for args in invalidArgs {
    if case .failure = parseArguments(args) {
      continue
    }
    ok = check(false, "expected invalid args to fail: \(args)") && ok
  }

  // dB -> linear gain conversion
  ok = check(abs(dbToLinearGain(0.0) - 1.0) < 1e-6, "0 dB == 1.0") && ok
  ok = check(abs(dbToLinearGain(-20.0) - 0.1) < 1e-6, "-20 dB == 0.1") && ok
  ok = check(abs(dbToLinearGain(-60.0) - 0.001) < 1e-6, "-60 dB == 0.001") && ok
  ok = check(abs(dbToLinearGain(-6.0) - 0.5011872) < 1e-5, "-6 dB ~= 0.5011872") && ok

  // Gain selection
  let builtInSpeakerID: UInt32 = 0x6973706B // 'ispk'
  ok = check(selectGainDB(transportType: kAudioDeviceTransportTypeBuiltIn, dataSource: headphoneDataSourceID, attenuationDB: -24.0) == -24.0, "built-in hdpn attenuates") && ok
  ok = check(selectGainDB(transportType: kAudioDeviceTransportTypeBuiltIn, dataSource: builtInSpeakerID, attenuationDB: -24.0) == 0.0, "built-in speaker unity") && ok
  ok = check(selectGainDB(transportType: kAudioDeviceTransportTypeBuiltIn, dataSource: nil, attenuationDB: -24.0) == -24.0, "built-in unknown dataSource fails safe") && ok
  ok = check(selectGainDB(transportType: kAudioDeviceTransportTypeBluetooth, dataSource: nil, attenuationDB: -24.0) == 0.0, "bluetooth unity") && ok
  ok = check(selectGainDB(transportType: kAudioDeviceTransportTypeUSB, dataSource: headphoneDataSourceID, attenuationDB: -24.0) == 0.0, "usb unity") && ok
  ok = check(selectGainDB(transportType: kAudioDeviceTransportTypeHDMI, dataSource: nil, attenuationDB: -24.0) == 0.0, "hdmi unity") && ok
  ok = check(selectGainDB(transportType: nil, dataSource: nil, attenuationDB: -24.0) == -24.0, "unknown transport fails safe") && ok
  ok = check(isHeadphoneOrUnknown(transportType: kAudioDeviceTransportTypeBuiltIn, dataSource: headphoneDataSourceID), "hdpn keeps tap") && ok
  ok = check(isHeadphoneOrUnknown(transportType: nil, dataSource: nil), "unknown transport keeps tap") && ok
  ok = check(!isHeadphoneOrUnknown(transportType: kAudioDeviceTransportTypeBluetooth, dataSource: nil), "bluetooth drops tap on failure") && ok

  // Drift compensation selection
  ok = check(shouldUseTapDriftCompensation(transportType: kAudioDeviceTransportTypeBuiltIn, tapSampleRate: 48000, outputSampleRate: 48000), "built-in same rate drift on") && ok
  ok = check(!shouldUseTapDriftCompensation(transportType: kAudioDeviceTransportTypeBluetooth, tapSampleRate: 48000, outputSampleRate: 48000), "bt same rate drift off") && ok
  ok = check(shouldUseTapDriftCompensation(transportType: kAudioDeviceTransportTypeBluetooth, tapSampleRate: 48000, outputSampleRate: 44100), "bt mismatched rate drift on") && ok
  ok = check(!shouldUseTapDriftCompensation(transportType: nil, tapSampleRate: 48000, outputSampleRate: 48000), "unknown transport same rate drift off") && ok
  ok = check(shouldUseTapDriftCompensation(transportType: nil, tapSampleRate: 48000, outputSampleRate: 44100), "unknown transport mismatched rate drift on") && ok

  // Interleaved stereo with extra preceding hardware input buffer
  let interleavedOut = runBufferTest(
    inputBuffers: [[9, 9], [1.0, -2.0, 0.5, -0.5]],
    inputChannels: [2, 2],
    inputByteSizes: [8, 16],
    outputBuffers: [[99, 99, 99, 99]],
    outputChannels: [2],
    outputByteSizes: [16],
    gain: 0.5,
    mapping: BufferMapping(inputBufferStart: 1, inputBufferSpan: 1, outputBufferStart: 0, outputBufferSpan: 1)
  )
  ok = check(interleavedOut == [[0.5, -1.0, 0.25, -0.25]], "interleaved trailing tap mapping: \(interleavedOut)") && ok

  // Non-interleaved stereo with extra preceding hardware input buffer
  let nonInterleavedOut = runBufferTest(
    inputBuffers: [[9, 9], [1.0, -1.0], [0.5, -0.5]],
    inputChannels: [1, 1, 1],
    inputByteSizes: [8, 8, 8],
    outputBuffers: [[99, 99], [99, 99]],
    outputChannels: [1, 1],
    outputByteSizes: [8, 8],
    gain: 0.25,
    mapping: BufferMapping(inputBufferStart: 1, inputBufferSpan: 2, outputBufferStart: 0, outputBufferSpan: 2)
  )
  ok = check(nonInterleavedOut == [[0.25, -0.25], [0.125, -0.125]], "non-interleaved mapping: \(nonInterleavedOut)") && ok

  // Channel count mismatch (1ch input -> 2ch output)
  let chExpandOut = runBufferTest(
    inputBuffers: [[2.0, 4.0]],
    inputChannels: [1],
    inputByteSizes: [8],
    outputBuffers: [[9, 9, 9, 9]],
    outputChannels: [2],
    outputByteSizes: [16],
    gain: 0.5,
    mapping: BufferMapping(inputBufferStart: 0, inputBufferSpan: 1, outputBufferStart: 0, outputBufferSpan: 1)
  )
  ok = check(chExpandOut == [[1.0, 0.0, 2.0, 0.0]], "channel expand 1->2 zeroes extra ch: \(chExpandOut)") && ok

  // Channel count mismatch (2ch input -> 1ch output averages L/R)
  let chShrinkOut = runBufferTest(
    inputBuffers: [[2.0, 10.0, 4.0, 20.0]],
    inputChannels: [2],
    inputByteSizes: [16],
    outputBuffers: [[9, 9]],
    outputChannels: [1],
    outputByteSizes: [8],
    gain: 0.5,
    mapping: BufferMapping(inputBufferStart: 0, inputBufferSpan: 1, outputBufferStart: 0, outputBufferSpan: 1)
  )
  ok = check(chShrinkOut == [[3.0, 6.0]], "channel shrink 2->1 averages L/R: \(chShrinkOut)") && ok

  // Non-interleaved 2ch -> 1ch averages L/R
  let nonInterleavedMonoOut = runBufferTest(
    inputBuffers: [[2.0, 4.0], [10.0, 20.0]],
    inputChannels: [1, 1],
    inputByteSizes: [8, 8],
    outputBuffers: [[9, 9]],
    outputChannels: [1],
    outputByteSizes: [8],
    gain: 0.5,
    mapping: BufferMapping(inputBufferStart: 0, inputBufferSpan: 2, outputBufferStart: 0, outputBufferSpan: 1)
  )
  ok = check(nonInterleavedMonoOut == [[3.0, 6.0]], "non-interleaved 2->1 averages L/R: \(nonInterleavedMonoOut)") && ok

  // Interleaved 2ch -> 4ch writes first 2ch and zeroes the rest
  let interleavedQuadOut = runBufferTest(
    inputBuffers: [[2.0, 4.0, -2.0, -4.0]],
    inputChannels: [2],
    inputByteSizes: [16],
    outputBuffers: [[9, 9, 9, 9, 9, 9, 9, 9]],
    outputChannels: [4],
    outputByteSizes: [32],
    gain: 0.5,
    mapping: BufferMapping(inputBufferStart: 0, inputBufferSpan: 1, outputBufferStart: 0, outputBufferSpan: 1)
  )
  ok = check(interleavedQuadOut == [[1.0, 2.0, 0.0, 0.0, -1.0, -2.0, 0.0, 0.0]], "interleaved 2->4 writes first 2ch: \(interleavedQuadOut)") && ok

  // Non-interleaved 2ch -> 4ch writes first 2 buffers and zeroes the rest
  let nonInterleavedQuadOut = runBufferTest(
    inputBuffers: [[2.0, -2.0], [4.0, -4.0]],
    inputChannels: [1, 1],
    inputByteSizes: [8, 8],
    outputBuffers: [[9, 9], [9, 9], [9, 9], [9, 9]],
    outputChannels: [1, 1, 1, 1],
    outputByteSizes: [8, 8, 8, 8],
    gain: 0.5,
    mapping: BufferMapping(inputBufferStart: 0, inputBufferSpan: 2, outputBufferStart: 0, outputBufferSpan: 4)
  )
  ok = check(nonInterleavedQuadOut == [[1.0, -1.0], [2.0, -2.0], [0.0, 0.0], [0.0, 0.0]], "non-interleaved 2->4 writes first 2ch: \(nonInterleavedQuadOut)") && ok

  // Interleaved 2ch -> non-interleaved 4ch deinterleaves into first 2 buffers
  let interleavedToNonInterleavedOut = runBufferTest(
    inputBuffers: [[2.0, 4.0, -2.0, -4.0]],
    inputChannels: [2],
    inputByteSizes: [16],
    outputBuffers: [[9, 9], [9, 9], [9, 9], [9, 9]],
    outputChannels: [1, 1, 1, 1],
    outputByteSizes: [8, 8, 8, 8],
    gain: 0.5,
    mapping: BufferMapping(inputBufferStart: 0, inputBufferSpan: 1, outputBufferStart: 0, outputBufferSpan: 4)
  )
  ok = check(interleavedToNonInterleavedOut == [[1.0, -1.0], [2.0, -2.0], [0.0, 0.0], [0.0, 0.0]], "interleaved 2->non-interleaved 4 deinterleaves first 2ch: \(interleavedToNonInterleavedOut)") && ok

  // Byte size mismatch (shorter input, longer output -> trailing output zeroed)
  let sizeShortIn = runBufferTest(
    inputBuffers: [[2.0, 4.0]],
    inputChannels: [2],
    inputByteSizes: [8],
    outputBuffers: [[9, 9, 9, 9]],
    outputChannels: [2],
    outputByteSizes: [16],
    gain: 0.5,
    mapping: BufferMapping(inputBufferStart: 0, inputBufferSpan: 1, outputBufferStart: 0, outputBufferSpan: 1)
  )
  ok = check(sizeShortIn == [[1.0, 2.0, 0.0, 0.0]], "shorter input zeroes tail: \(sizeShortIn)") && ok

  // Byte size mismatch (longer input, shorter output -> no overflow)
  let sizeLongIn = runBufferTest(
    inputBuffers: [[2.0, 4.0, 6.0, 8.0]],
    inputChannels: [2],
    inputByteSizes: [16],
    outputBuffers: [[9, 9]],
    outputChannels: [2],
    outputByteSizes: [8],
    gain: 0.5,
    mapping: BufferMapping(inputBufferStart: 0, inputBufferSpan: 1, outputBufferStart: 0, outputBufferSpan: 1)
  )
  ok = check(sizeLongIn == [[1.0, 2.0]], "longer input clipped to output: \(sizeLongIn)") && ok

  // Nil input buffer zeroes output safely
  let nilInOut = runBufferTest(
    inputBuffers: [[1.0, 2.0]],
    inputChannels: [2],
    inputByteSizes: [8],
    outputBuffers: [[9, 9]],
    outputChannels: [2],
    outputByteSizes: [8],
    nilInputIndices: [0],
    gain: 0.5,
    mapping: BufferMapping(inputBufferStart: 0, inputBufferSpan: 1, outputBufferStart: 0, outputBufferSpan: 1)
  )
  ok = check(nilInOut == [[0.0, 0.0]], "nil input zeroes output: \(nilInOut)") && ok

  // Out-of-range mapping keeps output zeroed
  let oobOut = runBufferTest(
    inputBuffers: [[1.0, 2.0]],
    inputChannels: [2],
    inputByteSizes: [8],
    outputBuffers: [[9, 9]],
    outputChannels: [2],
    outputByteSizes: [8],
    gain: 0.5,
    mapping: BufferMapping(inputBufferStart: 5, inputBufferSpan: 1, outputBufferStart: 0, outputBufferSpan: 1)
  )
  ok = check(oobOut == [[0.0, 0.0]], "out-of-range mapping zeroes output: \(oobOut)") && ok

  return ok
}

// MARK: - Entrypoint

let cliArgs = Array(CommandLine.arguments.dropFirst())
switch parseArguments(cliArgs) {
case .failure(let error):
  fputs("headphone-gain: \(error)\n", stderr)
  fflush(stderr)
  exit(1)
case .success(.selfTest):
  exit(runSelfTest() ? 0 : 1)
case .success(.run(let gainDB)):
  let controller = HeadphoneGainController(gainDB: gainDB)
  controller.start()
  dispatchMain()
}
