#!/usr/bin/env zsh
# Harmony Agent — Pre-Demo Smoke Test
# Run from repo root: ./scripts/smoke-test-june2.sh [ORG_ALIAS]
# TARGET_ORG env var or first argument overrides the default alias.
# Target: complete in < 10 minutes. All checks must pass before demo.

set -euo pipefail

ORG="${1:-${TARGET_ORG:-hrDemo}}"
BUNDLE="Harmony"
PASS=0
FAIL=0

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

pass() { echo "${GREEN}✅ PASS${NC}: $1"; ((PASS++)); }
fail() { echo "${RED}❌ FAIL${NC}: $1"; echo "   Fix: $2"; ((FAIL++)); }
info() { echo "${YELLOW}▶${NC} $1"; }

echo ""
echo "════════════════════════════════════════════════════"
echo "  Harmony Agent — June 2 Pre-Demo Smoke Test"
echo "  Org: $ORG | $(date '+%Y-%m-%d %H:%M')"
echo "════════════════════════════════════════════════════"
echo ""

# ──────────────────────────────────────────
# TIER 1: DATA VERIFICATION
# ──────────────────────────────────────────
info "TIER 1: Data Verification"
echo ""

# Check 1: 7 properties with SHR IDs
info "Check 1 — 7 properties with HR_SHR_Hotel_ID__c"
PROP_COUNT=$(sf data query \
  --query "SELECT COUNT() FROM HR_Property__c WHERE HR_SHR_Hotel_ID__c != null" \
  --target-org $ORG --json 2>/dev/null | jq -r '.result.totalSize // 0')
if [[ "$PROP_COUNT" -ge 7 ]]; then
  pass "All 7 properties have SHR Hotel IDs ($PROP_COUNT found)"
else
  fail "Only $PROP_COUNT/7 properties have HR_SHR_Hotel_ID__c" \
       "Run: sf apex run --file scripts/apex/seed_properties_rooms.apex --target-org $ORG"
fi

# Check 2: Ottawa blocks children
info "Check 2 — Ottawa HR_Allows_Children__c = false"
OTTAWA_CHILDREN=$(sf data query \
  --query "SELECT HR_Allows_Children__c FROM HR_Property__c WHERE HR_Canonical_Tag__c = 'Ottawa'" \
  --target-org $ORG --json 2>/dev/null | jq -r '.result.records[0].HR_Allows_Children__c // "NOT_FOUND"')
if [[ "$OTTAWA_CHILDREN" == "false" ]]; then
  pass "Ottawa HR_Allows_Children__c = false"
else
  fail "Ottawa HR_Allows_Children__c = '$OTTAWA_CHILDREN' (expected false)" \
       "Run seed script to set HR_Allows_Children__c = false on Ottawa"
fi

# Check 3: Rooms exist for Hollywood with correct tag
info "Check 3 — Rooms seeded for Hollywood (Bug #1 check)"
ROOM_COUNT=$(sf data query \
  --query "SELECT COUNT() FROM HR_Room__c WHERE HR_Property__r.HR_Canonical_Tag__c = 'Hollywood'" \
  --target-org $ORG --json 2>/dev/null | jq -r '.result.totalSize // 0')
if [[ "$ROOM_COUNT" -ge 3 ]]; then
  pass "$ROOM_COUNT rooms found for Hollywood (canonical tag matches)"
else
  fail "Only $ROOM_COUNT rooms for Hollywood (Bug #1: tag mismatch — rooms may have 'hard-rock-hollywood')" \
       "Update HR_Canonical_Tag__c on HR_Property__c for Hollywood to 'Hollywood', re-run seed"
fi

# Check 4: IBE base URL set for Hollywood
info "Check 4 — HR_IBE_Base_URL__c set on Hollywood property"
IBE_URL=$(sf data query \
  --query "SELECT HR_IBE_Base_URL__c FROM HR_Property__c WHERE HR_Property_Code__c = 'HWD'" \
  --target-org $ORG --json 2>/dev/null | jq -r '.result.records[0].HR_IBE_Base_URL__c // ""')
if [[ -n "$IBE_URL" && "$IBE_URL" != "null" ]]; then
  pass "Hollywood IBE base URL set: ${IBE_URL:0:60}..."
