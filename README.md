# Kitchen Assistant — Phase 1
A standalone kitchen dashboard for jailbroken iPad 2, iOS 9.0+, ARMv7. Native Objective-C/UIKit, source-linked Legacy iOS Kit Core, no web view, account, server or Smart Assistant dependency.

## Dashboard
Tap Edit to add/remove modules, move them earlier/later, or drag each tile's Resize handle to snap between one/two columns and one/two heights. Done locks the layout. Modules are retained even when their tile is removed. The dashboard scrolls in portrait or landscape and saves locally. The dock opens any module even if it is not on the dashboard.

- Timers: multiple named countdowns, pause/resume/cancel, wall-clock deadlines, local notification alerts. Enable notifications; mute/Do Not Disturb can suppress sound. Not a safety-critical alarm.
- Recipes: create, view, edit and delete local recipes; separate steps with |. No network recipe service yet.
- Music: choose locally available tracks using the system media picker; system playback, pause, next. No Spotify/streaming integration.
- Shopping: local checklist, add, toggle, delete.
- Converter: g/oz, ml/UK fl oz, Celsius/Fahrenheit; no mass-to-volume assumptions.
- Clock: local time.

Future optional Smart Assistant adapter: discovery, capability negotiation and authenticated requests will be separate from core; no assistant networking or voice implementation in this phase. No device-wide kiosk restrictions.

## Build
The necessary kit source and scripts are vendored at the exact commit in vendor/Legacy-iOS-Kit/UPSTREAM_COMMIT; update deliberately from the shared kit, not during CI. Use Theos with iPhoneOS9.3.sdk, legacy ARMv7 clang and ldid. Run make package FINALPACKAGE=1 THEOS_PACKAGE_FORMAT=deb THEOS_PACKAGE_COMPRESSION=gzip. CI on self-hosted Mac (native model tests) and Cerberus Linux (ARMv7 package and verification) uses the pinned kit scripts. No cross-repo checkout token is needed. Artifacts expire after seven days. Successful main builds publish the verified test package to Zebra using ZEBRA_REPO_TOKEN (write access to Zebra-Repo). PR builds never publish. The package is a development preview and still requires real-device testing. 
