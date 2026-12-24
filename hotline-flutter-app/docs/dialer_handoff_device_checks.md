# Phone dialer handoff — device checks

Automated tests mock the dialer and the app lifecycle. These checks still need a physical phone.

## Android

1. Install a debug build. Do not grant `CALL_PHONE`. The manifest must not request it.
2. From a candidate, the queue, a callback, and call history, tap Call.
3. Confirm the system dialer opens with `ACTION_DIAL` and the number filled in. Hotline must not place the call by itself.
4. Confirm the call in the phone app, then return to Hotline. The “Update call outcome” screen should appear once.
5. Leave the dialer without placing a call and return. Choose “Didn't Place Call”. No new call-history row should appear.
6. Return while a call may still be active and choose “Still on Call / Update Later”. The “Call update pending” card should stay, and no attempt should be logged yet.
7. Background and resume Hotline several times. The review screen should not open again for the same handoff.
8. Force-stop Hotline while the phone app is open, relaunch it, and confirm the pending card offers to continue the review.
9. Turn on airplane mode for data, leave the mobile network able to call if the device allows it, and open the dialer from a saved candidate. Hotline should not block the handoff for lack of internet.
10. Use a device with no dialer app, or confirm the failure message if the dialer cannot open. A failed launch must not create a call attempt.

## iOS

1. Install a debug build on a device that has the Phone app.
2. Tap Call and confirm iOS opens the Phone app with the number filled in, and asks before calling.
3. Repeat the return, “Didn't Place Call”, “Still on Call / Update Later”, repeated resume, and relaunch checks from the Android list.
4. Confirm Hotline never shows mute, speaker, hold, transfer, end-call, a talk-time counter, a recording indicator, or a company caller-ID choice for this handoff.