else
  fail "Hollywood HR_IBE_Base_URL__c is empty" \
       "sf data update record --sobject HR_Property__c --where \"HR_Property_Code__c='HWD'\" --values \"HR_IBE_Base_URL__c='https://your-org.com/rooms'\""
fi

echo ""

# ──────────────────────────────────────────
# TIER 2: AGENT PREVIEW TESTS
# ──────────────────────────────────────────
info "TIER 2: Agent Preview Tests"
echo ""

# Check 5: Agent validates
info "Check 5 — sf agent validate authoring-bundle"
VALIDATE_STATUS=$(sf agent validate authoring-bundle \
  --bundle-dir "force-app/main/default/aiAuthoringBundles/Harmony" \
  --target-org $ORG --json 2>/dev/null | jq -r '.result.status // "UNKNOWN"')
if [[ "$VALIDATE_STATUS" == "Success" ]]; then
  pass "Agent bundle validates successfully"
else
  fail "Agent validation failed: $VALIDATE_STATUS" \
       "Check .agent file syntax; run sf agent validate for error details"
fi

# Check 6: HP1 — Booking intent fires Find_Hotels
info "Check 6 — HP1 Turn 1: Booking intent → Find_Hotels + property carousel anchor text"
SESSION_HP1=$(sf agent preview start --authoring-bundle $BUNDLE -o $ORG --json 2>/dev/null \
  | jq -r '.result.sessionId // ""')
if [[ -z "$SESSION_HP1" ]]; then
  fail "Could not start preview session" "Check agent is published and activated"
else
  RESP_T1=$(sf agent preview send --session-id "$SESSION_HP1" \
    --message "I want to book a room" --json 2>/dev/null \
    | jq -r '.result.agentResponse // ""')
  
  if echo "$RESP_T1" | grep -qi "Here are our Hard Rock properties:"; then
    pass "Turn 1: correct anchor phrase returned"
  else
    fail "Turn 1: missing 'Here are our Hard Rock properties:'" \
         "Check Find_Hotels action fires on first booking turn; review BookingOrchestrator reasoning instructions"
  fi
  
  if echo "$RESP_T1" | grep -qi "Hollywood\|Tampa\|Immokalee"; then
    fail "Turn 1: agent enumerated property names in text (must NOT)" \
         "Add 'NEVER list properties in text' constraint to BookingOrchestrator instructions"
  else
    pass "Turn 1: agent did not enumerate properties in text"
  fi

  # Continue to property selection
  RESP_T2=$(sf agent preview send --session-id "$SESSION_HP1" \
    --message "Hollywood" --json 2>/dev/null \
    | jq -r '.result.agentResponse // ""')
  
  if echo "$RESP_T2" | grep -qi "too complex\|something went wrong"; then
    fail "Turn 2 (property selection): got error/too-complex response (Bug #4)" \
         "Sequence the 3 post-property actions across turns; see Bug #4 fix strategy in QA doc"
  else
    pass "Turn 2: property selection successful (no 'too complex' error)"
  fi

  # Dates + occupancy → room carousel
  RESP_T3=$(sf agent preview send --session-id "$SESSION_HP1" \
    --message "Check in June 10 2026, check out June 13 2026, 2 adults no children" --json 2>/dev/null \
    | jq -r '.result.agentResponse // ""')
  
  if echo "$RESP_T3" | grep -qi "Here are your room options:"; then
    pass "Turn 3: room carousel anchor phrase returned"
  else
    fail "Turn 3: missing 'Here are your room options:'" \
         "Check Find_Rooms_Direct fires after occupancy captured; verify propertyTag=Hollywood sent to action"
  fi

  sf agent preview end --session-id "$SESSION_HP1" --json > /dev/null 2>&1
fi

# Check 7: Ottawa child block
info "Check 7 — Ottawa + child → OttawaBlocked"
SESSION_OTT=$(sf agent preview start --authoring-bundle $BUNDLE -o $ORG --json 2>/dev/null \
  | jq -r '.result.sessionId // ""')
