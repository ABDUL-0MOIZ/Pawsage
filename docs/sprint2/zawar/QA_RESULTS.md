# Sprint 1 and Sprint 2 QA evidence and retest handoff

Physical device: TECNO CL6 (Android 16, wireless ADB). Previous session: 30 December 2026. The previous APK was built from the temporary local QA integration, **not this GitHub commit**.

| Test | Expected output | Actual observed output | Status (previous build) |
|---|---|---|---|
| Wireless device connection | Flutter/ADB detects physical Android | TECNO CL6 listed | PASS |
| Android APK build | Debug APK generated | APK generated after AGP and NDK troubleshooting | PASS |
| APK installation | Install succeeds | ADB returned Success after prior app signature conflict was resolved | PASS |
| Application launch/login | Pawsage opens and owner can sign in | User reported successful login; owner screens displayed | PASS for reported login/launch |
| Add pet form | Form accessible | Bunny, Dog, Mix entered | PASS for form access only |
| Save pet | Database inserts the owner pet | Generic error; log reported PostgreSQL 23502 for missing required pets.age | FAIL |
| Health history | Open a saved pet and view/insert history | No saved pet available for test | BLOCKED |
| Sprint 2 appointment management | Reach owner/vet module and exercise state changes | No entry point visible in old build; not exercised | BLOCKED |
| Owner privacy | Other accounts cannot view or alter private pet/record/photo data | Not exercised | NOT RUN |
| Integrated Flutter/SQL tests | Compile and execute successfully | No runtime available remotely | NOT RUN |

Previous screenshot/log evidence remains in the conversation. Do not treat this table as evidence that the new branch has passed. Do not publish personal screenshots or access tokens in the public repository.

## Retest checklist (Sprint 2 first, then Sprint 1)
- Build/analyze current integrated revision and record exact commit SHA, Flutter/device versions and result.
- Approved vet: create/remove a valid slot; reject invalid or booked-slot changes.
- Owner: request consultation, view status; vet accepts using an available slot.
- Owner/vet: reschedule and cancel; verify database status, slot availability, invalid role/action denial, and concurrent booking protection.
- Add a real test pet with name, species, breed, age and weight; reopen and verify persistence.
- View records/newest-first timeline; add a visit/treatment/dose; confirm detail and source; verify vaccination entries where supported.
- Test a second owner and signed-out account; confirm row-level access denials and private photo access. Run SQL tests against disposable data only.
- Append actual outputs, PASS/FAIL/BLOCKED and screenshots after testing. Moeez handles deployment and final merge; Sprint 3 remains locked.
