# Appointment management design and acceptance tests

## Figma-ready wireframe specification
Use existing Pawsage theme and Material components. Vet: top app bar / Availability heading / Add 30-minute slot button / slot list with remove icons / Appointment cards showing reason, status, time and role-appropriate actions. Owner: app bar / Appointment cards / status, time, reschedule and cancel. Both: loading indicator, retry and empty state. Date/time picker for slot creation; available-slot dialog for accept/reschedule; confirmation dialog for decline/cancel/complete. Create these frames in the team's Figma project and connect buttons to dialogs; this file is a specification, not an actual Figma design.

## Class diagram (Mermaid)
```mermaid
classDiagram
AppointmentManagementScreen --> AppointmentRepository : Riverpod providers
AppointmentRepository --> SupabaseClient
SupabaseClient --> consultation_requests
SupabaseClient --> vet_availability_slots
class AppointmentRepository {
 +getRequests(userId, isVet)
 +getSlots(vetId, includeBooked)
 +setAvailability(startsAt, add)
 +updateRequest(requestId, status, appointmentAt)
}
```
## Sequence diagram
```mermaid
sequenceDiagram
actor Vet
participant UI as Flutter screen
participant Repo as Repository
participant DB as Supabase
Vet->>UI: Accept request
UI->>Repo: getSlots(vetId)
Repo->>DB: appointment_open_slots
DB-->>UI: Available times
Vet->>UI: Select time
UI->>Repo: updateRequest(id, accepted, time)
Repo->>DB: appointment_change
DB->>DB: Check caller, transition, slot and uniqueness
DB-->>Repo: Success or error
Repo-->>UI: Refresh status
```
## Extended manual acceptance tests (not executed)
| ID | Action | Expected |
|---|---|---|
| A01 | Approved vet adds future half-hour slot | Slot listed |
| A02 | Add past or off-grid slot | Rejected |
| A03 | Owner attempts slot creation via RPC | Rejected |
| A04 | Vet removes free slot | Removed |
| A05 | Vet removes booked slot | Rejected |
| A06 | Owner requests via Husnain's screen, vet accepts free slot | Accepted with time |
| A07 | Vet declines pending request | Declined |
| A08 | Owner refreshes after acceptance | Accepted and correct local time |
| A09 | Owner cancels pending/accepted | Cancelled, slot released |
| A10 | Owner reschedules future accepted request | New slot booked, old slot released |
| A11 | Vet reschedules accepted request | New time shown |
| A12 | Two users race for same slot | Only one accepted |
| A13 | Unrelated account attempts read/change | No rows or rejected |
| A14 | Attempt to reopen terminal request | Rejected |
| A15 | Network failure | Error shown, retry available |
| A16 | Existing Abrar history/upcoming after changes | Correct grouping |
| A17 | Unapproved vet attempts mutation | Rejected |
| A18 | Owner attempts accepting pending request directly | Rejected |
| A19 | Sign out and switch roles | Only current user's requests shown |
| A20 | Vet marks accepted completed | Completed status preserved |