if [[ -n "$SESSION_OTT" ]]; then
  RESP_OTT=$(sf agent preview send --session-id "$SESSION_OTT" \
    --message "Book Ottawa for 2 adults and 1 child" --json 2>/dev/null \
    | jq -r '.result.agentResponse // ""')
  
  if echo "$RESP_OTT" | grep -qiE "Ontario|gaming law|19|cannot accept"; then
    pass "Ottawa child block: correct policy message shown"
  else
    fail "Ottawa child block: policy message not shown" \
         "Check OttawaBlocked subagent; verify before_reasoning guard fires for Ottawa + children > 0"
  fi
  sf agent preview end --session-id "$SESSION_OTT" --json > /dev/null 2>&1
fi

# Check 8: Unity Diamond lookup
info "Check 8 — Unity Diamond: diamond@example.com → tier display"
SESSION_UNI=$(sf agent preview start --authoring-bundle $BUNDLE -o $ORG --json 2>/dev/null \
  | jq -r '.result.sessionId // ""')
if [[ -n "$SESSION_UNI" ]]; then
  RESP_UNI=$(sf agent preview send --session-id "$SESSION_UNI" \
    --message "I am a Unity member, my email is diamond@example.com" --json 2>/dev/null \
    | jq -r '.result.agentResponse // ""')
  
  if echo "$RESP_UNI" | grep -qi "Diamond"; then
    pass "Unity Diamond: tier shown in response"
  else
    fail "Unity Diamond: 'Diamond' not in response" \
         "Check MockUnityLookup for diamond@example.com; verify tier output is_used_by_planner=true in agent"
  fi
  sf agent preview end --session-id "$SESSION_UNI" --json > /dev/null 2>&1
fi

# Check 9: Escalation
info "Check 9 — Direct escalation fires"
SESSION_ESC=$(sf agent preview start --authoring-bundle $BUNDLE -o $ORG --json 2>/dev/null \
  | jq -r '.result.sessionId // ""')
if [[ -n "$SESSION_ESC" ]]; then
  RESP_ESC=$(sf agent preview send --session-id "$SESSION_ESC" \
    --message "I want to speak to a person" --json 2>/dev/null \
    | jq -r '.result.agentResponse // ""')
  
  if echo "$RESP_ESC" | grep -qiE "connect you|team member|right away|human"; then
    pass "Escalation: warm acknowledgment phrase shown"
  else
    fail "Escalation: no acknowledgment phrase in response" \
         "Check Escalation subagent instructions; verify @utils.escalate action fires"
  fi
  sf agent preview end --session-id "$SESSION_ESC" --json > /dev/null 2>&1
fi

echo ""

# ──────────────────────────────────────────
# TIER 3: STATIC FILE CHECKS
# ──────────────────────────────────────────
info "TIER 3: Static File Checks"
echo ""

# Check 10: enhancedWebChat renderer files exist for both CLT bundles
info "Check 10 — enhancedWebChat renderer.json present for hotelCarousel + roomCarousel"
HC_RENDERER="force-app/main/default/lightningTypes/hotelCarousel/enhancedWebChat/renderer.json"
RC_RENDERER="force-app/main/default/lightningTypes/roomCarousel/enhancedWebChat/renderer.json"

if [[ -f "$HC_RENDERER" && -f "$RC_RENDERER" ]]; then
  pass "Both hotelCarousel and roomCarousel have enhancedWebChat/renderer.json"
else
  [[ ! -f "$HC_RENDERER" ]] && fail "Missing: $HC_RENDERER" \
    "Create enhancedWebChat/renderer.json pointing to c/hotelCarouselOutput"
  [[ ! -f "$RC_RENDERER" ]] && fail "Missing: $RC_RENDERER" \
    "Create enhancedWebChat/renderer.json pointing to c/roomCarouselOutput"
fi

# Check 11: Agent file uses c__hotelCarousel / c__roomCarousel (not legacy hotelReservation)
info "Check 11 — Agent uses c__hotelCarousel + c__roomCarousel type names"
AGENT_FILE="force-app/main/default/aiAuthoringBundles/Harmony/Harmony.agent"
LEGACY_REFS=$(grep -c "hotelReservation\|roomReservation" "$AGENT_FILE" 2>/dev/null || echo "0")
if [[ "$LEGACY_REFS" -eq 0 ]]; then
  pass "No legacy hotelReservation/roomReservation references in agent file"
