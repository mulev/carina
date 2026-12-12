/// The names the device and the host exchange a capture over.
///
/// Both halves of the handshake read them from here, so a rename cannot leave
/// one side calling an extension the other never registered.
library;

/// The extension the host polls for a screen that is ready.
const String shotPollExtension = 'ext.carina.shots.poll';

/// The extension the host answers a finished photograph on.
const String shotDoneExtension = 'ext.carina.shots.done';

/// What the device is doing: [shotIdleState], [shotCaptureState] or
/// [shotFinishedState].
const String shotStateKey = 'state';

/// The output locale code of the screen waiting to be photographed.
const String shotLocaleKey = 'locale';

/// The shot id of the screen waiting to be photographed.
const String shotIdKey = 'shot';

/// The profile key the capture was built for.
const String shotDeviceKey = 'device';

/// What went wrong on the host, absent when the photograph succeeded.
const String shotErrorKey = 'error';

/// Whether the device accepted the host's answer.
const String shotOkKey = 'ok';

/// Nothing is waiting; poll again.
const String shotIdleState = 'idle';

/// A screen is held still; photograph it, then answer.
const String shotCaptureState = 'capture';

/// The run is over; stop polling.
const String shotFinishedState = 'finished';
