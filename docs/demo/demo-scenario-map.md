# Harmony Agent — Demo Scenario Map

**Agent:** Melody (API name: Harmony) | **Org:** hrDemo | **Demo target:** June 2, 2026

---

## Happy Path 1 — Standard Room Booking (PRIMARY)

**Flow:**
1. Guest opens chat
2. Agent: "Welcome to Hard Rock! I'm Melody..." + property carousel (CLT)
3. Guest selects: Hollywood
4. Agent: "Great choice! When would you like to check in and check out?"
5. Guest: "June 5 to June 8"
6. Agent: "How many guests?"
7. Guest: "2 adults"
8. Agent: "Here are your room options:" + room carousel (CLT)
9. Guest selects: Deluxe King — $299/night
10. Agent: **Your Hard Rock Booking Summary** (markdown)
11. Guest clicks: [Book This Room] → IBE URL opens in new tab

**Visualizations:** Hotel carousel CLT → Room carousel CLT → Markdown summary with chips
**Customer requirements:** Property browse, availability display, booking handoff
**Demo test email:** n/a (standard rates)

---

## Happy Path 2 — Unity Member Booking (SECONDARY)

**Flow:**
1. Same as HP1 through occupancy step (OR guest says "I'm a Unity member" at any point)
2. Agent: "Enter the email address for your Unity account"
3. Guest: `diamond@example.com`
4. Agent: "Welcome back, Diamond member! 120,000 points..."
5. Agent: "Here are your room options:" + room carousel with COMP badge (CLT)
6. Guest selects: comp-eligible room
7. Agent: **Booking Summary** showing COMP rate
8. Guest clicks: [Book This Room]

**Visualizations:** Room carousel with comp badge + member rate pricing
**Customer requirements:** Unity loyalty surface, member pricing, comp room eligibility
**Demo test emails:**
- `diamond@example.com` → Diamond tier, 120k pts, comp-eligible
- `platinum@example.com` → Platinum tier, 55k pts
- `gold@example.com` → Gold tier, 10k pts

---

## Happy Path 3 — Reservation Management (TERTIARY)

**Flow:**
1. Guest: "I need to check my reservation"
2. Agent: "What's your confirmation number?"
3. Guest: "HR-12345"
4. Agent: [canned summary — Hollywood, June 5–8, Deluxe King, Confirmed]
5. Agent presents chips: [See Details] · [Modify] · [Cancel]

**Visualizations:** Text only (no CLT)
**Customer requirements:** Self-service reservation lookup

---

## Happy Path 4 — Escalation

**Flow:**
1. Guest: "I want to speak to someone"
2. Agent: "Of course — let me connect you with a Hard Rock team member right now."
3. `@utils.escalate` fires → routes to live agent queue

**Visualizations:** None
**Customer requirements:** Human escalation path

---

## Edge Cases (Must Work for Demo)

| Scenario | Behavior | Subagent |
|---|---|---|
| Ottawa + any children | Hard block — Ontario gaming law message, offer alternate properties | OttawaBlocked |
| Bristol booking | Soft warn — under-21 casino floor restriction, booking continues | BookingOrchestrator |
| 5+ guests requested | Hard block — re-prompt (max 4 per room) | BookingOrchestrator |
| Unity email not found | Soft — offer BAR rates or retry different email | UnityMemberBooking |
| Guest says "speak to a human" mid-booking | Escalation fires, session context preserved | Escalation |

---

## Visualization Inventory

| Surface | Component | CLT Type | Status |
|---|---|---|---|
| Property selection | `hotelCarouselOutput` → `hotelCarouselWrapper` → `hotelCardCarousel` | `c__hotelCarousel` | Deployed |
| Room browse | `roomCarouselOutput` → `roomCarouselWrapper` → `roomCardCarousel` | `c__roomCarousel` | Deployed |
| Booking summary | Markdown in agent turn | none | In agent instructions |
| IBE handoff chip | `[Book This Room](ibeUrl)` markdown link | none | In agent instructions |
| Unity tier display | Text in agent turn | none | In agent instructions |
| Reservation details | Text + chips | none | In agent instructions |

---

## Pre-Demo Verification Checklist

- [ ] 7 `HR_Property__c` records with `HR_SHR_Hotel_ID__c` populated
- [ ] 3 active `HR_Room__c` rooms per property (21 total)
- [ ] Hollywood IBE Base URL set on property record
- [ ] Ottawa `HR_Allows_Children__c = false`
- [ ] Harmony agent v79 active in hrDemo
- [ ] Melody Web Chat Embedded Messaging deployment re-published
- [ ] Hotel carousel renders after "I want to book a room"
- [ ] Room carousel renders after property + dates + occupancy
- [ ] `diamond@example.com` returns Diamond tier in Unity lookup
- [ ] IBE URL contains `propertyCode`, `hotelId`, `checkIn`, `checkOut` params

---

## Remaining Open Issues (as of 2026-05-29)

| Issue | Status | Next Action |
|---|---|---|
| Hotel/room carousel not rendering in Embedded Messaging | Under investigation | Deploy `lightningTypes/hotelCarousel` + `lightningTypes/roomCarousel` bundles separately; hard-refresh |
| `lightningTypes/hotelCarousel` + `roomCarousel` bundles not explicitly deployed to org | Likely root cause of carousel blank | `sf project deploy start --source-dir force-app/main/default/lightningTypes/hotelCarousel --source-dir force-app/main/default/lightningTypes/roomCarousel --target-org hrDemo` |
| Melody Web Chat Embedded Messaging deployment re-publish | Manual step pending | Setup → Embedded Service Deployments → Melody Web Chat → Edit → Save |
| Smoke test script queries using display names not slugs | Script bug (data is correct) | Update `scripts/smoke-test-june2.sh` Check 2 and Check 3 queries to use canonical slug format |