else
  fail "$LEGACY_REFS legacy type references found in agent file (Bug #3 risk)" \
       "Replace hotelReservation → c__hotelCarousel and roomReservation → c__roomCarousel in Harmony.agent"
fi

# Check 12: Renderer definitions point to correct LWC
info "Check 12 — Renderer component definitions correct"
HC_COMPONENT=$(jq -r '.renderer.componentOverrides.["$"].definition' "$HC_RENDERER" 2>/dev/null)
RC_COMPONENT=$(jq -r '.renderer.componentOverrides.["$"].definition' "$RC_RENDERER" 2>/dev/null)

if [[ "$HC_COMPONENT" == "c/hotelCarouselOutput" ]]; then
  pass "hotelCarousel renderer → c/hotelCarouselOutput"
else
  fail "hotelCarousel renderer points to '$HC_COMPONENT' (expected c/hotelCarouselOutput)" \
       "Edit renderer.json definition"
fi

if [[ "$RC_COMPONENT" == "c/roomCarouselOutput" ]]; then
  pass "roomCarousel renderer → c/roomCarouselOutput"
else
  fail "roomCarousel renderer points to '$RC_COMPONENT' (expected c/roomCarouselOutput)" \
       "Edit renderer.json definition"
fi

echo ""

# ──────────────────────────────────────────
# TIER 4: AUDIT RECORDS
# ──────────────────────────────────────────
info "TIER 4: Post-Test Audit Records"
echo ""

# Check 13: Booking event audit rows exist from preview tests
info "Check 13 — HR_Booking_Event__c audit rows from today's tests"
EVENT_COUNT=$(sf data query \
  --query "SELECT COUNT() FROM HR_Booking_Event__c WHERE CreatedDate = TODAY" \
  --target-org $ORG --json 2>/dev/null | jq -r '.result.totalSize // 0')
if [[ "$EVENT_COUNT" -ge 3 ]]; then
  pass "$EVENT_COUNT booking event rows created today (PROPERTY_CONFIRMED, SUMMARY_REVIEWED, IBE_HANDOFF expected)"
else
  fail "Only $EVENT_COUNT booking event rows today (expected >= 3 from HP1 smoke)" \
       "Re-run HP1 full flow; check LogBookingEvent Apex class; verify bookingSessionId variable threading"
fi

# Check 14: Booking session record has IBE URL
info "Check 14 — HR_Booking_Session__c has HR_IBE_Url__c from latest run"
SESSION_WITH_IBE=$(sf data query \
  --query "SELECT COUNT() FROM HR_Booking_Session__c WHERE HR_IBE_Url__c != null AND CreatedDate = TODAY" \
  --target-org $ORG --json 2>/dev/null | jq -r '.result.totalSize // 0')
if [[ "$SESSION_WITH_IBE" -ge 1 ]]; then
  pass "$SESSION_WITH_IBE booking session(s) today have IBE URL set"
else
  fail "No booking sessions with IBE URL today" \
       "Check BuildIBEUrl Apex; verify bookingSessionId is set before BuildIBEUrl_action fires"
fi

echo ""

# ──────────────────────────────────────────
# FINAL SUMMARY
# ──────────────────────────────────────────
TOTAL=$((PASS + FAIL))
echo "════════════════════════════════════════════════════"
echo "  SMOKE TEST SUMMARY: $PASS/$TOTAL passed"
if [[ $FAIL -eq 0 ]]; then
  echo "  ${GREEN}ALL CHECKS PASSED — demo is GREEN ✅${NC}"
else
  echo "  ${RED}$FAIL CHECK(S) FAILED — fix before customer arrives ❌${NC}"
fi
echo "════════════════════════════════════════════════════"
echo ""

# Check 15: Browser manual reminder
echo "Check 15 — MANUAL (browser): Open Experience Cloud site in incognito, open chat widget, verify carousel renders."
echo "  Expected: 7 property cards, then rooms after selecting Hollywood + dates + 2 adults"
echo "  Fallback: If carousel blank, use sf agent preview in terminal for live demo backup"
echo ""

exit $FAIL
